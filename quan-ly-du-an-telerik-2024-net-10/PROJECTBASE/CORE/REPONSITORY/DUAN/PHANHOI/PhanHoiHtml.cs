using System;
using Ganss.Xss;

namespace REPONSITORY.DUAN.PHANHOI
{
    /* 04/12/2026 — Làm sạch HTML bình luận công việc (DUAN_QUANLYCONGVIEC_PHANHOI.NoiDungHtml) TRƯỚC KHI LƯU.
       Trước đây lưu nguyên văn và PopupDetail vẽ thẳng ${item.NoiDungHtml} → ai cũng có thể POST thẳng
       <img src=x onerror=...> / <script> chạy trên máy người mở việc (stored XSS).
       Giữ: định dạng Kendo Editor (chữ, bảng, danh sách, liên kết http/https/mailto, màu/canh lề qua style),
            ảnh dán vào (chỉ data:image/png|jpeg|gif|webp|bmp trên thẻ img), @nhắc tên (<span class="sb-nhac" data-nhac contenteditable>).
       Bỏ: script/iframe/object/form/style, mọi on*=, javascript:/vbscript:, data: ngoài ảnh (kể cả SVG). */
    public static class PhanHoiHtml
    {
        private static readonly HtmlSanitizer _s = Tao();

        private static HtmlSanitizer Tao()
        {
            var s = new HtmlSanitizer();
            s.AllowedAttributes.Add("class");
            s.AllowedAttributes.Add("data-nhac");
            s.AllowedAttributes.Add("contenteditable");
            s.AllowedSchemes.Add("mailto");
            s.AllowedSchemes.Add("data");
            s.FilterUrl += (_, e) =>
            {
                var u = (e.OriginalUrl ?? "").Trim();
                if (!u.StartsWith("data:", StringComparison.OrdinalIgnoreCase)) return;
                var laAnh = string.Equals(e.Tag?.NodeName, "IMG", StringComparison.OrdinalIgnoreCase);
                var kieu = u.Length > 5 ? u.Substring(5).ToLowerInvariant() : "";
                var anhAnToan = kieu.StartsWith("image/png") || kieu.StartsWith("image/jpeg") || kieu.StartsWith("image/jpg")
                    || kieu.StartsWith("image/gif") || kieu.StartsWith("image/webp") || kieu.StartsWith("image/bmp");
                if (!laAnh || !anhAnToan) e.SanitizedUrl = null;
            };
            // contenteditable chỉ chấp nhận "false" (thẻ nhắc tên là một khối, không biến vùng xem thành ô sửa được)
            s.PostProcessNode += (_, e) =>
            {
                if (e.Node is AngleSharp.Dom.IElement el && el.HasAttribute("contenteditable")
                    && !string.Equals(el.GetAttribute("contenteditable"), "false", StringComparison.OrdinalIgnoreCase))
                    el.RemoveAttribute("contenteditable");
            };
            return s;
        }

        /// <summary>HTML an toàn để lưu và hiển thị; null/rỗng giữ nguyên.</summary>
        public static string? LamSach(string? html) => string.IsNullOrWhiteSpace(html) ? html : _s.Sanitize(html);
    }
}
