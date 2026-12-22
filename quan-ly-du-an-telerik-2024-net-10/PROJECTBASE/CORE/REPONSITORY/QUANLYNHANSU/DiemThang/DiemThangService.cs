using AutoDependencyRegistration.Attributes;
using ENCRYPT;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using MODELS;
using System;
using System.Collections.Generic;
using System.Data;
using System.Globalization;
using System.Linq;
using System.Text.Json;

namespace REPONSITORY.QUANLYNHANSU.DIEMTHANG
{
    // ===== Phase 20 (30/11/2026): ĐIỂM ĐÁNH GIÁ THÁNG · ĐIỂM TÍCH LUỸ · THƯỞNG CUỐI NĂM =====
    // Theo quy trình đánh giá của công ty (DOCUMENTS/NhanSu/Luong/phase20_*.sql). Đọc/ghi ADO, quyền kiểm trong SP:
    // - Xem tất cả + tính/chốt/thang điểm/thưởng: ceo hoặc vai trò Quản trị.
    // - Quản lý (trực tiếp/gián tiếp, fn_DG_LaQuanLyCua) chấm tay & xử lý khiếu nại cho cấp dưới.
    // - Nhân viên xem điểm của mình theo thời gian thực (tháng hiện tại tạm tính lại khi mở) và gửi khiếu nại.
    public class DiemThangRequest
    {
        public Guid? Id { get; set; }
        public Guid? TaiKhoanId { get; set; }
        public int? Nam { get; set; }
        public int? Thang { get; set; }
        public string? Loai { get; set; }
        public string? TieuChi { get; set; }
        public int? SoLan { get; set; }
        public int? Bac { get; set; }
        public Guid? CongViecId { get; set; }
        public string? GhiChu { get; set; }
        public string? NoiDung { get; set; }
        public bool? ChapNhan { get; set; }
        public DateTime? HieuLucTu { get; set; }
        public string? ThamSoJson { get; set; }
        public bool Ghi { get; set; }
        public bool Chot { get; set; }
        public Guid? DuAnId { get; set; }
        public decimal? TyLe { get; set; }
        public string? Truong { get; set; }
        public decimal? GiaTri { get; set; }
        public bool? CongKhai { get; set; }   // 15/12/2026: chấm tay cộng điểm đăng lên bảng vinh danh (mặc định có)
        public int? SoThang { get; set; }   // 15/12/2026: hiệu suất theo thời gian — 3 / 6 / 12, 0 = toàn bộ
        public Guid? NhanSuId { get; set; }   // 15/12/2026 bản 2: bài vinh danh của một hồ sơ nhân sự
        public int? SoDong { get; set; }      // 15/12/2026 bản 2: số bài mỗi trang (khối nhỏ)
    }

    public interface IDiemThangService
    {
        BaseResponse<object> CuaToi(DiemThangRequest r);
        BaseResponse<object> DanhSach(DiemThangRequest r);
        BaseResponse<object> Tinh(DiemThangRequest r);
        BaseResponse<object> Chot(DiemThangRequest r);
        BaseResponse<object> ChamTay(DiemThangRequest r);
        BaseResponse<object> ChamTayDs(DiemThangRequest r);
        BaseResponse<object> ChamTayXoa(DiemThangRequest r);
        BaseResponse<object> KhieuNai(DiemThangRequest r);
        BaseResponse<object> ThangDiem(DiemThangRequest r);
        BaseResponse<object> ThangDiemLuu(DiemThangRequest r);
        BaseResponse<object> ThuongNam(DiemThangRequest r);
        BaseResponse<object> TyLeTrichLuu(DiemThangRequest r);
        BaseResponse<object> DieuChinh(DiemThangRequest r);
        BaseResponse<object> SoSanh(DiemThangRequest r);
        BaseResponse<object> TongCongTy(DiemThangRequest r);   // 10/12/2026: tab «Toàn công ty»
        BaseResponse<object> LyDoTru(DiemThangRequest r);   // 11/12/2026: lý do từng khoản trừ điểm tháng
        BaseResponse<object> QuyChe(DiemThangRequest r);
        BaseResponse<object> ChiThuongCuaToi(DiemThangRequest r);
        BaseResponse<object> ChiThuongCuaNhanVienToi(DiemThangRequest r);
        BaseResponse<object> VinhDanh(DiemThangRequest r);   // 15/12/2026: bảng vinh danh + cảm xúc + chúc mừng
        BaseResponse<object> HieuSuat(DiemThangRequest r);   // 15/12/2026
    }

    [RegisterClassAsTransient]
    public class DiemThangService : IDiemThangService
    {
        private static readonly Guid VAITRO_QUANTRI = Guid.Parse("F8ED5B61-4E04-4AE5-B84D-B21C42D4F7B3");
        private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config; private readonly IHttpContextAccessor _ctx;
        public DiemThangService(IEncryptDecrypt enc, IConfiguration config, IHttpContextAccessor ctx) { _enc = enc; _config = config; _ctx = ctx; }
        private string Nguoi => (_ctx.HttpContext?.User?.Identity?.Name ?? "").Trim();

