using AutoDependencyRegistration.Attributes;
using ENCRYPT;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using MODELS;
using System;
using System.Collections.Generic;
using System.Data;
using System.Linq;

namespace REPONSITORY.QUANLYNHANSU.GIAIDOAN3
{
    // ===== Giai đoạn 3 (30/11/2026): Kỹ năng · Kỳ đánh giá · Tuyển dụng =====
    // Kế thừa: DM_KYNANG/NHANSU_KYNANG, HR_DANHGIA_KY/KETQUA + sp_DG_Ky_Tinh, DM_CHUCVU/DM_PHONGBAN/THONGTINNHANSU;
    // bảng mới HR_TUYENDUNG_DOT/UNGVIEN/LICHSU (DOCUMENTS/DuAn/phase12_*.sql). Đọc/ghi ADO (như DanhGiaHieuQuaService).
    public class G3Request
    {
        public Guid? Id { get; set; }
        public Guid? NhanSuId { get; set; }
        public Guid? KyNangId { get; set; }
        public Guid? DotId { get; set; }
        public Guid? KyId { get; set; }
        public int? CapDo { get; set; }
        public double? SoNamKinhNghiem { get; set; }
        public string? ChungChi { get; set; }
        public string? Ma { get; set; }
        public string? Ten { get; set; }
        public string? Nhom { get; set; }
        public DateTime? TuNgay { get; set; }
        public DateTime? DenNgay { get; set; }
        public string? LoaiKy { get; set; }
        public bool Ghi { get; set; }
        // tuyển dụng
        public string? TieuDe { get; set; }
        public Guid? ChucVuId { get; set; }
        public Guid? PhongBanId { get; set; }
        public int? SoLuong { get; set; }
        public DateTime? HanNop { get; set; }
        public decimal? MucLuongTu { get; set; }
        public decimal? MucLuongDen { get; set; }
        public string? MoTa { get; set; }
        public int? TrangThai { get; set; }
        public Guid? NguoiPhuTrachId { get; set; }
        public string? HoTen { get; set; }
        public string? DienThoai { get; set; }
        public string? Email { get; set; }
        public DateTime? NgaySinh { get; set; }
        public string? NguonUngTuyen { get; set; }
        public double? KinhNghiemNam { get; set; }
        public decimal? LuongMongMuon { get; set; }
        public string? CvUrl { get; set; }
        public int? Buoc { get; set; }
        public DateTime? LichPhongVan { get; set; }
        public Guid? NguoiPhongVanId { get; set; }
        public int? DiemPhongVan { get; set; }
        public string? NhanXet { get; set; }
        public string? GhiChu { get; set; }
        public DateTime? NgayNhanViec { get; set; }
        // 02/12/2026: ns-thongke — bộ lọc dạng JSON chuyển nguyên cho sp_HR_NhanSu_ThongKe
        public string? ThamSoJson { get; set; }
    }

    public interface IGiaiDoan3Service
    {
        BaseResponse<object> KyNangDanhMuc();
        BaseResponse<object> KyNangDanhMucLuu(G3Request r);
        BaseResponse<object> KyNangMaTran();
        BaseResponse<object> KyNangLuu(G3Request r);
        BaseResponse<object> KyList();
        BaseResponse<object> KyTinh(G3Request r);
        BaseResponse<object> KyChot(G3Request r);
        BaseResponse<object> TuyenDungDuLieu();
        BaseResponse<object> DotLuu(G3Request r);
        BaseResponse<object> UngVienLuu(G3Request r);
        BaseResponse<object> UngVienChuyen(G3Request r);
        BaseResponse<object> UngVienTaoNhanSu(G3Request r);
        BaseResponse<object> NhanSuThongKe(G3Request r);
        BaseResponse<object> NhanSuTongQuan(G3Request r);   // 06/12/2026
        BaseResponse<object> NhanSuMaChamCong(string lenh, G3Request r);   // 11/12/2026 rà mã nhân sự ↔ mã chấm công
    }

    [RegisterClassAsTransient]
    public class GiaiDoan3Service : IGiaiDoan3Service
    {
        private readonly IEncryptDecrypt _enc;
        private readonly IConfiguration _config;
        private readonly IHttpContextAccessor _ctx;
        public GiaiDoan3Service(IEncryptDecrypt enc, IConfiguration config, IHttpContextAccessor ctx) { _enc = enc; _config = config; _ctx = ctx; }
        private string Nguoi => _ctx.HttpContext?.User?.Identity?.Name ?? "";
        public static readonly string[] BUOC = { "", "Ứng tuyển", "Sàng lọc", "Phỏng vấn", "Đề nghị", "Trúng tuyển", "Loại" };

