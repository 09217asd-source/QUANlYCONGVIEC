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

namespace REPONSITORY.QUANLYNHANSU.NHANSUNHANH
{
    // 03/12/2026 — Nhân sự › tab «Quản lý nhanh» (10.000+ người): danh sách phân trang máy chủ, hồ sơ ~70 trường tìm theo tên,
    // sửa nhanh 1 / nhiều người có nhật ký + phục hồi; kiểm tra tổ chức (đơn vị / phòng ban).
    // SQL: DOCUMENTS/NhanSu/QuanLyNhanh/nhansu_quanlynhanh_tochuc_03-12.sql (DEV + PROD). Quyền: màn «Thông tin nhân sự» (XEM / CAPNHAT).
    public class NhanSuNhanhRequest
    {
        public string? Tim { get; set; }
        public Guid? DonViId { get; set; }
        public Guid? PhongBanId { get; set; }
        public int? TrangThai { get; set; }
        public int? LoaiNV { get; set; }
        public string? ThieuCot { get; set; }
        public string? Loi { get; set; }
        public string? SapXep { get; set; }
        public int? Trang { get; set; }
        public int? SoDong { get; set; }
        public Guid? Id { get; set; }
        public string? Ids { get; set; }
        public string? Cot { get; set; }
        public string? GiaTri { get; set; }
        public string? GhiChu { get; set; }
        public long? LsId { get; set; }
        public Guid? LoId { get; set; }
        public string? Khoi { get; set; }   // 03/12: TRALUONG | THOIVU | CHUAXAC (null = tất cả)
        public Guid? DuAnId { get; set; }   // 03/12: người thuộc dự án (phân công / chi trả thời vụ)
        public bool? TgGui { get; set; }   // 14/12: admin chọn / bỏ gửi thông báo qua Telegram (sp_HR_NhanSu_Telegram @iGui; null = không đổi)
        public bool? ChiXem { get; set; }   // 03/12: chuyển phòng / đơn vị — chỉ xem trước tác động, không ghi
        // 03/12: quản lý 3 nhóm (chuyển nhóm · lịch sử 360° · nhân lực dự án · biến động)
        public int? LoaiMoi { get; set; }
        public string? Ngay { get; set; }
        public string? Loc { get; set; }
        public string? HinhThuc { get; set; }
        public decimal? DonGia { get; set; }
        public string? VaiTro { get; set; }
        public bool? MoDot { get; set; }
        public bool? GhiNghi { get; set; }
        public string? TuThang { get; set; }
        public string? DenThang { get; set; }
    }

