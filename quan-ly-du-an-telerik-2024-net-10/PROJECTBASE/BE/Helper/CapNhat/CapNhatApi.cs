using MODELS.COMMON;
using Microsoft.AspNetCore.Http.Features;
using Microsoft.AspNetCore.WebUtilities;
using Microsoft.Net.Http.Headers;

namespace BE.Helper.CapNhat
{
    /// <summary>
    /// 11/12/2026 — API QUẢN TRỊ CẬP NHẬT (chỉ tài khoản quản trị cấp cao «CapNhat:TaiKhoanQuanTri», mặc định admin; không nhận «làm thay»; mọi thao tác ghi nhật ký AUDIT):
    ///   GET  /api/system/updates/status?tu=n      trạng thái + tiến trình realtime (log từ dòng n)
    ///   POST /api/system/updates/upload           multipart: file (.zip), ghiChu, tuCai (true/false), loai (trống | BE | FE | wwwroot), phienBan
    ///   POST /api/system/updates/{id}/deploy      cài đặt (6 bước, không gián đoạn)
    ///   POST /api/system/updates/{id}/rollback    quay về bản đã từng chạy
    ///   POST /api/system/updates/{id}/repair      sửa chữa bản (kiểm SHA-256 tệp, lấy lại tệp hỏng, chạy lại tiến trình không khoẻ)
    ///   POST /api/system/updates/repair           sửa chữa bản đang chạy
    ///   GET  /api/system/updates/history          lịch sử
    ///   GET  /api/system/updates/{id}/logs        nhật ký một bản (text)
    /// Dùng chung cho BE thường (chế độ trực tiếp IIS) và cổng điều phối. Trả JSON { IsSuccess, Message, Data }.
    /// </summary>
    public static class CapNhatApi
    {
        /// <summary>Giữ tên thuộc tính PascalCase (IsSuccess, Data…) như mọi API khác của BE — minimal API mặc định camelCase</summary>
        public static readonly System.Text.Json.JsonSerializerOptions JSON = new() { PropertyNamingPolicy = null, Encoder = System.Text.Encodings.Web.JavaScriptEncoder.Create(System.Text.Unicode.UnicodeRanges.All) };

        public static void Map(IEndpointRouteBuilder app, CapNhatDichVu dv)
        {
            // LƯU Ý (demo 11/12): lambda chỉ có (HttpContext ctx) phải ghi rõ «async Task<IResult>» — không thì MapGet/MapPost chọn overload
            // RequestDelegate, bỏ mất IResult → trả 200 rỗng.
            var g = app.MapGroup("/api/system/updates").RequireAuthorization();

            g.MapGet("/status", async (HttpContext ctx, int? tu) => await Lam(ctx, dv, null, async () => await dv.TrangThaiAsync(tu ?? 0), ActionType.XEM));
            g.MapGet("/history", async Task<IResult> (HttpContext ctx) => await Lam(ctx, dv, null, async () => await dv.LichSuAsync(), ActionType.XEM));
            g.MapGet("/{id:int}/logs", async (HttpContext ctx, int id) =>
            {
                if (KiemQuyen(ctx, dv, ActionType.XEM) is IResult cam) return cam;
                await dv.GhiKiemToanAsync(id, "xem-log", "Xem nhật ký bản #" + id, Nguoi(ctx), Ip(ctx));
                return Results.Text(await dv.NhatKyTepAsync(id), "text/plain; charset=utf-8");
            });
            g.MapPost("/{id:int}/deploy", async (HttpContext ctx, int id) => await Lam(ctx, dv, "deploy", async () => Gon(await dv.BatDauCaiDatAsync(id, Nguoi(ctx), Ip(ctx))), ActionType.CAPNHAT));
            g.MapPost("/{id:int}/rollback", async (HttpContext ctx, int id) => await Lam(ctx, dv, "rollback", async () => Gon(await dv.BatDauRollbackAsync(id, Nguoi(ctx), Ip(ctx))), ActionType.CAPNHAT));
            g.MapPost("/{id:int}/repair", async (HttpContext ctx, int id) => await Lam(ctx, dv, "repair", async () => Gon(await dv.BatDauSuaChuaAsync(id, Nguoi(ctx), Ip(ctx))), ActionType.CAPNHAT));
            g.MapPost("/repair", async Task<IResult> (HttpContext ctx) => await Lam(ctx, dv, "repair", async () => Gon(await dv.BatDauSuaChuaAsync(null, Nguoi(ctx), Ip(ctx))), ActionType.CAPNHAT));
            g.MapPost("/upload", async Task<IResult> (HttpContext ctx) => await Lam(ctx, dv, "upload", () => TaiLenAsync(ctx, dv), ActionType.THEMMOI));
            // cài tại chỗ: FE (đang chạy trong IIS, gọi bằng token của người quản trị) tải phần FE của gói + báo kết quả
            g.MapGet("/{id:int}/goi-fe", (HttpContext ctx, int id, string? ma) =>
            {
                if (KiemQuyen(ctx, dv, ActionType.CAPNHAT) is IResult cam) return cam;
                var z = dv.GoiFE(id, ma);
                return z == null ? Results.NotFound("Không có lệnh FE đang chờ cho mã này.") : Results.File(z, "application/zip", "frontend.zip");
            });
            g.MapPost("/fe-xong", async Task<IResult> (HttpContext ctx) => await Lam(ctx, dv, null, async () =>
            {
                var kq = await ctx.Request.ReadFromJsonAsync<KetQuaFE>(JSON) ?? throw new InvalidOperationException("Thiếu kết quả.");
                if (!dv.FEBaoXong(kq)) throw new InvalidOperationException("Không có lệnh FE đang chờ cho mã " + kq.Ma + ".");
                return new { NhanDuoc = true };
            }, ActionType.CAPNHAT));
        }

