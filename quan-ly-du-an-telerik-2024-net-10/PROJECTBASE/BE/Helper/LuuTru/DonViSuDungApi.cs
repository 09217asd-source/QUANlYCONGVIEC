using Microsoft.Data.SqlClient;
using MODELS.COMMON;
using System.Data;

namespace BE.Helper.LuuTru
{
    /// <summary>
    /// 15/12/2026 — «SỬ DỤNG THEO ĐƠN VỊ» ĐỢT 1 (đo + xem, chưa tính phí) — thiết kế DOCUMENTS/HeThong/ThietKe_DoLuong_SuDung_DonVi_ThuPhi_15-12.md,
    /// SQL DOCUMENTS/HeThong/DonViSuDung/donvi_sudung_dot1_15-12.sql (sp_HT_DonVi_SuDung).
    ///   GET  /api/system/donvisudung/tong-quan?thang=yyyy-MM   từng đơn vị: số đo tháng này + tháng trước
    ///   GET  /api/system/donvisudung/xu-huong?thang=yyyy-MM    12 tháng đến tháng chọn
    ///   POST /api/system/donvisudung/tinh {Ngay?}               chốt lại số đo ngày (mặc định hôm qua) + tính bù ngày thiếu (≤ 400 ngày) — quyền Cập nhật
    ///   Đợt 2: POST hanmuc {DonViId, MaChiSo, HanMuc, Nguong, GhiChu} (Cập nhật; lưu xong gọi CANHBAO) · GET hanmuc-ls (lịch sử)
    ///   Đợt 3 (SQL donvi_sudung_dot3_phi_15-12.sql, sp_HT_DonVi_Phi):
    ///     GET goi · POST goi · POST dangky                      gói + gán gói / miễn phí — quyền Cập nhật «Sử dụng theo đơn vị» (admin)
    ///     GET phi?thang · GET phi-ls?thang · POST phi/tinh · POST phi/dieuchinh · POST phi/trinh   — «Phí sử dụng theo đơn vị» Xem / Cập nhật (Kế toán)
    ///     POST phi/{tralai|duyet|mokhoa}                       — «Phí sử dụng theo đơn vị» Duyệt (ceo)
    ///     GET cuatoi                                            — «Sử dụng & phí của đơn vị» Xem: chỉ đơn vị đang chọn của người gọi (CEO đơn vị)
    /// Quyền: SYS_MENU «cauhinhhethong_donvisudungcontroller» (nhóm Hệ thống) — admin / CapNhat:TaiKhoanQuanTri mặc định; không nhận «làm thay».
    /// Kết nối KHÔNG mang SESSION_CONTEXT (như KhoLuuTruApi) để đếm đủ mọi đơn vị — chỉ người có quyền chức năng này mới gọi được.
    /// Job DonViSuDungJob: sau 01:00 mỗi ngày chốt hôm qua; còn ngày thiếu thì mỗi 5 phút tính bù 60 ngày.
    /// </summary>
    public static class DonViSuDungApi
    {
        public const string MA_CHUC_NANG = "cauhinhhethong_donvisudungcontroller";
        public const string MA_PHI = "cauhinhhethong_donviphicontroller";
        public const string MA_CUATOI = "cauhinhhethong_donvicuatoicontroller";
        public sealed class YeuCauTinh { public DateTime? Ngay { get; set; } }

