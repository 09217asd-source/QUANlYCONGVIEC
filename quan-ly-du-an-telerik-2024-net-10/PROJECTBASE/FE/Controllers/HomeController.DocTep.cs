using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.StaticFiles;
using System.Net;
using System.Text;

namespace FE.Controllers
{
    /* 06/12/2026 — ĐỌC TỆP TRÊN MÁY CHỦ BE (/Home/Download) cho trình xem tệp chung và nút tải về.
       Lỗi cũ: ghép thẳng BEFileUrl + đường dẫn (không mã hoá, dấu «\» của ảnh chấm công, «~/», «/» đầu thừa),
       không kiểm mã trả về (BE 404 vẫn trả 200 + trang lỗi → trình xem báo «tệp lỗi» dù tệp còn), tên tệp tiếng Việt
       lưu dạng Unicode tổ hợp (NFD — tải lên từ máy Mac) khác dạng trên ổ đĩa. Nay: chuẩn hoá + mã hoá từng đoạn,
       thử lần lượt dạng gốc / NFC / NFD, đúng kiểu nội dung theo đuôi tệp, không có thì trả 404 có lời báo. */
    public partial class HomeController
    {
        private static readonly HttpClient _tepBE = new HttpClient { Timeout = TimeSpan.FromMinutes(5) };
        private static readonly FileExtensionContentTypeProvider _kieuTep = TaoKieuTep();
        /// <summary>12/12/2026: bổ sung kiểu nội dung âm thanh / video mà bảng mặc định của .NET thiếu (tin nhắn thoại .opus, ghi âm .amr…) —
        /// trả đúng kiểu thì trình duyệt (nhất là Safari / iPhone) mới chịu phát thay vì coi là tệp tải về.</summary>
        private static FileExtensionContentTypeProvider TaoKieuTep()
        {
            var p = new FileExtensionContentTypeProvider();
            foreach (var (duoi, kieu) in new[] { (".opus", "audio/ogg"), (".amr", "audio/amr"), (".awb", "audio/amr-wb"), (".flac", "audio/flac"), (".weba", "audio/webm"), (".caf", "audio/x-caf"), (".3ga", "audio/3gpp"), (".m4a", "audio/mp4"), (".mkv", "video/x-matroska"), (".3gp", "video/3gpp") })
                if (!p.Mappings.ContainsKey(duoi)) p.Mappings[duoi] = kieu;
            return p;
        }

        /// <summary>Chuẩn hoá đường dẫn tệp lưu trong DB: «\» → «/», bỏ «~/», «wwwroot/», «/» đầu; null nếu không hợp lệ.</summary>
        internal static string ChuanDuongTep(string duong)
        {
            var d = (duong ?? "").Trim().Replace('\\', '/');
            if (d.StartsWith("~")) d = d.Substring(1);
            d = d.TrimStart('/');
            if (d.StartsWith("wwwroot/", StringComparison.OrdinalIgnoreCase)) d = d.Substring(8);
            while (d.Contains("//")) d = d.Replace("//", "/");
            if (d.Length == 0 || d.Split('/').Any(x => x == "..")) return null;
            return d;
        }

        /// <summary>Đường dẫn tương đối trên máy chủ tệp BE: bỏ tiền tố BEFileUrl (link đầy đủ) rồi chuẩn hoá; null nếu không hợp lệ.</summary>
        internal static string DuongTepBE(string filePath)
        {
            string tho = (filePath ?? "").Trim();
            string beAddress = (FE.Helpers.Common.CauHinh("BEFileUrl") ?? "").Trim();
            if (beAddress.Length > 0 && tho.StartsWith(beAddress, StringComparison.OrdinalIgnoreCase)) tho = tho.Substring(beAddress.Length);
            return ChuanDuongTep(tho);
        }

        /// <summary>06/12/2026: ảnh nhỏ (~360px) cho thẻ tệp ảnh trên máy chủ BE — BE (uploadfile/anh-nho) thu nhỏ + nhớ; ảnh nhỏ / lỗi thì BE trả ảnh gốc.</summary>
        [HttpGet]
        public Task<IActionResult> AnhNho(string file, int? rong, CancellationToken huy)
        {
            var duong = DuongTepBE(file);
            if (duong == null) return Task.FromResult<IActionResult>(new ContentResult { StatusCode = 400, Content = "Đường dẫn ảnh không hợp lệ.", ContentType = "text/plain; charset=utf-8" });
            return LuongBE("uploadfile/anh-nho?file=" + Uri.EscapeDataString(duong) + "&rong=" + Math.Clamp(rong ?? 360, 120, 720), null, huy);
        }