        internal static object Gon(ThaoTacCapNhat t) => new { t.Ma, t.HanhDong, t.ReleaseId, t.PhienBan };

        public static string Nguoi(HttpContext ctx) => ctx.User.Identity?.Name ?? "?";
        public static string? Ip(HttpContext ctx) => ctx.Request.Headers["X-Forwarded-For"].FirstOrDefault()?.Split(',')[0].Trim() ?? ctx.Connection.RemoteIpAddress?.ToString();

        /// <summary>11/12/2026 — chức năng «Cập nhật &amp; Phục hồi hệ thống» thuộc nhóm quyền Hệ thống (SYS_MENU, cùng nhóm Cấu hình hệ thống):
        /// admin (và CapNhat:TaiKhoanQuanTri) có quyền mặc định; người khác theo Phân quyền — Xem: xem trạng thái / lịch sử / log;
        /// Thêm: tải gói lên; Cập nhật: cài đặt / rollback / sửa chữa. Không nhận «làm thay».</summary>
        public const string MA_CHUC_NANG = "cauhinhhethong_capnhathethongcontroller";

        internal static IResult? KiemQuyen(HttpContext ctx, CapNhatDichVu dv, ActionType thaoTac)
        {
            var lamThay = ctx.Items[UyQuyenLamThayMiddleware.KHOA] != null || !string.IsNullOrEmpty(ctx.Request.Headers[UyQuyenLamThayMiddleware.HEADER].FirstOrDefault());
            bool duoc = !lamThay && (dv.Cfg.LaQuanTri(ctx.User.Identity?.Name) || AttributePermission.CoQuyen(ctx, MA_CHUC_NANG, thaoTac));
            if (!duoc)
            {
                _ = dv.GhiKiemToanAsync(null, "tu-choi", $"Từ chối {ctx.Request.Method} {ctx.Request.Path} — {(lamThay ? "đang «làm thay»" : "không có quyền " + thaoTac + " chức năng Cập nhật & Phục hồi")}", Nguoi(ctx), Ip(ctx));
                return Results.Text(lamThay ? "Không quản trị cập nhật khi đang «làm thay»." : "Bạn chưa được phân quyền chức năng «Cập nhật & Phục hồi hệ thống» (nhóm Hệ thống) cho thao tác này.", "text/plain; charset=utf-8", statusCode: 403);
            }
            return null;
        }

        internal static async Task<IResult> Lam(HttpContext ctx, CapNhatDichVu dv, string? hanhDong, Func<Task<object>> viec, ActionType thaoTac)
        {
            if (KiemQuyen(ctx, dv, thaoTac) is IResult cam) return cam;
            // tuần tự hoá trong try: lỗi tuần tự hoá thành thông báo
            try { var json = System.Text.Json.JsonSerializer.Serialize(new { IsSuccess = true, Message = "", Data = await viec() }, JSON); return Results.Text(json, "application/json; charset=utf-8"); }
            catch (Exception ex)
            {
                if (hanhDong != null) await dv.GhiKiemToanAsync(null, hanhDong, "Lỗi: " + ex.Message, Nguoi(ctx), Ip(ctx));
                return Results.Json(new { IsSuccess = false, Message = ex.Message }, JSON);
            }
        }