        public static void Map(WebApplication app, string? chuoiKetNoi)
        {
            var quanTri = app.Configuration.GetSection("CapNhat:TaiKhoanQuanTri").GetChildren().Select(c => c.Value).Where(x => !string.IsNullOrWhiteSpace(x)).ToList();
            if (quanTri.Count == 0) quanTri.Add("admin");
            var g = app.MapGroup("/api/system/donvisudung").RequireAuthorization();
            g.MapGet("/tong-quan", async Task<IResult> (HttpContext ctx, string? thang) => await Lam(ctx, quanTri, async () =>
            {
                var rs = await GoiAsync(chuoiKetNoi, ("@Lenh", "TONGQUAN"), ("@Thang", Thang(thang)));
                return new { DonVi = rs.ElementAtOrDefault(0), SoDo = rs.ElementAtOrDefault(1), TrangThai = rs.ElementAtOrDefault(2)?.FirstOrDefault(), HanMuc = rs.ElementAtOrDefault(3) };
            }));
            g.MapGet("/xu-huong", async Task<IResult> (HttpContext ctx, string? thang) => await Lam(ctx, quanTri, async () =>
            {
                var rs = await GoiAsync(chuoiKetNoi, ("@Lenh", "XUHUONG"), ("@Thang", Thang(thang)));
                return new { DonVi = rs.ElementAtOrDefault(0), SoDo = rs.ElementAtOrDefault(1) };
            }));
            // Đợt 2: hạn mức tháng — lưu xong gọi CANHBAO ngay (chỉ cảnh báo, không chặn)
            g.MapGet("/hanmuc-ls", async Task<IResult> (HttpContext ctx) => await Lam(ctx, quanTri, async () => (await GoiAsync(chuoiKetNoi, ("@Lenh", "HANMUC_LS"))).ElementAtOrDefault(0) ?? new()));
            g.MapPost("/hanmuc", async Task<IResult> (HttpContext ctx, System.Text.Json.JsonElement yc) => await Lam(ctx, quanTri, async () =>
            {
                var r = await GoiAsync(chuoiKetNoi, ("@Lenh", "HANMUC_LUU"), ("@DuLieu", yc.GetRawText()), ("@Nguoi", ctx.User.Identity?.Name?.Trim()));
                var cb = await GoiAsync(chuoiKetNoi, ("@Lenh", "CANHBAO"));
                return new { Luu = r.ElementAtOrDefault(0)?.FirstOrDefault(), SoChuong = cb.ElementAtOrDefault(0)?.FirstOrDefault()?["SoChuong"] };
            }, ActionType.CAPNHAT));
            // ---------- Đợt 3: gói + phí tháng ----------
            g.MapGet("/goi", async Task<IResult> (HttpContext ctx) => await Lam(ctx, quanTri, async () =>
            {
                var rs = await GoiSpAsync(chuoiKetNoi, SP_PHI, ("@Lenh", "GOI_DS"));
                return new { Goi = rs.ElementAtOrDefault(0), DangKy = rs.ElementAtOrDefault(1) };
            }));
            g.MapPost("/goi", async Task<IResult> (HttpContext ctx, System.Text.Json.JsonElement yc) => await Lam(ctx, quanTri, async () =>
                (await GoiSpAsync(chuoiKetNoi, SP_PHI, ("@Lenh", "GOI_LUU"), ("@DuLieu", yc.GetRawText()), ("@Nguoi", Ten(ctx)))).LastOrDefault()?.FirstOrDefault() ?? new(), ActionType.CAPNHAT));
            g.MapPost("/dangky", async Task<IResult> (HttpContext ctx, System.Text.Json.JsonElement yc) => await Lam(ctx, quanTri, async () =>
                (await GoiSpAsync(chuoiKetNoi, SP_PHI, ("@Lenh", "DANGKY_LUU"), ("@DuLieu", yc.GetRawText()), ("@Nguoi", Ten(ctx)))).LastOrDefault()?.FirstOrDefault() ?? new(), ActionType.CAPNHAT));
            g.MapGet("/phi", async Task<IResult> (HttpContext ctx, string? thang) => await Lam(ctx, quanTri, async () => DsPhi(await GoiSpAsync(chuoiKetNoi, SP_PHI, ("@Lenh", "DS"), ("@Thang", Thang(thang)))), ActionType.XEM, MA_PHI));
            g.MapGet("/phi-ls", async Task<IResult> (HttpContext ctx, string? thang) => await Lam(ctx, quanTri, async () =>
                (await GoiSpAsync(chuoiKetNoi, SP_PHI, ("@Lenh", "LS"), ("@Thang", Thang(thang)))).ElementAtOrDefault(0) ?? new(), ActionType.XEM, MA_PHI));
            g.MapPost("/phi/{lenh}", async Task<IResult> (HttpContext ctx, string lenh, System.Text.Json.JsonElement yc) =>
            {
                var l = (lenh ?? "").ToLowerInvariant();
                var tt = l is "tralai" or "duyet" or "mokhoa" ? ActionType.DUYET : l is "tinh" or "dieuchinh" or "trinh" ? ActionType.CAPNHAT : ActionType.NONE;
                if (tt == ActionType.NONE) return Results.BadRequest("Lệnh không hợp lệ.");
                return await Lam(ctx, quanTri, async () =>
                {
                    var rs = await GoiSpAsync(chuoiKetNoi, SP_PHI, ("@Lenh", l.ToUpperInvariant()), ("@DuLieu", yc.GetRawText()), ("@Nguoi", Ten(ctx)));
                    return l == "tinh" ? DsPhi(rs) : (object)(rs.LastOrDefault()?.FirstOrDefault() ?? new());
                }, tt, MA_PHI);
            });
            g.MapGet("/cuatoi", async Task<IResult> (HttpContext ctx) => await Lam(ctx, quanTri, async () =>
            {
                var rs = await GoiSpAsync(chuoiKetNoi, SP_PHI, ("@Lenh", "CUATOI"), ("@Nguoi", Ten(ctx)));
                return new { DonVi = rs.ElementAtOrDefault(0)?.FirstOrDefault(), SoDo = rs.ElementAtOrDefault(1), Phi = rs.ElementAtOrDefault(2), HanMuc = rs.ElementAtOrDefault(3) };
            }, ActionType.XEM, MA_CUATOI));
            g.MapPost("/tinh", async Task<IResult> (HttpContext ctx, YeuCauTinh? yc) => await Lam(ctx, quanTri, async () =>
            {
                var ngay = (yc?.Ngay ?? DateTime.Today.AddDays(-1)).Date;
                if (ngay > DateTime.Today) throw new InvalidOperationException("Không tính được ngày trong tương lai.");
                var a = await GoiAsync(chuoiKetNoi, ("@Lenh", "TINH"), ("@Ngay", ngay));
                var b = await GoiAsync(chuoiKetNoi, ("@Lenh", "TINHTHIEU"), ("@SoNgay", 400));
                await GoiAsync(chuoiKetNoi, ("@Lenh", "TINH"), ("@Ngay", DateTime.Today));   // hôm nay: số tạm, không chốt
                return new { Ngay = ngay, Bu = b.ElementAtOrDefault(0)?.FirstOrDefault() };
            }, ActionType.CAPNHAT));
        }

