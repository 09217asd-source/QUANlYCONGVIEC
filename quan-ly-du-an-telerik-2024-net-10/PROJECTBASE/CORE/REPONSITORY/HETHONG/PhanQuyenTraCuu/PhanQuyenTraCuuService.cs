using AutoDependencyRegistration.Attributes;
using ENCRYPT;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using MODELS;
using System;
using System.Collections.Generic;
using System.Data;
using System.Linq;

namespace REPONSITORY.HETHONG.PHANQUYENTRACUU
{
    // 03/12/2026 — Vai trò › tra cứu phân quyền hai chiều (đơn vị/phòng/cá nhân ↔ nhóm quyền/quyền). Chỉ đọc, phân trang phía máy chủ.
    // SQL: DOCUMENTS/HeThong/phanquyen_tracuu_03-12.sql (DEV + PROD). Quyền: BE VaiTroController (XEM) — dùng chung quyền trang Vai trò.
    public class PhanQuyenTraCuuRequest
    {
        public Guid? DonViId { get; set; }
        public Guid? PhongBanId { get; set; }
        public Guid? VaiTroId { get; set; }
        public Guid? TaiKhoanId { get; set; }
        public Guid? NhomQuyenId { get; set; }
        public string? ControllerName { get; set; }
        public string? ThaoTac { get; set; }
        public string? Tim { get; set; }
        public bool? ConHoatDong { get; set; } = true;
        public int Trang { get; set; } = 1;
        public int SoDong { get; set; } = 50;
        // 09/12/2026: tạo nhóm quyền mẫu từ quyền của một người
        public string? TenNhom { get; set; }
        public string? GhiChu { get; set; }
    }
    public interface IPhanQuyenTraCuuService
    {
        BaseResponse<object> DanhMuc();
        BaseResponse<object> TheoNguoi(PhanQuyenTraCuuRequest r);
        BaseResponse<object> CuaTaiKhoan(PhanQuyenTraCuuRequest r);
        BaseResponse<object> TheoQuyen(PhanQuyenTraCuuRequest r);
        // 12/12/2026: «Ai đang có quyền» một chức năng SYS_MENU (màn /Menu) — quyền hiệu lực + nguồn (vai trò / nhóm / cấp riêng / bỏ riêng)
        BaseResponse<object> AiCoQuyen(PhanQuyenTraCuuRequest r);
        // 06/12/2026: sao chép quyền người này sang người khác (= gán cùng vai trò) + lịch sử + phục hồi theo lô — DOCUMENTS/HeThong/chepquyen_taikhoan_06-12.sql
        BaseResponse<object> ChepQuyen(string nguoi, ChepQuyenRequest r);
        BaseResponse<object> ChepQuyenPhucHoi(string nguoi, ChepQuyenRequest r);
        BaseResponse<object> ChepQuyenLichSu(ChepQuyenRequest r);
        // 06/12/2026: bảng quyền theo người (người × chức năng) — DOCUMENTS/HeThong/phanquyen_matran_nguoi_06-12.sql
        BaseResponse<object> MaTran(PhanQuyenTraCuuRequest r);
        // 06/12/2026: sơ đồ tư duy phân quyền (Cấu hình hệ thống › Sơ đồ phân quyền) — DOCUMENTS/HeThong/phanquyen_sodo_tuduy_06-12.sql
        BaseResponse<object> SoDo();
        // 06/12/2026: sơ đồ phân quyền — thêm / bỏ người khỏi vai trò (ghi nhật ký chép quyền, phục hồi theo lô) — DOCUMENTS/HeThong/phanquyen_sodo_ganvaitro_06-12.sql
        BaseResponse<object> GanVaiTro(string nguoi, ChepQuyenRequest r);
        // 07/12/2026: quyền riêng từng người (THU HẸP thao tác so với vai trò) + lịch sử + phục hồi theo lô — DOCUMENTS/HeThong/quyen_rieng_canhan_07-12.sql
        BaseResponse<object> QuyenRiengDoc(QuyenRiengRequest r);
        BaseResponse<object> QuyenRiengLuu(string nguoi, QuyenRiengRequest r);
        BaseResponse<object> QuyenRiengPhucHoi(string nguoi, QuyenRiengRequest r);
        // 07/12/2026: rà soát + sửa nhóm quyền (vai trò): dòng trùng / mồ côi / thiếu Xem + sửa mã từng ô + phục hồi theo lô — DOCUMENTS/HeThong/phanquyen_rasoat_vaitro_07-12.sql
        BaseResponse<object> RaSoatVaiTro();
        // 07/12/2026 lượt 4 — màn «Phân quyền từng người»: danh sách người + vai trò/nhóm, gán vai trò chính / nhóm cộng dồn (chỉ admin, SP chặn)
        BaseResponse<object> QuyenRiengDanhSach();
        BaseResponse<object> NhomQuyenLuu(string nguoi, NhomQuyenRequest r);
        BaseResponse<object> NhomQuyenPhucHoi(string nguoi, NhomQuyenRequest r);
        BaseResponse<object> NhomQuyenLichSu(NhomQuyenRequest r);
        // 11/12/2026 — bộ quyền MẶC ĐỊNH của vai trò / nhóm quyền (HT_VAITRO_MACDINH): đọc khác biệt + đặt lại / phục hồi / lưu mặc định (chỉ admin, SP chặn 52402)
        BaseResponse<object> VaiTroMacDinh(string nguoi, VaiTroMacDinhRequest r);
        // 07/12/2026 — mẫu vị trí (HT_MAU_VITRI): áp vai trò chính + nhóm cho nhiều người một lần (chỉ admin, SP chặn)
        BaseResponse<object> MauViTriDanhSach();
        BaseResponse<object> MauViTriAp(string nguoi, NhomQuyenRequest r);
        BaseResponse<object> SuaVaiTro(string nguoi, SuaVaiTroRequest r);
        BaseResponse<object> SuaVaiTroPhucHoi(string nguoi, SuaVaiTroRequest r);
        // 09/12/2026 — sắp xếp / di dời chức năng vào nhóm quyền (SYS_MENU.NhomQuyenId) + lịch sử; và phát hiện quyền trùng của một người
        BaseResponse<object> SapXepNhomDoc();
        BaseResponse<object> SapXepNhomLuu(string nguoi, SapXepNhomRequest r);
        BaseResponse<object> SapXepNhomPhucHoi(string nguoi, SapXepNhomRequest r);
        BaseResponse<object> SapXepNhomLuuNhom(string nguoi, SapXepNhomRequest r);
        BaseResponse<object> PhanQuyenTrungLap(PhanQuyenTraCuuRequest r);
        // 09/12/2026: tạo nhóm quyền mẫu từ quyền hiệu lực của một người (admin) — DOCUMENTS/HeThong/nhommau_tu_nguoi_09-12.sql
        BaseResponse<object> NhomMauTuNguoi(string nguoi, PhanQuyenTraCuuRequest r);
        // 13/12/2026 R2 — ma trận quyền: lưu cả vai trò một lần (sp_HT_PhanQuyen_LuuLo, phục hồi theo lô) + số tài khoản theo vai trò
        BaseResponse<object> PhanQuyenLuuLo(string nguoi, PhanQuyenLuuLoRequest r);
        BaseResponse<object> VaiTroDemTaiKhoan();
        // 13/12/2026 R3 — tab «Tài khoản & gán quyền»: danh sách tài khoản phân trang ở máy chủ + lọc (sp_HT_TaiKhoan_QuyenDs)
        BaseResponse<object> TaiKhoanQuyenDs(TaiKhoanQuyenDsRequest r);
        // 13/12/2026 R4 — tab «Lịch sử thay đổi» (sp_HT_PhanQuyen_NhatKy, R1) + «Rà soát màn thiếu chức năng» (sp_HT_SysMenu_DanhSach)
        BaseResponse<object> PhanQuyenNhatKy(string nguoi, PhanQuyenNhatKyRequest r);
        BaseResponse<object> SysMenuDanhSach();
    }
    public class PhanQuyenNhatKyRequest
    {
        public string? Tim { get; set; }
        public string? Loai { get; set; }       // VAITRO · RIENG · NHOM · CHEP · DANHMUC · MACDINH
        public DateTime? Tu { get; set; }
        public DateTime? Den { get; set; }
        public int? Trang { get; set; }
        public int? SoDong { get; set; }
    }
    public class TaiKhoanQuyenDsRequest
    {
        public string? Tim { get; set; }
        public Guid? PhongBanId { get; set; }
        public Guid? VaiTroId { get; set; }
        public int? TrangThai { get; set; } = 1;     // 1 hoạt động · 0 khoá · null tất cả
        public string? ChucNang { get; set; }
        public int? ThaoTac { get; set; }
        public string? Loc { get; set; }            // rieng | hethan
        public int? Trang { get; set; }
        public int? SoDong { get; set; }
        public bool? DanhMuc { get; set; }
        public bool? TatCaTrangThai { get; set; }   // true → TrangThai = null
    }
    public class PhanQuyenLuuLoMuc { public string? ControllerName { get; set; } public int Ma { get; set; } }
    public class PhanQuyenLuuLoRequest { public Guid? VaiTroId { get; set; } public List<PhanQuyenLuuLoMuc>? Ds { get; set; } public string? LyDo { get; set; } }
    // 09/12/2026 — yêu cầu cho màn «Sắp xếp chức năng vào nhóm quyền»
    public class SapXepNhomRequest
    {
        public string? Json { get; set; }                  // di dời: [{c, nhom}]
        public string? LyDo { get; set; }
        public Guid? Lo { get; set; }
        public Guid? Id { get; set; }                      // nhóm quyền: null = tạo mới
        public string? TenGoi { get; set; }
        public Guid? ParentId { get; set; }
        public int? Sort { get; set; }
        public string? Icon { get; set; }
        public bool? IsActived { get; set; }
    }
    public class SuaVaiTroMuc { public Guid v { get; set; } public string? c { get; set; } public int m { get; set; } }
    public class SuaVaiTroRequest
    {
        public string? Loai { get; set; }
        public List<SuaVaiTroMuc>? Ds { get; set; }
        public string? LyDo { get; set; }
        public Guid? Lo { get; set; }
    }
    public class QuyenRiengMuc { public string? c { get; set; } public int b { get; set; } public int t { get; set; } }   // 07/12 lượt 3: t = cấp thêm
    public class VaiTroMacDinhRequest { public string? Lenh { get; set; } public Guid? VaiTroId { get; set; } public Guid? Lo { get; set; } }
    public class NhomQuyenRequest
    {
        public string? Mau { get; set; }   // 07/12: tên / Id mẫu vị trí (HT_MAU_VITRI)
        public List<Guid>? TaiKhoanIds { get; set; }
        public Guid? TaiKhoanId { get; set; }
        public Guid? VaiTroChinhId { get; set; }
        public string? CheDo { get; set; }          // DAT | THEM | BO
        public List<Guid>? NhomIds { get; set; }
        public string? LyDo { get; set; }
        public Guid? Lo { get; set; }
    }
    public class QuyenRiengRequest
    {
        public Guid? TaiKhoanId { get; set; }
        public List<QuyenRiengMuc>? Ds { get; set; }
        public string? LyDo { get; set; }
        public Guid? Lo { get; set; }
    }
    public class ChepQuyenRequest
    {
        public Guid? TuTaiKhoanId { get; set; }
        public List<Guid>? DenTaiKhoanIds { get; set; }
        public string? GhiChu { get; set; }
        public Guid? Lo { get; set; }
        public Guid? TaiKhoanId { get; set; }
        // 06/12/2026: sơ đồ phân quyền — vai trò đích, vai trò đang bỏ khỏi, cờ bỏ
        public Guid? VaiTroId { get; set; }
        public Guid? TuVaiTroId { get; set; }
        public bool? Bo { get; set; }
    }

