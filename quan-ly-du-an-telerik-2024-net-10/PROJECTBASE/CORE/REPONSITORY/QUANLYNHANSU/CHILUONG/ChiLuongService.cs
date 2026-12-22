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
using System.Text;
using System.Text.Json;
using System.Text.RegularExpressions;

namespace REPONSITORY.QUANLYNHANSU.CHILUONG
{
    // ===== CHI LƯƠNG THÁNG (30/11/2026) =====
    // Kế toán nhập file chuyển khoản lương của ngân hàng → hệ thống tự khớp người (số tài khoản → mã NS → họ tên không dấu)
    // → HR_TRALUONG_THANG (danh sách người được trả lương, dùng cho thống kê giờ công). HR xử lý dòng chưa khớp, xem cảnh báo,
    // áp dụng gợi ý sửa hồ sơ (có nhật ký HR_NHANSU_DONGBO_LOG), khoá tháng. SQL: DOCUMENTS/NhanSu/HR_CHILUONG_THANG.sql.
    // Quyền: dữ liệu lương nhạy cảm → chỉ ceo hoặc vai trò Quản trị.
    // 01/12/2026: đổi tên (trước: ChiLuongRequest) — trùng tên lớp MODELS...PAYROLL.Requests.ChiLuongRequest làm Swagger lỗi 500 (schemaId)
    public class ChiLuongLoRequest
    {
        public int? Nam { get; set; }
        public int? Thang { get; set; }
        public string? TenFile { get; set; }
        public List<ChiLuongDong>? Dong { get; set; }
        public Guid? Id { get; set; }
        public Guid? NhanSuId { get; set; }
        public bool BoQua { get; set; }
        public bool Khoa { get; set; }
        public string? Truong { get; set; }
        public string? GiaTri { get; set; }
        public string? Nguon { get; set; }
    }
    public class ChiLuongDong
    {
        public int? Dong { get; set; }
        public string? HoTen { get; set; }
        public string? SoTaiKhoan { get; set; }
        public decimal? SoTien { get; set; }
        public string? NoiDung { get; set; }
    }

    public interface IChiLuongService
    {
        BaseResponse<object> DanhSach(ChiLuongLoRequest r);
        BaseResponse<object> NhanSu(ChiLuongLoRequest r);
        BaseResponse<object> Nhap(ChiLuongLoRequest r);
        BaseResponse<object> Gan(ChiLuongLoRequest r);
        BaseResponse<object> XoaLo(ChiLuongLoRequest r);
        BaseResponse<object> Khoa(ChiLuongLoRequest r);
        BaseResponse<object> CanhBao(ChiLuongLoRequest r);
        BaseResponse<object> ApDung(ChiLuongLoRequest r);
    }

    [RegisterClassAsTransient]
    public class ChiLuongService : IChiLuongService
    {
        private static readonly Guid VAITRO_QUANTRI = Guid.Parse("F8ED5B61-4E04-4AE5-B84D-B21C42D4F7B3");
        private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config; private readonly IHttpContextAccessor _ctx;
        public ChiLuongService(IEncryptDecrypt enc, IConfiguration config, IHttpContextAccessor ctx) { _enc = enc; _config = config; _ctx = ctx; }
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
        #endregion

        private void Quyen()
        {
            var u = Doc("SELECT TOP 1 VaiTroId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted,0) = 0", ("@u", Nguoi)).FirstOrDefault();
            Can(u != null, "Không xác định được tài khoản.");
            Can(string.Equals(Nguoi, "ceo", StringComparison.OrdinalIgnoreCase) || (u!["VaiTroId"] is Guid v && v == VAITRO_QUANTRI), "Chỉ ceo hoặc quản trị được xem/nhập dữ liệu chi lương.");
        }
        private static (int Nam, int Thang) Ky(ChiLuongLoRequest r)
        {
            var n = DateTime.Today.AddMonths(-1);
            var nam = r.Nam ?? n.Year; var thang = r.Thang ?? n.Month;
            Can(nam >= 2000 && nam <= 2100 && thang >= 1 && thang <= 12, "Kỳ không hợp lệ.");
            return (nam, thang);
        }