        /// <summary>Đọc multipart kiểu luồng (không đệm cả gói trong RAM) → App_Data/Packages/&lt;thời gian&gt;_&lt;tên&gt;.zip.
        /// 11/12/2026 (chủ dự án: «cái nào cần cập nhật thì tải lên thôi»): ngoài một tệp .zip còn nhận TỆP LẺ / THƯ MỤC — mỗi tệp kèm trường «p»
        /// (đường dẫn tương đối, gửi ngay trước tệp) + «thuMucCon» (vd js) → máy chủ tự đóng thành gói thô BE / FE / wwwroot.
        /// 12/12/2026 — «khoa» ≠ null: tải lên bằng KHOÁ TRIỂN KHAI (máy build): chỉ một tệp .zip, BẮT BUỘC trường «chuKy» (ECDSA P-256 của tệp)
        /// đúng khoá công khai đăng ký cùng khoá; không tự cài (gói chờ admin duyệt — TrienKhaiTuDong).</summary>
        internal static async Task<object> TaiLenAsync(HttpContext ctx, CapNhatDichVu dv, TrienKhaiKhoa.Muc? khoa = null)
        {
            var f = ctx.Features.Get<IHttpMaxRequestBodySizeFeature>();
            if (f != null && !f.IsReadOnly) f.MaxRequestBodySize = dv.Cfg.DungLuongGoiToiDa + 1024 * 1024;
            if (!MediaTypeHeaderValue.TryParse(ctx.Request.ContentType, out var mt) || !mt.MediaType.Equals("multipart/form-data", StringComparison.OrdinalIgnoreCase))
                throw new InvalidOperationException("Cần gửi multipart/form-data.");
            var bien = HeaderUtilities.RemoveQuotes(mt.Boundary).Value ?? throw new InvalidOperationException("Thiếu boundary.");
            var doc = new MultipartReader(bien, ctx.Request.Body) { BodyLengthLimit = dv.Cfg.DungLuongGoiToiDa };
            Directory.CreateDirectory(dv.Cfg.ThuMucGoi);
            var ts = DateTime.Now.ToString("yyyyMMdd-HHmmss");
            string? tep = null, tenGoc = null, ghiChu = null, loai = null, phienBan = null, thuMucCon = null, duongDanKe = null, thuMucLe = null, chuKy = null;
            var nguoi = khoa == null ? Nguoi(ctx) : "khoa:" + khoa.Ten;
            bool tuCai = false; int soLe = 0; long tong = 0;
            try
            {
                MultipartSection? phan;
                while ((phan = await doc.ReadNextSectionAsync(ctx.RequestAborted)) != null)
                {
                    if (!ContentDispositionHeaderValue.TryParse(phan.ContentDisposition, out var cd)) continue;
                    var ten = HeaderUtilities.RemoveQuotes(cd.Name).Value ?? "";
                    if (cd.IsFileDisposition())
                    {
                        var tenTep = HeaderUtilities.RemoveQuotes(cd.FileNameStar.HasValue ? cd.FileNameStar : cd.FileName).Value ?? "tep";
                        var rel = (duongDanKe ?? tenTep).Replace('\\', '/').Trim('/');
                        duongDanKe = null;
                        if (ten == "file" && rel.EndsWith(".zip", StringComparison.OrdinalIgnoreCase) && tep == null && soLe == 0 && !rel.Contains('/'))
                        {
                            tenGoc = Path.GetFileName(rel);
                            tep = Path.Combine(dv.Cfg.ThuMucGoi, $"{ts}_{GoiCapNhat.TenThuMuc(Path.GetFileNameWithoutExtension(tenGoc))}.zip");
                            await using var ra = new FileStream(tep, FileMode.CreateNew, FileAccess.Write, FileShare.None, 1 << 16, true);
                            await phan.Body.CopyToAsync(ra, ctx.RequestAborted);
                            continue;
                        }
                        if (tep != null) throw new InvalidOperationException("Gửi một tệp .zip HOẶC các tệp lẻ, không trộn hai kiểu.");
                        if (khoa != null) throw new InvalidOperationException("Khoá triển khai chỉ nhận một tệp .zip.");
                        thuMucLe ??= Path.Combine(dv.Cfg.ThuMucTam, "tep-le-" + ts + "-" + Guid.NewGuid().ToString("N")[..6]);
                        var con = (thuMucCon ?? "").Replace('\\', '/').Trim('/');
                        var dich = MODELS.COMMON.TaiChoTep.DuongDanTrong(thuMucLe, string.IsNullOrEmpty(con) ? rel : con + "/" + rel);
                        Directory.CreateDirectory(Path.GetDirectoryName(dich)!);
                        await using (var ra = new FileStream(dich, FileMode.Create, FileAccess.Write, FileShare.None, 1 << 16, true))
                            await phan.Body.CopyToAsync(ra, ctx.RequestAborted);
                        soLe++; tong += new FileInfo(dich).Length;
                    }
                    else
                    {
                        using var r = new StreamReader(phan.Body);
                        var gt = (await r.ReadToEndAsync()).Trim();
                        switch (ten)
                        {
                            case "ghiChu": ghiChu = gt; break;
                            case "tuCai": tuCai = gt is "true" or "on" or "1"; break;
                            case "loai": loai = gt; break;
                            case "phienBan": phienBan = gt; break;
                            case "thuMucCon": thuMucCon = gt; break;
                            case "p": duongDanKe = gt; break;
                            case "chuKy": chuKy = gt; break;
                        }
                    }
                }
                if (!string.IsNullOrWhiteSpace(loai) && GoiCapNhat.ChuanLoaiTho(loai) == null) throw new InvalidOperationException("Loại gói phải là BE, FE hoặc wwwroot (hoặc để trống = tự nhận).");
                if (thuMucLe != null)
                {
                    // tệp lẻ → gói thô (zip trong Packages để Sửa chữa / cài lại về sau)
                    var lt = GoiCapNhat.ChuanLoaiTho(loai) ?? GoiCapNhat.DoanLoaiTho(thuMucLe);
                    loai = lt;
                    tenGoc = $"tep-le-{lt}-{soLe}.zip";
                    tep = Path.Combine(dv.Cfg.ThuMucGoi, $"{ts}_tep-le-{lt}-{soLe}.zip");
                    System.IO.Compression.ZipFile.CreateFromDirectory(thuMucLe, tep, System.IO.Compression.CompressionLevel.Optimal, false);
                    if (string.IsNullOrWhiteSpace(ghiChu)) ghiChu = $"{soLe} tệp lẻ ({lt}, {tong / 1024:N0} KB)";
                }
                if (tep == null) throw new InvalidOperationException("Chưa chọn tệp.");
                if (khoa != null)
                {
                    tuCai = false;
                    if (!TrienKhaiKhoa.KiemChuKy(khoa, tep, chuKy))
                    {
                        await dv.GhiKiemToanAsync(null, "tu-choi", $"Từ chối gói {tenGoc} từ khoá «{khoa.Ten}» — chữ ký không đúng", nguoi, Ip(ctx));
                        throw new InvalidOperationException("Chữ ký gói không đúng khoá công khai đã đăng ký — gói bị từ chối.");
                    }
                }
                var (ban, m) = await dv.NhanGoiAsync(tep, tenGoc!, loai, phienBan, ghiChu, nguoi, Ip(ctx), ctx.RequestAborted);
                object? caiDat = null; string? loiCai = null;
                if (tuCai)
                {
                    if (KiemQuyen(ctx, dv, ActionType.CAPNHAT) != null) loiCai = "Bạn chỉ có quyền tải lên, chưa có quyền Cập nhật (cài đặt).";
                    else
                    {
                        try { caiDat = Gon(await dv.BatDauCaiDatAsync(ban.Id, Nguoi(ctx), Ip(ctx))); }
                        catch (Exception ex) { loiCai = ex.Message; }
                    }
                }
                return new { Ban = ban, Manifest = new { m.Version, PhamVi = m.PhamViChuan(), m.HasBackend, m.HasFrontend, m.Sha256, m.LoaiGoi, SoTep = m.Files?.Count, m.SqlScripts }, CaiDat = caiDat, LoiTuCai = loiCai };
            }
            catch
            {
                if (tep != null) try { File.Delete(tep); } catch { }
                throw;
            }
            finally
            {
                if (thuMucLe != null) try { GoiCapNhat.XoaAnToan(thuMucLe); } catch { }
            }
        }
    }
}
