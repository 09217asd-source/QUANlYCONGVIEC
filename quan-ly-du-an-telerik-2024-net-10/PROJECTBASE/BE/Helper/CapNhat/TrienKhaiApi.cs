using MODELS.COMMON;
using System.Globalization;
using System.Text.Json;

namespace BE.Helper.CapNhat
{
    /// <summary>
    /// 12/12/2026 — API TRIỂN KHAI TỰ ĐỘNG (phương án B + C). Hai nhóm:
    /// (1) Bằng KHOÁ (header X-SB-Khoa, không JWT — không dùng mật khẩu người dùng), /api/system/deploy/…:
    ///   khoá «trienkhai» (máy build / Claude):
    ///     GET  trang-thai               phiên bản đang chạy, thao tác đang chạy, lịch cài, nhịp tác tử FE
    ///     GET  tep?tp=BE|FE             tệp đang chạy + SHA-256 (máy build chỉ gói tệp khác)
    ///     POST tai-len                  multipart: file (.zip chuẩn manifest), chuKy (base64 ECDSA P-256 DER của tệp), ghiChu → «Chờ duyệt»
    ///     POST {id}/cai?luc=…           CHỈ khi máy chủ đặt CapNhat:TrienKhai:CanDuyet=false (máy ảo / DEV) và khoá có QuyenCai
    ///     GET  {id}/nhat-ky             nhật ký cài
    ///   khoá «tactu» (tác tử FE — FE tự xin, không ai thấy):
    ///     POST fe/nhip                  báo FE còn sống (phiên bản, pid) — trả lệnh FE đang chờ (ap-dung / sua / hoan-tac) nếu có
    ///     GET  fe/{id}/goi?ma=          tải phần FE của gói
    ///     POST fe/xong                  báo kết quả lệnh
    ///     POST fe/tep                   danh sách tệp FE đang chạy + SHA-256
    /// (2) Bằng phiên admin (như /api/system/updates cũ, quyền chức năng «Cập nhật &amp; Phục hồi»):
    ///     GET  updates/trien-khai       khoá + lịch + tác tử
    ///     POST updates/khoa/tao         {Ten, SoNgay, KhoaCongKhai, QuyenCai} → khoá dạng rõ (CHỈ HIỆN MỘT LẦN)
    ///     POST updates/khoa/{id}/thu-hoi
    ///     POST updates/khoa/tac-tu      FE gọi (trang quản trị bấm «Kết nối tác tử FE») → khoá tác tử, FE tự lưu
    ///     POST updates/{id}/duyet       {CaiLuc: null = ngay | "yyyy-MM-ddTHH:mm"} — XÁC NHẬN TỪNG GÓI
    ///     POST updates/{id}/huy-lich
    /// </summary>
    public static class TrienKhaiApi
    {
        public static void Map(IEndpointRouteBuilder app, TrienKhaiTuDong tk)
        {
            var dv = tk.Dv;
            var j = CapNhatApi.JSON;
            IResult Ok(object? d) => Results.Text(JsonSerializer.Serialize(new { IsSuccess = true, Message = "", Data = d }, j), "application/json; charset=utf-8");
            IResult Loi(string m, int ma = 200) => Results.Text(JsonSerializer.Serialize(new { IsSuccess = false, Message = m }, j), "application/json; charset=utf-8", statusCode: ma);

            async Task<(TrienKhaiKhoa.Muc? M, IResult? Cam)> Khoa(HttpContext ctx, string loai)
            {
                var ip = CapNhatApi.Ip(ctx);
                var m = tk.Khoa.Kiem(ctx.Request.Headers[TrienKhaiKhoa.HEADER].FirstOrDefault(), loai, ip);
                if (m != null) return (m, null);
                await Task.Delay(800);   // chậm lại khi đoán khoá
                if (loai == TrienKhaiKhoa.LOAI_TRIEN_KHAI)
                    _ = dv.GhiKiemToanAsync(null, "tu-choi", $"Từ chối {ctx.Request.Method} {ctx.Request.Path} — khoá triển khai sai / đã thu hồi / hết hạn", "khoa:?", ip);
                return (null, Loi("Khoá không hợp lệ, đã thu hồi hoặc hết hạn.", 401));
            }

            async Task<IResult> Lam(Func<Task<object?>> viec)
            {
                try { return Ok(await viec()); }
                catch (Exception ex) { return Loi(ex.Message); }
            }

            // ───────── (1a) khoá triển khai ─────────
            var g = app.MapGroup("/api/system/deploy");
            g.MapGet("/trang-thai", async Task<IResult> (HttpContext ctx) =>
            {
                var (m, cam) = await Khoa(ctx, TrienKhaiKhoa.LOAI_TRIEN_KHAI); if (cam != null) return cam;
                return await Lam(async () =>
                {
                    var t = dv.HienTai;
                    var ht = await dv.Sql.HienTaiAsync();
                    return new
                    {
                        MayChu = Environment.MachineName, Csdl = dv.Sql.TenCsdl, tk.CanDuyet, QuyenCai = m!.QuyenCai,
                        BE = HeThongDiemCuoi.PhienBan(dv.ThuMucUngDung), BanHienTai = ht == null ? null : new { ht.Id, ht.Version, ht.UpdateScope, ht.DeployedAt },
                        DangBan = dv.DangBan,
                        ThaoTac = t == null ? null : new { t.Ma, t.HanhDong, t.ReleaseId, t.PhienBan, t.DangChay, t.ThanhCong, t.ThongBao, t.BatDau, t.KetThuc, Buoc = t.Buoc.Select(b => new { b.So, b.Ten, b.TrangThai, b.GhiChu }) },
                        Lich = tk.Lich().Take(20),
                        FE = tk.FE,
                    };
                });
            });
            g.MapGet("/tep", async Task<IResult> (HttpContext ctx, string? tp) =>
            {
                var (_, cam) = await Khoa(ctx, TrienKhaiKhoa.LOAI_TRIEN_KHAI); if (cam != null) return cam;
                return await Lam(async () =>
                {
                    if (string.Equals(tp, "FE", StringComparison.OrdinalIgnoreCase))
                        return tk.TepFE() ?? throw new InvalidOperationException("Tác tử FE chưa gửi danh sách tệp (chưa kết nối tác tử FE?).");
                    return await Task.Run(() => (object)new { Luc = DateTime.Now, PhienBan = HeThongDiemCuoi.PhienBan(dv.ThuMucUngDung), Tep = tk.TepBE() });
                });
            });
            g.MapPost("/tai-len", async Task<IResult> (HttpContext ctx) =>
            {
                var (m, cam) = await Khoa(ctx, TrienKhaiKhoa.LOAI_TRIEN_KHAI); if (cam != null) return cam;
                return await Lam(async () =>
                {
                    var kq = await CapNhatApi.TaiLenAsync(ctx, dv, m);
                    try
                    {
                        var ban = (BanPhatHanh)kq.GetType().GetProperty("Ban")!.GetValue(kq)!;
                        await tk.GuiChuongAsync($"Bản cập nhật {ban.Version} chờ duyệt", $"{m!.Ten} vừa tải lên {ban.Version} ({ban.UpdateScope}, {ban.PackageSize / 1024:N0} KB). {ban.ReleaseNotes} — mở Cập nhật & Phục hồi để «Cài ngay» hoặc «Hẹn giờ».", "warn", "tk-cho-" + ban.Id);
                    }
                    catch { }
                    return kq;
                });
            });
            g.MapPost("/{id:int}/cai", async Task<IResult> (HttpContext ctx, int id, string? luc) =>
            {
                var (m, cam) = await Khoa(ctx, TrienKhaiKhoa.LOAI_TRIEN_KHAI); if (cam != null) return cam;
                if (tk.CanDuyet) return Loi("Máy chủ này yêu cầu admin duyệt từng gói trên màn «Cập nhật & Phục hồi» — khoá không tự cài được.", 403);
                if (!m!.QuyenCai) return Loi("Khoá này không có quyền cài.", 403);
                return await Lam(async () => await tk.DuyetAsync(id, DocLuc(luc), "khoa:" + m.Ten, CapNhatApi.Ip(ctx)));
            });
            g.MapGet("/{id:int}/nhat-ky", async Task<IResult> (HttpContext ctx, int id) =>
            {
                var (_, cam) = await Khoa(ctx, TrienKhaiKhoa.LOAI_TRIEN_KHAI); if (cam != null) return cam;
                return Results.Text(await dv.NhatKyTepAsync(id), "text/plain; charset=utf-8");
            });

            // ───────── (1b) tác tử FE ─────────
            g.MapPost("/fe/nhip", async Task<IResult> (HttpContext ctx) =>
            {
                var (_, cam) = await Khoa(ctx, TrienKhaiKhoa.LOAI_TAC_TU); if (cam != null) return cam;
                return await Lam(async () =>
                {
                    var n = await ctx.Request.ReadFromJsonAsync<TrienKhaiTuDong.NhipFE>(j) ?? new();
                    n.Ip = CapNhatApi.Ip(ctx);
                    tk.GhiNhipFE(n);
                    return new { Lenh = dv.ChoFE };
                });
            });
            g.MapGet("/fe/{id:int}/goi", async Task<IResult> (HttpContext ctx, int id, string? ma) =>
            {
                var (_, cam) = await Khoa(ctx, TrienKhaiKhoa.LOAI_TAC_TU); if (cam != null) return cam;
                var z = dv.GoiFE(id, ma);
                return z == null ? Results.NotFound("Không có lệnh FE đang chờ cho mã này.") : Results.File(z, "application/zip", "frontend.zip");
            });
            g.MapPost("/fe/xong", async Task<IResult> (HttpContext ctx) =>
            {
                var (_, cam) = await Khoa(ctx, TrienKhaiKhoa.LOAI_TAC_TU); if (cam != null) return cam;
                return await Lam(async () =>
                {
                    var kq = await ctx.Request.ReadFromJsonAsync<KetQuaFE>(j) ?? throw new InvalidOperationException("Thiếu kết quả.");
                    if (!dv.FEBaoXong(kq)) throw new InvalidOperationException("Không có lệnh FE đang chờ cho mã " + kq.Ma + ".");
                    return new { NhanDuoc = true };
                });
            });
            g.MapPost("/fe/tep", async Task<IResult> (HttpContext ctx) =>
            {
                var (_, cam) = await Khoa(ctx, TrienKhaiKhoa.LOAI_TAC_TU); if (cam != null) return cam;
                return await Lam(async () =>
                {
                    var d = await ctx.Request.ReadFromJsonAsync<DsTepFE>(j) ?? throw new InvalidOperationException("Thiếu danh sách.");
                    tk.GhiTepFE(d.Tep ?? new(), d.PhienBan);
                    return new { SoTep = d.Tep?.Count ?? 0 };
                });
            });

            // ───────── (2) admin ─────────
            var a = app.MapGroup("/api/system/updates").RequireAuthorization();
            a.MapGet("/trien-khai", async Task<IResult> (HttpContext ctx) => await CapNhatApi.Lam(ctx, dv, null, async () =>
            {
                await Task.CompletedTask;
                return new { tk.CanDuyet, tk.NguoiNhan, tk.GioHetHanDuyet, Khoa = tk.Khoa.DanhSach(), Lich = tk.Lich().Take(50), FE = tk.FE, FEConSong = tk.FE != null && (DateTime.Now - tk.FE.Luc).TotalSeconds < 30 };
            }, ActionType.XEM));
            a.MapPost("/khoa/tao", async Task<IResult> (HttpContext ctx) => await CapNhatApi.Lam(ctx, dv, "tao-khoa", async () =>
            {
                var v = await ctx.Request.ReadFromJsonAsync<TaoKhoaVao>(j) ?? new();
                var (m, khoa) = tk.Khoa.Tao(v.Ten ?? "", TrienKhaiKhoa.LOAI_TRIEN_KHAI, v.SoNgay, v.KhoaCongKhai, v.QuyenCai, CapNhatApi.Nguoi(ctx));
                await dv.GhiKiemToanAsync(null, "tao-khoa", $"Tạo khoá triển khai «{m.Ten}» ({m.DauKhoa}…){(m.HetHan == null ? "" : " hạn " + m.HetHan.Value.ToString("dd/MM/yyyy"))}{(m.QuyenCai ? " · có quyền cài" : "")}", CapNhatApi.Nguoi(ctx), CapNhatApi.Ip(ctx));
                return new { m.Id, m.Ten, Khoa = khoa };
            }, ActionType.CAPNHAT));
            a.MapPost("/khoa/{id}/thu-hoi", async Task<IResult> (HttpContext ctx, string id) => await CapNhatApi.Lam(ctx, dv, "thu-hoi-khoa", async () =>
            {
                if (!tk.Khoa.ThuHoi(id, CapNhatApi.Nguoi(ctx))) throw new InvalidOperationException("Không tìm thấy khoá còn hiệu lực.");
                await dv.GhiKiemToanAsync(null, "thu-hoi-khoa", "Thu hồi khoá " + id, CapNhatApi.Nguoi(ctx), CapNhatApi.Ip(ctx));
                return new { DaThuHoi = true };
            }, ActionType.CAPNHAT));
            a.MapPost("/khoa/tac-tu", async Task<IResult> (HttpContext ctx) => await CapNhatApi.Lam(ctx, dv, "tao-khoa", async () =>
            {
                var (m, khoa) = tk.Khoa.Tao("Tác tử FE", TrienKhaiKhoa.LOAI_TAC_TU, null, null, false, CapNhatApi.Nguoi(ctx));
                await dv.GhiKiemToanAsync(null, "tao-khoa", $"Kết nối tác tử FE ({m.DauKhoa}…)", CapNhatApi.Nguoi(ctx), CapNhatApi.Ip(ctx));
                return new { m.Id, Khoa = khoa };
            }, ActionType.CAPNHAT));
            a.MapPost("/{id:int}/duyet", async Task<IResult> (HttpContext ctx, int id) => await CapNhatApi.Lam(ctx, dv, "duyet-cai", async () =>
            {
                var v = await ctx.Request.ReadFromJsonAsync<DuyetVao>(j) ?? new();
                return await tk.DuyetAsync(id, DocLuc(v.CaiLuc), CapNhatApi.Nguoi(ctx), CapNhatApi.Ip(ctx));
            }, ActionType.CAPNHAT));
            a.MapPost("/{id:int}/huy-lich", async Task<IResult> (HttpContext ctx, int id) => await CapNhatApi.Lam(ctx, dv, "huy-lich", async () =>
            {
                if (!await tk.HuyAsync(id, CapNhatApi.Nguoi(ctx), CapNhatApi.Ip(ctx))) throw new InvalidOperationException("Không có lịch đang chờ cho gói này.");
                return new { DaHuy = true };
            }, ActionType.CAPNHAT));
        }

        private static DateTime? DocLuc(string? s)
        {
            if (string.IsNullOrWhiteSpace(s)) return null;
            foreach (var f in new[] { "yyyy-MM-ddTHH:mm", "yyyy-MM-ddTHH:mm:ss", "yyyy-MM-dd HH:mm", "HH:mm" })
                if (DateTime.TryParseExact(s.Trim(), f, CultureInfo.InvariantCulture, DateTimeStyles.None, out var d))
                {
                    if (f == "HH:mm") { d = DateTime.Today.Add(d.TimeOfDay); if (d < DateTime.Now) d = d.AddDays(1); }
                    return d;
                }
            throw new InvalidOperationException("Giờ cài không đúng dạng (yyyy-MM-ddTHH:mm hoặc HH:mm).");
        }

        public sealed class TaoKhoaVao { public string? Ten { get; set; } public int? SoNgay { get; set; } public string? KhoaCongKhai { get; set; } public bool QuyenCai { get; set; } }
        public sealed class DuyetVao { public string? CaiLuc { get; set; } }
        public sealed class DsTepFE { public string? PhienBan { get; set; } public Dictionary<string, string>? Tep { get; set; } }
    }
}