    [RegisterClassAsTransient]
    public class PhanQuyenTraCuuService : IPhanQuyenTraCuuService
    {
        private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config;
        public PhanQuyenTraCuuService(IEncryptDecrypt enc, IConfiguration config) { _enc = enc; _config = config; }
        private List<List<Dictionary<string, object?>>> Goi(string sp, params (string, object?)[] p)
        {
            using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext"))); cn.Open();
            using var cmd = new SqlCommand(sp, cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 120 };
            foreach (var (t, g) in p) cmd.Parameters.AddWithValue(t, g is string s ? (string.IsNullOrWhiteSpace(s) ? DBNull.Value : s.Trim()) : g ?? DBNull.Value);
            using var rd = cmd.ExecuteReader(); var all = new List<List<Dictionary<string, object?>>>();
            do { var ds = new List<Dictionary<string, object?>>(); while (rd.Read()) { var d = new Dictionary<string, object?>(); for (int i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i); ds.Add(d); } all.Add(ds); } while (rd.NextResult());
            return all;
        }
        private static List<Dictionary<string, object?>> T(List<List<Dictionary<string, object?>>> a, int i) => i < a.Count ? a[i] : new();
        private static BaseResponse<object> Loi(Exception ex) => new() { Error = true, Message = ex is SqlException s ? s.Errors.Cast<SqlError>().FirstOrDefault()?.Message ?? s.Message : ex.Message };

