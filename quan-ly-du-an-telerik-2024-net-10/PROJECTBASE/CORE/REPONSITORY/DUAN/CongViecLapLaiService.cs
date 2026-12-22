using AutoDependencyRegistration.Attributes;
using ENCRYPT;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using MODELS;
using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Threading;
using System.Threading.Tasks;

namespace REPONSITORY.DUAN
{
    // ===== CÔNG VIỆC LẶP LẠI (01/12/2026) — như MISA AMIS Công việc, Base Wework, ClickUp «Recurring tasks», Jira recurring issues =====
    // Mẫu ở DUAN_CONGVIEC_LAPLAI (phase26). Khi tới ngày NgayKeTiep, job sinh 1 công việc vào DUAN_QUANLYCONGVIEC
    // (tên, dự án, người thực hiện, người kiểm tra, giờ dự kiến, hạn = ngày sinh + SoNgayHan), rồi dời NgayKeTiep sang kỳ sau.
    // Bỏ lỡ nhiều kỳ (máy chủ tắt) → chỉ sinh 1 việc cho kỳ gần nhất, không dồn hàng loạt.
    public class LapLaiRequest
    {
        public Guid? Id { get; set; }
        public string? TenCongViec { get; set; }
        public string? GhiChu { get; set; }
        public Guid? DuAnId { get; set; }
        public Guid? NguoiThucHienId { get; set; }
        public Guid? NguoiKiemTraId { get; set; }
        public decimal? GioCongDuKien { get; set; }
        public int? SoNgayHan { get; set; }
        public string? ChuKy { get; set; }          // N | T | M
        public int? BuocLap { get; set; }
        public string? NgayTrongTuan { get; set; }  // '1,3,5'
        public int? NgayTrongThang { get; set; }
        public DateTime? NgayBatDau { get; set; }
        public DateTime? NgayKetThuc { get; set; }
        public bool? IsActived { get; set; }
        public string? TuKhoa { get; set; }
        // 13/12/2026 P1-B việc thường kỳ: mã thư viện chuẩn + việc gốc + gợi ý
        public string? MauMa { get; set; }
        public Guid? CongViecGocId { get; set; }
        public Guid? CongViecId { get; set; }
        public string? Khoa { get; set; }
    }

    public interface ICongViecLapLaiService
    {
        BaseResponse<object> DanhSach(LapLaiRequest r);
        BaseResponse<object> DuAn(LapLaiRequest r);
        BaseResponse<object> Luu(LapLaiRequest r);
        BaseResponse<object> Xoa(LapLaiRequest r);
        BaseResponse<object> SinhNgay(LapLaiRequest r);
        BaseResponse<object> GoiY(LapLaiRequest r);
        BaseResponse<object> BoQua(LapLaiRequest r, bool bo);
        BaseResponse<object> TuViec(LapLaiRequest r);
        int SinhViecDenHan(string nguoi);
    }

