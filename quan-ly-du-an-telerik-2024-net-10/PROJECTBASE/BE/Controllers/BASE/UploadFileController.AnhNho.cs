using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;

namespace BE.Controllers.BASE
{
    /* 06/12/2026 — ẢNH NHỎ CHO THẺ TỆP (Hồ sơ chung › Tất cả tệp, hộp tệp dự án/công việc): ảnh chụp điện thoại 3–8 MB/ảnh trước đây tải nguyên
       bản cho mỗi thẻ 132px. Máy chủ thu ảnh về cạnh rộng ~360px (JPEG 80%, tự xoay theo EXIF), nhớ trong kho tạm smartbee-xem tới khi tệp gốc đổi
       (dọn sau 7 ngày như bản PDF). Ảnh ≤ 200 KB hoặc lỗi giải mã (thiếu lõi OpenCV…) → trả nguyên ảnh gốc, thẻ vẫn hiện như trước.
       Cùng quyền với xem-pdf (đăng nhập; chỉ đọc tệp trong wwwroot BE). Không SQL. */
    public partial class UploadFileController
    {
        private static readonly HashSet<string> DUOI_ANH_NHO = new(StringComparer.OrdinalIgnoreCase) { ".jpg", ".jpeg", ".jfif", ".png", ".webp", ".bmp", ".tif", ".tiff" };

        [HttpGet, Route("anh-nho")]
        [AttributePermission(Action = ActionType.NONE)]
        public async Task<IActionResult> AnhNho(string file, int? rong, CancellationToken huy)
        {
            var goc = Path.GetFullPath(_webHostEnvironment.WebRootPath).TrimEnd(Path.DirectorySeparatorChar) + Path.DirectorySeparatorChar;
            string duong;
            try { var tg = (file ?? "").Trim().Replace('\\', '/').TrimStart('~').TrimStart('/'); if (tg.StartsWith("wwwroot/", StringComparison.OrdinalIgnoreCase)) tg = tg.Substring(8); duong = Path.GetFullPath(Path.Combine(goc, tg)); } catch { return Content400("Đường dẫn ảnh không hợp lệ."); }
            if (!duong.StartsWith(goc, StringComparison.OrdinalIgnoreCase)) return Content400("Đường dẫn ảnh không hợp lệ.");
            var tep = TimTep(duong);
            if (tep == null) return NotFound();
            var duoi = tep.Extension.ToLowerInvariant();
            if (!DUOI_ANH_NHO.Contains(duoi)) return Content400("Không phải tệp ảnh.");
            Response.Headers["Cache-Control"] = "private,max-age=86400";
            if (tep.Length <= 200 * 1024 || tep.Length > 60L * 1024 * 1024) return TraAnhGoc(tep);

            var w = Math.Clamp(rong ?? 360, 120, 720);
            var khoa = Convert.ToHexString(System.Security.Cryptography.SHA256.HashData(System.Text.Encoding.UTF8.GetBytes(tep.FullName.ToLowerInvariant() + "|" + tep.Length + "|" + tep.LastWriteTimeUtc.Ticks + "|" + w)))[..40];
            var ban = Path.Combine(_khoXem, "an-" + khoa + ".jpg");
            if (!System.IO.File.Exists(ban))
            {
                var khoaGiu = _dangChuyen.GetOrAdd("an-" + khoa, _ => new SemaphoreSlim(1, 1));
                await khoaGiu.WaitAsync(huy);
                try
                {
                    if (!System.IO.File.Exists(ban))
                    {
                        Directory.CreateDirectory(_khoXem); DonKho();
                        var tam = Path.Combine(_khoXem, Guid.NewGuid().ToString("N") + ".tam");
                        await System.IO.File.WriteAllBytesAsync(tam, ThuAnh(tep.FullName, duoi, w), huy);
                        System.IO.File.Move(tam, ban, true);
                    }
                }
                catch (OperationCanceledException) { throw; }
                catch (Exception ex)
                {
                    LogError(string.Format("{0} / {1}", HttpContext.User.Identity?.Name, "Lỗi ẢNH NHỎ"), ex);
                    return TraAnhGoc(tep);   // không thu nhỏ được → ảnh gốc, thẻ vẫn hiện
                }
                finally { khoaGiu.Release(); _dangChuyen.TryRemove("an-" + khoa, out _); }
            }
            return PhysicalFile(ban, "image/jpeg", new DateTimeOffset(tep.LastWriteTimeUtc), null!, enableRangeProcessing: false);
        }

