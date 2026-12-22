using AutoDependencyRegistration.Attributes;
using ENCRYPT;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using MODELS;
using MODELS.DUAN.LaiLoDuAn;
using System;
using System.Collections.Generic;
using System.Data;
using System.Linq;

namespace REPONSITORY.DUAN.LaiLoDuAn
{
    /// <summary>
    /// Gọi trực tiếp các SP P&amp;L (ADO, như LICENSEService) vì cần đọc nhiều bộ kết quả và trả dữ liệu động cho màn client-render (sb-pl.js).
    /// Logic tính nằm trong SP (DOCUMENTS/DuAn/pl_nguonluc_taichinh.sql); service chỉ chuyển tham số và lọc theo mức xem.
    /// </summary>
    [RegisterClassAsTransient]
    public partial class LaiLoDuAnService : ILaiLoDuAnService
    {
        private readonly IEncryptDecrypt _encryptDecrypt;
        private readonly IConfiguration _config;

        // Cột tiền bị ẩn khi người xem không có quyền xem lương
        private static readonly string[] _cotTienLuong = { "ChiPhiLuong", "ChiPhiBHCongTy", "TongChiPhiThang", "DonGiaGio", "ChiPhiPhanBo" };

        public LaiLoDuAnService(IEncryptDecrypt encryptDecrypt, IConfiguration config)
        {
            _encryptDecrypt = encryptDecrypt;
            _config = config;
        }

        #region ADO
        private SqlConnection MoKetNoi()
        {
            var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_encryptDecrypt.DecryptText(_config.GetConnectionString("DatabaseContext")));
            cn.Open();
            return cn;
        }

        private static object Db(object? v)
        {
            if (v == null) return DBNull.Value;
            if (v is string s) return string.IsNullOrWhiteSpace(s) ? DBNull.Value : s.Trim();
            return v;
        }

        /// <summary>Chạy SP hoặc câu lệnh tham số hóa, trả mọi bộ kết quả dạng danh sách cột → giá trị</summary>
        private List<List<Dictionary<string, object?>>> Chay(string lenh, CommandType loai, params (string Ten, object? GiaTri)[] thamSo)
        {
            var ketQua = new List<List<Dictionary<string, object?>>>();
            using var cn = MoKetNoi();
            using var cmd = new SqlCommand(lenh, cn) { CommandType = loai, CommandTimeout = 180 };
            foreach (var (ten, giaTri) in thamSo) cmd.Parameters.AddWithValue(ten, Db(giaTri));
            using var rd = cmd.ExecuteReader();
            do
            {
                var bo = new List<Dictionary<string, object?>>();
                while (rd.Read())
                {
                    var dong = new Dictionary<string, object?>(rd.FieldCount, StringComparer.Ordinal);
                    for (int i = 0; i < rd.FieldCount; i++)
                        dong[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i);
                    bo.Add(dong);
                }
                ketQua.Add(bo);
            } while (rd.NextResult());
            return ketQua;
        }

        private List<Dictionary<string, object?>> Sp(string ten, params (string, object?)[] ts)
            => Chay(ten, CommandType.StoredProcedure, ts).FirstOrDefault() ?? new();

        private List<Dictionary<string, object?>> Sql(string lenh, params (string, object?)[] ts)
            => Chay(lenh, CommandType.Text, ts).FirstOrDefault() ?? new();

        private static BaseResponse<object> Ok(object data) => new BaseResponse<object> { Data = data };

        private static BaseResponse<object> Loi(Exception ex) => new BaseResponse<object> { Error = true, Message = ex.Message };

        private static void CanCo(bool dieuKien, string thongBao) { if (!dieuKien) throw new Exception(thongBao); }

        private static (int Nam, int Thang) Ky(LaiLoDuAnRequest r)
        {
            CanCo(r.Nam is >= 2000 and <= 2100 && r.Thang is >= 1 and <= 12, "Kỳ (năm/tháng) không hợp lệ.");
            return (r.Nam!.Value, r.Thang!.Value);
        }

        private static string? TienTe(string? ma)
        {
            if (string.IsNullOrWhiteSpace(ma)) return null;
            ma = ma.Trim().ToUpperInvariant();
            CanCo(ma.Length == 3 && ma.All(char.IsLetter), "Mã tiền tệ phải gồm 3 chữ cái (VD: USD).");
            return ma;
        }
        #endregion