        // Họ tên → khoá so khớp: bỏ dấu (đ→d), chữ thường, gộp khoảng trắng
        public static string KhoaTen(string? s)
        {
            if (string.IsNullOrWhiteSpace(s)) return "";
            var t = s.Replace('đ', 'd').Replace('Đ', 'D').Normalize(NormalizationForm.FormD);
            var sb = new StringBuilder(t.Length);
            foreach (var ch in t) if (CharUnicodeInfo.GetUnicodeCategory(ch) != UnicodeCategory.NonSpacingMark) sb.Append(ch);
            return Regex.Replace(sb.ToString().ToLowerInvariant(), @"\s+", " ").Trim();
        }
        private static string So(string? s) => Regex.Replace(s ?? "", @"\D", "");

        public BaseResponse<object> DanhSach(ChiLuongLoRequest r)
        {
            try
            {
                Quyen(); var (nam, thang) = Ky(r);
                var kq = Goi("dbo.sp_CL_DanhSach", CommandType.StoredProcedure, ("@iNam", nam), ("@iThang", thang));
                return Ok(new { Nam = nam, Thang = thang, Dong = kq.ElementAtOrDefault(0), TomTat = kq.ElementAtOrDefault(1)?.FirstOrDefault(), Files = kq.ElementAtOrDefault(2) });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> NhanSu(ChiLuongLoRequest r)
        {
            try
            {
                Quyen();
                return Ok(Doc(@"SELECT Id, HoTen, MaNhanSu, LoaiNhanVienId, IsActived FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted,0) = 0 ORDER BY HoTen"));
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> Nhap(ChiLuongLoRequest r)
        {
            try
            {
                Quyen(); var (nam, thang) = Ky(r);
                var dong = (r.Dong ?? new()).Where(d => !string.IsNullOrWhiteSpace(d.HoTen) || !string.IsNullOrWhiteSpace(d.SoTaiKhoan)).ToList();
                Can(dong.Count > 0, "File không có dòng chuyển khoản nào.");
                Can(dong.Count <= 2000, "File quá lớn (tối đa 2.000 dòng).");
                var tenFile = (r.TenFile ?? "").Trim(); Can(tenFile.Length > 0, "Thiếu tên file."); if (tenFile.Length > 300) tenFile = tenFile[..300];

                // Nguồn so khớp
                var ns = Doc("SELECT Id, HoTen, SoTaiKhoan, MaNhanSu FROM dbo.THONGTINNHANSU WHERE ISNULL(IsDeleted,0) = 0");
                var tk = Doc("SELECT LOWER(UserName) U, NhanSuId FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted,0) = 0 AND NhanSuId IS NOT NULL");
                var coTk = tk.Select(x => (Guid)x["NhanSuId"]!).ToHashSet();
                var theoStk = ns.Where(x => So(x["SoTaiKhoan"] as string).Length >= 6).GroupBy(x => So(x["SoTaiKhoan"] as string)).ToDictionary(g => g.Key, g => g.Select(x => (Guid)x["Id"]!).ToList());
                var theoTen = ns.GroupBy(x => KhoaTen(x["HoTen"] as string)).ToDictionary(g => g.Key, g => g.Select(x => (Guid)x["Id"]!).ToList());
                var theoMa = ns.Where(x => !string.IsNullOrWhiteSpace(x["MaNhanSu"] as string)).GroupBy(x => ((string)x["MaNhanSu"]!).Trim().ToLowerInvariant()).ToDictionary(g => g.Key, g => g.Select(x => (Guid)x["Id"]!).ToList());
                var theoUser = tk.GroupBy(x => (string)x["U"]!).ToDictionary(g => g.Key, g => g.Select(x => (Guid)x["NhanSuId"]!).Distinct().ToList());
                Guid? Mot(List<Guid>? ds) { if (ds == null || ds.Count == 0) return null; if (ds.Count == 1) return ds[0]; var c = ds.Where(coTk.Contains).ToList(); return c.Count == 1 ? c[0] : null; }

                var vao = new List<object>(); int i = 0;
                foreach (var d in dong)
                {
                    i++;
                    Guid? id = null; string? cach = null;
                    var stk = So(d.SoTaiKhoan);
                    if (stk.Length >= 6 && theoStk.TryGetValue(stk, out var a)) { id = Mot(a); cach = "stk"; }
                    var khoa = KhoaTen(d.HoTen);
                    // Tên trong file chuyển khoản đôi khi kèm ghi chú ("Lê Quang Hải - 50tr") → thử phần trước dấu gạch
                    if (id == null && khoa.Length > 0)
                    {
                        if (theoTen.TryGetValue(khoa, out var b)) { id = Mot(b); cach = "ten"; }
                        else { var p = KhoaTen(Regex.Split(d.HoTen ?? "", @"\s[-–(]")[0]); if (p != khoa && theoTen.TryGetValue(p, out var b2)) { id = Mot(b2); cach = "ten"; } }
                    }
                    if (id == null && khoa.Length > 0 && !khoa.Contains(' '))
                    {
                        if (theoMa.TryGetValue(khoa, out var m)) { id = Mot(m); cach = "ma"; }
                        else if (theoUser.TryGetValue(khoa, out var u)) { id = Mot(u); cach = "user"; }
                    }
                    vao.Add(new { Dong = d.Dong ?? i, HoTen = d.HoTen?.Trim(), SoTaiKhoan = stk.Length > 0 ? stk : null, d.SoTien, NoiDung = d.NoiDung?.Trim(), NhanSuId = id, CachKhop = id == null ? null : cach });
                }
                var kq = Goi("dbo.sp_CL_Nhap", CommandType.StoredProcedure, ("@iNam", nam), ("@iThang", thang), ("@iTenFile", tenFile),
                    ("@iJson", JsonSerializer.Serialize(vao)), ("@iNguoi", Nguoi)).FirstOrDefault()?.FirstOrDefault();
                return Ok(kq);
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> Gan(ChiLuongLoRequest r)
        {
            try
            {
                Quyen(); Can(r.Id.HasValue, "Thiếu dòng.");
                Goi("dbo.sp_CL_Gan", CommandType.StoredProcedure, ("@iId", r.Id), ("@iNhanSuId", r.BoQua ? null : r.NhanSuId), ("@iBoQua", r.BoQua), ("@iNguoi", Nguoi));
                return Ok(true);
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> XoaLo(ChiLuongLoRequest r)
        {
            try
            {
                Quyen(); var (nam, thang) = Ky(r); Can(!string.IsNullOrWhiteSpace(r.TenFile), "Thiếu tên file.");
                Goi("dbo.sp_CL_XoaLo", CommandType.StoredProcedure, ("@iNam", nam), ("@iThang", thang), ("@iTenFile", r.TenFile), ("@iNguoi", Nguoi));
                return Ok(true);
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> Khoa(ChiLuongLoRequest r)
        {
            try
            {
                Quyen(); var (nam, thang) = Ky(r);
                Goi("dbo.sp_CL_Khoa", CommandType.StoredProcedure, ("@iNam", nam), ("@iThang", thang), ("@iKhoa", r.Khoa), ("@iNguoi", Nguoi));
                return Ok(true);
            }
            catch (Exception ex) { return Loi(ex); }
        }

        // Cảnh báo của tháng: không tự sửa, chỉ gợi ý
        public BaseResponse<object> CanhBao(ChiLuongLoRequest r)
        {
            try
            {
                Quyen(); var (nam, thang) = Ky(r);
                var daTra = Doc("SELECT NhanSuId, Loai FROM dbo.HR_TRALUONG_THANG WHERE IsDeleted = 0 AND Nam = @n AND Thang = @t", ("@n", nam), ("@t", thang));
                var tra = daTra.Select(x => (Guid)x["NhanSuId"]!).ToHashSet();
                var sql = Goi("dbo.sp_CL_CanhBao", CommandType.StoredProcedure, ("@iNam", nam), ("@iThang", thang));
                var ten = Doc("SELECT Id, HoTen, MaNhanSu FROM dbo.THONGTINNHANSU").ToDictionary(x => (Guid)x["Id"]!, x => x);

                // (1) Có giờ công trong tháng nhưng không có khoản chi
                var gioKhongChi = new List<object>();
                if (tra.Count > 0)
                {
                    try
                    {
                        var tu = new DateTime(nam, thang, 1); var den = tu.AddMonths(1).AddDays(-1); if (den > DateTime.Today) den = DateTime.Today;
                        var gio = Goi("dbo.sp_ThongKe_SoGioCongNhanVien", CommandType.StoredProcedure, ("@iTuNgay", tu), ("@iDenNgay", den), ("@iDonViId", null), ("@iPhongBanId", null)).FirstOrDefault() ?? new();
                        var u2n = Doc("SELECT LOWER(UserName) U, NhanSuId FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted,0) = 0 AND NhanSuId IS NOT NULL")
                            .GroupBy(x => (string)x["U"]!).ToDictionary(g => g.Key, g => (Guid)g.First()["NhanSuId"]!);
                        foreach (var g in gio)
                        {
                            var so = Convert.ToDecimal(g.GetValueOrDefault("SoGioCong") ?? 0m);
                            var u = (g.GetValueOrDefault("UserName") as string ?? "").Trim().ToLowerInvariant();
                            if (so <= 0 || u.Length == 0) continue;
                            if (!u2n.TryGetValue(u, out var nid) || !tra.Contains(nid))
                                gioKhongChi.Add(new { NhanSuId = u2n.TryGetValue(u, out var x) ? x : (Guid?)null, HoTen = g.GetValueOrDefault("HoTen"), UserName = u, SoGioCong = Math.Round(so, 1) });
                        }
                    }
                    catch { /* không có SP giờ công: bỏ qua cảnh báo này */ }
                }

                // (2) Roster bảng lương (point-in-time) lệch với danh sách nhân viên đã chi
                var rosterThieu = new List<object>(); var rosterDu = new List<object>(); int? soRoster = null;
                if (tra.Count > 0)
                {
                    try
                    {
                        using var cn = Mo(); using var cmd = new SqlCommand("dbo.sp_HR_BangLuong_GetListPaging", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 300 };
                        cmd.Parameters.AddWithValue("@iNam", nam); cmd.Parameters.AddWithValue("@iThang", thang);
                        cmd.Parameters.AddWithValue("@iPhongBanId", DBNull.Value); cmd.Parameters.AddWithValue("@iChinhSachNgayCongId", DBNull.Value);
                        cmd.Parameters.AddWithValue("@iKeyword", DBNull.Value); cmd.Parameters.AddWithValue("@iPageIndex", 1); cmd.Parameters.AddWithValue("@iRowsPerPage", 5000);
                        cmd.Parameters.Add(new SqlParameter("@oTotalRow", SqlDbType.BigInt) { Direction = ParameterDirection.Output });
                        List<Dictionary<string, object?>> ro; using (var rd = cmd.ExecuteReader()) ro = DocRd(rd);
                        var roster = ro.Where(x => x.GetValueOrDefault("NhanSuId") is Guid).Select(x => (Guid)x["NhanSuId"]!).ToHashSet(); soRoster = roster.Count;
                        var nv = daTra.Where(x => (x["Loai"] as string) == "NV").Select(x => (Guid)x["NhanSuId"]!).ToHashSet();
                        foreach (var id in nv.Where(x => !roster.Contains(x))) rosterThieu.Add(new { NhanSuId = id, HoTen = ten.TryGetValue(id, out var t) ? t["HoTen"] : null });
                        foreach (var id in roster.Where(x => !tra.Contains(x))) rosterDu.Add(new { NhanSuId = id, HoTen = ten.TryGetValue(id, out var t) ? t["HoTen"] : null });
                    }
                    catch { }
                }

                return Ok(new
                {
                    Nam = nam, Thang = thang, CoDuLieu = tra.Count > 0,
                    NghiViec = sql.ElementAtOrDefault(0) ?? new(),
                    LechLoai = sql.ElementAtOrDefault(1) ?? new(),
                    GioKhongChi = gioKhongChi,
                    SoRoster = soRoster, RosterThieu = rosterThieu, RosterKhongChi = rosterDu
                });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> ApDung(ChiLuongLoRequest r)
        {
            try
            {
                Quyen(); Can(r.NhanSuId.HasValue, "Thiếu nhân sự.");
                Goi("dbo.sp_CL_ApDung", CommandType.StoredProcedure, ("@iNhanSuId", r.NhanSuId), ("@iTruong", r.Truong), ("@iGiaTri", r.GiaTri),
                    ("@iNguon", string.IsNullOrWhiteSpace(r.Nguon) ? "Màn Chi lương tháng" : r.Nguon), ("@iNguoi", Nguoi));
                return Ok(true);
            }
            catch (Exception ex) { return Loi(ex); }
        }
    }
}