        #region ADO
        private SqlConnection Mo() { var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext"))); cn.Open(); return cn; }
        private static object Db(object? v) => v == null ? DBNull.Value : v is string s ? (string.IsNullOrWhiteSpace(s) ? DBNull.Value : s.Trim()) : v;
        private static List<Dictionary<string, object?>> DocRd(SqlDataReader rd)
        {
            var ds = new List<Dictionary<string, object?>>();
            while (rd.Read()) { var d = new Dictionary<string, object?>(StringComparer.Ordinal); for (int i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i); ds.Add(d); }
            return ds;
        }
        // Trả mọi tập kết quả (SP lồng nhau trả nhiều tập)
        private List<List<Dictionary<string, object?>>> Goi(string ten, CommandType kieu, params (string, object?)[] p)
        {
            using var cn = Mo(); using var cmd = new SqlCommand(ten, cn) { CommandType = kieu, CommandTimeout = 300 };
            foreach (var (t, g) in p) cmd.Parameters.AddWithValue(t, Db(g));
            using var rd = cmd.ExecuteReader(); var all = new List<List<Dictionary<string, object?>>>();
            do { all.Add(DocRd(rd)); } while (rd.NextResult());
            return all;
        }
        private List<Dictionary<string, object?>> Doc(string sql, params (string, object?)[] p) => Goi(sql, CommandType.Text, p).FirstOrDefault() ?? new();
        private static BaseResponse<object> Ok(object? d) => new() { Data = d };
        private static BaseResponse<object> Loi(Exception ex) => new() { Error = true, Message = ex is SqlException s ? s.Errors.Cast<SqlError>().FirstOrDefault()?.Message ?? s.Message : ex.Message };
        private static void Can(bool dk, string tb) { if (!dk) throw new Exception(tb); }
        // ChiTietJson / CacThang là chuỗi JSON → trả về dạng đối tượng
        private static void MoJson(IEnumerable<Dictionary<string, object?>> ds, params string[] cot)
        {
            foreach (var d in ds) foreach (var c in cot)
                    if (d.TryGetValue(c, out var v) && v is string s && s.Length > 0) { try { d[c] = JsonDocument.Parse(s).RootElement.Clone(); } catch { } }
        }
        #endregion

        private (Guid Id, bool XemTatCa) Toi()
        {
            var u = Doc("SELECT TOP 1 Id, VaiTroId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted,0) = 0", ("@u", Nguoi)).FirstOrDefault();
            Can(u != null, "Không xác định được tài khoản.");
            var la = string.Equals(Nguoi, "ceo", StringComparison.OrdinalIgnoreCase) || (u!["VaiTroId"] is Guid v && v == VAITRO_QUANTRI);
            return ((Guid)u!["Id"]!, la);
        }
        // 10/12/2026 (chủ dự án «công khai điểm tích luỹ KPI, còn tiền thì chỉ để ceo (hoặc phân quyền cho người khác) để tham khảo quyết định chi»):
        // tiền thưởng cuối năm = ceo hoặc quyền DUYỆT màn «Điểm đánh giá & KPI» (thongtinnhansu_diemdanhgiacontroller, bit 16) — quyền dùng chung, không tạo quyền mới
        private bool XemTien()
        {
            if (string.Equals(Nguoi, "ceo", StringComparison.OrdinalIgnoreCase)) return true;
            var q = Doc("SELECT dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'thongtinnhansu_diemdanhgiacontroller') AS Q", ("@u", Nguoi)).FirstOrDefault()?["Q"];
            return q != null && (Convert.ToInt32(q) & 16) != 0;
        }
        // 12/12/2026 (chủ dự án «mọi khoản thưởng tự động tính, người thuộc tài chính và ban giám đốc thấy được để cân đối»):
        // XEM (không lưu / chốt) tiền thưởng cuối năm mở thêm cho người có quyền xem chính sách thưởng toàn hệ thống — dbo.fn_THUONG_Quyen ≥ 1
        // (ceo · Duyệt «Điểm đánh giá & KPI» · Kế toán = Duyệt màn Lương). Lưu tạm / chốt vẫn theo XemTien().
        private bool XemTienChiDoc()
        {
            if (XemTien()) return true;
            var q = Doc("SELECT dbo.fn_THUONG_Quyen(@u, 'HETHONG', NULL) AS Q", ("@u", Nguoi)).FirstOrDefault()?["Q"];
            return q != null && Convert.ToInt32(q) >= 1;
        }
        private static (int Nam, int Thang) Ky(DiemThangRequest r) { var n = DateTime.Today; return (r.Nam ?? n.Year, r.Thang ?? n.Month); }

        // Của tôi: tạm tính lại tháng hiện tại (thời gian thực) rồi trả thống kê năm + chi tiết tháng + thang điểm đang áp dụng
        public BaseResponse<object> CuaToi(DiemThangRequest r)
        {
            try
            {
                var (me, xemTatCa) = Toi(); var (nam, thang) = Ky(r);
                var ai = r.TaiKhoanId ?? me;
                if (ai != me && !xemTatCa) Can(Doc("SELECT dbo.fn_DG_LaQuanLyCua(@a, @b) x", ("@a", me), ("@b", ai)).FirstOrDefault()?["x"] is true, "Chỉ xem được điểm của mình hoặc của cấp dưới.");
                var nay = DateTime.Today;
                if (nam == nay.Year) try { Goi("dbo.sp_DIEMTHANG_Tinh", CommandType.StoredProcedure, ("@iNam", nam), ("@iThang", nay.Month), ("@iTaiKhoanId", ai), ("@iGhi", true)); } catch { /* chưa có thang điểm: vẫn trả số liệu đã có */ }
                var tk = Goi("dbo.sp_DIEMTHANG_CaNhan", CommandType.StoredProcedure, ("@iTaiKhoanId", ai), ("@iNam", nam)).FirstOrDefault()?.FirstOrDefault();
                if (tk != null) MoJson(new[] { tk }, "CacThang", "ThuongDaChot");
                var ct = Doc(@"SELECT d.Id, d.Thang, d.Diem, d.XepLoai, d.DiemLiet, d.DiemCong, d.DiemTru, d.DiemPhuLuc, d.GioCong, d.HeSo, d.DiemTichLuy, d.TrangThai, d.HanKhieuNai, d.PhienBan, d.ChiTietJson
                               FROM dbo.HR_DIEMTHANG d WHERE d.TaiKhoanId = @t AND d.Nam = @n AND d.Thang = @th", ("@t", ai), ("@n", nam), ("@th", thang)).FirstOrDefault();
                if (ct != null) MoJson(new[] { ct }, "ChiTietJson");
                var tay = Doc(@"SELECT m.Id, m.Loai, m.TieuChi, m.SoLan, m.Bac, m.Diem, m.GhiChu, m.NguoiCham, m.NgayTao FROM dbo.HR_DIEMTHANG_CHAMTAY m
                                WHERE m.TaiKhoanId = @t AND m.Nam = @n AND m.Thang = @th AND m.IsDeleted = 0 ORDER BY m.NgayTao DESC", ("@t", ai), ("@n", nam), ("@th", thang));
                // 03/12/2026: thông tin tài khoản · phòng ban · công ty hiện dưới thẻ điểm cá nhân
                var ng = Doc(@"SELECT t.UserName, LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) HoTen, pb.TenGoi PhongBan, LTRIM(RTRIM(dv.TenGoi)) CongTy, cv.TenChucVu ChucVu
                               FROM dbo.TAIKHOAN t LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = t.PhongBanId LEFT JOIN dbo.DM_DONVI dv ON dv.Id = t.DonViId
                               LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = t.ChucVuID WHERE t.Id = @t", ("@t", ai)).FirstOrDefault();
                return Ok(new { TaiKhoanId = ai, Nam = nam, Thang = thang, ThongKe = tk, ChiTietThang = ct, ChamTay = tay, ThangDiem = ThangDiemHienHanh(new DateTime(nam, thang, 1)), XemTatCa = xemTatCa, NguoiDung = ng });
            }
            catch (Exception ex) { return Loi(ex); }
        }
        private object? ThangDiemHienHanh(DateTime ngay)
        {
            var r = Doc("SELECT Id, PhienBan, HieuLucTu, ThamSoJson FROM dbo.fn_DIEMTHANG_CauHinh(@d)", ("@d", new DateTime(ngay.Year, ngay.Month, DateTime.DaysInMonth(ngay.Year, ngay.Month)))).FirstOrDefault();
            if (r != null) MoJson(new[] { r }, "ThamSoJson");
            return r;
        }

        // ===== Bước 1 (08/12/2026): API đọc tham số cấu hình KPI / thưởng hiện hành cho TRANG QUY CHẾ CÔNG KHAI =====
        // Chỉ đọc (mọi tài khoản đăng nhập). Nguồn DUY NHẤT = thang điểm hiện hành fn_DIEMTHANG_CauHinh(@ngay) → ThamSoJson (bảng HR_DANHGIA_CAUHINH,
        // sửa động theo phiên bản + ngày hiệu lực ở Cấu hình chung). Các hệ số Giờ hiệu suất (Độ khó × Tiến độ × Chất lượng) + quỹ 2 bể
        // đọc từ JSON, KHÓA CHƯA CÓ thì trả mặc định theo quy chế (KPI-final.md) → trang công khai luôn khớp 100% thuật toán đang chạy.
        private static JsonElement? JPath(JsonElement root, string dotted)
        {
            var cur = root;
            foreach (var seg in dotted.Split('.'))
            {
                if (cur.ValueKind != JsonValueKind.Object || !cur.TryGetProperty(seg, out var nx)) return null;
                cur = nx;
            }
            return cur;
        }
        private static decimal JNum(JsonElement? obj, string prop, decimal dflt)
            => obj.HasValue && obj.Value.ValueKind == JsonValueKind.Object && obj.Value.TryGetProperty(prop, out var v) && v.ValueKind == JsonValueKind.Number && v.TryGetDecimal(out var d) ? d : dflt;
        private static bool JBool(JsonElement? obj, string prop, bool dflt)
            => obj.HasValue && obj.Value.ValueKind == JsonValueKind.Object && obj.Value.TryGetProperty(prop, out var v) ? (v.ValueKind == JsonValueKind.True || (v.ValueKind == JsonValueKind.False ? false : dflt)) : dflt;
        private static string JStr(JsonElement? obj, string prop, string dflt)
            => obj.HasValue && obj.Value.ValueKind == JsonValueKind.Object && obj.Value.TryGetProperty(prop, out var v) && v.ValueKind == JsonValueKind.String ? (v.GetString() ?? dflt) : dflt;

        public BaseResponse<object> QuyChe(DiemThangRequest r)
        {
            try
            {
                Toi(); // yêu cầu đăng nhập; quy chế hiển thị cho mọi nhân viên
                var nay = DateTime.Today;
                int nam = r.Nam ?? nay.Year, thang = r.Thang ?? nay.Month;
                if (thang < 1 || thang > 12) thang = nay.Month;
                var cuoiThang = new DateTime(nam, thang, DateTime.DaysInMonth(nam, thang));
                var cf = Doc("SELECT Id, PhienBan, HieuLucTu, ThamSoJson FROM dbo.fn_DIEMTHANG_CauHinh(@d)", ("@d", cuoiThang)).FirstOrDefault();
                JsonElement js = default; bool coJs = false;
                if (cf != null && cf.TryGetValue("ThamSoJson", out var raw) && raw is string s && s.Length > 0)
                    try { js = JsonDocument.Parse(s).RootElement.Clone(); coJs = true; } catch { }
                JsonElement? root = coJs ? js : (JsonElement?)null;

                // Độ khó: ưu tiên gioHieuSuat.doKho → saoDanhGia.doKho (đang dùng cho GioQD) → mặc định hiện hành
                var dk = coJs ? (JPath(js, "gioHieuSuat.doKho") ?? JPath(js, "saoDanhGia.doKho")) : null;
                var dkDefault = new decimal[] { 0.8m, 0.9m, 1.0m, 1.2m, 1.5m };
                var doKho = Enumerable.Range(1, 5).Select(i => new { muc = i, he_so = JNum(dk, i.ToString(), dkDefault[i - 1]) }).ToList();
                var td = coJs ? JPath(js, "gioHieuSuat.tienDo") : null;
                var cl = coJs ? JPath(js, "gioHieuSuat.chatLuong") : null;
                var quy = coJs ? JPath(js, "quy") : null;
                var mt = coJs ? JPath(js, "mienTru") : null;

                object xepLoai;
                var xl = coJs ? JPath(js, "xepLoai") : null;
                if (xl.HasValue && xl.Value.ValueKind == JsonValueKind.Array) xepLoai = xl.Value.Clone();
                else xepLoai = new object[] {
                    new { ma = "A", tu = 105 }, new { ma = "B", tu = 90 }, new { ma = "C", tu = 75 }, new { ma = "D", tu = 60 }, new { ma = "F", tu = -1000 } };

                return Ok(new
                {
                    PhienBan = cf != null && cf.TryGetValue("PhienBan", out var pb) ? pb : null,
                    HieuLucTu = cf != null && cf.TryGetValue("HieuLucTu", out var hl) ? hl : null,
                    Nam = nam,
                    Thang = thang,
                    CongThuc = "Giờ công hiệu suất = Giờ dự kiến × Hệ số Độ khó × Hệ số Tiến độ × Hệ số Chất lượng",
                    GioHieuSuat = new
                    {
                        DoKho = doKho,
                        TienDo = new { som = JNum(td, "som", 1.1m), dung = JNum(td, "dung", 1.0m), tre_1_3 = JNum(td, "tre_1_3", 0.7m), tre_gt_3 = JNum(td, "tre_gt_3", 0.4m) },
                        ChatLuong = new { pass_lan1 = JNum(cl, "pass_lan1", 1.05m), loi_1 = JNum(cl, "loi_1", 0.9m), loi_tu_2 = JNum(cl, "loi_tu_2", 0.75m) }
                    },
                    Quy = new
                    {
                        BeDuAn_TyLeTrich = JNum(quy, "tyLeTrichMacDinh", 10m),
                        GiuBaoHanh_Thang = JNum(quy, "giuBaoHanh_thang", 2m),
                        BeChung_TyLe = JNum(quy, "beChung_tyLe", 0m),
                        ChuKyChia = JStr(quy, "chuKyChia", "QUY"),
                        LuongMinThang = JNum(quy, "luongMinThang", 5000000m)
                    },
                    MienTru = new { ScopeChange = JBool(mt, "scopeChange", true) },
                    PhucTraNgay = JNum(root, "khieuNaiNgay", 5m),
                    XepLoai = xepLoai,
                    ThamSo = coJs ? (object)js : null // toàn bộ thang điểm hiện hành (tiêu chí ±điểm, phụ lục…) để trang quy chế hiển thị đầy đủ
                });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> DanhSach(DiemThangRequest r)
        {
            try
            {
                var (me, xem) = Toi(); var (nam, thang) = Ky(r);
                var ds = Goi("dbo.sp_DIEMTHANG_DanhSach", CommandType.StoredProcedure, ("@iUserNameId", me), ("@iNam", nam), ("@iThang", r.Thang == 0 ? null : thang), ("@iXemTatCa", xem)).FirstOrDefault() ?? new();
                MoJson(ds, "ChiTietJson");
                return Ok(new { Nam = nam, Thang = thang, XemTatCa = xem, Dong = ds });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> Tinh(DiemThangRequest r)
        {
            try
            {
                var (_, xem) = Toi(); Can(xem, "Chỉ ban giám đốc / quản trị được tính lại toàn bộ."); var (nam, thang) = Ky(r);
                var kq = Goi("dbo.sp_DIEMTHANG_Tinh", CommandType.StoredProcedure, ("@iNam", nam), ("@iThang", thang), ("@iTaiKhoanId", null), ("@iGhi", true)).LastOrDefault() ?? new();
                return Ok(new { SoNguoi = kq.Count });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> Chot(DiemThangRequest r)
        {
            try
            {
                var (_, xem) = Toi(); Can(xem, "Chỉ ban giám đốc / quản trị được chốt điểm tháng."); var (nam, thang) = Ky(r);
                Can(new DateTime(nam, thang, 1) <= DateTime.Today, "Chưa thể chốt tháng tương lai.");
                var kq = Goi("dbo.sp_DIEMTHANG_Chot", CommandType.StoredProcedure, ("@iUserName", Nguoi), ("@iNam", nam), ("@iThang", thang)).LastOrDefault()?.FirstOrDefault();
                return Ok(kq);
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> ChamTay(DiemThangRequest r)
        {
            try
            {
                var (me, xem) = Toi(); var (nam, thang) = Ky(r);
                Can(r.TaiKhoanId.HasValue, "Chọn nhân viên."); Can(!string.IsNullOrWhiteSpace(r.Loai) && !string.IsNullOrWhiteSpace(r.TieuChi), "Chọn tiêu chí.");
                Goi("dbo.sp_DIEMTHANG_ChamTay", CommandType.StoredProcedure, ("@iUserNameId", me), ("@iXemTatCa", xem), ("@iTaiKhoanId", r.TaiKhoanId), ("@iNam", nam), ("@iThang", thang),
                    ("@iLoai", r.Loai!.Trim().ToUpperInvariant()), ("@iTieuChi", r.TieuChi!.Trim()), ("@iSoLan", r.SoLan ?? 1), ("@iBac", r.Bac), ("@iCongViecId", r.CongViecId), ("@iGhiChu", r.GhiChu), ("@iCongKhai", r.CongKhai ?? true));
                return Ok(Doc("SELECT Diem, XepLoai, DiemTichLuy FROM dbo.HR_DIEMTHANG WHERE TaiKhoanId = @t AND Nam = @n AND Thang = @th", ("@t", r.TaiKhoanId), ("@n", nam), ("@th", thang)).FirstOrDefault());
            }
            catch (Exception ex) { return Loi(ex); }
        }

        // 15/12/2026: Bảng vinh danh (dbo.sp_HR_VinhDanh, DOCUMENTS/NhanSu/Luong/vinhdanh_camxuc_15-12.sql) — Loai = lệnh
        // ds · camxuc · chucmung · chucmung-ds · chucmung-xoa · an · hien; Id = bài / lời chúc; NoiDung = biểu tượng / lời chúc; SoLan = trang; Ghi = chỉ bài của tôi.
        // «dang» chỉ gọi từ sp_DIEMTHANG_ChamTay. Quyền kiểm trong SP (người đang đăng nhập = token).
        private static readonly HashSet<string> _vdLenh = new(StringComparer.OrdinalIgnoreCase) { "ds", "huyhieu", "camxuc", "chucmung", "chucmung-ds", "chucmung-xoa", "an", "hien", "khen-loat" };   // 15/12 bản 4: khen-loat = Ban Giám đốc khen một lần mọi bài 7 ngày qua
        public BaseResponse<object> VinhDanh(DiemThangRequest r)
        {
            try
            {
                var lenh = (r.Loai ?? "ds").Trim().ToLowerInvariant();
                Can(_vdLenh.Contains(lenh), "Lệnh không hợp lệ.");
                Can(lenh == "ds" || lenh == "huyhieu" || lenh == "khen-loat" || r.Id.HasValue, "Thiếu bài vinh danh.");
                var kq = Goi("dbo.sp_HR_VinhDanh", CommandType.StoredProcedure, ("@iNguoi", Nguoi), ("@iLenh", lenh), ("@iId", r.Id), ("@iChu", r.NoiDung),
                    ("@iTrang", Math.Max(1, r.SoLan ?? 1)), ("@iSoDong", Math.Clamp(r.SoDong ?? 15, 1, 50)), ("@iCuaToi", r.Ghi), ("@iNhanSuId", r.NhanSuId));
                var bai = kq.FirstOrDefault() ?? new();
                MoJson(bai, "CamXucJson", "ChucMungJson", "DsJson", "KhenBgdJson");
                var meta = kq.Count > 1 ? kq[1].FirstOrDefault() : null;
                bool Co(string k) => meta != null && meta.TryGetValue(k, out var v) && v is bool b && b;
                object? Gt(string k) => meta != null && meta.TryGetValue(k, out var v) && v != null && v != DBNull.Value ? v : null;
                return Ok(new { Bai = bai, QuanLy = Co("QuanLy"), LaBgd = Co("LaBgd"), DaKhen = Gt("DaKhen"), ChoKhen = Gt("ChoKhen") });   // 15/12 bản 4: mưa lời khen BGĐ
            }
            catch (Exception ex) { return Loi(ex); }
        }

        // 15/12/2026: Hiệu suất theo thời gian (dbo.sp_HR_HieuSuat, DOCUMENTS/NhanSu/DiemThang/hieusuat_theothoigian_15-12.sql) — CHỈ ĐỌC.
        // Loai = tq (thẻ số + biểu đồ) · ct (bản đồ nhiệt + dự án) · ds (người được xem) · bang (tổng hợp mọi người được xem) · tien (thưởng dự án tạm tính). TaiKhoanId / NhanSuId = người cần xem, trống = chính mình.
        // Phạm vi + cột bị cắt ngay trong SP theo người đăng nhập (token), không tin tham số từ trình duyệt.
        public BaseResponse<object> HieuSuat(DiemThangRequest r)
        {
            try
            {
                var lenh = (r.Loai ?? "tq").Trim().ToLowerInvariant();
                Can(lenh == "tq" || lenh == "ct" || lenh == "tien" || lenh == "ds" || lenh == "bang", "Lệnh không hợp lệ.");
                var kq = Goi("dbo.sp_HR_HieuSuat", CommandType.StoredProcedure, ("@iNguoi", Nguoi), ("@iLenh", lenh), ("@iTaiKhoanId", r.TaiKhoanId), ("@iNhanSuId", r.NhanSuId), ("@iSoThang", r.SoThang ?? 6));
                List<Dictionary<string, object?>> Tap(int i) => kq.Count > i ? kq[i] : new();
                if (lenh == "tq") return Ok(new { Nguoi = Tap(0).FirstOrDefault(), Thang = Tap(1), TrungBinh = Tap(2), Thuong = Tap(3) });
                if (lenh == "ds" || lenh == "bang") return Ok(new { Dong = Tap(0) });
                if (lenh == "ct") return Ok(new { Ngay = Tap(0), DuAn = Tap(1) });
                // tien: số tạm tính lấy nguyên từ màn gốc Chi thưởng dự án (sp_DUAN_ChiThuong_ChiTiet), không tính lại ở đây
                var ai = (Guid)Tap(1).First()["TaiKhoanId"]!;
                var dong = new List<object>();
                foreach (var d in Tap(0))
                {
                    var ct = Goi("dbo.sp_DUAN_ChiThuong_ChiTiet", CommandType.StoredProcedure, ("@iDuAnId", d["DuAnId"]));
                    var toi = ct.Count > 1 ? ct[1].Where(x => x.TryGetValue("TaiKhoanId", out var t) && t is Guid g && g == ai).ToList() : new();
                    if (toi.Count == 0) continue;
                    decimal Cong(string c) => toi.Sum(x => x.TryGetValue(c, out var v) && v != null ? Convert.ToDecimal(v) : 0m);
                    dong.Add(new { DuAnId = d["DuAnId"], SoTien = Cong("ThanhTien"), DaNhan = Cong("DaTamUng"), TrangThaiDot = ct[0].FirstOrDefault()?["TrangThai"] });
                }
                return Ok(new { Dong = dong });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> ChamTayDs(DiemThangRequest r)
        {
            try
            {
                var (me, xem) = Toi(); var (nam, thang) = Ky(r);
                return Ok(Doc(@"SELECT m.Id, m.TaiKhoanId, t.UserName, LTRIM(RTRIM(ISNULL(t.HoLot,'') + N' ' + ISNULL(t.Ten,''))) HoTen, m.Loai, m.TieuChi, m.SoLan, m.Bac, m.Diem, m.GhiChu, m.NguoiCham, m.NgayTao,
                                  CAST(CASE WHEN @xem = 1 OR m.NguoiCham = @u THEN 1 ELSE 0 END AS bit) DuocXoa
                                FROM dbo.HR_DIEMTHANG_CHAMTAY m JOIN dbo.TAIKHOAN t ON t.Id = m.TaiKhoanId
                                WHERE m.Nam = @n AND m.Thang = @th AND m.IsDeleted = 0 AND (@tk IS NULL OR m.TaiKhoanId = @tk)
                                  AND (@xem = 1 OR m.TaiKhoanId = @me OR dbo.fn_DG_LaQuanLyCua(@me, m.TaiKhoanId) = 1)
                                ORDER BY m.NgayTao DESC", ("@n", nam), ("@th", thang), ("@tk", r.TaiKhoanId), ("@xem", xem), ("@me", me), ("@u", Nguoi)));
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> ChamTayXoa(DiemThangRequest r)
        {
            try
            {
                var (_, xem) = Toi(); Can(r.Id.HasValue, "Chọn dòng chấm.");
                var m = Doc("SELECT TaiKhoanId, Nam, Thang, NguoiCham FROM dbo.HR_DIEMTHANG_CHAMTAY WHERE Id = @id AND IsDeleted = 0", ("@id", r.Id)).FirstOrDefault();
                Can(m != null, "Không tìm thấy dòng chấm.");
                Can(xem || string.Equals(m!["NguoiCham"]?.ToString(), Nguoi, StringComparison.OrdinalIgnoreCase), "Chỉ người chấm hoặc ban giám đốc được xoá.");
                Can(Doc("SELECT 1 x FROM dbo.HR_DIEMTHANG WHERE TaiKhoanId = @t AND Nam = @n AND Thang = @th AND TrangThai = 1", ("@t", m["TaiKhoanId"]), ("@n", m["Nam"]), ("@th", m["Thang"])).Count == 0, "Tháng này đã chốt điểm.");
                Goi("UPDATE dbo.HR_DIEMTHANG_CHAMTAY SET IsDeleted = 1 WHERE Id = @id", CommandType.Text, ("@id", r.Id));
                Goi("dbo.sp_DIEMTHANG_Tinh", CommandType.StoredProcedure, ("@iNam", m["Nam"]), ("@iThang", m["Thang"]), ("@iTaiKhoanId", m["TaiKhoanId"]), ("@iGhi", true));
                return Ok(new { Ok = true });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        // HanhDong: GUI (nhân viên) · XULY (quản lý) · DS
        public BaseResponse<object> KhieuNai(DiemThangRequest r)
        {
            try
            {
                var (me, xem) = Toi(); var hd = (r.Loai ?? "DS").Trim().ToUpperInvariant();
                var kq = Goi("dbo.sp_DIEMTHANG_KhieuNai", CommandType.StoredProcedure, ("@iUserNameId", me), ("@iXemTatCa", xem), ("@iHanhDong", hd), ("@iDiemThangId", hd == "GUI" ? r.Id : null),
                    ("@iKhieuNaiId", hd == "XULY" ? r.Id : null), ("@iNoiDung", r.NoiDung), ("@iChapNhan", r.ChapNhan));
                return Ok(hd == "DS" ? kq.FirstOrDefault() : new { Ok = true });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> ThangDiem(DiemThangRequest r)
        {
            try
            {
                var ds = Doc(@"SELECT c.Id, c.PhienBan, c.HieuLucTu, c.ThamSoJson, c.GhiChu, c.IsActived, c.NgayTao, c.NguoiTao,
                                 (SELECT COUNT(*) FROM dbo.HR_DIEMTHANG d WHERE d.CauHinhId = c.Id) SoLanDung
                               FROM dbo.HR_DANHGIA_CAUHINH c WHERE c.Ma = 'DIEMTHANG' AND ISNULL(c.IsDeleted,0) = 0 ORDER BY c.HieuLucTu DESC, c.PhienBan DESC");
                MoJson(ds, "ThamSoJson");
                return Ok(new { PhienBan = ds, HienHanh = ThangDiemHienHanh(DateTime.Today) });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        // Lưu thang điểm: phiên bản đã dùng để tính điểm thì KHÔNG sửa, tạo phiên bản mới (lịch sử điểm cũ giữ nguyên căn cứ).
        public BaseResponse<object> ThangDiemLuu(DiemThangRequest r)
        {
            try
            {
                var (_, xem) = Toi(); Can(xem, "Chỉ ban giám đốc / quản trị được sửa thang điểm.");
                Can(r.HieuLucTu.HasValue, "Chọn ngày hiệu lực.");
                Can(!string.IsNullOrWhiteSpace(r.ThamSoJson), "Thiếu nội dung thang điểm.");
                using (var doc = JsonDocument.Parse(r.ThamSoJson!))
                {
                    var g = doc.RootElement;
                    Can(g.ValueKind == JsonValueKind.Object, "Thang điểm phải là đối tượng JSON.");
                    foreach (var k in new[] { "diemGoc", "tranCong", "cong", "tru", "xepLoai", "tichLuy", "quy" }) Can(g.TryGetProperty(k, out _), "Thang điểm thiếu mục \"" + k + "\".");
                    Can(g.GetProperty("diemGoc").GetDecimal() > 0, "Điểm gốc phải > 0.");
                    Can(g.GetProperty("xepLoai").GetArrayLength() > 0, "Cần ít nhất một mức xếp loại.");
                    var cach = g.GetProperty("quy").TryGetProperty("cachChia", out var cc) ? cc.GetString() : "DUAN";
                    Can(cach is "DUAN" or "CHUNG", "Cách chia quỹ chỉ nhận DUAN hoặc CHUNG.");
                }
                var dung = r.Id.HasValue && Doc("SELECT 1 x FROM dbo.HR_DIEMTHANG WHERE CauHinhId = @id", ("@id", r.Id)).Count > 0;
                if (r.Id.HasValue && !dung)
                {
                    Goi("UPDATE dbo.HR_DANHGIA_CAUHINH SET HieuLucTu = @hl, ThamSoJson = @js, GhiChu = @gc WHERE Id = @id AND Ma = 'DIEMTHANG'", CommandType.Text,
                        ("@hl", r.HieuLucTu!.Value.Date), ("@js", r.ThamSoJson), ("@gc", r.GhiChu), ("@id", r.Id));
                    return Ok(new { Id = r.Id, Moi = false });
                }
                var id = Guid.NewGuid();
                Goi(@"INSERT INTO dbo.HR_DANHGIA_CAUHINH (Id, Ma, Ten, PhienBan, HieuLucTu, ThamSoJson, GhiChu, IsActived, IsDeleted, NgayTao, NguoiTao)
                      VALUES (@id, 'DIEMTHANG', N'Thang điểm đánh giá tháng & điểm tích luỹ', ISNULL((SELECT MAX(PhienBan) FROM dbo.HR_DANHGIA_CAUHINH WHERE Ma = 'DIEMTHANG'), 0) + 1, @hl, @js, @gc, 1, 0, GETDATE(), @u)", CommandType.Text,
                    ("@id", id), ("@hl", r.HieuLucTu!.Value.Date), ("@js", r.ThamSoJson), ("@gc", r.GhiChu), ("@u", Nguoi));
                return Ok(new { Id = id, Moi = true });
            }
            catch (JsonException) { return new() { Error = true, Message = "Nội dung thang điểm không phải JSON hợp lệ." }; }
            catch (Exception ex) { return Loi(ex); }
        }

        // 12/12/2026 đợt 6: chia quỹ thưởng năm theo công thức CHIA_THUONGNAM hiệu lực ngày 31/12 (theo cấp: dự án → loại → phòng ban → hệ thống).
        // Mọi quỹ đều dùng bản mặc định → (null, null): SP chia như cũ, không đổi một đồng. Năm đã chốt → SP đọc số đã chốt, không tính.
        // Biến đầu vào mỗi người × quỹ: DiemTichLuy, SoGio (giờ công trong dự án / cả năm khi chia chung), DiemKPI (điểm tháng bình quân năm), Quy.
        private static bool CongThucMacDinh(ThuongCongThucDung c)
            => string.Equals((c.BieuThuc ?? "").Replace(" ", ""), "DiemTichLuy", StringComparison.OrdinalIgnoreCase) && c.CachChia == "TRONGSO"
               && c.LamTron == 0 && !c.DonLe && c.LamTronTyLe == 6;
        private (string? Json, object? CongThuc) ChiaTheoCongThuc(int nam, string laiLoJson)
        {
            if (Doc("SELECT 1 x FROM dbo.HR_THUONGNAM_QUY WHERE Nam = @n AND TrangThai = 1", ("@n", nam)).Count > 0) return (null, null);
            var cuoi = new DateTime(nam, 12, 31);
            var tcs = new ThuongCauHinhService(_enc, _config, _ctx);
            var quy = Goi("dbo.sp_THUONGNAM_Tinh", CommandType.StoredProcedure, ("@iNam", nam), ("@iLaiLoJson", laiLoJson), ("@iGhi", false), ("@iUserName", Nguoi), ("@iChot", false))
                      .ElementAtOrDefault(1) ?? new();
            if (quy.Count == 0) return (null, null);
            var cts = quy.Select(q => (Q: q, Ct: tcs.LayCongThuc("CHIA_THUONGNAM", cuoi, q["DuAnId"] as Guid?))).ToList();
            if (cts.All(x => x.Ct == null || CongThucMacDinh(x.Ct))) return (null, null);
            if (cts.Any(x => x.Ct == null)) throw new Exception("Thiếu công thức CHIA_THUONGNAM hiệu lực cho một quỹ — không chia theo công thức mới được.");
            // cùng tập người với SP: HR_DIEMTHANG_DUAN cả năm, bỏ tài khoản đã khoá
            var dd = Doc(@"SELECT d.TaiKhoanId, x.DuAnId, SUM(x.DiemTichLuy) Diem, SUM(ISNULL(x.GioCong, 0)) Gio
                           FROM dbo.HR_DIEMTHANG_DUAN x JOIN dbo.HR_DIEMTHANG d ON d.Id = x.DiemThangId JOIN dbo.TAIKHOAN t ON t.Id = d.TaiKhoanId
                           WHERE d.Nam = @n AND ISNULL(t.IsActived, 1) = 1 GROUP BY d.TaiKhoanId, x.DuAnId", ("@n", nam));
            var kpi = Doc("SELECT TaiKhoanId, AVG(CAST(Diem AS decimal(9,2))) Diem FROM dbo.HR_DIEMTHANG WHERE Nam = @n GROUP BY TaiKhoanId", ("@n", nam))
                      .ToDictionary(x => (Guid)x["TaiKhoanId"]!, x => x["Diem"] == null ? 0m : Convert.ToDecimal(x["Diem"]));
            decimal D(object? v) => v == null || v is DBNull ? 0m : Convert.ToDecimal(v, CultureInfo.InvariantCulture);
            var chia = new List<object>(); var dung = new List<object>(); var daThem = new HashSet<Guid>();
            foreach (var (q, ct) in cts)
            {
                var duAn = q["DuAnId"] as Guid?; var tienQuy = D(q["SoTienQuy"]);
                var nguoi = dd.Where(x => duAn == null || (x["DuAnId"] as Guid?) == duAn)
                              .GroupBy(x => (Guid)x["TaiKhoanId"]!)
                              .Select(g => new ThuongNguoiVao
                              {
                                  Ma = g.Key.ToString(),
                                  Bien = new(StringComparer.OrdinalIgnoreCase) { ["DiemTichLuy"] = g.Sum(x => D(x["Diem"])), ["SoGio"] = g.Sum(x => D(x["Gio"])), ["DiemKPI"] = kpi.TryGetValue(g.Key, out var k) ? k : 0m }
                              }).ToList();
                if (nguoi.Count == 0) continue;
                var kq = tcs.Tinh(new YeuCauTinhThuong { Ma = "CHIA_THUONGNAM", Ngay = cuoi, DuAnId = duAn, Quy = tienQuy, Nguoi = nguoi });
                chia.AddRange(kq.Nguoi.Select(x => (object)new { DuAnId = duAn, TaiKhoanId = Guid.Parse(x.Ma), TyLe = Math.Round(x.TyLe ?? 0m, 6), x.SoTien }));
                if (daThem.Add(ct!.Id ?? Guid.Empty)) dung.Add(new { ct.Id, ct.Ma, ct.Nguon, ct.PhienBan, ct.BieuThuc, ct.CachChia });
            }
            return (JsonSerializer.Serialize(chia), dung);
        }

        // Thưởng cuối năm: lãi dự án cả năm từ P&L (sp_DUAN_LaiLo_GetList) → sp_THUONGNAM_Tinh (xem trước / lưu / chốt)
        public BaseResponse<object> ThuongNam(DiemThangRequest r)
        {
            try
            {
                var (me, _) = Toi(); var nam = r.Nam ?? DateTime.Today.Year;
                if ((r.Ghi || r.Chot) ? !XemTien() : !XemTienChiDoc())
                {
                    // CÔNG KHAI: điểm tích luỹ KPI cả năm của mọi người — không có tiền
                    Can(!(r.Ghi || r.Chot), "Chỉ ceo hoặc người được phân quyền Duyệt «Điểm đánh giá & KPI» xem / tính / chốt tiền thưởng cuối năm.");
                    var ds = Doc(@"SELECT d.TaiKhoanId, t.UserName, LTRIM(RTRIM(ISNULL(t.HoLot, '') + N' ' + ISNULL(t.Ten, ''))) HoTen, pb.TenGoi PhongBan,
                                          SUM(ISNULL(d.DiemTichLuy, 0)) DiemTichLuy, COUNT(*) SoThang, CAST(AVG(CAST(d.Diem AS decimal(9,2))) AS decimal(9,1)) DiemTB,
                                          RANK() OVER (ORDER BY SUM(ISNULL(d.DiemTichLuy, 0)) DESC) XepHang, MAX(CASE WHEN d.TaiKhoanId = @me THEN 1 ELSE 0 END) LaToi
                                   FROM dbo.HR_DIEMTHANG d JOIN dbo.TAIKHOAN t ON t.Id = d.TaiKhoanId LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = t.PhongBanId
                                   WHERE d.Nam = @n AND ISNULL(t.IsDeleted, 0) = 0
                                   GROUP BY d.TaiKhoanId, t.UserName, t.HoLot, t.Ten, pb.TenGoi ORDER BY DiemTichLuy DESC, HoTen", ("@n", nam), ("@me", me));
                    return Ok(new { Nam = nam, XemTien = false, Nguoi = ds });
                }
                var ll = Goi("dbo.sp_DUAN_LaiLo_GetList", CommandType.StoredProcedure, ("@iTuNgay", new DateTime(nam, 1, 1)), ("@iDenNgay", new DateTime(nam, 12, 31)), ("@iDuAnId", null),
                    ("@iTaiKhoanId", me), ("@iChiDuAnDuocPhanCong", false), ("@iMucXem", null)).FirstOrDefault() ?? new();
                var js = JsonSerializer.Serialize(ll.Where(x => x["DuAnId"] is Guid).Select(x => new { DuAnId = (Guid)x["DuAnId"]!, LaiLo = x["LaiLo"] == null ? 0m : Convert.ToDecimal(x["LaiLo"], CultureInfo.InvariantCulture) }));
                // 12/12/2026 đợt 6 cấu hình thưởng động: ceo đã duyệt công thức chia quỹ mới (khác bản mặc định DiemTichLuy · TRONGSO) → chia bằng bộ tính C#
                // rồi gửi kết quả từng người cho SP (@iChiaJson; SP kiểm phủ đủ người, không âm, không vượt quỹ). Không có công thức mới = chia như cũ.
                var (chia, ctMoi) = ChiaTheoCongThuc(nam, js);
                // chỉ gửi @iChiaJson khi có công thức mới — BE deploy trước SQL đợt 6 vẫn chạy như cũ
                var ts = new List<(string, object?)> { ("@iNam", nam), ("@iLaiLoJson", js), ("@iGhi", r.Ghi || r.Chot), ("@iUserName", Nguoi), ("@iChot", r.Chot) };
                if (chia != null) ts.Add(("@iChiaJson", chia));
                var kq = Goi("dbo.sp_THUONGNAM_Tinh", CommandType.StoredProcedure, ts.ToArray());
                var daChot = Doc("SELECT TOP 1 NguoiChot, NgayChot FROM dbo.HR_THUONGNAM_QUY WHERE Nam = @n AND TrangThai = 1", ("@n", nam)).FirstOrDefault();
                return Ok(new { Nam = nam, XemTien = true, CoGhi = XemTien(), CongThucChia = ctMoi, Nguoi = kq.ElementAtOrDefault(0), Quy = kq.ElementAtOrDefault(1), DaChot = daChot, TruyThuCho = kq.ElementAtOrDefault(2)?.FirstOrDefault() });   // 10/12: truy thu chưa ceo duyệt
            }
            catch (Exception ex) { return Loi(ex); }
        }

        // Lãnh đạo phòng điều chỉnh số liệu đánh giá (đánh dấu, phục hồi được) — Loai: SUA · PHUCHOI · DS
        public BaseResponse<object> DieuChinh(DiemThangRequest r)
        {
            try
            {
                var (me, xem) = Toi(); var (nam, thang) = Ky(r); var hd = (r.Loai ?? "DS").Trim().ToUpperInvariant();
                Can(hd is "SUA" or "PHUCHOI" or "DS", "Thao tác không hợp lệ.");
                var kq = Goi("dbo.sp_DIEMTHANG_DieuChinh", CommandType.StoredProcedure, ("@iUserNameId", me), ("@iXemTatCa", xem), ("@iHanhDong", hd),
                    ("@iTaiKhoanId", r.TaiKhoanId), ("@iNam", nam), ("@iThang", thang), ("@iTruong", r.Truong), ("@iGiaTri", r.GiaTri), ("@iLyDo", r.GhiChu), ("@iDieuChinhId", hd == "PHUCHOI" ? r.Id : null));
                var ls = kq.LastOrDefault() ?? new();
                var d = r.TaiKhoanId.HasValue ? Doc("SELECT Diem, XepLoai, GioCong, DiemTichLuy, ChiTietJson FROM dbo.HR_DIEMTHANG WHERE TaiKhoanId = @t AND Nam = @n AND Thang = @th", ("@t", r.TaiKhoanId), ("@n", nam), ("@th", thang)).FirstOrDefault() : null;
                if (d != null) MoJson(new[] { d }, "ChiTietJson");
                return Ok(new { LichSu = ls, DiemThang = d });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        // Tỷ lệ trích quỹ riêng của dự án (DUAN_QUYTHUONG_CAUHINH, theo ngày hiệu lực); không có thì dùng mặc định của thang điểm
        // 03/12/2026: so sánh điểm tháng / tích luỹ năm của mọi người được trả lương (NV + CTV) — chỉ đọc (sp_DIEMTHANG_SoSanh, tính xem trước không ghi)
        public BaseResponse<object> SoSanh(DiemThangRequest r)
        {
            try
            {
                var a = Goi("dbo.sp_DIEMTHANG_SoSanh", CommandType.StoredProcedure, ("@iUserName", Nguoi), ("@iNam", r.Nam), ("@iThang", r.Thang));
                return Ok(new { Dong = a.ElementAtOrDefault(0) ?? new(), Ky = a.ElementAtOrDefault(1)?.FirstOrDefault() });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        // 10/12/2026: tab «Toàn công ty» — theo tháng / phòng ban / tiêu chí cộng-trừ (+ người theo tiêu chí); chỉ ceo / quản trị (như Tính lại / Chốt tháng)
        // 11/12/2026 (chủ dự án «tất cả điểm trừ đều nêu lý do cho mọi người»): việc / ngày / dự án gây ra từng khoản trừ — dbo.sp_DIEMTHANG_LyDoTru
        // (DOCUMENTS/NhanSu/Luong/diemthang_lydo_tru_11-12.sql); quyền xem kiểm trong SP: chính mình, cấp trên, ceo / quản trị, Sửa-Duyệt «Điểm đánh giá & KPI»
        public BaseResponse<object> LyDoTru(DiemThangRequest r)
        {
            try
            {
                var (nam, thang) = Ky(r);
                var j = Goi("dbo.sp_DIEMTHANG_LyDoTru", CommandType.StoredProcedure, ("@iNguoi", Nguoi), ("@iNam", nam), ("@iThang", thang), ("@iTaiKhoanId", r.TaiKhoanId)).FirstOrDefault()?.FirstOrDefault()?["Json"] as string;
                return Ok(string.IsNullOrEmpty(j) ? null : JsonDocument.Parse(j).RootElement.Clone());
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> TongCongTy(DiemThangRequest r)
        {
            try
            {
                var (_, xem) = Toi(); Can(xem, "Chỉ ban giám đốc / quản trị xem tổng hợp toàn công ty.");
                var nam = r.Nam ?? DateTime.Today.Year; int? thang = r.Thang is >= 1 and <= 12 ? r.Thang : null;
                var a = Goi("dbo.sp_DIEMTHANG_TongCongTy", CommandType.StoredProcedure, ("@iNam", nam), ("@iThang", thang));
                return Ok(new { Nam = nam, Thang = thang, TheoThang = a.ElementAtOrDefault(0) ?? new(), PhongBan = a.ElementAtOrDefault(1) ?? new(), TieuChi = a.ElementAtOrDefault(2) ?? new(), Nguoi = a.ElementAtOrDefault(3) ?? new() });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> TyLeTrichLuu(DiemThangRequest r)
        {
            try
            {
                Toi(); Can(XemTien(), "Chỉ ceo hoặc người được phân quyền Duyệt «Điểm đánh giá & KPI» đặt tỷ lệ trích quỹ.");
                Can(r.DuAnId.HasValue, "Chọn dự án."); Can(r.TyLe is >= 0 and <= 100, "Tỷ lệ trích từ 0 đến 100%.");
                Goi(@"INSERT INTO dbo.DUAN_QUYTHUONG_CAUHINH (Id, DuAnId, CauHinhMa, TyLeTrichRieng, HieuLucTu, GhiChu, IsDeleted, NgayTao, NguoiTao)
                      VALUES (NEWID(), @da, 'DIEMTHANG', @tl, @hl, @gc, 0, GETDATE(), @u)", CommandType.Text,
                    ("@da", r.DuAnId), ("@tl", r.TyLe), ("@hl", (r.HieuLucTu ?? new DateTime(DateTime.Today.Year, 1, 1)).Date), ("@gc", r.GhiChu), ("@u", Nguoi));
                return Ok(new { Ok = true });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        /// <summary>08/12/2026 — «Thưởng của tôi»: các phiếu chi thưởng đã công khai đến chính nhân viên (TrangThaiCK=2). Mọi người xem được của mình.</summary>
        public BaseResponse<object> ChiThuongCuaToi(DiemThangRequest r)
        {
            try
            {
                var (me, _) = Toi();
                var ds = Goi("dbo.sp_DUAN_ChiThuong_CuaToi", CommandType.StoredProcedure, ("@iTaiKhoanId", me)).FirstOrDefault() ?? new();
                return Ok(new { Dong = ds });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        /// <summary>08/12/2026 — «Thưởng nhân viên của tôi»: người quản lý theo dõi thưởng của cấp dưới (đã công khai nội bộ, TrangThaiCK≥1).</summary>
        public BaseResponse<object> ChiThuongCuaNhanVienToi(DiemThangRequest r)
        {
            try
            {
                var (me, _) = Toi();
                var ds = Goi("dbo.sp_DUAN_ChiThuong_CuaNhanVienToi", CommandType.StoredProcedure, ("@iQuanLyId", me)).FirstOrDefault() ?? new();
                return Ok(new { Dong = ds });
            }
            catch (Exception ex) { return Loi(ex); }
        }
    }
}
