using System.Collections.Concurrent;
using Microsoft.AspNetCore.StaticFiles;
using Microsoft.Data.SqlClient;
using MODELS.COMMON;

namespace BE.Helper.KhoTep
{
    /// <summary>
    /// 16/12/2026 — KHO TỆP THÔNG MINH · PHỤC VỤ TỆP (thiết kế DOCUMENTS/HeThong/KhoTep/ThietKe_KhoTep_ThongMinh_16-12.md).
    /// Đặt NGAY TRƯỚC UseStaticFiles (sau TepSauDangNhap — kiểm đăng nhập giữ nguyên cho mọi đường /Files/…):
    ///   GET/HEAD /Files/…/x.pdf  — tệp gốc còn → để UseStaticFiles phục vụ như cũ; tệp đã tối ưu («x.pdf.sbz») → phục vụ từ khối:
    ///       Zstd: FileStream → ZstdSharp.DecompressionStream → thân trả lời (không MemoryStream, không tệp tạm; RAM ≈ 128 KB / lượt);
    ///       None / WebP: gửi thẳng khối (hỗ trợ Range — video / pdf.js tua được).
    ///     ETag = "sha256" (nội dung không đổi theo sha) + Cache-Control private → trình duyệt hỏi lại có If-None-Match → 304.
    ///   GET /files/view/{Id} · /files/download/{Id} — Id = HT_TEP_BIDANH.Id (bí danh tệp) → cùng cách phục vụ; download thêm
    ///       Content-Disposition attachment với TÊN GỐC.
    ///   /Files/__khotep/… (khối thô) → 404.
    /// </summary>
    public static class KhoTepPhucVu
    {
        /// <summary>Thư mục đệm bản giải nén cho mã đọc thẳng ổ đĩa (xem trước Office, ảnh nhỏ, nén zip hồ sơ) — App_Data/KhoTep/dem, tự dọn > 3 ngày.</summary>
        public static string ThuMucDem { get; private set; } = Path.Combine(Path.GetTempPath(), "sb_khotep_dem");
        static readonly ConcurrentDictionary<string, (DateTime sua, KhoTepDoc.DauTep dau)> _dauNho = new(StringComparer.OrdinalIgnoreCase);
        static DateTime _donDem = DateTime.MinValue;

        public static void Dung(WebApplication app, FileExtensionContentTypeProvider kieuTep, HashSet<string> duoiChayKichBan, string? chuoiKetNoi)
        {
            ThuMucDem = Path.Combine(app.Environment.ContentRootPath, "App_Data", "KhoTep", "dem");
            var webRoot = Path.GetFullPath(app.Environment.WebRootPath ?? Path.Combine(app.Environment.ContentRootPath, "wwwroot"));
            app.Use(async (ctx, next) =>
            {
                var p = ctx.Request.Path.Value;
                if (string.IsNullOrEmpty(p) || !p.StartsWith("/Files/", StringComparison.OrdinalIgnoreCase)
                    || !(HttpMethods.IsGet(ctx.Request.Method) || HttpMethods.IsHead(ctx.Request.Method)))
                { await next(); return; }

                // khối thô không phục vụ trực tiếp
                if (p.StartsWith("/Files/" + KhoTepDoc.THU_MUC_KHOI + "/", StringComparison.OrdinalIgnoreCase)
                    || p.EndsWith(KhoTepDoc.DUOI_DAU, StringComparison.OrdinalIgnoreCase))
                { ctx.Response.StatusCode = 404; return; }

                bool taiVe = false;
                var tach = p.Split('/', StringSplitOptions.RemoveEmptyEntries);   // Files, view|download, {id}
                if (tach.Length == 3 && (tach[1].Equals("view", StringComparison.OrdinalIgnoreCase) || tach[1].Equals("download", StringComparison.OrdinalIgnoreCase)) && Guid.TryParse(tach[2], out var id))
                {
                    var logic = await TimBiDanhAsync(chuoiKetNoi, id, ctx.RequestAborted);
                    if (logic == null) { ctx.Response.StatusCode = 404; return; }
                    taiVe = tach[1].Equals("download", StringComparison.OrdinalIgnoreCase);
                    p = "/" + logic.TrimStart('/');
                    if (app.Environment.WebRootFileProvider.GetFileInfo(p).Exists)
                    {   // tệp gốc chưa tối ưu → gửi tệp gốc (Range + ETag theo ngày sửa)
                        var f = app.Environment.WebRootFileProvider.GetFileInfo(p);
                        if (!kieuTep.TryGetContentType(f.Name, out var k0)) k0 = "application/octet-stream";
                        DatDauTra(ctx, f.Name, taiVe, duoiChayKichBan);
                        await Results.File(f.PhysicalPath!, k0, null, new DateTimeOffset(f.LastModified.UtcDateTime), null, enableRangeProcessing: true).ExecuteAsync(ctx);
                        return;
                    }
                }
                else if (app.Environment.WebRootFileProvider.GetFileInfo(p).Exists) { await next(); return; }   // tệp gốc còn → như cũ

                string duong;
                try { duong = DuongTepAnToan.TrongGoc(webRoot, p.TrimStart('/')); } catch { await next(); return; }
                var dau = DocDauNho(duong);
                if (dau == null) { await next(); return; }   // không phải tệp đã tối ưu → 404 của UseStaticFiles như cũ
                var khoi = KhoTepDoc.DuongKhoi(duong, dau);
                if (khoi == null || !File.Exists(khoi)) { ctx.Response.StatusCode = 404; return; }

                var etag = "\"" + dau.Sha + (dau.CheDo == KhoTepDoc.WEBP ? "-w" : "") + "\"";
                var h = ctx.Response.Headers;
                h["ETag"] = etag;
                h["Cache-Control"] = "private, max-age=3600";
                h["X-Content-Type-Options"] = "nosniff";
                h["X-SB-KhoTep"] = dau.CheDo;
                if (dau.SuaGoc.HasValue) h["Last-Modified"] = dau.SuaGoc.Value.ToString("R");
                var hoi = ctx.Request.Headers.IfNoneMatch.ToString();
                if (!string.IsNullOrEmpty(hoi) && (hoi == "*" || hoi.Split(',').Any(x => x.Trim().Replace("W/", "") == etag)))
                { ctx.Response.StatusCode = StatusCodes.Status304NotModified; return; }

                var ten = Path.GetFileName(duong);
                var kieu = dau.Kieu;
                if (string.IsNullOrEmpty(kieu) && !kieuTep.TryGetContentType(ten, out kieu)) kieu = "application/octet-stream";
                // tải về ảnh đã chuyển WebP: đổi đuôi tên theo nội dung để máy người dùng mở đúng
                var tenTra = dau.CheDo == KhoTepDoc.WEBP ? Path.GetFileNameWithoutExtension(ten) + ".webp" : ten;
                DatDauTra(ctx, tenTra, taiVe, duoiChayKichBan, Path.GetExtension(ten));

                if (dau.CheDo == KhoTepDoc.ZSTD)
                {
                    ctx.Response.ContentType = kieu!;
                    ctx.Response.ContentLength = dau.CoGoc;
                    h["Accept-Ranges"] = "none";
                    if (HttpMethods.IsHead(ctx.Request.Method)) return;
                    await using var vao = KhoTepDoc.MoKhoi(duong, dau)!;
                    await vao.CopyToAsync(ctx.Response.Body, 1 << 16, ctx.RequestAborted);
                    return;
                }
                await Results.File(khoi, kieu, null, dau.SuaGoc.HasValue ? new DateTimeOffset(dau.SuaGoc.Value) : null, null, enableRangeProcessing: true).ExecuteAsync(ctx);
            });
            DonDem();
        }