        #region P&L
        public BaseResponse<object> LaiLoGetList(LaiLoDuAnRequest r, int mucXem, Guid? taiKhoanId, bool chiDuAnDuocPhanCong)
        {
            try
            {
                CanCo(r.TuNgay.HasValue && r.DenNgay.HasValue, "Chọn khoảng thời gian.");
                CanCo((r.DenNgay!.Value - r.TuNgay!.Value).TotalDays <= 366 * 3, "Khoảng thời gian tối đa 3 năm.");
                var bo = Chay("sp_DUAN_LaiLo_GetList", CommandType.StoredProcedure,
                    ("@iTuNgay", r.TuNgay!.Value.Date), ("@iDenNgay", r.DenNgay!.Value.Date), ("@iDuAnId", r.DuAnId),
                    ("@iTaiKhoanId", taiKhoanId), ("@iChiDuAnDuocPhanCong", chiDuAnDuocPhanCong), ("@iMucXem", mucXem));
                return Ok(new
                {
                    Data = bo.ElementAtOrDefault(0) ?? new(),
                    ChiTiet = mucXem >= 2 ? (bo.ElementAtOrDefault(1) ?? new()) : new(),
                    MucXem = mucXem,
                    ChiDuAnDuocPhanCong = chiDuAnDuocPhanCong
                });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> PhanBoTrangThai()
        {
            try
            {
                return Ok(Sql(@"SELECT Nam, Thang, COUNT(*) SoDong, MAX(CAST(IsKhoa AS INT)) IsKhoa, MAX(NgayTao) NgayChot
                                FROM DUAN_PHANBO_CHIPHINHANSU WHERE IsDeleted = 0 GROUP BY Nam, Thang ORDER BY Nam, Thang"));
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> PhanBoTinh(LaiLoDuAnRequest r, bool xemTien)
        {
            try
            {
                var (nam, thang) = Ky(r);
                var rows = Sp("sp_DUAN_PhanBoChiPhiNhanSu_Tinh", ("@iNam", nam), ("@iThang", thang), ("@iGhi", false));
                if (!xemTien) foreach (var d in rows) foreach (var c in _cotTienLuong) if (d.ContainsKey(c)) d[c] = null;
                return Ok(new { Data = rows });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> PhanBoChot(LaiLoDuAnRequest r, string nguoiThucHien)
        {
            try
            {
                var (nam, thang) = Ky(r);
                Chay("sp_DUAN_PhanBoChiPhiNhanSu_Tinh", CommandType.StoredProcedure,
                    ("@iNam", nam), ("@iThang", thang), ("@iGhi", true), ("@iNguoiThucHien", nguoiThucHien));
                if ((r.Khoa ?? 0) == 1) Sp("sp_DUAN_PhanBoChiPhiNhanSu_Khoa", ("@iNam", nam), ("@iThang", thang), ("@iKhoa", true));
                return Ok(new { Status = true });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> PhanBoMoKhoa(LaiLoDuAnRequest r)
        {
            try
            {
                var (nam, thang) = Ky(r);
                Sp("sp_DUAN_PhanBoChiPhiNhanSu_Khoa", ("@iNam", nam), ("@iThang", thang), ("@iKhoa", false));
                return Ok(new { Status = true });
            }
            catch (Exception ex) { return Loi(ex); }
        }
        #endregion

        #region Nguồn lực
        public BaseResponse<object> NguonLuc(LaiLoDuAnRequest r)
        {
            try
            {
                var (nam, thang) = Ky(r);
                return Ok(new { Data = Sp("sp_DUAN_NguonLuc_SuDung", ("@iNam", nam), ("@iThang", thang), ("@iKyNang", r.KyNang)) });
            }
            catch (Exception ex) { return Loi(ex); }
        }
        #endregion

        #region Hóa đơn
        public BaseResponse<object> NhacHoaDon(LaiLoDuAnRequest r)
        {
            try
            {
                var soNgay = Math.Clamp(r.SoNgay ?? 30, 0, 366);
                return Ok(new { Data = Sp("sp_DUAN_NhacXuatHoaDon", ("@iSoNgayToi", soNgay)) });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> XacNhanHoaDon(LaiLoDuAnRequest r, string nguoiSua)
        {
            try
            {
                CanCo(r.DotThanhToanId.HasValue || r.HopDongId.HasValue, "Thiếu đợt thanh toán hoặc hợp đồng.");
                Sp("sp_DUAN_XacNhanXuatHoaDon",
                    ("@iDotThanhToanId", r.DotThanhToanId), ("@iHopDongId", r.DotThanhToanId.HasValue ? null : r.HopDongId),
                    ("@iSoHoaDon", r.SoHoaDon), ("@iNgayXuat", r.NgayXuat?.Date), ("@iNguoiSua", nguoiSua));
                return Ok(new { Status = true });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> HopDongLichList()
        {
            try
            {
                return Ok(new
                {
                    Data = Sql(@"SELECT h.Id, h.DuAnId, d.MaDuAn, d.TenDuAn, h.SoHopDong, h.TenHopDong, h.GiaTriHopDong, h.HieuLuc_TuNgay, h.HieuLuc_DenNgay,
                                        h.MaTienTe, h.TyGia, h.ChuKyThueBaoThang, h.GiaTriMoiKy, h.NgayXuatHDKeTiep,
                                        (SELECT COUNT(*) FROM DUAN_QUANLYDUAN_DOTTHANHTOAN t WHERE t.HopDongId = h.Id AND t.IsDeleted = 0) SoDot
                                 FROM DUAN_QUANLYDUAN_HOPDONG h LEFT JOIN DUAN_QUANLYDUAN d ON d.Id = h.DuAnId
                                 WHERE h.IsDeleted = 0 ORDER BY d.MaDuAn, h.SoHopDong")
                });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> HopDongLichSave(LaiLoDuAnRequest r, string nguoi)
        {
            try
            {
                CanCo(r.Id.HasValue, "Thiếu hợp đồng.");
                CanCo(r.ChuKyThueBaoThang is null or 1 or 3 or 6 or 12, "Chu kỳ thuê bao không hợp lệ.");
                CanCo(r.TyGia is null or > 0 && r.GiaTriMoiKy is null or >= 0, "Tỷ giá / giá trị kỳ không hợp lệ.");
                Sql(@"UPDATE DUAN_QUANLYDUAN_HOPDONG SET MaTienTe = @MaTienTe, TyGia = @TyGia, ChuKyThueBaoThang = @ChuKy, GiaTriMoiKy = @GiaTri,
                             NgayXuatHDKeTiep = @NgayKeTiep, NgaySua = GETDATE(), NguoiSua = @Nguoi
                      WHERE Id = @Id AND IsDeleted = 0",
                    ("@MaTienTe", TienTe(r.MaTienTe) ?? "VND"), ("@TyGia", r.TyGia), ("@ChuKy", r.ChuKyThueBaoThang), ("@GiaTri", r.GiaTriMoiKy),
                    ("@NgayKeTiep", r.NgayXuatHDKeTiep?.Date), ("@Nguoi", nguoi), ("@Id", r.Id));
                return Ok(new { Status = true });
            }
            catch (Exception ex) { return Loi(ex); }
        }
        #endregion

        #region Server / License + tỷ giá
        public BaseResponse<object> ChiPhiDinhKyList(LaiLoDuAnRequest r)
        {
            try
            {
                var ds = Sql(@"SELECT c.Id, c.DuAnId, c.LoaiChiPhi, c.TenChiPhi, c.NhaCungCap, c.MaTienTe, c.SoTienNguyenTe, c.TyGia, c.ChuKyThang,
                                      c.TuNgay, c.DenNgay, c.GhiChu, d.MaDuAn, d.TenDuAn
                               FROM DUAN_CHIPHI_DINHKY c LEFT JOIN DUAN_QUANLYDUAN d ON d.Id = c.DuAnId
                               WHERE c.IsDeleted = 0 AND (@DuAnId IS NULL OR c.DuAnId = @DuAnId)
                               ORDER BY d.MaDuAn, c.TuNgay", ("@DuAnId", r.DuAnId));
                var tyGia = Sql("SELECT TOP 50 Id, MaTienTe, NgayApDung, TyGia FROM DM_TYGIA WHERE IsDeleted = 0 ORDER BY NgayApDung DESC");
                return Ok(new { Data = ds, TyGia = tyGia });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> ChiPhiDinhKySave(LaiLoDuAnRequest r, string nguoi)
        {
            try
            {
                CanCo(r.DuAnId.HasValue, "Chọn dự án.");
                CanCo(!string.IsNullOrWhiteSpace(r.TenChiPhi), "Nhập tên chi phí.");
                CanCo(r.SoTienNguyenTe is > 0, "Số tiền phải lớn hơn 0.");
                CanCo(r.TuNgay.HasValue, "Nhập ngày bắt đầu.");
                CanCo(!r.DenNgay.HasValue || r.DenNgay >= r.TuNgay, "Đến ngày phải sau Từ ngày.");
                CanCo(r.ChuKyThang is null or 0 or 1 or 3 or 6 or 12, "Chu kỳ không hợp lệ.");
                CanCo(r.LoaiChiPhi is null or 1 or 2 or 3 or 9, "Loại chi phí không hợp lệ.");
                CanCo(r.TyGia is null or > 0, "Tỷ giá phải lớn hơn 0.");
                var ts = new (string, object?)[]
                {
                    ("@DuAnId", r.DuAnId), ("@Loai", r.LoaiChiPhi ?? 1), ("@Ten", r.TenChiPhi), ("@Ncc", r.NhaCungCap),
                    ("@TienTe", TienTe(r.MaTienTe) ?? "VND"), ("@SoTien", r.SoTienNguyenTe), ("@TyGia", r.TyGia), ("@ChuKy", r.ChuKyThang ?? 1),
                    ("@TuNgay", r.TuNgay!.Value.Date), ("@DenNgay", r.DenNgay?.Date), ("@GhiChu", r.GhiChu), ("@Nguoi", nguoi), ("@Id", r.Id)
                };
                if (r.Id.HasValue)
                    Sql(@"UPDATE DUAN_CHIPHI_DINHKY SET DuAnId = @DuAnId, LoaiChiPhi = @Loai, TenChiPhi = @Ten, NhaCungCap = @Ncc, MaTienTe = @TienTe,
                                 SoTienNguyenTe = @SoTien, TyGia = @TyGia, ChuKyThang = @ChuKy, TuNgay = @TuNgay, DenNgay = @DenNgay, GhiChu = @GhiChu,
                                 NgaySua = GETDATE(), NguoiSua = @Nguoi
                          WHERE Id = @Id AND IsDeleted = 0", ts);
                else
                    Sql(@"INSERT DUAN_CHIPHI_DINHKY(DuAnId, LoaiChiPhi, TenChiPhi, NhaCungCap, MaTienTe, SoTienNguyenTe, TyGia, ChuKyThang, TuNgay, DenNgay, GhiChu, NguoiTao)
                          VALUES(@DuAnId, @Loai, @Ten, @Ncc, @TienTe, @SoTien, @TyGia, @ChuKy, @TuNgay, @DenNgay, @GhiChu, @Nguoi)", ts.Where(x => x.Item1 != "@Id").ToArray());
                return Ok(new { Status = true });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> ChiPhiDinhKyDelete(LaiLoDuAnRequest r, string nguoi)
        {
            try
            {
                CanCo(r.Id.HasValue, "Thiếu chi phí cần xóa.");
                Sql("UPDATE DUAN_CHIPHI_DINHKY SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @Nguoi WHERE Id = @Id", ("@Nguoi", nguoi), ("@Id", r.Id));
                return Ok(new { Status = true });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> TyGiaSave(LaiLoDuAnRequest r, string nguoi)
        {
            try
            {
                var ma = TienTe(r.MaTienTe);
                CanCo(ma != null && ma != "VND", "Nhập mã ngoại tệ (VD: USD).");
                CanCo(r.TyGia is > 0, "Tỷ giá phải lớn hơn 0.");
                CanCo(r.NgayApDung.HasValue, "Nhập ngày áp dụng.");
                Sql("INSERT DM_TYGIA(MaTienTe, NgayApDung, TyGia, NguoiTao) VALUES(@Ma, @Ngay, @TyGia, @Nguoi)",
                    ("@Ma", ma), ("@Ngay", r.NgayApDung!.Value.Date), ("@TyGia", r.TyGia), ("@Nguoi", nguoi));
                return Ok(new { Status = true });
            }
            catch (Exception ex) { return Loi(ex); }
        }
        #endregion
    
        #region Điều hành tài chính dự án (03/12/2026)
        /// <summary>7 bộ kết quả của sp_DUAN_DieuHanhTaiChinh: Tong · DuAn · Thang · Nhac · Khoan · NhanCong · DotThu (mức xem do BE suy ra)</summary>
        public BaseResponse<object> DieuHanh(LaiLoDuAnRequest r, int mucXem, Guid? taiKhoanId, bool chiDuAnDuocPhanCong)
        {
            try
            {
                CanCo(r.TuNgay.HasValue && r.DenNgay.HasValue, "Chọn khoảng thời gian.");
                CanCo(Math.Abs((r.DenNgay!.Value - r.TuNgay!.Value).TotalDays) <= 366 * 3, "Khoảng thời gian tối đa 3 năm.");
                var bo = Chay("sp_DUAN_DieuHanhTaiChinh", CommandType.StoredProcedure,
                    ("@iTuNgay", r.TuNgay!.Value.Date), ("@iDenNgay", r.DenNgay!.Value.Date), ("@iDuAnId", r.DuAnId),
                    ("@iTaiKhoanId", taiKhoanId), ("@iChiDuAnDuocPhanCong", chiDuAnDuocPhanCong), ("@iMucXem", mucXem),
                    ("@iPhamVi", string.IsNullOrWhiteSpace(r.PhamVi) ? null : r.PhamVi));   // 11/12 khuya «Xem theo»
                return Ok(new
                {
                    Tong = bo.ElementAtOrDefault(0)?.FirstOrDefault(),
                    DuAn = bo.ElementAtOrDefault(1) ?? new(),
                    Thang = bo.ElementAtOrDefault(2) ?? new(),
                    Nhac = bo.ElementAtOrDefault(3) ?? new(),
                    Khoan = bo.ElementAtOrDefault(4) ?? new(),
                    NhanCong = mucXem >= 2 ? (bo.ElementAtOrDefault(5) ?? new()) : new(),
                    DotThu = bo.ElementAtOrDefault(6) ?? new(),
                    CongNo = bo.ElementAtOrDefault(7) ?? new(),   // 03/12/2026: phải thu · phải trả · tạm ứng chưa hoàn ứng (tuổi nợ)
                    XemTheo = bo.ElementAtOrDefault(8)?.FirstOrDefault(),   // 11/12 khuya: CoToi · CoPhong · CoCongTy · Dang
                    MucXem = mucXem,
                    ChiDuAnDuocPhanCong = chiDuAnDuocPhanCong
                });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> DieuHanhGuiNhac(LaiLoDuAnRequest r, string nguoi)
        {
            try
            {
                CanCo(!string.IsNullOrWhiteSpace(r.DanhSach), "Chưa chọn nhắc việc nào.");
                return Ok(Sp("sp_DUAN_DieuHanhTaiChinh_GuiNhac", ("@iUserName", nguoi), ("@iDanhSach", r.DanhSach)));
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> DieuHanhSua(LaiLoDuAnRequest r, string nguoi)
        {
            try
            {
                CanCo(!string.IsNullOrWhiteSpace(r.DanhSach), "Không có ô nào để lưu.");
                return Ok(Sp("sp_DUAN_DieuHanhTaiChinh_Sua", ("@iUserName", nguoi), ("@iDanhSach", r.DanhSach), ("@iLyDo", r.LyDo)).FirstOrDefault() ?? new());
            }
            catch (Exception ex) { return Loi(ex); }
        }

        // 03/12/2026: đối chiếu chi phí — mọi khoản chi thực tế theo dự án × nguồn từ nguồn dùng chung fn_DUAN_ChiPhiThucTe (sp_DUAN_ChiPhi_DoiChieu)
        public BaseResponse<object> DoiChieuChiPhi(LaiLoDuAnRequest r, int mucXem, bool chiDuAnDuocPhanCong)
        {
            try
            {
                CanCo(mucXem >= 1, "Cần quyền xem chi phí dự án.");
                CanCo(!chiDuAnDuocPhanCong || r.DuAnId.HasValue, "Chọn một dự án bạn được phân công để đối chiếu.");
                var bo = Chay("sp_DUAN_ChiPhi_DoiChieu", CommandType.StoredProcedure, ("@iUserName", null), ("@iTu", r.TuNgay?.Date), ("@iDen", r.DenNgay?.Date), ("@iDuAnId", r.DuAnId));
                return Ok(new { DuAn = bo.ElementAtOrDefault(0) ?? new(), Khoan = bo.ElementAtOrDefault(1) ?? new() });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> DieuHanhLichSu(LaiLoDuAnRequest r)
        {
            try { return Ok(Sp("sp_DUAN_DieuHanhTaiChinh_LichSu", ("@iDuAnId", r.DuAnId), ("@iSoDong", 300))); }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> DieuHanhPhucHoi(LaiLoDuAnRequest r, string nguoi)
        {
            try
            {
                CanCo(r.LsId.HasValue, "Chọn lần sửa cần phục hồi.");
                Chay("sp_DUAN_DieuHanhTaiChinh_PhucHoi", CommandType.StoredProcedure, ("@iUserName", nguoi), ("@iLsId", r.LsId));
                return Ok(new { Ok = true });
            }
            catch (Exception ex) { return Loi(ex); }
        }
        #endregion

        #region Tài chính dự án · Tài chính cá nhân (03/12/2026)
        private bool LaChuTri(Guid? duAnId, Guid? taiKhoanId)
            => duAnId.HasValue && taiKhoanId.HasValue && Sql("SELECT 1 x FROM DUAN_QUANLYDUAN WHERE Id = @d AND NguoiChuTriId = @t", ("@d", duAnId), ("@t", taiKhoanId)).Count > 0;

        /// <summary>Mẫu 1: chi thưởng theo dự án. chiDuAnChuTri = chỉ dự án người đăng nhập chủ trì (không có quyền xem lương)</summary>
        public BaseResponse<object> ChiThuongDanhSach(LaiLoDuAnRequest r, Guid? taiKhoanId, bool chiDuAnChuTri)
        {
            try
            {
                var ds = Sp("sp_DUAN_ChiThuong_DanhSach", ("@iTuNgay", (r.TuNgay ?? new DateTime(2025, 1, 1)).Date), ("@iDenNgay", r.DenNgay?.Date));
                if (chiDuAnChuTri)
                {
                    var cuaToi = new HashSet<Guid>(Sql("SELECT Id FROM DUAN_QUANLYDUAN WHERE NguoiChuTriId = @t AND ISNULL(IsDeleted,0)=0", ("@t", taiKhoanId)).Select(x => (Guid)x["Id"]!));
                    ds = ds.Where(x => x["DuAnId"] is Guid g && cuaToi.Contains(g)).ToList();
                }
                return Ok(new { Data = ds, ChiDuAnChuTri = chiDuAnChuTri });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        /// <summary>Mẫu 2: phân bổ trong 1 dự án (header + bảng người)</summary>
        public BaseResponse<object> ChiThuongChiTiet(LaiLoDuAnRequest r, Guid? taiKhoanId, bool chiDuAnChuTri)
        {
            try
            {
                CanCo(r.DuAnId.HasValue, "Chọn dự án.");
                CanCo(!chiDuAnChuTri || LaChuTri(r.DuAnId, taiKhoanId), "Chỉ xem được phân bổ thưởng của dự án bạn chủ trì.");
                var bo = Chay("sp_DUAN_ChiThuong_ChiTiet", CommandType.StoredProcedure, ("@iDuAnId", r.DuAnId), ("@iTuNgay", (r.TuNgay ?? new DateTime(2025, 1, 1)).Date), ("@iDenNgay", r.DenNgay?.Date));
                return Ok(new { DauTrang = bo.ElementAtOrDefault(0)?.FirstOrDefault(), Dong = bo.ElementAtOrDefault(1) ?? new() });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        /// <summary>Lưu phân bổ. Chủ trì lưu nháp; chốt / đã chi cần quyền xem lương (duocChotChi)</summary>
        public BaseResponse<object> ChiThuongLuu(LaiLoDuAnRequest r, string nguoi, Guid? taiKhoanId, bool duocChotChi)
        {
            try
            {
                CanCo(r.DuAnId.HasValue && !string.IsNullOrWhiteSpace(r.DanhSach), "Thiếu dữ liệu lưu.");
                CanCo(duocChotChi || LaChuTri(r.DuAnId, taiKhoanId), "Chỉ chủ trì dự án hoặc người có quyền lương được lập phân bổ.");
                if (!duocChotChi)
                {
                    var tt = Newtonsoft.Json.Linq.JObject.Parse(r.DanhSach!)["TrangThai"]?.ToObject<int?>() ?? 0;
                    CanCo(tt == 0, "Chốt / đánh dấu đã chi cần quyền xem lương.");
                }
                return Ok(Sp("sp_DUAN_ChiThuong_Luu", ("@iUserName", nguoi), ("@iDuAnId", r.DuAnId), ("@iJson", r.DanhSach), ("@iLyDo", r.LyDo)).FirstOrDefault() ?? new());
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> ChiThuongLichSu(LaiLoDuAnRequest r)
        {
            try { CanCo(r.DuAnId.HasValue, "Chọn dự án."); return Ok(Sp("sp_DUAN_ChiThuong_LichSu", ("@iDuAnId", r.DuAnId))); }
            catch (Exception ex) { return Loi(ex); }
        }

        /// <summary>08/12/2026 — Điều phối: tính phân bổ theo điểm đóng góp (Ghi=false chỉ xem thử, =true ghi header + dòng). Chủ trì được; chốt/đã chi vẫn qua Lưu.</summary>
        public BaseResponse<object> ChiThuongPhanBo(LaiLoDuAnRequest r, string nguoi, Guid? taiKhoanId, bool duocChotChi)
        {
            try
            {
                CanCo(r.DuAnId.HasValue, "Chọn dự án.");
                CanCo(duocChotChi || LaChuTri(r.DuAnId, taiKhoanId), "Chỉ chủ trì dự án hoặc người có quyền lương được điều phối thưởng.");
                var bo = Chay("sp_DUAN_ChiThuong_TinhPhanBo", CommandType.StoredProcedure,
                    ("@iUserName", nguoi), ("@iDuAnId", r.DuAnId),
                    ("@iTuNgay", (r.TuNgay ?? new DateTime(2025, 1, 1)).Date), ("@iDenNgay", r.DenNgay?.Date),
                    ("@iGhi", (r.Ghi ?? false) ? 1 : 0), ("@iLyDo", r.LyDo));
                return Ok(new { Dau = bo.ElementAtOrDefault(0)?.FirstOrDefault(), Dong = bo.ElementAtOrDefault(1) ?? new() });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        /// <summary>08/12/2026 — Công khai có kiểm soát (0 ẩn → 1 nội bộ cấp trên → 2 công khai đến nhân viên). Chỉ CEO hoặc người có quyền lương.</summary>
        public BaseResponse<object> ChiThuongCongKhai(LaiLoDuAnRequest r, string nguoi, bool quyenThaoTac)
        {
            try
            {
                CanCo(r.Id.HasValue, "Thiếu phiếu chi thưởng.");
                CanCo(r.Muc.HasValue, "Thiếu mức công khai.");
                return Ok(Sp("sp_DUAN_ChiThuong_CongKhai",
                    ("@iUserName", nguoi), ("@iQuyenThaoTac", quyenThaoTac ? 1 : 0),
                    ("@iChiThuongId", r.Id), ("@iTaiKhoanIds", string.IsNullOrWhiteSpace(r.TaiKhoanIds) ? null : r.TaiKhoanIds),
                    ("@iMuc", r.Muc), ("@iLyDo", r.LyDo)).FirstOrDefault() ?? new());
            }
            catch (Exception ex) { return Loi(ex); }
        }

        /// <summary>Mẫu 3: lương & phụ cấp 12 tháng + thưởng dự án của 1 người</summary>
        public BaseResponse<object> TaiChinhCaNhan(LaiLoDuAnRequest r, Guid taiKhoanId)
        {
            try
            {
                var bo = Chay("sp_TaiChinhCaNhan", CommandType.StoredProcedure, ("@iTaiKhoanId", taiKhoanId), ("@iNam", r.Nam ?? DateTime.Today.Year));
                return Ok(new { Tong = bo.ElementAtOrDefault(0)?.FirstOrDefault(), Thang = bo.ElementAtOrDefault(1) ?? new(), DuAn = bo.ElementAtOrDefault(2) ?? new() });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        /// <summary>04/12/2026 — «Phòng quản lý»: từng người trong phòng của người xem — việc KH, hoàn thành, thu nhập năm (chỉ khi được xem)</summary>
        public BaseResponse<object> TaiChinhPhong(LaiLoDuAnRequest r, Guid taiKhoanId, bool xemThuNhap)
        {
            try
            {
                var bo = Chay("sp_TaiChinh_PhongQuanLy", CommandType.StoredProcedure, ("@iTaiKhoanId", taiKhoanId), ("@iNam", r.Nam ?? DateTime.Today.Year), ("@iXemThuNhap", xemThuNhap));
                return Ok(new { Dau = bo.ElementAtOrDefault(0)?.FirstOrDefault(), Nguoi = bo.ElementAtOrDefault(1) ?? new() });
            }
            catch (Exception ex) { return Loi(ex); }
        }
        #endregion
    }
}