        public BaseResponse<object> DanhMuc()
        {
            try { var a = Goi("dbo.sp_HT_PhanQuyen_DanhMuc"); return new() { Data = new { DonVi = T(a, 0), PhongBan = T(a, 1), VaiTro = T(a, 2), Quyen = T(a, 3) } }; }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> TheoNguoi(PhanQuyenTraCuuRequest r)
        {
            try
            {
                var a = Goi("dbo.sp_HT_PhanQuyen_TheoNguoi", ("@iDonViId", r.DonViId), ("@iPhongBanId", r.PhongBanId), ("@iVaiTroId", r.VaiTroId), ("@iTim", r.Tim), ("@iConHoatDong", r.ConHoatDong), ("@iTrang", r.Trang), ("@iSoDong", r.SoDong));
                return new() { Data = new { Dong = T(a, 0), Tong = T(a, 1).FirstOrDefault(), VaiTro = T(a, 2), Quyen = T(a, 3) } };
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> MaTran(PhanQuyenTraCuuRequest r)
        {
            try
            {
                var a = Goi("dbo.sp_HT_PhanQuyen_MaTran", ("@iDonViId", r.DonViId), ("@iPhongBanId", r.PhongBanId), ("@iVaiTroId", r.VaiTroId), ("@iTim", r.Tim), ("@iConHoatDong", r.ConHoatDong),
                            ("@iNhomQuyenId", r.NhomQuyenId), ("@iThaoTac", r.ThaoTac), ("@iTrang", r.Trang), ("@iSoDong", r.SoDong));
                return new() { Data = new { Dong = T(a, 0), Tong = T(a, 1).FirstOrDefault(), Cot = T(a, 2), O = T(a, 3) } };
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> SoDo()
        {
            try
            {
                var a = Goi("dbo.sp_HT_PhanQuyen_SoDo");
                return new() { Data = new { Tong = T(a, 0).FirstOrDefault(), VaiTro = T(a, 1), TaiKhoan = T(a, 2), Quyen = T(a, 3), ChucNang = T(a, 4), UyQuyen = T(a, 5), QuyenRieng = T(a, 6) } };   // 07/12: R7 quyền riêng
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> CuaTaiKhoan(PhanQuyenTraCuuRequest r)
        {
            try { var a = Goi("dbo.sp_HT_PhanQuyen_CuaTaiKhoan", ("@iTaiKhoanId", r.TaiKhoanId)); return new() { Data = new { TaiKhoan = T(a, 0).FirstOrDefault(), Quyen = T(a, 1) } }; }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> TheoQuyen(PhanQuyenTraCuuRequest r)
        {
            try
            {
                var a = Goi("dbo.sp_HT_PhanQuyen_TheoQuyen", ("@iNhomQuyenId", r.NhomQuyenId), ("@iControllerName", r.ControllerName), ("@iThaoTac", r.ThaoTac), ("@iDonViId", r.DonViId),
                            ("@iPhongBanId", r.PhongBanId), ("@iTim", r.Tim), ("@iConHoatDong", r.ConHoatDong), ("@iTrang", r.Trang), ("@iSoDong", r.SoDong));
                return new() { Data = new { Phong = T(a, 0), VaiTro = T(a, 1), Dong = T(a, 2), Tong = T(a, 3).FirstOrDefault() } };
            }
            catch (Exception ex) { return Loi(ex); }
        }
        // 12/12/2026 — DOCUMENTS/HeThong/menu_aicoquyen_12-12.sql (chỉ đọc)
        public BaseResponse<object> AiCoQuyen(PhanQuyenTraCuuRequest r)
        {
            try
            {
                var a = Goi("dbo.sp_HT_Menu_AiCoQuyen", ("@iControllerName", r.ControllerName), ("@iConHoatDong", r.ConHoatDong));
                return new() { Data = new { ChucNang = T(a, 0).FirstOrDefault(), Nguoi = T(a, 1) } };
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> ChepQuyen(string nguoi, ChepQuyenRequest r)
        {
            try
            {
                var a = Goi("dbo.sp_HT_ChepQuyen", ("@iNguoi", nguoi), ("@iTuTaiKhoanId", r.TuTaiKhoanId), ("@iDenJson", System.Text.Json.JsonSerializer.Serialize(r.DenTaiKhoanIds ?? new())), ("@iGhiChu", r.GhiChu));
                return new() { Data = new { KetQua = T(a, 0), Lo = T(a, 1).FirstOrDefault()?["Lo"] } };
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> ChepQuyenPhucHoi(string nguoi, ChepQuyenRequest r)
        {
            try { return new() { Data = T(Goi("dbo.sp_HT_ChepQuyen_PhucHoi", ("@iNguoi", nguoi), ("@iLo", r.Lo)), 0).FirstOrDefault() }; }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> GanVaiTro(string nguoi, ChepQuyenRequest r)
        {
            try
            {
                var a = Goi("dbo.sp_HT_PhanQuyen_GanVaiTro", ("@iNguoi", nguoi), ("@iVaiTroId", r.VaiTroId), ("@iDenJson", System.Text.Json.JsonSerializer.Serialize(r.DenTaiKhoanIds ?? new())),
                            ("@iTuVaiTroId", r.TuVaiTroId), ("@iBo", r.Bo ?? false), ("@iGhiChu", r.GhiChu));
                return new() { Data = new { KetQua = T(a, 0), Lo = T(a, 1).FirstOrDefault()?["Lo"] } };
            }
            catch (Exception ex) { return Loi(ex); }
        }
        // BE nhớ quyền 60 giây theo khoá "quyen:<UserId>" (TAIKHOANService.KhoaQuyen) → xoá để thu hẹp có hiệu lực ngay ở BE
        private static void XoaNhoQuyen(object? tk) { if (tk != null && Guid.TryParse(tk.ToString(), out var g)) System.Runtime.Caching.MemoryCache.Default.Remove("quyen:" + g); }
        public BaseResponse<object> QuyenRiengDoc(QuyenRiengRequest r)
        {
            try
            {
                var a = Goi("dbo.sp_HT_QuyenRieng_Doc", ("@iTaiKhoanId", r.TaiKhoanId));
                return new() { Data = new { TaiKhoan = T(a, 0).FirstOrDefault(), ChucNang = T(a, 1), LichSu = T(a, 2) } };
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> QuyenRiengLuu(string nguoi, QuyenRiengRequest r)
        {
            try
            {
                var kq = T(Goi("dbo.sp_HT_QuyenRieng_Luu", ("@iNguoi", nguoi), ("@iTaiKhoanId", r.TaiKhoanId),
                               ("@iJson", System.Text.Json.JsonSerializer.Serialize(r.Ds ?? new())), ("@iLyDo", r.LyDo)), 0).FirstOrDefault();
                XoaNhoQuyen(r.TaiKhoanId);
                return new() { Data = kq };
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> QuyenRiengPhucHoi(string nguoi, QuyenRiengRequest r)
        {
            try
            {
                var kq = T(Goi("dbo.sp_HT_QuyenRieng_PhucHoi", ("@iNguoi", nguoi), ("@iLo", r.Lo)), 0).FirstOrDefault();
                XoaNhoQuyen(kq?["TaiKhoanId"]);
                return new() { Data = kq };
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> RaSoatVaiTro()
        {
            try
            {
                var a = Goi("dbo.sp_HT_PhanQuyen_RaSoat");
                return new() { Data = new { DongTrung = T(a, 0), MoCoi = T(a, 1), ThieuXem = T(a, 2), LichSu = T(a, 3) } };
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> SuaVaiTro(string nguoi, SuaVaiTroRequest r)
        {
            try
            {
                var a = Goi("dbo.sp_HT_PhanQuyen_SuaChua", ("@iNguoi", nguoi), ("@iLoai", r.Loai), ("@iJson", System.Text.Json.JsonSerializer.Serialize(r.Ds ?? new())), ("@iLyDo", r.LyDo));
                var tk = T(a, 1); foreach (var x in tk) XoaNhoQuyen(x["Id"]);
                var kq = T(a, 0).FirstOrDefault();
                return new() { Data = new { SoThayDoi = kq?["SoThayDoi"], Lo = kq?["Lo"], TaiKhoan = tk } };
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> SuaVaiTroPhucHoi(string nguoi, SuaVaiTroRequest r)
        {
            try
            {
                var a = Goi("dbo.sp_HT_PhanQuyen_SuaChua_PhucHoi", ("@iNguoi", nguoi), ("@iLo", r.Lo));
                var tk = T(a, 1); foreach (var x in tk) XoaNhoQuyen(x["Id"]);
                var kq = T(a, 0).FirstOrDefault();
                return new() { Data = new { DaPhucHoi = kq?["DaPhucHoi"], BoQua = kq?["BoQua"], TaiKhoan = tk } };
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> QuyenRiengDanhSach()
        {
            try { var a = Goi("dbo.sp_HT_QuyenRieng_DanhSach"); return new() { Data = new { TaiKhoan = T(a, 0), VaiTro = T(a, 1) } }; }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> NhomQuyenLuu(string nguoi, NhomQuyenRequest r)
        {
            try
            {
                var a = Goi("dbo.sp_HT_NhomQuyen_Luu", ("@iNguoi", nguoi), ("@iTaiKhoanJson", System.Text.Json.JsonSerializer.Serialize(r.TaiKhoanIds ?? new())),
                            ("@iVaiTroChinhId", r.VaiTroChinhId), ("@iCheDo", r.CheDo ?? "DAT"), ("@iNhomJson", System.Text.Json.JsonSerializer.Serialize(r.NhomIds ?? new())), ("@iLyDo", r.LyDo));
                var tk = T(a, 1); foreach (var x in tk) XoaNhoQuyen(x["Id"]);
                var kq = T(a, 0).FirstOrDefault();
                return new() { Data = new { SoThayDoi = kq?["SoThayDoi"], Lo = kq?["Lo"], TaiKhoan = tk } };
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> NhomQuyenPhucHoi(string nguoi, NhomQuyenRequest r)
        {
            try
            {
                var a = Goi("dbo.sp_HT_NhomQuyen_PhucHoi", ("@iNguoi", nguoi), ("@iLo", r.Lo));
                var tk = T(a, 1); foreach (var x in tk) XoaNhoQuyen(x["Id"]);
                var kq = T(a, 0).FirstOrDefault();
                return new() { Data = new { DaPhucHoi = kq?["DaPhucHoi"], BoQua = kq?["BoQua"], TaiKhoan = tk } };
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> VaiTroMacDinh(string nguoi, VaiTroMacDinhRequest r)
        {
            try
            {
                var lenh = (r.Lenh ?? "DOC").ToUpperInvariant();
                var a = Goi("dbo.sp_HT_VaiTro_MacDinh", ("@iNguoi", nguoi), ("@iLenh", lenh), ("@iVaiTroId", r.VaiTroId), ("@iLo", r.Lo));
                if (lenh == "DOC") return new() { Data = new { Tom = T(a, 0).FirstOrDefault(), LichSu = T(a, 1), Khac = T(a, 2) } };
                var tk = T(a, 1); foreach (var x in tk) XoaNhoQuyen(x["Id"]);
                return new() { Data = new { KetQua = T(a, 0).FirstOrDefault(), TaiKhoan = tk } };
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> NhomQuyenLichSu(NhomQuyenRequest r)
        {
            try { return new() { Data = T(Goi("dbo.sp_HT_NhomQuyen_LichSu", ("@iTaiKhoanId", r.TaiKhoanId)), 0) }; }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> MauViTriDanhSach()
        {
            try { return new() { Data = T(Goi("dbo.sp_HT_MauViTri_DanhSach"), 0) }; }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> MauViTriAp(string nguoi, NhomQuyenRequest r)
        {
            try
            {
                var a = Goi("dbo.sp_HT_MauViTri_Ap", ("@iNguoi", nguoi), ("@iTaiKhoanJson", System.Text.Json.JsonSerializer.Serialize(r.TaiKhoanIds ?? new())),
                            ("@iMau", r.Mau), ("@iLyDo", r.LyDo));
                var tk = T(a, 1); foreach (var x in tk) XoaNhoQuyen(x["Id"]);
                var kq = T(a, 0).FirstOrDefault();
                return new() { Data = new { SoThayDoi = kq?["SoThayDoi"], Lo = kq?["Lo"], TaiKhoan = tk } };
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> ChepQuyenLichSu(ChepQuyenRequest r)
        {
            try { return new() { Data = T(Goi("dbo.sp_HT_ChepQuyen_LichSu", ("@iTaiKhoanId", r.TaiKhoanId)), 0) }; }
            catch (Exception ex) { return Loi(ex); }
        }
        // 09/12/2026 — Sắp xếp chức năng vào nhóm quyền (SYS_MENU.NhomQuyenId) + phát hiện quyền trùng của một người
        public BaseResponse<object> SapXepNhomDoc()
        {
            try { var a = Goi("dbo.sp_HT_SapXepNhom_Doc"); return new() { Data = new { Nhom = T(a, 0), ChucNang = T(a, 1) } }; }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> SapXepNhomLuu(string nguoi, SapXepNhomRequest r)
        {
            try { return new() { Data = T(Goi("dbo.sp_HT_SapXepNhom_Luu", ("@iNguoi", nguoi), ("@iJson", r.Json), ("@iLyDo", r.LyDo)), 0).FirstOrDefault() }; }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> SapXepNhomPhucHoi(string nguoi, SapXepNhomRequest r)
        {
            try { return new() { Data = T(Goi("dbo.sp_HT_SapXepNhom_PhucHoi", ("@iNguoi", nguoi), ("@iLo", r.Lo)), 0).FirstOrDefault() }; }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> SapXepNhomLuuNhom(string nguoi, SapXepNhomRequest r)
        {
            try { return new() { Data = T(Goi("dbo.sp_HT_SapXepNhom_LuuNhom", ("@iNguoi", nguoi), ("@iId", r.Id), ("@iTenGoi", r.TenGoi), ("@iParentId", r.ParentId), ("@iSort", r.Sort), ("@iIcon", r.Icon), ("@iIsActived", r.IsActived ?? true)), 0).FirstOrDefault() }; }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> PhanQuyenTrungLap(PhanQuyenTraCuuRequest r)
        {
            try { var a = Goi("dbo.sp_HT_PhanQuyen_TrungLap", ("@iTaiKhoanId", r.TaiKhoanId)); return new() { Data = new { ChucNang = T(a, 0), Nguon = T(a, 1) } }; }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> NhomMauTuNguoi(string nguoi, PhanQuyenTraCuuRequest r)
        {
            try { return new() { Data = T(Goi("dbo.sp_HT_NhomTuNguoi", ("@iNguoi", nguoi), ("@iTaiKhoanId", r.TaiKhoanId), ("@iTenNhom", r.TenNhom), ("@iGhiChu", r.GhiChu)), 0).FirstOrDefault() }; }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> PhanQuyenLuuLo(string nguoi, PhanQuyenLuuLoRequest r)
        {
            try
            {
                if (r.VaiTroId == null) throw new Exception("Chưa chọn vai trò.");
                var js = System.Text.Json.JsonSerializer.Serialize(r.Ds ?? new());
                var dong = T(Goi("dbo.sp_HT_PhanQuyen_LuuLo", ("@iNguoi", nguoi), ("@iVaiTroId", r.VaiTroId), ("@iJson", js), ("@iLyDo", r.LyDo)), 0).FirstOrDefault();
                // quyền vai trò đổi → bộ nhớ quyền BE của mọi người («quyen:<Id>») đọc lại (như lưu từng dòng cũ ở FE: XoaNhoQuyenTatCa)
                foreach (var k in System.Runtime.Caching.MemoryCache.Default.Select(x => x.Key).Where(x => x.StartsWith("quyen:")).ToList()) System.Runtime.Caching.MemoryCache.Default.Remove(k);
                var s = dong?["Json"]?.ToString();
                return new() { Data = string.IsNullOrEmpty(s) ? null : System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(s) };
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> TaiKhoanQuyenDs(TaiKhoanQuyenDsRequest r)
        {
            try
            {
                var a = Goi("dbo.sp_HT_TaiKhoan_QuyenDs", ("@iTim", r.Tim), ("@iPhongBanId", r.PhongBanId), ("@iVaiTroId", r.VaiTroId),
                    ("@iTrangThai", r.TatCaTrangThai == true ? null : (r.TrangThai ?? 1)), ("@iChucNang", r.ChucNang), ("@iThaoTac", r.ThaoTac ?? 1), ("@iLoc", r.Loc),
                    ("@iTrang", r.Trang ?? 1), ("@iSoDong", r.SoDong ?? 50), ("@iDanhMuc", r.DanhMuc ?? true));
                return new() { Data = new { Dong = T(a, 0), Tong = T(a, 1).FirstOrDefault()?["Tong"], PhongBan = T(a, 2), VaiTro = T(a, 3), ChucNang = T(a, 4) } };
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> PhanQuyenNhatKy(string nguoi, PhanQuyenNhatKyRequest r)
        {
            try
            {
                // SP trả FOR JSON một cột — SQL Server cắt chuỗi dài thành nhiều dòng → nối lại
                var a = Goi("dbo.sp_HT_PhanQuyen_NhatKy", ("@iNguoi", nguoi), ("@iTim", r.Tim), ("@iLoai", string.IsNullOrWhiteSpace(r.Loai) ? null : r.Loai),
                    ("@iTu", r.Tu?.Date), ("@iDen", r.Den?.Date), ("@iTrang", r.Trang ?? 1), ("@iSoDong", r.SoDong ?? 50));
                var json = string.Concat(T(a, 0).Select(d => d.Values.FirstOrDefault()?.ToString() ?? ""));
                return new() { Data = string.IsNullOrWhiteSpace(json) ? new { Tong = 0 } : Newtonsoft.Json.JsonConvert.DeserializeObject(json) };
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> SysMenuDanhSach()
        {
            try { return new() { Data = T(Goi("dbo.sp_HT_SysMenu_DanhSach"), 0) }; }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> VaiTroDemTaiKhoan()
        {
            try { return new() { Data = T(Goi("dbo.sp_HT_VaiTro_DemTaiKhoan"), 0) }; }
            catch (Exception ex) { return Loi(ex); }
        }
    }
}