    public interface INhanSuNhanhService
    {
        BaseResponse<object> DanhMuc();
        BaseResponse<object> DanhSach(NhanSuNhanhRequest r);
        BaseResponse<object> Doc(NhanSuNhanhRequest r);
        BaseResponse<object> Luu(NhanSuNhanhRequest r);
        BaseResponse<object> LichSu(NhanSuNhanhRequest r);
        BaseResponse<object> PhucHoi(NhanSuNhanhRequest r);
        BaseResponse<object> KiemTraToChuc(NhanSuNhanhRequest r);
        BaseResponse<object> KhoiDem(Guid? donViId = null);
        BaseResponse<object> ThoiVuChiTra(NhanSuNhanhRequest r);
        BaseResponse<object> DuAnGan(NhanSuNhanhRequest r);
        BaseResponse<object> DuAnBo(NhanSuNhanhRequest r);
        BaseResponse<object> DuAnCuaNguoi(NhanSuNhanhRequest r);
        BaseResponse<object> CanhBao(NhanSuNhanhRequest r);
        BaseResponse<object> ChuyenPhong(NhanSuNhanhRequest r);
        BaseResponse<object> ChuyenLo();
        BaseResponse<object> ChuyenNhom(NhanSuNhanhRequest r);
        BaseResponse<object> ChuyenNhomDs(NhanSuNhanhRequest r);
        BaseResponse<object> ChuyenNhomHoanTac(NhanSuNhanhRequest r);
        BaseResponse<object> LichSu360(NhanSuNhanhRequest r);
        BaseResponse<object> LichSuDieuChinh(NhanSuNhanhRequest r);   // 11/12: admin / ceo điều chỉnh lịch sử phòng ban / người quản lý / chức vụ…
        BaseResponse<object> DuAnNhanLuc(NhanSuNhanhRequest r);
        BaseResponse<object> DuAnTim(NhanSuNhanhRequest r);
        BaseResponse<object> DuAnNhanVao(NhanSuNhanhRequest r);
        BaseResponse<object> DuAnChoRa(NhanSuNhanhRequest r);
        BaseResponse<object> DuAnLo(NhanSuNhanhRequest r);
        BaseResponse<object> DuAnHoanTac(NhanSuNhanhRequest r);
        BaseResponse<object> BienDong(NhanSuNhanhRequest r);
        BaseResponse<object> LuiNgayVao(NhanSuNhanhRequest r);
        BaseResponse<object> LuiNgayVaoDs();
        BaseResponse<object> LuiNgayVaoHoanTac(NhanSuNhanhRequest r);
        BaseResponse<object> DongDotMo(NhanSuNhanhRequest r);
        BaseResponse<object> DuAnGanTheoChiTra(NhanSuNhanhRequest r);
        BaseResponse<object> ThemDot(NhanSuNhanhRequest r);
        BaseResponse<object> ThemDotDs();
        BaseResponse<object> ThemDotHoanTac(NhanSuNhanhRequest r);
        BaseResponse<object> XuatCot(NhanSuNhanhRequest r);
        BaseResponse<object> NhapExcel(NhanSuNhanhRequest r);
        BaseResponse<object> NhapExcelDs();
        BaseResponse<object> NhapExcelHoanTac(NhanSuNhanhRequest r);
        BaseResponse<object> DongDotMoDs();
        BaseResponse<object> DongDotMoHoanTac(NhanSuNhanhRequest r);
        // 07/12: «Hồ sơ của tôi» — cá nhân tự cập nhật (TaiKhoanId lấy từ token ở BE) + phòng Nhân sự duyệt đề xuất
        BaseResponse<object> CuaToi(Guid taiKhoanId, string userName, string lenh, NhanSuNhanhRequest r);
        BaseResponse<object> Telegram(string lenh, NhanSuNhanhRequest r);   // 14/12: tên Telegram trong hồ sơ (DOC / LUU)
        BaseResponse<object> TelegramDs(string lenh, NhanSuNhanhRequest r);   // 14/12: tab «Telegram» Thông tin nhân sự (DS / TRALAI)
        BaseResponse<object> CuaToiLuong(Guid taiKhoanId, string userName);   // 11/12/2026 3 thẻ lương «Hồ sơ của tôi»
        BaseResponse<object> HoSoLuong(Guid nhanSuId);   // 13/12/2026 dạng xem mới hồ sơ nhân sự (người bất kỳ, quyền Xem TTNS ở BE)
        BaseResponse<object> TuSuaDuyet(string lenh, NhanSuNhanhRequest r);
    }

    [RegisterClassAsTransient]
    public partial class NhanSuNhanhService : INhanSuNhanhService
    {
        private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config; private readonly IHttpContextAccessor _ctx;
        public NhanSuNhanhService(IEncryptDecrypt enc, IConfiguration config, IHttpContextAccessor ctx) { _enc = enc; _config = config; _ctx = ctx; }
        private string Nguoi => (_ctx.HttpContext?.User?.Identity?.Name ?? "").Trim();