        static void DatDauTra(HttpContext ctx, string ten, bool taiVe, HashSet<string> duoiChayKichBan, string? duoiGoc = null)
        {
            var h = ctx.Response.Headers;
            if (duoiChayKichBan.Contains(duoiGoc ?? Path.GetExtension(ten)))
            {
                h["Content-Security-Policy"] = "sandbox; default-src 'none'";
                taiVe = true;
            }
            if (taiVe) h["Content-Disposition"] = "attachment; filename*=UTF-8''" + Uri.EscapeDataString(ten);
        }

        /// <summary>Đọc tệp đánh dấu, nhớ theo ngày sửa (lượt sau không đọc ổ đĩa lần hai).</summary>
        static KhoTepDoc.DauTep? DocDauNho(string duong)
        {
            foreach (var d in new[] { duong, Thu(() => duong.Normalize(System.Text.NormalizationForm.FormC)), Thu(() => duong.Normalize(System.Text.NormalizationForm.FormD)) })
            {
                if (d == null) continue;
                var fi = new FileInfo(d + KhoTepDoc.DUOI_DAU);
                if (!fi.Exists) continue;
                if (_dauNho.TryGetValue(fi.FullName, out var c) && c.sua == fi.LastWriteTimeUtc) return c.dau;
                var dau = KhoTepDoc.DocDau(d);
                if (dau != null) { if (_dauNho.Count > 50000) _dauNho.Clear(); _dauNho[fi.FullName] = (fi.LastWriteTimeUtc, dau); }
                return dau;
            }
            return null;
        }
        static string? Thu(Func<string> f) { try { return f(); } catch { return null; } }

        static async Task<string?> TimBiDanhAsync(string? chuoi, Guid id, CancellationToken huy)
        {
            if (string.IsNullOrEmpty(chuoi)) return null;
            try
            {
                await using var k = new SqlConnection(chuoi); await k.OpenAsync(huy);
                await using var c = new SqlCommand("SELECT LogicalPath FROM dbo.HT_TEP_BIDANH WHERE Id = @id", k);
                c.Parameters.AddWithValue("@id", id);
                var v = await c.ExecuteScalarAsync(huy) as string;
                return string.IsNullOrEmpty(v) || v.Contains("..") || !v.StartsWith("Files/", StringComparison.OrdinalIgnoreCase) ? null : v;
            }
            catch { return null; }
        }

        /// <summary>Dọn bản giải nén đệm cũ hơn 3 ngày (gọi lúc khởi động và mỗi lượt tối ưu).</summary>
        public static void DonDem()
        {
            if (DateTime.UtcNow - _donDem < TimeSpan.FromHours(6)) return;
            _donDem = DateTime.UtcNow;
            try
            {
                if (!Directory.Exists(ThuMucDem)) return;
                foreach (var f in new DirectoryInfo(ThuMucDem).EnumerateFiles())
                    if (f.LastWriteTimeUtc < DateTime.UtcNow.AddDays(-3)) try { f.Delete(); } catch { }
            }
            catch { }
        }
    }
}
