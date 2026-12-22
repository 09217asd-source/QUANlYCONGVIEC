using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers
{
    /* 12/12/2026 — TỆP MÁY CHỦ BE QUA FE, SAU ĐĂNG NHẬP (DOCUMENTS/RaSoat_TongThe_12-12.md mục 3, chủ dự án chọn «cách A — qua FE»).
       Trình duyệt mở /Files/… ngay trên FE (cùng miền, có phiên đăng nhập FE) → FE chuyển tiếp sang BE kèm mã đăng nhập người dùng
       (TaiTepBE ở HomeController.DocTep.cs: chuẩn hoá đường dẫn, thử NFC/NFD, chuyển tiếp Range + ETag). BE kiểm mã (BE/Helper/TepSauDangNhap.cs).
       - Tệp tĩnh có sẵn trong wwwroot/Files của FE vẫn do UseStaticFiles phục vụ trước (không tới đây).
       - Tệp có thể chạy kịch bản (.html/.svg/.xml/.js…) → luôn tải về + CSP sandbox: không bao giờ chạy như trang của FE.
       - Chưa đăng nhập → 401 (fetch / ảnh) — không chuyển hướng sang trang đăng nhập.
       Link trình duyệt trỏ về đây qua FE.Helpers.Common.TepTrinhDuyet() (appsettings FE «TepQuaFE», mặc định bật). */
    public partial class HomeController
    {
        private static readonly HashSet<string> _duoiChayKichBan = new(StringComparer.OrdinalIgnoreCase) { ".html", ".htm", ".xhtml", ".shtml", ".svg", ".svgz", ".xml", ".xsl", ".js", ".mjs", ".swf" };

        [AllowAnonymous]   // tự kiểm đăng nhập bên dưới để trả 401 thay vì trang đăng nhập (ảnh / fetch)
        [HttpGet, HttpHead, Route("Files/{**duong}")]
        public async Task<IActionResult> TepBE(string duong, CancellationToken huy)
        {
            Response.Headers["X-Content-Type-Options"] = "nosniff";
            if (User?.Identity?.IsAuthenticated != true || string.IsNullOrEmpty(MaDangNhapBE()))
            {
                Response.Headers["Cache-Control"] = "no-store";
                return new ContentResult { StatusCode = 401, Content = "Cần đăng nhập để xem tệp.", ContentType = "text/plain; charset=utf-8" };
            }
            var duongTep = "Files/" + (duong ?? "");
            bool chayDuoc = _duoiChayKichBan.Contains(Path.GetExtension(duong ?? ""));
            if (chayDuoc) Response.Headers["Content-Security-Policy"] = "sandbox; default-src 'none'";
            return await TaiTepBE(duongTep, huy, xemTaiCho: !chayDuoc);
        }

        /// <summary>Yêu cầu GET tới máy chủ tệp BE kèm mã đăng nhập người dùng (FE máy chủ tự đọc tệp: xem tài liệu, tải tệp công việc).</summary>
        private HttpRequestMessage TaoYeuCauTepBE(Uri dich)
        {
            var yc = new HttpRequestMessage(HttpMethod.Get, dich);
            var ma = MaDangNhapBE();
            if (!string.IsNullOrEmpty(ma)) yc.Headers.Authorization = new System.Net.Http.Headers.AuthenticationHeaderValue("Bearer", ma);
            return yc;
        }
    }
}