    [RegisterClassAsTransient]
    public class CongViecLapLaiService : ICongViecLapLaiService
    {
        private readonly IHttpContextAccessor _ctx; private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config;
        public CongViecLapLaiService(IHttpContextAccessor ctx, IEncryptDecrypt enc, IConfiguration config) { _ctx = ctx; _enc = enc; _config = config; }
        private string Nguoi => (_ctx.HttpContext?.User?.Identity?.Name ?? "system").Trim();
        private bool LaQuanTri => global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.LaQuanTriHoacCeo(_ctx.HttpContext);   // 12/12/2026: trước Nguoi is "admin" or "ceo" — nay + người có «Toàn quyền như admin»
        private static BaseResponse<object> Ok(object? d) => new() { Data = d };
        private static BaseResponse<object> Loi(string m) => new() { Error = true, Message = m };
        private static BaseResponse<object> Loi(Exception ex) => new() { Error = true, Message = ex is SqlException s ? s.Errors.Cast<SqlError>().FirstOrDefault()?.Message ?? s.Message : ex.Message };
        private SqlConnection Mo() { var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext"))); cn.Open(); return cn; }
        private List<Dictionary<string, object?>> Doc(string sql, params (string, object?)[] p)
        {
            using var cn = Mo(); using var cmd = new SqlCommand(sql, cn) { CommandTimeout = 60 };
            foreach (var (t, g) in p) cmd.Parameters.AddWithValue(t, g ?? DBNull.Value);
            using var rd = cmd.ExecuteReader(); var l = new List<Dictionary<string, object?>>();
            while (rd.Read()) { var d = new Dictionary<string, object?>(StringComparer.OrdinalIgnoreCase); for (int i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i); l.Add(d); }
            return l;
        }
        private int Ghi(string sql, params (string, object?)[] p)
        {
            using var cn = Mo(); using var cmd = new SqlCommand(sql, cn) { CommandTimeout = 60 };
            foreach (var (t, g) in p) cmd.Parameters.AddWithValue(t, g ?? DBNull.Value);
            return cmd.ExecuteNonQuery();
        }
        private static string? Cat(string? s, int n) { s = s?.Trim(); return string.IsNullOrEmpty(s) ? null : (s.Length > n ? s[..n] : s); }

        // ---------- tính ngày kế tiếp ----------
        private static int ThuTrongTuan(DateTime d) => d.DayOfWeek == DayOfWeek.Sunday ? 7 : (int)d.DayOfWeek;   // 1 = Thứ 2 … 7 = CN
        private static HashSet<int> DsThu(string? s) => new((s ?? "").Split(',', StringSplitOptions.RemoveEmptyEntries).Select(x => int.TryParse(x.Trim(), out var v) ? v : 0).Where(v => v >= 1 && v <= 7));
        private static DateTime NgayThang(int nam, int thang, int ngay) => new(nam, thang, Math.Min(Math.Max(ngay, 1), DateTime.DaysInMonth(nam, thang)));
        // Ngày hợp lệ đầu tiên >= tu (tu thuộc kỳ hợp lệ theo mốc batDau)
        public static DateTime DauTien(string chuKy, int buoc, string? thu, int? ngayThang, DateTime batDau, DateTime tu)
        {
            buoc = Math.Max(1, buoc); tu = tu.Date; batDau = batDau.Date;
            switch (chuKy)
            {
                case "T":
                    var ds = DsThu(thu); if (ds.Count == 0) ds.Add(ThuTrongTuan(batDau));
                    var dauTuan = batDau.AddDays(1 - ThuTrongTuan(batDau));
                    for (var d = tu; d < tu.AddDays(7 * buoc + 7); d = d.AddDays(1))
                        if (ds.Contains(ThuTrongTuan(d)) && ((int)((d - dauTuan).TotalDays / 7)) % buoc == 0) return d;
                    return tu.AddDays(7 * buoc);
                case "M":
                    var ng = ngayThang ?? batDau.Day;
                    for (int k = 0; k < 400; k += buoc)
                    {
                        var m = new DateTime(batDau.Year, batDau.Month, 1).AddMonths(k);
                        var d = NgayThang(m.Year, m.Month, ng);
                        if (d >= tu) return d;
                    }
                    return tu;
                default:
                    var lech = (int)(tu - batDau).TotalDays; if (lech <= 0) return batDau;
                    return batDau.AddDays((int)Math.Ceiling(lech / (double)buoc) * buoc);
            }
        }

        public BaseResponse<object> DanhSach(LapLaiRequest r)
        {
            try
            {
                var k = "%" + (r.TuKhoa ?? "").Trim() + "%";
                return Ok(Doc(@"SELECT l.Id, l.TenCongViec, l.GhiChu, l.DuAnId, da.MaDuAn, da.TenDuAn, l.NguoiThucHienId, LTRIM(ISNULL(th.HoLot,'') + ' ' + ISNULL(th.Ten,'')) AS NguoiThucHien,
                        l.NguoiKiemTraId, LTRIM(ISNULL(kt.HoLot,'') + ' ' + ISNULL(kt.Ten,'')) AS NguoiKiemTra, l.GioCongDuKien, l.SoNgayHan, l.ChuKy, l.BuocLap, l.NgayTrongTuan,
                        l.NgayTrongThang, l.NgayBatDau, l.NgayKetThuc, l.NgayKeTiep, l.LanSinhCuoi, l.SoLanDaSinh, l.IsActived, l.NguoiTao, l.MauMa, mu.TenGoi AS TenMau, mu.GioChuan, l.CongViecGocId
                    FROM dbo.DUAN_CONGVIEC_LAPLAI l JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = l.DuAnId
                    LEFT JOIN dbo.TAIKHOAN th ON th.Id = l.NguoiThucHienId LEFT JOIN dbo.TAIKHOAN kt ON kt.Id = l.NguoiKiemTraId
                    LEFT JOIN dbo.DUAN_CONGVIEC_MAU mu ON mu.Ma = l.MauMa
                    WHERE l.IsDeleted = 0 AND (@k = '%%' OR l.TenCongViec LIKE @k OR da.TenDuAn LIKE @k OR da.MaDuAn LIKE @k)
                    ORDER BY l.IsActived DESC, l.NgayKeTiep", ("@k", k)));
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> DuAn(LapLaiRequest r)
        {
            try
            {
                return Ok(Doc(@"SELECT TOP 50 Id, MaDuAn, TenDuAn FROM dbo.DUAN_QUANLYDUAN WHERE ISNULL(IsDeleted,0) = 0 AND (MaDuAn LIKE @k OR TenDuAn LIKE @k) ORDER BY NgayTao DESC",
                    ("@k", "%" + (r.TuKhoa ?? "").Trim() + "%")));
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> Luu(LapLaiRequest r)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(r.TenCongViec)) return Loi("Nhập tên công việc.");
                if (r.DuAnId == null) return Loi("Chọn dự án.");
                if (r.NgayBatDau == null) return Loi("Nhập ngày bắt đầu.");
                var ck = (r.ChuKy ?? "T").Trim().ToUpperInvariant(); if (ck != "N" && ck != "T" && ck != "M") return Loi("Chu kỳ không hợp lệ.");
                var buoc = Math.Max(1, r.BuocLap ?? 1);
                if (ck == "T" && DsThu(r.NgayTrongTuan).Count == 0) return Loi("Chọn ít nhất một thứ trong tuần.");
                if (ck == "M" && (r.NgayTrongThang is < 1 or > 31)) return Loi("Ngày trong tháng phải từ 1 đến 31.");
                if (r.NgayKetThuc != null && r.NgayKetThuc < r.NgayBatDau) return Loi("Ngày kết thúc phải sau ngày bắt đầu.");
                var tu = r.NgayBatDau.Value.Date > DateTime.Today ? r.NgayBatDau.Value.Date : DateTime.Today;
                var keTiep = DauTien(ck, buoc, r.NgayTrongTuan, r.NgayTrongThang, r.NgayBatDau.Value, tu);
                var thu = ck == "T" ? string.Join(",", DsThu(r.NgayTrongTuan).OrderBy(x => x)) : null;
                // P1-B: mã thư viện chuẩn (mẫu đang dùng, không phải nhãn) — giờ dự kiến trống thì lấy giờ chuẩn
                var ma = Cat(r.MauMa, 60);
                if (ma != null)
                {
                    var mau = Doc("SELECT GioChuan FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = @m AND IsActived = 1 AND ChiNhan = 0", ("@m", ma)).FirstOrDefault();
                    if (mau == null) return Loi("Mã mẫu chuẩn không có hoặc đã ngừng dùng.");
                    if (r.GioCongDuKien == null && mau["GioChuan"] != null) r.GioCongDuKien = Convert.ToDecimal(mau["GioChuan"]);
                }
                var p = new (string, object?)[] { ("@ten", Cat(r.TenCongViec, 500)), ("@gc", r.GhiChu?.Trim()), ("@da", r.DuAnId), ("@th", r.NguoiThucHienId), ("@kt", r.NguoiKiemTraId),
                    ("@gio", r.GioCongDuKien), ("@han", Math.Max(0, r.SoNgayHan ?? 0)), ("@ck", ck), ("@b", buoc), ("@thu", thu), ("@ngt", ck == "M" ? r.NgayTrongThang : null),
                    ("@bd", r.NgayBatDau.Value.Date), ("@kt2", r.NgayKetThuc?.Date), ("@kti", keTiep), ("@act", r.IsActived ?? true), ("@u", Nguoi), ("@ma", ma), ("@goc", r.CongViecGocId) };
                if (r.Id == null || r.Id == Guid.Empty)
                {
                    var id = Guid.NewGuid();
                    Ghi(@"INSERT dbo.DUAN_CONGVIEC_LAPLAI (Id, TenCongViec, GhiChu, DuAnId, NguoiThucHienId, NguoiKiemTraId, GioCongDuKien, SoNgayHan, ChuKy, BuocLap, NgayTrongTuan, NgayTrongThang,
                            NgayBatDau, NgayKetThuc, NgayKeTiep, IsActived, NgayTao, NguoiTao, IsDeleted, MauMa, CongViecGocId)
                          VALUES (@id, @ten, @gc, @da, @th, @kt, @gio, @han, @ck, @b, @thu, @ngt, @bd, @kt2, @kti, @act, GETDATE(), @u, 0, @ma, @goc)", p.Append(("@id", (object?)id)).ToArray());
                    return Ok(new { Id = id, NgayKeTiep = keTiep });
                }
                var cu = Doc("SELECT NguoiTao FROM dbo.DUAN_CONGVIEC_LAPLAI WHERE Id = @id AND IsDeleted = 0", ("@id", r.Id)).FirstOrDefault();
                if (cu == null) return Loi("Không tìm thấy mẫu lặp lại.");
                if (!LaQuanTri && !string.Equals(cu["NguoiTao"]?.ToString(), Nguoi, StringComparison.OrdinalIgnoreCase)) return Loi("Chỉ người tạo được sửa mẫu lặp lại này.");
                Ghi(@"UPDATE dbo.DUAN_CONGVIEC_LAPLAI SET TenCongViec = @ten, GhiChu = @gc, DuAnId = @da, NguoiThucHienId = @th, NguoiKiemTraId = @kt, GioCongDuKien = @gio, SoNgayHan = @han,
                        ChuKy = @ck, BuocLap = @b, NgayTrongTuan = @thu, NgayTrongThang = @ngt, NgayBatDau = @bd, NgayKetThuc = @kt2, NgayKeTiep = @kti, IsActived = @act, MauMa = @ma,
                        NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @id", p.Append(("@id", (object?)r.Id)).ToArray());
                return Ok(new { r.Id, NgayKeTiep = keTiep });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> Xoa(LapLaiRequest r)
        {
            try
            {
                var n = Ghi("UPDATE dbo.DUAN_CONGVIEC_LAPLAI SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @id AND IsDeleted = 0 AND (@qt = 1 OR NguoiTao = @u)",
                    ("@id", r.Id), ("@u", Nguoi), ("@qt", LaQuanTri ? 1 : 0));
                return n == 0 ? Loi("Không xoá được (không tìm thấy hoặc bạn không phải người tạo). Công việc đã sinh vẫn giữ nguyên.") : Ok(new { r.Id });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> SinhNgay(LapLaiRequest r)
        {
            try { return Ok(new { SoViec = SinhViecDenHan(Nguoi) }); }
            catch (Exception ex) { return Loi(ex); }
        }

        // 13/12/2026 P1-B: gợi ý việc thường kỳ · bỏ qua gợi ý · điền sẵn từ một việc (sp_QCV_LapLai)
        private BaseResponse<object> Sp(string lenh, object? duLieu)
        {
            try
            {
                return Ok(Doc("EXEC dbo.sp_QCV_LapLai @iUserName = @u, @iLenh = @l, @iQuanTri = @qt, @iDuLieu = @j",
                    ("@u", Nguoi), ("@l", lenh), ("@qt", LaQuanTri), ("@j", System.Text.Json.JsonSerializer.Serialize(duLieu ?? new { }))));
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> GoiY(LapLaiRequest r) => Sp("goiy", null);
        public BaseResponse<object> BoQua(LapLaiRequest r, bool bo) => Sp(bo ? "boqua" : "boboqua", new { r.Khoa });
        public BaseResponse<object> TuViec(LapLaiRequest r) => Sp("tuviec", new { r.CongViecId });

        // Sinh công việc cho mọi mẫu đến hạn (job gọi mỗi giờ; người dùng có thể bấm «Sinh ngay»)
        public int SinhViecDenHan(string nguoi)
        {
            var homNay = DateTime.Today; int dem = 0;
            // 13/12/2026 P1-B: kèm mã mẫu chuẩn (đang dùng) → việc sinh ra gắn mã + giờ chuẩn + tiêu chí hoàn thành (DoD)
            var ds = Doc(@"SELECT l.Id, l.TenCongViec, l.GhiChu, l.DuAnId, l.NguoiThucHienId, l.NguoiKiemTraId, ISNULL(l.GioCongDuKien, mu.GioChuan) AS GioCongDuKien, l.SoNgayHan, l.ChuKy, l.BuocLap,
                                  l.NgayTrongTuan, l.NgayTrongThang, l.NgayBatDau, l.NgayKetThuc, l.NgayKeTiep, l.NguoiTao, mu.Ma AS MauMa, mu.DoD
                           FROM dbo.DUAN_CONGVIEC_LAPLAI l
                           LEFT JOIN dbo.DUAN_CONGVIEC_MAU mu ON mu.Ma = l.MauMa AND mu.IsActived = 1 AND mu.ChiNhan = 0
                           WHERE l.IsDeleted = 0 AND l.IsActived = 1 AND l.NgayKeTiep <= @h AND (l.NgayKetThuc IS NULL OR l.NgayKeTiep <= l.NgayKetThuc)", ("@h", homNay));
            foreach (var l in ds)
            {
                var ck = l["ChuKy"]!.ToString()!; var buoc = Convert.ToInt32(l["BuocLap"]); var bd = (DateTime)l["NgayBatDau"]!;
                var thu = l["NgayTrongTuan"]?.ToString(); var ngt = l["NgayTrongThang"] as int?;
                // Kỳ gần nhất đã đến (<= hôm nay); bỏ qua các kỳ bị lỡ ở giữa
                var ky = (DateTime)l["NgayKeTiep"]!;
                for (var t = DauTien(ck, buoc, thu, ngt, bd, ky.AddDays(1)); t <= homNay; t = DauTien(ck, buoc, thu, ngt, bd, t.AddDays(1))) ky = t;
                var keTiep = DauTien(ck, buoc, thu, ngt, bd, homNay.AddDays(1));
                var th = l["NguoiThucHienId"] as Guid?;
                var cvId = Guid.NewGuid(); var maMau = l["MauMa"]?.ToString(); var dod = l["DoD"]?.ToString();
                using var cn = Mo(); using var tx = cn.BeginTransaction();
                try
                {
                    // Khoá dòng mẫu: chỉ 1 tiến trình được dời NgayKeTiep (tránh sinh trùng khi có nhiều máy chủ / bấm Sinh ngay cùng lúc)
                    using (var c1 = new SqlCommand("UPDATE dbo.DUAN_CONGVIEC_LAPLAI SET NgayKeTiep = @kt, LanSinhCuoi = GETDATE(), SoLanDaSinh = SoLanDaSinh + 1 WHERE Id = @id AND NgayKeTiep = @cu", cn, tx))
                    {
                        c1.Parameters.AddWithValue("@kt", keTiep); c1.Parameters.AddWithValue("@id", l["Id"]); c1.Parameters.AddWithValue("@cu", l["NgayKeTiep"]);
                        if (c1.ExecuteNonQuery() == 0) { tx.Rollback(); continue; }
                    }
                    using (var c2 = new SqlCommand(@"INSERT dbo.DUAN_QUANLYCONGVIEC (Id, TenCongViec, DuAnId, GhiChu, NguoiThucHienId, NguoiKiemTraId, AssignTo, TrangThaiId, DuKienTuNgay, DuKienDenNgay,
                                GioCongDuKien, TienDo, NgayTao, NguoiTao, IsActived, IsDeleted, IsXacNhan)
                            VALUES (@id, @ten, @da, @gc, @th, @kt, @th, @tt, @tu, @den, @gio, 0, GETDATE(), @ng, 1, 0, 0)", cn, tx))
                    {
                        c2.Parameters.AddWithValue("@id", cvId);
                        c2.Parameters.AddWithValue("@ten", (l["TenCongViec"]?.ToString() ?? "") + " (" + ky.ToString("dd/MM/yyyy", CultureInfo.InvariantCulture) + ")");
                        c2.Parameters.AddWithValue("@da", l["DuAnId"]);
                        c2.Parameters.AddWithValue("@gc", ((l["GhiChu"]?.ToString() ?? "") + (string.IsNullOrWhiteSpace(dod) ? "" : "\nTiêu chí hoàn thành: " + dod.Trim()) + "\n[Công việc lặp lại tự sinh]").Trim());
                        c2.Parameters.AddWithValue("@th", (object?)th ?? DBNull.Value);
                        c2.Parameters.AddWithValue("@kt", l["NguoiKiemTraId"] ?? DBNull.Value);
                        c2.Parameters.AddWithValue("@tt", th == null ? 1 : 2);
                        c2.Parameters.AddWithValue("@tu", ky);
                        c2.Parameters.AddWithValue("@den", ky.AddDays(Convert.ToInt32(l["SoNgayHan"])));
                        c2.Parameters.AddWithValue("@gio", l["GioCongDuKien"] ?? DBNull.Value);
                        c2.Parameters.AddWithValue("@ng", l["NguoiTao"] ?? nguoi);
                        c2.ExecuteNonQuery();
                    }
                    if (!string.IsNullOrEmpty(maMau))
                        using (var c3 = new SqlCommand(@"INSERT dbo.DUAN_CONGVIEC_MAUMA (CongViecId, Ma, Nguon, GioChuanLuc, HeSoLuc, NguoiGan)
                                SELECT @id, Ma, 'TAO_MOI', GioChuan, HeSoKho, @ng FROM dbo.DUAN_CONGVIEC_MAU WHERE Ma = @ma;
                            INSERT dbo.DUAN_CONGVIEC_MAUMA_LS (CongViecId, MaCu, MaMoi, Nguon, Nguoi) VALUES (@id, NULL, @ma, 'TAO_MOI', @ng);", cn, tx))
                        {
                            c3.Parameters.AddWithValue("@id", cvId); c3.Parameters.AddWithValue("@ma", maMau); c3.Parameters.AddWithValue("@ng", "congviec-laplai");
                            c3.ExecuteNonQuery();
                        }
                    tx.Commit(); dem++;
                }
                catch { tx.Rollback(); throw; }
            }
            return dem;
        }
    }

    // Job nền: mỗi giờ sinh công việc lặp lại đến hạn (đăng ký trong BE/ConfigService.cs)
    public class CongViecLapLaiScheduler : BackgroundService
    {
        private readonly IServiceScopeFactory _scope;
        public CongViecLapLaiScheduler(IServiceScopeFactory scope) { _scope = scope; }
        protected override async Task ExecuteAsync(CancellationToken stop)
        {
            await Task.Delay(TimeSpan.FromMinutes(1), stop);
            while (!stop.IsCancellationRequested)
            {
                try
                {
                    using var s = _scope.CreateScope();
                    // 14/12/2026 (Đợt 0): một máy chạy một lúc + nhật ký (REPONSITORY.HETHONG.KhoaJob) — tránh sinh trùng việc khi hai bản BE cùng chạy
                    REPONSITORY.HETHONG.KhoaJob.Chay(s.ServiceProvider, "congviec-laplai", () => s.ServiceProvider.GetRequiredService<ICongViecLapLaiService>().SinhViecDenHan("congviec-laplai"));
                }
                catch { /* bảng chưa có hoặc mất kết nối: thử lại giờ sau */ }
                // Tự động hoá theo luật thời gian (phase31) chạy cùng nhịp
                try { using var s2 = _scope.CreateScope(); REPONSITORY.HETHONG.KhoaJob.Chay(s2.ServiceProvider, "tudonghoa", () => s2.ServiceProvider.GetRequiredService<ITuDongHoaService>().Chay()); } catch { }
                try { await Task.Delay(TimeSpan.FromHours(1), stop); } catch (TaskCanceledException) { }
            }
        }
    }
}