        private const string SP_PHI = "dbo.sp_HT_DonVi_Phi";
        private static string? Ten(HttpContext ctx) => ctx.User.Identity?.Name?.Trim();
        private static object DsPhi(List<List<Dictionary<string, object?>>> rs) =>
            new { Phi = rs.ElementAtOrDefault(0), ChuaGan = rs.ElementAtOrDefault(1), MienPhi = rs.ElementAtOrDefault(2), TrangThai = rs.ElementAtOrDefault(3)?.FirstOrDefault() };

        private static string? Thang(string? s) => System.Text.RegularExpressions.Regex.IsMatch(s ?? "", @"^\d{4}-\d{2}$") ? s : null;

        internal static Task<List<List<Dictionary<string, object?>>>> GoiAsync(string? chuoi, params (string, object?)[] p) => GoiSpAsync(chuoi, "dbo.sp_HT_DonVi_SuDung", p);

        internal static async Task<List<List<Dictionary<string, object?>>>> GoiSpAsync(string? chuoi, string sp, params (string, object?)[] p)
        {
            if (string.IsNullOrWhiteSpace(chuoi)) throw new InvalidOperationException("Thiếu chuỗi kết nối CSDL.");
            await using var cn = new SqlConnection(chuoi);
            await cn.OpenAsync();
            await using var cmd = new SqlCommand(sp, cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 900 };
            foreach (var (t, v) in p) cmd.Parameters.AddWithValue(t, v ?? DBNull.Value);
            var all = new List<List<Dictionary<string, object?>>>();
            await using var rd = await cmd.ExecuteReaderAsync();
            do
            {
                var ds = new List<Dictionary<string, object?>>();
                while (await rd.ReadAsync())
                {
                    var d = new Dictionary<string, object?>(StringComparer.Ordinal);
                    for (int i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i);
                    ds.Add(d);
                }
                all.Add(ds);
            } while (await rd.NextResultAsync());
            return all;
        }