        /// <summary>06/12/2026: xem tài liệu KHÔNG nằm trên máy chủ tệp (lấy từ tệp nén, đính kèm thư, lưu trong DB): .doc .xls .ppt .rtf .odt .ods —
        /// trình duyệt gửi nội dung lên, BE (uploadfile/xem-pdf-tai-len) chuyển PDF rồi trả về; không lưu tệp. Tối đa 80 MB.</summary>
        [HttpPost]
        [RequestSizeLimit(81L * 1024 * 1024)]
        [RequestFormLimits(MultipartBodyLengthLimit = 81L * 1024 * 1024)]
        public Task<IActionResult> XemTepTaiLen(IFormFile file, CancellationToken huy)
        {
            if (file == null || file.Length == 0) return Task.FromResult<IActionResult>(new ContentResult { StatusCode = 400, Content = "Không nhận được tệp.", ContentType = "text/plain; charset=utf-8" });
            if (file.Length > 80L * 1024 * 1024) return Task.FromResult<IActionResult>(new ContentResult { StatusCode = 400, Content = "Tài liệu vượt quá 80 MB, vui lòng tải tệp về.", ContentType = "text/plain; charset=utf-8" });
            var than = new MultipartFormDataContent();
            var luong = new StreamContent(file.OpenReadStream());
            luong.Headers.ContentType = new System.Net.Http.Headers.MediaTypeHeaderValue("application/octet-stream");
            than.Add(luong, "file", "tep" + Path.GetExtension(file.FileName ?? "").ToLowerInvariant());   // chỉ giữ đuôi — tên tệp người dùng không cần gửi đi
            return LuongBE("uploadfile/xem-pdf-tai-len", null, huy, true, than);
        }