        private IActionResult TraAnhGoc(FileInfo tep)
        {
            new Microsoft.AspNetCore.StaticFiles.FileExtensionContentTypeProvider().TryGetContentType(tep.Name, out var kieu);
            return PhysicalFile(tep.FullName, kieu ?? "application/octet-stream", new DateTimeOffset(tep.LastWriteTimeUtc), null!, enableRangeProcessing: false);
        }

        // Giải mã → (ảnh có kênh trong suốt: lót nền trắng) → thu về cạnh rộng w → JPEG 80%. Ảnh JPEG đọc với ImreadModes.Color để tự xoay theo EXIF.
        private static byte[] ThuAnh(string duong, string duoi, int w)
        {
            var bytes = System.IO.File.ReadAllBytes(duong);
            var trongSuot = duoi is ".png" or ".webp" or ".tif" or ".tiff";
            using var m0 = OpenCvSharp.Cv2.ImDecode(bytes, trongSuot ? OpenCvSharp.ImreadModes.Unchanged : OpenCvSharp.ImreadModes.Color);
            if (m0 == null || m0.Empty()) throw new InvalidOperationException("Không giải mã được ảnh.");
            using var m = new OpenCvSharp.Mat();
            if (m0.Depth() == OpenCvSharp.MatType.CV_16U) m0.ConvertTo(m, OpenCvSharp.MatType.MakeType(OpenCvSharp.MatType.CV_8U, m0.Channels()), 1.0 / 257);   // TIFF/PNG 16 bit
            else if (m0.Depth() != OpenCvSharp.MatType.CV_8U) throw new InvalidOperationException("Độ sâu màu chưa hỗ trợ.");
            else m0.CopyTo(m);
            using var mau = new OpenCvSharp.Mat();
            if (m.Channels() == 4)
            {   // trộn lên nền trắng: mau = rgb*a + 255*(1-a)
                var kenh = OpenCvSharp.Cv2.Split(m);
                try
                {
                    using var a = new OpenCvSharp.Mat(); kenh[3].ConvertTo(a, OpenCvSharp.MatType.CV_32F, 1.0 / 255);
                    var ra = new OpenCvSharp.Mat[3];
                    for (var i = 0; i < 3; i++)
                    {
                        using var nguoc = new OpenCvSharp.Mat(); kenh[i].ConvertTo(nguoc, OpenCvSharp.MatType.CV_32F, -1, 255);   // 255 - c
                        using var tron = new OpenCvSharp.Mat(); OpenCvSharp.Cv2.Multiply(nguoc, a, tron);                              // (255 - c) * a
                        ra[i] = new OpenCvSharp.Mat(); tron.ConvertTo(ra[i], OpenCvSharp.MatType.CV_8U, -1, 255);                        // 255 - (255 - c) * a = c*a + 255*(1-a)
                    }
                    OpenCvSharp.Cv2.Merge(ra, mau); foreach (var r in ra) r.Dispose();
                }
                finally { foreach (var k in kenh) k.Dispose(); }
            }
            else if (m.Channels() == 1) OpenCvSharp.Cv2.CvtColor(m, mau, OpenCvSharp.ColorConversionCodes.GRAY2BGR);
            else m.CopyTo(mau);
            using var nho = new OpenCvSharp.Mat();
            if (mau.Width > w) { var k = (double)w / mau.Width; OpenCvSharp.Cv2.Resize(mau, nho, new OpenCvSharp.Size(w, Math.Max(1, (int)Math.Round(mau.Height * k))), 0, 0, OpenCvSharp.InterpolationFlags.Area); }
            else mau.CopyTo(nho);
            OpenCvSharp.Cv2.ImEncode(".jpg", nho, out var ra2, new OpenCvSharp.ImageEncodingParam(OpenCvSharp.ImwriteFlags.JpegQuality, 80));
            return ra2;
        }
    }
}