        private static IResult? KiemQuyen(HttpContext ctx, List<string?> quanTri, ActionType tt, string ma = MA_CHUC_NANG)
        {
            var lamThay = ctx.Items[UyQuyenLamThayMiddleware.KHOA] != null || !string.IsNullOrEmpty(ctx.Request.Headers[UyQuyenLamThayMiddleware.HEADER].FirstOrDefault());
            var u = ctx.User.Identity?.Name?.Trim();
            bool duoc = !lamThay && (quanTri.Any(a => a!.Equals(u, StringComparison.OrdinalIgnoreCase)) || AttributePermission.CoQuyen(ctx, ma, tt));
            if (duoc) return null;
            var ten = tt == ActionType.CAPNHAT ? "Cập nhật" : tt == ActionType.DUYET ? "Duyệt" : "Xem";
            var cn = ma == MA_PHI ? "Phí sử dụng theo đơn vị" : ma == MA_CUATOI ? "Sử dụng & phí của đơn vị" : "Sử dụng theo đơn vị";
            return Results.Text(lamThay ? "Không xem sử dụng theo đơn vị khi đang «làm thay»." : $"Bạn chưa được phân quyền {ten} chức năng «{cn}» (nhóm Hệ thống).", "text/plain; charset=utf-8", statusCode: 403);
        }

        private static async Task<IResult> Lam(HttpContext ctx, List<string?> quanTri, Func<Task<object>> viec, ActionType tt = ActionType.XEM, string ma = MA_CHUC_NANG)
        {
            var cam = KiemQuyen(ctx, quanTri, tt, ma); if (cam != null) return cam;
            try { return Results.Text(System.Text.Json.JsonSerializer.Serialize(new { IsSuccess = true, Message = "", Data = await viec() }, CapNhat.CapNhatApi.JSON), "application/json; charset=utf-8"); }
            catch (Exception ex) { return Results.Json(new { IsSuccess = false, Message = ex is SqlException s ? s.Errors.Cast<SqlError>().FirstOrDefault()?.Message ?? s.Message : ex.Message }, CapNhat.CapNhatApi.JSON); }
        }
    }

    /// <summary>Job nền: chốt số đo hôm qua sau 01:00 + tính bù ngày thiếu (mỗi 5 phút 60 ngày tới khi hết). Tắt: "DonViSuDung:Bat": false.</summary>
    public sealed class DonViSuDungJob : BackgroundService
    {
        private readonly IServiceProvider _sp; private readonly string? _chuoi; private readonly ILogger<DonViSuDungJob> _log; private readonly IConfiguration _cfg;
        private DateTime _daChot = DateTime.MinValue;
        public DonViSuDungJob(IServiceProvider sp, IConfiguration cfg, ILogger<DonViSuDungJob> log) { _sp = sp; _cfg = cfg; _log = log; _chuoi = new CapNhat.CapNhatSql(cfg).ChuoiKetNoi; }

        protected override async Task ExecuteAsync(CancellationToken stop)
        {
            try { await Task.Delay(TimeSpan.FromMinutes(3), stop); } catch { return; }
            while (!stop.IsCancellationRequested)
            {
                var cho = TimeSpan.FromHours(1);
                if (!string.Equals(_cfg["DonViSuDung:Bat"], "false", StringComparison.OrdinalIgnoreCase) && !string.IsNullOrWhiteSpace(_chuoi))
                {
                    try
                    {
                        int conLai = 0;
                        await REPONSITORY.HETHONG.KhoaJob.ChayAsync(_sp, "donvi-sudung", async () =>
                        {
                            await using (var cn = new SqlConnection(_chuoi))
                            {
                                await cn.OpenAsync(stop);
                                await using var c0 = new SqlCommand("SELECT OBJECT_ID('dbo.sp_HT_DonVi_SuDung')", cn);
                                if (await c0.ExecuteScalarAsync(stop) is DBNull or null) return;   // chưa chạy SQL
                            }
                            if (DateTime.Now.Hour >= 1 && _daChot != DateTime.Today)
                            {
                                await DonViSuDungApi.GoiAsync(_chuoi, ("@Lenh", "TINH"), ("@Ngay", DateTime.Today.AddDays(-1)));
                                try { await DonViSuDungApi.GoiAsync(_chuoi, ("@Lenh", "CANHBAO")); } catch { /* chưa chạy SQL Đợt 2 */ }
                                _daChot = DateTime.Today;
                            }
                            var b = await DonViSuDungApi.GoiAsync(_chuoi, ("@Lenh", "TINHTHIEU"), ("@SoNgay", 60));
                            conLai = Convert.ToInt32(b.ElementAtOrDefault(0)?.FirstOrDefault()?["ConLai"] ?? 0);
                        }, chiGhiLoi: true);
                        if (conLai > 0) cho = TimeSpan.FromMinutes(5);
                    }
                    catch (Exception ex) { _log.LogError(ex, "Đo sử dụng theo đơn vị"); }
                }
                try { await Task.Delay(cho, stop); } catch { return; }
            }
        }
    }
}