        #region ADO
        private static object Db(object? v) => v == null ? DBNull.Value : v is string s ? (string.IsNullOrWhiteSpace(s) ? DBNull.Value : s.Trim()) : v;
        private SqlConnection Mo() { var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext"))); cn.Open(); return cn; }
        private static List<Dictionary<string, object?>> DocRd(SqlDataReader rd)
        {
            var bo = new List<Dictionary<string, object?>>();
            while (rd.Read())
            {
                var d = new Dictionary<string, object?>(rd.FieldCount, StringComparer.Ordinal);
                for (int i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i);
                bo.Add(d);
            }
            return bo;
        }
        private List<Dictionary<string, object?>> Doc(string sql, params (string, object?)[] p)
        {
            using var cn = Mo(); using var cmd = new SqlCommand(sql, cn) { CommandTimeout = 120 };
            foreach (var (t, g) in p) cmd.Parameters.AddWithValue(t, Db(g));
            using var rd = cmd.ExecuteReader(); return DocRd(rd);
        }
        private int Ghi(string sql, params (string, object?)[] p)
        {
            using var cn = Mo(); using var tx = cn.BeginTransaction();
            using var cmd = new SqlCommand(sql, cn, tx) { CommandTimeout = 120 };
            foreach (var (t, g) in p) cmd.Parameters.AddWithValue(t, Db(g));
            var n = cmd.ExecuteNonQuery(); tx.Commit(); return n;
        }
        private static BaseResponse<object> Ok(object d) => new() { Data = d };
        private static BaseResponse<object> Loi(Exception ex) => new() { Error = true, Message = ex is SqlException s ? s.Errors.Cast<SqlError>().FirstOrDefault()?.Message ?? s.Message : ex.Message };
        private static void Can(bool dk, string tb) { if (!dk) throw new Exception(tb); }
        #endregion

        // ===================== KỸ NĂNG =====================
        public BaseResponse<object> KyNangDanhMuc()
        {
            try { return Ok(Doc("SELECT Id, MaKyNang, TenKyNang, NhomKyNang, ThuTu, IsActived FROM dbo.DM_KYNANG WHERE IsDeleted=0 ORDER BY ISNULL(ThuTu,999), TenKyNang")); }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> KyNangDanhMucLuu(G3Request r)
        {
            try
            {
                Can(!string.IsNullOrWhiteSpace(r.Ten), "Nhập tên kỹ năng.");
                var ma = string.IsNullOrWhiteSpace(r.Ma) ? new string(r.Ten!.Trim().ToUpperInvariant().Where(char.IsLetterOrDigit).Take(20).ToArray()) : r.Ma!.Trim().ToUpperInvariant();
                Can(ma.Length > 0, "Mã kỹ năng không hợp lệ.");
                Can(Doc("SELECT 1 x FROM dbo.DM_KYNANG WHERE IsDeleted=0 AND MaKyNang=@ma AND Id<>ISNULL(@id,'00000000-0000-0000-0000-000000000000')", ("@ma", ma), ("@id", r.Id)).Count == 0, "Mã kỹ năng đã tồn tại.");
                if (r.Id.HasValue && r.Id != Guid.Empty)
                    Ghi("UPDATE dbo.DM_KYNANG SET MaKyNang=@ma, TenKyNang=@ten, NhomKyNang=@nhom, IsDeleted=CASE WHEN @xoa=1 THEN 1 ELSE IsDeleted END WHERE Id=@id",
                        ("@ma", ma), ("@ten", r.Ten), ("@nhom", r.Nhom), ("@xoa", r.CapDo == -1 ? 1 : 0), ("@id", r.Id));
                else
                    Ghi("INSERT INTO dbo.DM_KYNANG(Id,MaKyNang,TenKyNang,NhomKyNang,ThuTu,IsActived,IsDeleted,NgayTao,NguoiTao) VALUES(NEWID(),@ma,@ten,@nhom,999,1,0,GETDATE(),@u)",
                        ("@ma", ma), ("@ten", r.Ten), ("@nhom", r.Nhom), ("@u", Nguoi));
                return Ok(new { ma });
            }
            catch (Exception ex) { return Loi(ex); }
        }
        // Ma trận: nhân sự đang làm × kỹ năng (cấp 1–5)
        public BaseResponse<object> KyNangMaTran()
        {
            try
            {
                var ns = Doc(@"SELECT n.Id, n.HoTen, n.MaNhanSu, pb.TenGoi PhongBan, cv.TenChucVu ChucVu
                    FROM dbo.THONGTINNHANSU n LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id=n.PhongBanId LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id=n.ChucVuId
                    WHERE n.IsDeleted=0 AND n.IsActived=1 AND (n.NgayKetThucHopDong IS NULL OR n.NgayKetThucHopDong>=CAST(GETDATE() AS DATE))
                    ORDER BY pb.TenGoi, n.HoTen");
                var kn = Doc("SELECT NhanSuId, KyNangId, CapDo, SoNamKinhNghiem, ChungChi, CONVERT(varchar(10),NgayDanhGia,120) NgayDanhGia FROM dbo.NHANSU_KYNANG WHERE IsDeleted=0");
                return Ok(new { NhanSu = ns, KyNang = kn });
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> KyNangLuu(G3Request r)
        {
            try
            {
                Can(r.NhanSuId.HasValue && r.KyNangId.HasValue, "Thiếu nhân sự hoặc kỹ năng.");
                var cap = r.CapDo ?? 0; Can(cap >= 0 && cap <= 5, "Cấp độ từ 1 đến 5 (0 = bỏ).");
                Ghi(@"IF @cap=0
                        UPDATE dbo.NHANSU_KYNANG SET IsDeleted=1, NgaySua=GETDATE(), NguoiSua=@u WHERE NhanSuId=@ns AND KyNangId=@kn AND IsDeleted=0;
                      ELSE IF EXISTS (SELECT 1 FROM dbo.NHANSU_KYNANG WHERE NhanSuId=@ns AND KyNangId=@kn AND IsDeleted=0)
                        UPDATE dbo.NHANSU_KYNANG SET CapDo=@cap, SoNamKinhNghiem=COALESCE(@nam,SoNamKinhNghiem), ChungChi=COALESCE(@cc,ChungChi), NgayDanhGia=CAST(GETDATE() AS DATE), NgaySua=GETDATE(), NguoiSua=@u
                         WHERE NhanSuId=@ns AND KyNangId=@kn AND IsDeleted=0;
                      ELSE
                        INSERT INTO dbo.NHANSU_KYNANG(Id,NhanSuId,KyNangId,CapDo,SoNamKinhNghiem,ChungChi,NgayDanhGia,NgayTao,NguoiTao,IsDeleted)
                        VALUES(NEWID(),@ns,@kn,@cap,@nam,@cc,CAST(GETDATE() AS DATE),GETDATE(),@u,0);",
                    ("@cap", cap), ("@ns", r.NhanSuId), ("@kn", r.KyNangId), ("@nam", r.SoNamKinhNghiem), ("@cc", r.ChungChi), ("@u", Nguoi));
                return Ok(new { cap });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        // ===================== KỲ ĐÁNH GIÁ =====================
        // 02/12/2026: thống kê + cảnh báo nhân sự ở máy chủ (quy mô ~100.000 người) — sp_HR_NhanSu_ThongKe trả 1 cột Json (ghép mọi dòng)
        public BaseResponse<object> NhanSuThongKe(G3Request r)
        {
            try
            {
                var rows = Doc("EXEC dbo.sp_HR_NhanSu_ThongKe @ThamSo=@t, @Nguoi=@u", ("@t", string.IsNullOrWhiteSpace(r?.ThamSoJson) ? "{}" : r!.ThamSoJson), ("@u", Nguoi));
                var json = string.Concat(rows.Select(x => x.Values.FirstOrDefault()?.ToString() ?? ""));
                if (string.IsNullOrWhiteSpace(json)) return Ok(new Dictionary<string, object?>());
                using var doc = System.Text.Json.JsonDocument.Parse(json);   // BE ghi JSON bằng System.Text.Json → JsonElement
                return Ok(doc.RootElement.Clone());
            }
            catch (Exception ex) { return Loi(ex); }
        }

        // 06/12/2026: Tổng quan nhân sự theo tháng (toàn công ty / đơn vị / phòng ban) — sp_HR_NhanSu_TongQuan trả 1 cột Json (chỉ đọc)
        public BaseResponse<object> NhanSuTongQuan(G3Request r)
        {
            try
            {
                var rows = Doc("EXEC dbo.sp_HR_NhanSu_TongQuan @ThamSo=@t, @Nguoi=@u", ("@t", string.IsNullOrWhiteSpace(r?.ThamSoJson) ? "{}" : r!.ThamSoJson), ("@u", Nguoi));
                var json = string.Concat(rows.Select(x => x.Values.FirstOrDefault()?.ToString() ?? ""));
                if (string.IsNullOrWhiteSpace(json)) return Ok(new Dictionary<string, object?>());
                using var doc = System.Text.Json.JsonDocument.Parse(json);
                return Ok(doc.RootElement.Clone());
            }
            catch (Exception ex) { return Loi(ex); }
        }

        // 11/12/2026: Rà soát mã nhân sự ↔ mã chấm công + đổi mã theo quy cách (NS01_NS_/NS01_/NS02_CTV_/NS04_) —
        // dbo.sp_HR_NhanSu_MaChamCong (DOCUMENTS/NhanSu/ma_nhansu_machamcong_11-12.sql): ds · ls · ap · phuchoi; SP tự kiểm quyền «Thông tin nhân sự».
        /// <summary>11/12/2026 tối — sp_HR_NhanSu_MaRangBuoc (DOCUMENTS/NhanSu/ma_nhansu_rangbuoc_11-12.sql): ThamSoJson { Lenh, ThuKhong, ... };
        /// SP tự kiểm quyền (đổi nhóm / chữ của đuôi: admin / ceo; số sau đuôi: Sửa «Thông tin nhân sự»; mã máy: Sửa / Duyệt «Quản lý chấm công»).</summary>
        private BaseResponse<object> RangBuocMa(G3Request r)
        {
            try
            {
                var ts = string.IsNullOrWhiteSpace(r?.ThamSoJson) ? "{}" : r!.ThamSoJson;
                string lenh = ""; bool thu = false;
                using (var d0 = System.Text.Json.JsonDocument.Parse(ts))
                {
                    if (d0.RootElement.TryGetProperty("Lenh", out var l)) lenh = l.GetString() ?? "";
                    if (d0.RootElement.TryGetProperty("ThuKhong", out var t)) thu = t.ValueKind == System.Text.Json.JsonValueKind.True || (t.ValueKind == System.Text.Json.JsonValueKind.Number && t.GetInt32() == 1);
                }
                if (lenh is not ("kiem" or "ls-nguoi" or "dongbo" or "nhom-doi" or "duoi-doi" or "may-gan-hl" or "may-dong" or "may-huy")) throw new Exception("Lệnh không hợp lệ.");
                var rows = Doc("EXEC dbo.sp_HR_NhanSu_MaRangBuoc @Lenh=@l, @Json=@t, @Nguoi=@u, @ThuKhong=@k", ("@l", lenh), ("@t", ts), ("@u", Nguoi), ("@k", thu ? 1 : 0));
                var json = string.Concat(rows.Select(x => x.Values.FirstOrDefault()?.ToString() ?? ""));
                if (string.IsNullOrWhiteSpace(json)) return Ok(new Dictionary<string, object?>());
                using var doc = System.Text.Json.JsonDocument.Parse(json);
                return Ok(doc.RootElement.Clone());
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> NhanSuMaChamCong(string lenh, G3Request r)
        {
            try
            {
                // may-bo 11/12 chiều: bỏ gán mã máy (SP kiểm quyền «Quản lý chấm công»)
                if (lenh == "rb") return RangBuocMa(r);   // 11/12 tối: ràng buộc mã NS ↔ nhóm ↔ chức danh ↔ mã máy theo thời gian
                if (lenh is not ("ds" or "ls" or "ap" or "phuchoi" or "may-bo")) throw new Exception("Lệnh không hợp lệ.");
                var rows = Doc("EXEC dbo.sp_HR_NhanSu_MaChamCong @Lenh=@l, @Json=@t, @Nguoi=@u", ("@l", lenh), ("@t", string.IsNullOrWhiteSpace(r?.ThamSoJson) ? "{}" : r!.ThamSoJson), ("@u", Nguoi));
                var json = string.Concat(rows.Select(x => x.Values.FirstOrDefault()?.ToString() ?? ""));
                if (string.IsNullOrWhiteSpace(json)) return Ok(lenh == "ls" ? new List<object>() : new Dictionary<string, object?>());
                using var doc = System.Text.Json.JsonDocument.Parse(json);
                return Ok(doc.RootElement.Clone());
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> KyList()
        {
            try
            {
                return Ok(Doc(@"SELECT k.Id, k.Ma, k.LoaiKy, CONVERT(varchar(10),k.TuNgay,120) TuNgay, CONVERT(varchar(10),k.DenNgay,120) DenNgay, k.TrangThai,
                        k.NgayTao, k.NguoiTao, k.NgayChot, k.NguoiChot, d.TenDuAn,
                        (SELECT COUNT(*) FROM dbo.HR_DANHGIA_KETQUA q WHERE q.KyId=k.Id) SoNguoi,
                        (SELECT COUNT(*) FROM dbo.HR_DANHGIA_KETQUA q WHERE q.KyId=k.Id AND q.XepLoai='A') SoA,
                        (SELECT COUNT(*) FROM dbo.HR_DANHGIA_KETQUA q WHERE q.KyId=k.Id AND q.XepLoai='D') SoD
                    FROM dbo.HR_DANHGIA_KY k LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id=k.DuAnId
                    WHERE k.IsDeleted=0 ORDER BY k.TuNgay DESC, k.LoaiKy"));
            }
            catch (Exception ex) { return Loi(ex); }
        }
        // Tính kỳ: KyId (kỳ có sẵn) hoặc TuNgay/DenNgay/LoaiKy; Ghi=false xem trước, true lưu (SP tự tạo kỳ nếu chưa có)
        public BaseResponse<object> KyTinh(G3Request r)
        {
            try
            {
                using var cn = Mo(); using var cmd = new SqlCommand("dbo.sp_DG_Ky_Tinh", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 300 };
                cmd.Parameters.AddWithValue("@iTuNgay", Db(r.KyId.HasValue ? null : r.TuNgay?.Date));
                cmd.Parameters.AddWithValue("@iDenNgay", Db(r.KyId.HasValue ? null : r.DenNgay?.Date));
                cmd.Parameters.AddWithValue("@iKyId", Db(r.KyId));
                cmd.Parameters.AddWithValue("@iLoaiKy", Db(r.LoaiKy));
                cmd.Parameters.AddWithValue("@iGhi", r.Ghi);
                cmd.Parameters.AddWithValue("@iNguoiTinh", Db(Nguoi));
                using var rd = cmd.ExecuteReader();
                var bo = new List<List<Dictionary<string, object?>>>();
                do { bo.Add(DocRd(rd)); } while (rd.NextResult());
                var kq = bo.Where(b => b.Count > 0 && b[0].ContainsKey("XepLoai")).LastOrDefault() ?? bo.LastOrDefault() ?? new();
                return Ok(kq);
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> KyChot(G3Request r)
        {
            try
            {
                Can(r.KyId.HasValue, "Chọn kỳ.");
                var n = Ghi(@"UPDATE dbo.HR_DANHGIA_KY SET TrangThai=CASE WHEN @mo=1 THEN 1 ELSE 2 END, NgayChot=CASE WHEN @mo=1 THEN NULL ELSE GETDATE() END,
                                NguoiChot=CASE WHEN @mo=1 THEN NULL ELSE @u END
                              WHERE Id=@id AND IsDeleted=0 AND (@mo=1 OR EXISTS (SELECT 1 FROM dbo.HR_DANHGIA_KETQUA q WHERE q.KyId=@id))",
                    ("@id", r.KyId), ("@u", Nguoi), ("@mo", r.TrangThai == 1 ? 1 : 0));
                Can(n > 0, "Kỳ chưa có kết quả — hãy tính và lưu trước khi chốt.");
                return Ok(new { r.KyId });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        // ===================== TUYỂN DỤNG =====================
        public BaseResponse<object> TuyenDungDuLieu()
        {
            try
            {
                var dot = Doc(@"SELECT d.Id, d.Ma, d.TieuDe, d.ChucVuId, cv.TenChucVu, d.PhongBanId, pb.TenGoi PhongBan, d.SoLuong, CONVERT(varchar(10),d.HanNop,120) HanNop,
                        d.MucLuongTu, d.MucLuongDen, d.MoTa, d.TrangThai, d.NguoiPhuTrachId, LTRIM(ISNULL(t.HoLot,'')+' '+ISNULL(t.Ten,'')) NguoiPhuTrach, d.NgayTao,
                        (SELECT COUNT(*) FROM dbo.HR_TUYENDUNG_UNGVIEN u WHERE u.DotId=d.Id AND u.IsDeleted=0) SoUngVien,
                        (SELECT COUNT(*) FROM dbo.HR_TUYENDUNG_UNGVIEN u WHERE u.DotId=d.Id AND u.IsDeleted=0 AND u.Buoc=5) SoTrungTuyen
                    FROM dbo.HR_TUYENDUNG_DOT d LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id=d.ChucVuId LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id=d.PhongBanId LEFT JOIN dbo.TAIKHOAN t ON t.Id=d.NguoiPhuTrachId
                    WHERE d.IsDeleted=0 ORDER BY CASE WHEN d.TrangThai=1 THEN 0 ELSE 1 END, d.NgayTao DESC");
                var uv = Doc(@"SELECT u.Id, u.DotId, u.HoTen, u.DienThoai, u.Email, CONVERT(varchar(10),u.NgaySinh,120) NgaySinh, u.NguonUngTuyen, u.KinhNghiemNam, u.LuongMongMuon, u.CvUrl,
                        u.Buoc, u.LichPhongVan, u.NguoiPhongVanId, LTRIM(ISNULL(t.HoLot,'')+' '+ISNULL(t.Ten,'')) NguoiPhongVan, u.DiemPhongVan, u.NhanXet, u.LyDoLoai,
                        CONVERT(varchar(10),u.NgayNhanViec,120) NgayNhanViec, u.NhanSuId, u.NgayTao, ISNULL(u.NgaySua,u.NgayTao) NgayCapNhat
                    FROM dbo.HR_TUYENDUNG_UNGVIEN u LEFT JOIN dbo.TAIKHOAN t ON t.Id=u.NguoiPhongVanId
                    WHERE u.IsDeleted=0 ORDER BY ISNULL(u.NgaySua,u.NgayTao) DESC");
                var dm = new
                {
                    ChucVu = Doc("SELECT Id, TenChucVu Ten FROM dbo.DM_CHUCVU WHERE ISNULL(IsDeleted,0)=0 ORDER BY TenChucVu"),
                    PhongBan = Doc("SELECT Id, TenGoi Ten FROM dbo.DM_PHONGBAN WHERE ISNULL(IsDeleted,0)=0 ORDER BY TenGoi"),
                    NhanSu = Doc("SELECT Id, LTRIM(ISNULL(HoLot,'')+' '+ISNULL(Ten,'')) Ten FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted,0)=0 AND ISNULL(IsActived,1)=1 ORDER BY Ten, HoLot")
                };
                return Ok(new { Dot = dot, UngVien = uv, DanhMuc = dm, Buoc = BUOC });
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> DotLuu(G3Request r)
        {
            try
            {
                Can(!string.IsNullOrWhiteSpace(r.TieuDe), "Nhập tiêu đề đợt tuyển.");
                Can((r.SoLuong ?? 1) >= 1, "Số lượng tối thiểu 1.");
                Can(r.TrangThai is null or (>= 1 and <= 4), "Trạng thái không hợp lệ.");
                Can(!(r.MucLuongTu.HasValue && r.MucLuongDen.HasValue && r.MucLuongDen < r.MucLuongTu), "Mức lương đến phải ≥ mức lương từ.");
                if (r.Id.HasValue && r.Id != Guid.Empty)
                {
                    var n = Ghi(@"UPDATE dbo.HR_TUYENDUNG_DOT SET TieuDe=@td, ChucVuId=@cv, PhongBanId=@pb, SoLuong=@sl, HanNop=@han, MucLuongTu=@l1, MucLuongDen=@l2, MoTa=@mt,
                                    TrangThai=ISNULL(@tt,TrangThai), NguoiPhuTrachId=@pt, IsDeleted=CASE WHEN @xoa=1 THEN 1 ELSE 0 END, NgaySua=GETDATE(), NguoiSua=@u WHERE Id=@id AND IsDeleted=0",
                        ("@td", r.TieuDe), ("@cv", r.ChucVuId), ("@pb", r.PhongBanId), ("@sl", r.SoLuong ?? 1), ("@han", r.HanNop?.Date), ("@l1", r.MucLuongTu), ("@l2", r.MucLuongDen), ("@mt", r.MoTa),
                        ("@tt", r.TrangThai), ("@pt", r.NguoiPhuTrachId), ("@xoa", r.Buoc == -1 ? 1 : 0), ("@u", Nguoi), ("@id", r.Id));
                    Can(n > 0, "Không tìm thấy đợt tuyển.");
                    return Ok(new { r.Id });
                }
                var id = Guid.NewGuid();
                Ghi(@"DECLARE @n INT = (SELECT COUNT(*) FROM dbo.HR_TUYENDUNG_DOT WHERE Ma LIKE 'TD-'+CAST(YEAR(GETDATE()) AS varchar)+'-%')+1;
                      INSERT INTO dbo.HR_TUYENDUNG_DOT(Id,Ma,TieuDe,ChucVuId,PhongBanId,SoLuong,HanNop,MucLuongTu,MucLuongDen,MoTa,TrangThai,NguoiPhuTrachId,NgayTao,NguoiTao,IsDeleted)
                      VALUES(@id,'TD-'+CAST(YEAR(GETDATE()) AS varchar)+'-'+RIGHT('00'+CAST(@n AS varchar),3),@td,@cv,@pb,@sl,@han,@l1,@l2,@mt,ISNULL(@tt,1),@pt,GETDATE(),@u,0)",
                    ("@id", id), ("@td", r.TieuDe), ("@cv", r.ChucVuId), ("@pb", r.PhongBanId), ("@sl", r.SoLuong ?? 1), ("@han", r.HanNop?.Date), ("@l1", r.MucLuongTu), ("@l2", r.MucLuongDen),
                    ("@mt", r.MoTa), ("@tt", r.TrangThai), ("@pt", r.NguoiPhuTrachId), ("@u", Nguoi));
                return Ok(new { Id = id });
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> UngVienLuu(G3Request r)
        {
            try
            {
                Can(!string.IsNullOrWhiteSpace(r.HoTen), "Nhập họ tên ứng viên.");
                Can(r.DiemPhongVan is null or (>= 1 and <= 5), "Điểm phỏng vấn từ 1 đến 5.");
                Can(string.IsNullOrWhiteSpace(r.Email) || r.Email!.Contains('@'), "Email không hợp lệ.");
                Can(string.IsNullOrWhiteSpace(r.CvUrl) || r.CvUrl!.Trim().StartsWith("http", StringComparison.OrdinalIgnoreCase) || r.CvUrl!.Trim().StartsWith("/"), "Liên kết CV phải bắt đầu bằng http(s) hoặc /");
                if (r.Id.HasValue && r.Id != Guid.Empty)
                {
                    var n = Ghi(@"UPDATE dbo.HR_TUYENDUNG_UNGVIEN SET HoTen=@ht, DienThoai=@dt, Email=@em, NgaySinh=@ns, NguonUngTuyen=@ng, KinhNghiemNam=@kn, LuongMongMuon=@lg, CvUrl=@cv,
                                    LichPhongVan=@lpv, NguoiPhongVanId=@npv, DiemPhongVan=@d, NhanXet=@nx, NgayNhanViec=@nnv, IsDeleted=CASE WHEN @xoa=1 THEN 1 ELSE 0 END, NgaySua=GETDATE(), NguoiSua=@u
                                  WHERE Id=@id AND IsDeleted=0",
                        ("@ht", r.HoTen), ("@dt", r.DienThoai), ("@em", r.Email), ("@ns", r.NgaySinh?.Date), ("@ng", r.NguonUngTuyen), ("@kn", r.KinhNghiemNam), ("@lg", r.LuongMongMuon), ("@cv", r.CvUrl),
                        ("@lpv", r.LichPhongVan), ("@npv", r.NguoiPhongVanId), ("@d", r.DiemPhongVan), ("@nx", r.NhanXet), ("@nnv", r.NgayNhanViec?.Date), ("@xoa", r.Buoc == -1 ? 1 : 0), ("@u", Nguoi), ("@id", r.Id));
                    Can(n > 0, "Không tìm thấy ứng viên.");
                    return Ok(new { r.Id });
                }
                Can(r.DotId.HasValue, "Chọn đợt tuyển.");
                var id = Guid.NewGuid();
                Ghi(@"INSERT INTO dbo.HR_TUYENDUNG_UNGVIEN(Id,DotId,HoTen,DienThoai,Email,NgaySinh,NguonUngTuyen,KinhNghiemNam,LuongMongMuon,CvUrl,Buoc,NhanXet,NgayTao,NguoiTao,IsDeleted)
                      VALUES(@id,@dot,@ht,@dt,@em,@ns,@ng,@kn,@lg,@cv,1,@nx,GETDATE(),@u,0);
                      INSERT INTO dbo.HR_TUYENDUNG_LICHSU(Id,UngVienId,TuBuoc,DenBuoc,GhiChu,NgayTao,NguoiTao) VALUES(NEWID(),@id,NULL,1,N'Nhận hồ sơ',GETDATE(),@u);",
                    ("@id", id), ("@dot", r.DotId), ("@ht", r.HoTen), ("@dt", r.DienThoai), ("@em", r.Email), ("@ns", r.NgaySinh?.Date), ("@ng", r.NguonUngTuyen), ("@kn", r.KinhNghiemNam),
                    ("@lg", r.LuongMongMuon), ("@cv", r.CvUrl), ("@nx", r.NhanXet), ("@u", Nguoi));
                return Ok(new { Id = id });
            }
            catch (Exception ex) { return Loi(ex); }
        }
        // Chuyển bước (kéo thẻ): Loại bắt buộc lý do; ghi lịch sử
        public BaseResponse<object> UngVienChuyen(G3Request r)
        {
            try
            {
                Can(r.Id.HasValue, "Chọn ứng viên."); var b = r.Buoc ?? 0; Can(b >= 1 && b <= 6, "Bước không hợp lệ.");
                Can(b != 6 || !string.IsNullOrWhiteSpace(r.GhiChu), "Ghi lý do loại ứng viên.");
                var n = Ghi(@"DECLARE @tu TINYINT = (SELECT Buoc FROM dbo.HR_TUYENDUNG_UNGVIEN WHERE Id=@id AND IsDeleted=0);
                    IF @tu IS NOT NULL AND @tu<>@b
                    BEGIN
                        UPDATE dbo.HR_TUYENDUNG_UNGVIEN SET Buoc=@b, LyDoLoai=CASE WHEN @b=6 THEN CAST(@gc AS NVARCHAR(500)) END, NgaySua=GETDATE(), NguoiSua=@u WHERE Id=@id;
                        INSERT INTO dbo.HR_TUYENDUNG_LICHSU(Id,UngVienId,TuBuoc,DenBuoc,GhiChu,NgayTao,NguoiTao) VALUES(NEWID(),@id,@tu,@b,CAST(@gc AS NVARCHAR(500)),GETDATE(),@u);
                    END",
                    ("@id", r.Id), ("@b", b), ("@gc", r.GhiChu), ("@u", Nguoi));
                return Ok(new { r.Id, Buoc = b });
            }
            catch (Exception ex) { return Loi(ex); }
        }
        // Trúng tuyển → tạo hồ sơ THONGTINNHANSU (họ tên, ngày sinh, liên hệ, phòng ban, chức vụ của đợt, ngày vào = ngày nhận việc) và gắn NhanSuId
        public BaseResponse<object> UngVienTaoNhanSu(G3Request r)
        {
            try
            {
                Can(r.Id.HasValue, "Chọn ứng viên.");
                var u = Doc(@"SELECT u.Buoc, u.NhanSuId, u.HoTen, u.Email, d.PhongBanId, d.ChucVuId FROM dbo.HR_TUYENDUNG_UNGVIEN u JOIN dbo.HR_TUYENDUNG_DOT d ON d.Id=u.DotId WHERE u.Id=@id AND u.IsDeleted=0", ("@id", r.Id)).FirstOrDefault();
                Can(u != null, "Không tìm thấy ứng viên.");
                if (u!["NhanSuId"] != null) return Ok(new { NhanSuId = u["NhanSuId"], DaCo = true });
                Can(Convert.ToInt32(u["Buoc"]) == 5, "Chỉ tạo hồ sơ cho ứng viên đã Trúng tuyển.");
                if (!string.IsNullOrWhiteSpace(u["Email"] as string))
                    Can(Doc("SELECT 1 x FROM dbo.THONGTINNHANSU WHERE IsDeleted=0 AND Email=@em", ("@em", u["Email"])).Count == 0, "Đã có nhân sự dùng email " + u["Email"] + " — kiểm tra trùng hồ sơ.");
                var nsId = Guid.NewGuid();
                Ghi(@"INSERT INTO dbo.THONGTINNHANSU(Id,HoTen,NgaySinh,SoDienThoai,Email,PhongBanId,ChucVuId,NgayVaoCty,NgayTao,NguoiTao,IsActived,IsDeleted)
                      SELECT @ns, u.HoTen, u.NgaySinh, u.DienThoai, u.Email, d.PhongBanId, d.ChucVuId, COALESCE(u.NgayNhanViec, CAST(GETDATE() AS DATE)), GETDATE(), @u, 1, 0
                      FROM dbo.HR_TUYENDUNG_UNGVIEN u JOIN dbo.HR_TUYENDUNG_DOT d ON d.Id=u.DotId WHERE u.Id=@id;
                      UPDATE dbo.HR_TUYENDUNG_UNGVIEN SET NhanSuId=@ns, NgaySua=GETDATE(), NguoiSua=@u WHERE Id=@id;
                      INSERT INTO dbo.HR_TUYENDUNG_LICHSU(Id,UngVienId,TuBuoc,DenBuoc,GhiChu,NgayTao,NguoiTao) VALUES(NEWID(),@id,5,5,N'Tạo hồ sơ nhân sự',GETDATE(),@u);",
                    ("@ns", nsId), ("@id", r.Id), ("@u", Nguoi));
                return Ok(new { NhanSuId = nsId, DaCo = false });
            }
            catch (Exception ex) { return Loi(ex); }
        }
    }
}