        private SqlConnection Mo() { var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext"))); cn.Open(); return cn; }
        private static object Db(object? v) => v == null ? DBNull.Value : v is string s ? (string.IsNullOrWhiteSpace(s) ? DBNull.Value : s.Trim()) : v;
        private List<List<Dictionary<string, object?>>> Goi(string ten, params (string, object?)[] p)
        {
            using var cn = Mo(); using var cmd = new SqlCommand(ten, cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 300 };
            foreach (var (t, g) in p) cmd.Parameters.AddWithValue(t, Db(g));
            using var rd = cmd.ExecuteReader(); var all = new List<List<Dictionary<string, object?>>>();
            do
            {
                var ds = new List<Dictionary<string, object?>>();
                while (rd.Read()) { var d = new Dictionary<string, object?>(StringComparer.Ordinal); for (int i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i); ds.Add(d); }
                all.Add(ds);
            } while (rd.NextResult());
            return all;
        }
        private static List<Dictionary<string, object?>> T(List<List<Dictionary<string, object?>>> a, int i) => i < a.Count ? a[i] : new();
        private static BaseResponse<object> Ok(object? d) => new() { Data = d };
        private static BaseResponse<object> Loi(Exception ex) => new() { Error = true, Message = ex is SqlException s ? s.Errors.Cast<SqlError>().FirstOrDefault()?.Message ?? s.Message : ex.Message };

        public BaseResponse<object> DanhMuc()
        {
            try
            {
                var a = Goi("dbo.sp_HR_NSN_DanhMuc");
                // 03/12: đơn vị của tài khoản đăng nhập → bộ lọc đơn vị chọn sẵn
                // 12/12 đa đơn vị B2c: ưu tiên ĐƠN VỊ ĐANG CHỌN (menu tài khoản) — trước lấy đơn vị gốc TAIKHOAN.DonViId nên ceo chuyển sang O2 vẫn bị lọc HINOVA → 0 người
                object? dv = null;
                using (var cn = Mo()) using (var cmd = new SqlCommand(@"SELECT TOP 1 COALESCE((SELECT TOP 1 m.DonViId FROM dbo.TAIKHOAN_DONVI m WHERE m.TaiKhoanId = t.Id AND m.IsDangChon = 1 AND m.IsActived = 1), t.DonViId)
                    FROM dbo.TAIKHOAN t WHERE t.UserName = @u AND ISNULL(t.IsDeleted, 0) = 0", cn))
                { cmd.Parameters.AddWithValue("@u", Nguoi); dv = cmd.ExecuteScalar(); }
                return Ok(new { Truong = T(a, 0), GiaTri = T(a, 1), DonViCuaToi = dv is Guid g ? g.ToString().ToUpper() : null });
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> DanhSach(NhanSuNhanhRequest r)
        {
            try
            {
                var a = Goi("dbo.sp_HR_NSN_DanhSach", ("@iUserName", Nguoi), ("@iTim", r.Tim), ("@iDonViId", r.DonViId), ("@iPhongBanId", r.PhongBanId),
                    ("@iTrangThai", r.TrangThai), ("@iLoaiNV", r.LoaiNV), ("@iThieuCot", r.ThieuCot), ("@iLoi", r.Loi), ("@iSapXep", r.SapXep ?? "ten"),
                    ("@iTrang", r.Trang ?? 1), ("@iSoDong", r.SoDong ?? 100), ("@iKhoi", r.Khoi), ("@iDuAnId", r.DuAnId));
                return Ok(new { Dong = T(a, 0), Tong = T(a, 1).FirstOrDefault()?["Tong"] ?? 0 });
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> Doc(NhanSuNhanhRequest r)
        {
            try { var a = Goi("dbo.sp_HR_NSN_Doc", ("@iId", r.Id)); return Ok(new { NhanSu = T(a, 0).FirstOrDefault(), Truong = T(a, 1) }); }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> Luu(NhanSuNhanhRequest r)
        {
            try { return Ok(T(Goi("dbo.sp_HR_NSN_Luu", ("@iUserName", Nguoi), ("@iIds", r.Ids ?? r.Id?.ToString()), ("@iCot", r.Cot), ("@iGiaTri", r.GiaTri), ("@iGhiChu", r.GhiChu)), 0).FirstOrDefault()); }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> LichSu(NhanSuNhanhRequest r)
        {
            try { return Ok(T(Goi("dbo.sp_HR_NSN_LichSu", ("@iNhanSuId", r.Id), ("@iLoId", r.LoId), ("@iSoDong", r.SoDong ?? 200)), 0)); }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> PhucHoi(NhanSuNhanhRequest r)
        {
            try { return Ok(T(Goi("dbo.sp_HR_NSN_PhucHoi", ("@iUserName", Nguoi), ("@iId", r.LsId), ("@iLoId", r.LoId)), 0).FirstOrDefault()); }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> KiemTraToChuc(NhanSuNhanhRequest r)
        {
            try { var a = Goi("dbo.sp_HT_ToChuc_KiemTra", ("@iUserName", Nguoi), ("@iKhoi", r?.Khoi)); return Ok(new { Loi = T(a, 0), CoCau = T(a, 1) }); }
            catch (Exception ex) { return Loi(ex); }
        }
        // 03/12: số người mỗi khối (trả lương / thời vụ) cho công tắc
        public BaseResponse<object> KhoiDem(Guid? donViId = null)
        {
            // 11/12: đếm theo cùng đơn vị màn đang lọc (SP DOCUMENTS/NhanSu/nsn_khoi_dem_donvi_11-12.sql; chưa có tham số trên CSDL thì gọi kiểu cũ)
            try { return Ok(T(donViId.HasValue ? Goi("dbo.sp_HR_NSN_Khoi_Dem", ("@iDonViId", donViId)) : Goi("dbo.sp_HR_NSN_Khoi_Dem"), 0)); }
            catch (Exception ex) { return Loi(ex); }
        }
        // 03/12: gắn / bỏ gắn hồ sơ ↔ dự án trực tiếp (nhân sự ngoài thường không có tài khoản nên không có trong phân công dự án)
        public BaseResponse<object> DuAnGan(NhanSuNhanhRequest r)
        {
            try { return Ok(T(Goi("dbo.sp_HR_NSN_DuAn_Gan", ("@iUserName", Nguoi), ("@iIds", r.Ids ?? r.Id?.ToString()), ("@iDuAnId", r.DuAnId), ("@iGhiChu", r.GhiChu)), 0).FirstOrDefault()); }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> DuAnBo(NhanSuNhanhRequest r)
        {
            try { return Ok(T(Goi("dbo.sp_HR_NSN_DuAn_Bo", ("@iUserName", Nguoi), ("@iIds", r.Ids ?? r.Id?.ToString()), ("@iDuAnId", r.DuAnId)), 0).FirstOrDefault()); }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> DuAnCuaNguoi(NhanSuNhanhRequest r)
        {
            try { return Ok(T(Goi("dbo.sp_HR_NSN_DuAn_CuaNguoi", ("@iNhanSuId", r.Id)), 0)); }
            catch (Exception ex) { return Loi(ex); }
        }
        // 03/12: tab «Cập nhật phòng ban» — chuyển phòng ban hàng loạt (đơn vị đổi theo phòng), nhật ký 1 lô → hoàn tác
        public BaseResponse<object> ChuyenPhong(NhanSuNhanhRequest r)
        {
            try { return Ok(T(Goi("dbo.sp_HR_NSN_ChuyenPhong", ("@iUserName", Nguoi), ("@iIds", r.Ids ?? r.Id?.ToString()), ("@iPhongBanId", r.PhongBanId), ("@iGhiChu", r.GhiChu),
                                    ("@iDonViId", r.DonViId), ("@iChiXem", r.ChiXem == true)), 0).FirstOrDefault()); }
            catch (Exception ex) { return Loi(ex); }
        }
        // ===== 03/12: QUẢN LÝ 3 NHÓM — SQL DOCUMENTS/NhanSu/QuanLyNhanh/nhansu_3nhom_b1..b4_03-12.sql =====
        private static DateTime? NgayDb(string? s) => DateTime.TryParse(s, System.Globalization.CultureInfo.InvariantCulture, System.Globalization.DateTimeStyles.None, out var d) ? d.Date : (DateTime?)null;
        public BaseResponse<object> ChuyenNhom(NhanSuNhanhRequest r)
        {
            try
            {
                var a = Goi("dbo.sp_HR_NSN_ChuyenNhom", ("@iUserName", Nguoi), ("@iIds", r.Ids ?? r.Id?.ToString()), ("@iLoaiMoi", r.LoaiMoi), ("@iNgay", NgayDb(r.Ngay)),
                            ("@iDonViId", r.DonViId), ("@iPhongBanId", r.PhongBanId), ("@iLyDo", r.GhiChu), ("@iChiXem", r.ChiXem == true));
                return Ok(new { TongHop = T(a, 0).FirstOrDefault(), DanhSach = T(a, 1) });
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> ChuyenNhomDs(NhanSuNhanhRequest r)
        {
            try { return Ok(T(Goi("dbo.sp_HR_NSN_ChuyenNhom_Ds", ("@iNhanSuId", r.Id), ("@iSo", 50)), 0)); }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> ChuyenNhomHoanTac(NhanSuNhanhRequest r)
        {
            try { var a = Goi("dbo.sp_HR_NSN_ChuyenNhom_HoanTac", ("@iUserName", Nguoi), ("@iLoChuyen", r.LoId)); return Ok(new { TongHop = T(a, 0).FirstOrDefault(), Loi = T(a, 1) }); }
            catch (Exception ex) { return Loi(ex); }
        }
        // 11/12/2026: sp_HR_NhanSu_LichSu_DieuChinh — Loc = lệnh (ds · them · sua · xoa · phuchoi · nhatky), Id = hồ sơ, Cot = trường,
        // GiaTri, Ngay = ngày hiệu lực, LsId = dòng lịch sử (phuchoi: dòng nhật ký), GhiChu = lý do. Xem: quyền Xem hồ sơ; ghi chỉ admin / ceo (SP kiểm).
        // SQL: DOCUMENTS/NhanSu/HoSo/lichsu_dieuchinh_admin_11-12.sql
        public BaseResponse<object> LichSuDieuChinh(NhanSuNhanhRequest r)
        {
            try
            {
                var a = Goi("dbo.sp_HR_NhanSu_LichSu_DieuChinh", ("@iUserName", Nguoi), ("@iLenh", r.Loc), ("@iNhanSuId", r.Id), ("@iTruong", r.Cot),
                            ("@iGiaTri", r.GiaTri), ("@iNgay", string.IsNullOrWhiteSpace(r.Ngay) ? null : r.Ngay), ("@iId", r.LsId), ("@iLyDo", r.GhiChu));
                if (r.Loc == "ds") return Ok(new { Dong = T(a, 0), Truong = T(a, 1), Chon = T(a, 2), LaQuanTri = T(a, 3).FirstOrDefault()?["LaQuanTri"] });
                if (r.Loc == "nhatky") return Ok(new { NhatKy = T(a, 0) });
                return Ok(T(a, 0).FirstOrDefault());
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> LichSu360(NhanSuNhanhRequest r)
        {
            try { var a = Goi("dbo.sp_HR_NSN_LichSu360", ("@iNhanSuId", r.Id)); return Ok(new { TomTat = T(a, 0).FirstOrDefault(), SuKien = T(a, 1), ThuNhap = T(a, 2) }); }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> DuAnNhanLuc(NhanSuNhanhRequest r)
        {
            try { var a = Goi("dbo.sp_HR_NSN_DuAn_NhanLuc", ("@iDuAnId", r.DuAnId), ("@iTrangThai", string.IsNullOrWhiteSpace(r.Loc) ? "DANGLAM" : r.Loc)); return Ok(new { TongHop = T(a, 0).FirstOrDefault(), Dong = T(a, 1) }); }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> DuAnTim(NhanSuNhanhRequest r)
        {
            try { return Ok(T(Goi("dbo.sp_HR_NSN_DuAn_TimDanSach", ("@iDanSach", r.GiaTri)), 0)); }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> DuAnNhanVao(NhanSuNhanhRequest r)
        {
            try
            {
                return Ok(T(Goi("dbo.sp_HR_NSN_DuAn_NhanVao", ("@iUserName", Nguoi), ("@iDuAnId", r.DuAnId), ("@iIds", r.Ids ?? r.Id?.ToString()), ("@iTuNgay", NgayDb(r.Ngay)),
                    ("@iHinhThuc", r.HinhThuc), ("@iDonGia", r.DonGia), ("@iVaiTro", r.VaiTro), ("@iGhiChu", r.GhiChu), ("@iMoDot", r.MoDot == true), ("@iChiXem", r.ChiXem == true)), 0).FirstOrDefault());
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> DuAnChoRa(NhanSuNhanhRequest r)
        {
            try
            {
                return Ok(T(Goi("dbo.sp_HR_NSN_DuAn_ChoRa", ("@iUserName", Nguoi), ("@iDuAnId", r.DuAnId), ("@iIds", r.Ids ?? r.Id?.ToString()), ("@iDenNgay", NgayDb(r.Ngay)),
                    ("@iGhiChu", r.GhiChu), ("@iGhiNghi", r.GhiNghi == true), ("@iChiXem", r.ChiXem == true)), 0).FirstOrDefault());
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> DuAnLo(NhanSuNhanhRequest r)
        {
            try { return Ok(T(Goi("dbo.sp_HR_NSN_DuAn_Lo", ("@iDuAnId", r.DuAnId), ("@iSo", 40)), 0)); }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> DuAnHoanTac(NhanSuNhanhRequest r)
        {
            try { return Ok(T(Goi("dbo.sp_HR_NSN_DuAn_HoanTac", ("@iUserName", Nguoi), ("@iLo", r.LoId)), 0).FirstOrDefault()); }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> BienDong(NhanSuNhanhRequest r)
        {
            try { var a = Goi("dbo.sp_HR_NSN_BienDong3Nhom", ("@iTuThang", r.TuThang), ("@iDenThang", r.DenThang), ("@iDuAnId", r.DuAnId)); return Ok(new { Thang = T(a, 0), CanhBao = T(a, 1), ChiTiet = T(a, 2) }); }
            catch (Exception ex) { return Loi(ex); }
        }
        // 03/12 b5: lùi ngày bắt đầu đợt đầu tiên theo ngày vào hồ sơ / tháng có tiền đầu tiên (xem trước → chọn → xác nhận; hoàn tác)
        public BaseResponse<object> LuiNgayVao(NhanSuNhanhRequest r)
        {
            try { var a = Goi("dbo.sp_HR_NSN_LuiNgayVao", ("@iUserName", Nguoi), ("@iIds", r.Ids), ("@iChiXem", r.ChiXem != false)); return Ok(new { TongHop = T(a, 0).FirstOrDefault(), DanhSach = T(a, 1) }); }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> LuiNgayVaoDs()
        {
            try { return Ok(T(Goi("dbo.sp_HR_NSN_LuiNgayVao_Ds", ("@iSo", 30)), 0)); }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> LuiNgayVaoHoanTac(NhanSuNhanhRequest r)
        {
            try { return Ok(T(Goi("dbo.sp_HR_NSN_LuiNgayVao_HoanTac", ("@iUserName", Nguoi), ("@iLoSua", r.LoId)), 0).FirstOrDefault()); }
            catch (Exception ex) { return Loi(ex); }
        }
        // 03/12 b8: thêm đợt làm việc cho tháng có chi trả thời vụ mà không nằm trong đợt nào
        public BaseResponse<object> ThemDot(NhanSuNhanhRequest r)
        {
            try { var a = Goi("dbo.sp_HR_NSN_ThemDotTheoChiTra", ("@iUserName", Nguoi), ("@iIds", r.Ids), ("@iChiXem", r.ChiXem != false)); return Ok(new { TongHop = T(a, 0).FirstOrDefault(), DanhSach = T(a, 1) }); }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> ThemDotDs()
        {
            try { return Ok(T(Goi("dbo.sp_HR_NSN_ThemDot_Ds", ("@iSo", 30)), 0)); }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> ThemDotHoanTac(NhanSuNhanhRequest r)
        {
            try { return Ok(T(Goi("dbo.sp_HR_NSN_ThemDot_HoanTac", ("@iUserName", Nguoi), ("@iLoThem", r.LoId)), 0).FirstOrDefault()); }
            catch (Exception ex) { return Loi(ex); }
        }
        // 03/12 b7: ghi người vào dự án theo chứng từ chi trả (Ids = «NhanSuId|DuAnId,…»; xem trước → chọn → xác nhận; hoàn tác = DuAnHoanTac)
        public BaseResponse<object> DuAnGanTheoChiTra(NhanSuNhanhRequest r)
        {
            try { var a = Goi("dbo.sp_HR_NSN_DuAn_GanTheoChiTra", ("@iUserName", Nguoi), ("@iDuAnId", r.DuAnId), ("@iKhoa", r.Ids), ("@iChiXem", r.ChiXem != false)); return Ok(new { TongHop = T(a, 0).FirstOrDefault(), DanhSach = T(a, 1) }); }
            catch (Exception ex) { return Loi(ex); }
        }
        // 03/12 b6: đóng đợt làm việc mở sai (thời vụ, đợt «hoso» không có tiền / dự án) — xem trước → chọn → xác nhận; hoàn tác
        public BaseResponse<object> DongDotMo(NhanSuNhanhRequest r)
        {
            try { var a = Goi("dbo.sp_HR_NSN_DongDotMo", ("@iUserName", Nguoi), ("@iIds", r.Ids), ("@iNguon", "hoso"), ("@iChiXem", r.ChiXem != false)); return Ok(new { TongHop = T(a, 0).FirstOrDefault(), DanhSach = T(a, 1) }); }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> DongDotMoDs()
        {
            try { return Ok(T(Goi("dbo.sp_HR_NSN_DongDotMo_Ds", ("@iSo", 30)), 0)); }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> DongDotMoHoanTac(NhanSuNhanhRequest r)
        {
            try { return Ok(T(Goi("dbo.sp_HR_NSN_DongDotMo_HoanTac", ("@iUserName", Nguoi), ("@iLoDong", r.LoId)), 0).FirstOrDefault()); }
            catch (Exception ex) { return Loi(ex); }
        }
        // 03/12: các lô chuyển đơn vị / phòng ban gần đây (hoàn tác cả lô = PhucHoi LoId)
        public BaseResponse<object> ChuyenLo()
        {
            try { return Ok(T(Goi("dbo.sp_HR_NSN_ChuyenPhong_Lo", ("@iSoLo", 30)), 0)); }
            catch (Exception ex) { return Loi(ex); }
        }
        // 03/12: cảnh báo sai sót dữ liệu của 1 người (chỉ đọc — dữ liệu thật không tự sửa) + ảnh CCCD khớp họ tên
        public BaseResponse<object> CanhBao(NhanSuNhanhRequest r)
        {
            try { var a = Goi("dbo.sp_HR_NSN_CanhBao", ("@iNhanSuId", r.Id)); return Ok(new { Loi = T(a, 0), Anh = T(a, 1) }); }
            catch (Exception ex) { return Loi(ex); }
        }
        // 03/12: lịch sử chi trả thời vụ của 1 người (chỉ đọc)
        public BaseResponse<object> ThoiVuChiTra(NhanSuNhanhRequest r)
        {
            try { var a = Goi("dbo.sp_HR_NSN_ThoiVu_ChiTra", ("@iNhanSuId", r.Id)); return Ok(new { Dong = T(a, 0), TheoDuAn = T(a, 1) }); }
            catch (Exception ex) { return Loi(ex); }
        }
    }
}