        private async Task<IActionResult> TaiTepBE(string filePath, CancellationToken huy, bool xemTaiCho = false)
        {
            string beAddress = (FE.Helpers.Common.CauHinh("BEFileUrl") ?? "").Trim();
            var duong = DuongTepBE(filePath);
            if (duong == null) return new ContentResult { StatusCode = 400, Content = "Đường dẫn tệp không hợp lệ.", ContentType = "text/plain; charset=utf-8" };
            var goc = beAddress.TrimEnd('/') + "/";
            var tenTep = duong.Split('/').Last();

            var thu = new List<string> { duong };
            foreach (var dang in new[] { NormalizationForm.FormC, NormalizationForm.FormD })
            {
                try { var n = duong.Normalize(dang); if (!thu.Contains(n)) thu.Add(n); } catch { }
            }
            var doan = Request.Headers.Range.ToString();
            if (!doan.StartsWith("bytes=", StringComparison.OrdinalIgnoreCase) || doan.Length > 200) doan = "";
            HttpStatusCode? ma = null;
            foreach (var d in thu)
            {
                var url = goc + string.Join("/", d.Split('/').Select(Uri.EscapeDataString));
                HttpResponseMessage kq;
                // 06/12/2026: chuyển tiếp Range (bytes=…) — ảnh trang đầu (đọc mục lục .docx/.pptx ở cuối tệp, hỏi cỡ tệp), video tua/khung hình
                // chỉ cần một đoạn; trước đây cầu luôn tải nguyên tệp. Máy chủ tệp không hỗ trợ Range thì vẫn trả 200 nguyên tệp như cũ.
                var yc = new HttpRequestMessage(HttpMethod.Get, url);
                if (doan.Length > 0) yc.Headers.TryAddWithoutValidation("Range", doan);
                // 12/12/2026: BE /Files/… sau đăng nhập (BE/Helper/TepSauDangNhap.cs) → kèm mã đăng nhập người dùng; chuyển tiếp ETag để trình duyệt dùng bản nhớ (304)
                var maDn = MaDangNhapBE(); if (!string.IsNullOrEmpty(maDn)) yc.Headers.Authorization = new System.Net.Http.Headers.AuthenticationHeaderValue("Bearer", maDn);
                if (xemTaiCho && doan.Length == 0)
                {
                    var inm = Request.Headers.IfNoneMatch.ToString(); if (inm.Length > 0 && inm.Length < 300) yc.Headers.TryAddWithoutValidation("If-None-Match", inm);
                    var ims = Request.Headers.IfModifiedSince.ToString(); if (ims.Length > 0 && ims.Length < 100) yc.Headers.TryAddWithoutValidation("If-Modified-Since", ims);
                }
                try { kq = await _tepBE.SendAsync(yc, HttpCompletionOption.ResponseHeadersRead, huy); }
                catch (OperationCanceledException) { throw; }
                catch (Exception)
                {
                    return new ContentResult { StatusCode = 502, Content = "Không kết nối được máy chủ tệp.", ContentType = "text/plain; charset=utf-8" };
                }
                if (kq.StatusCode == HttpStatusCode.RequestedRangeNotSatisfiable)
                {
                    var cr416 = kq.Content.Headers.ContentRange?.ToString(); kq.Dispose();
                    if (!string.IsNullOrEmpty(cr416)) Response.Headers["Content-Range"] = cr416;
                    return new StatusCodeResult(416);
                }
                if (kq.StatusCode == HttpStatusCode.NotModified) { ChepNhoTep(kq); kq.Dispose(); return new StatusCodeResult(304); }
                if (!kq.IsSuccessStatusCode) { ma = (HttpStatusCode)kq.StatusCode; kq.Dispose(); continue; }
                if (!_kieuTep.TryGetContentType(tenTep, out var kieu)) kieu = "application/octet-stream";
                if (kq.StatusCode == HttpStatusCode.PartialContent)
                {   // một đoạn: chép nguyên trạng 206 + Content-Range (FileStreamResult sẽ đặt lại thành 200)
                    using (kq)
                    {
                        Response.StatusCode = 206;
                        Response.ContentType = kieu;
                        Response.Headers["Accept-Ranges"] = "bytes";
                        if (kq.Content.Headers.ContentRange != null) Response.Headers["Content-Range"] = kq.Content.Headers.ContentRange.ToString();
                        if (kq.Content.Headers.ContentLength is long dai206) Response.ContentLength = dai206;
                        await using var luong206 = await kq.Content.ReadAsStreamAsync(huy);
                        await luong206.CopyToAsync(Response.Body, huy);
                    }
                    return new EmptyResult();
                }
                if (kq.Headers.AcceptRanges.Contains("bytes")) Response.Headers["Accept-Ranges"] = "bytes";
                var luong = await kq.Content.ReadAsStreamAsync(huy);
                HttpContext.Response.RegisterForDispose(kq);
                if (kq.Content.Headers.ContentLength is long dai) HttpContext.Response.ContentLength = dai;
                if (xemTaiCho) { ChepNhoTep(kq); return File(luong, kieu); }   // /Files/…: mở tại chỗ (ảnh, PDF, video) như BE phục vụ trước đây
                return File(luong, kieu, tenTep);
            }
            return new ContentResult { StatusCode = ma == HttpStatusCode.Unauthorized ? 401 : ma == HttpStatusCode.Forbidden ? 403 : 404, Content = ma == HttpStatusCode.Unauthorized ? "Phiên đăng nhập hết hạn — đăng nhập lại để xem tệp." : "Không tìm thấy tệp «" + tenTep + "» trên máy chủ.", ContentType = "text/plain; charset=utf-8" };
        }

        /// <summary>12/12/2026: chép ETag / Last-Modified của BE + nhớ riêng từng người (private — tệp cần đăng nhập, không để máy chủ trung gian nhớ chung).</summary>
        private void ChepNhoTep(HttpResponseMessage kq)
        {
            if (kq.Headers.ETag != null) Response.Headers["ETag"] = kq.Headers.ETag.ToString();
            if (kq.Content?.Headers.LastModified is DateTimeOffset lm) Response.Headers["Last-Modified"] = lm.ToString("R");
            Response.Headers["Cache-Control"] = "private, max-age=3600";
        }
    }
}
