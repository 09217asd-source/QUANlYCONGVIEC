using System.Text.RegularExpressions;

namespace MODELS.COMMON
{
    /// <summary>
    /// 12/12/2026 — vá lỗ hổng đường dẫn tệp (DOCUMENTS/RaSoat_TongThe_12-12.md mục 1): mọi đường dẫn ghép từ dữ liệu người gửi lên
    /// (tên thư mục tạm, tên tệp, đường dẫn xem tệp) đi qua đây để KHÔNG ra ngoài thư mục gốc và không nhận loại tệp chạy được trên máy chủ.
    /// </summary>
    public static class DuongTepAnToan
    {
        // Thư mục tạm tải lên: mọi màn đều sinh GUID (kendo.guid / crypto.randomUUID / Guid.NewGuid) — chỉ nhận chữ, số, «-», «_»
        private static readonly Regex _thuMucTam = new(@"^[A-Za-z0-9_-]{1,100}$", RegexOptions.CultureInvariant);

        // Loại tệp có thể bị máy chủ / IIS chạy hoặc đổi cấu hình → không nhận khi tải lên
        private static readonly HashSet<string> _duoiCam = new(StringComparer.OrdinalIgnoreCase)
        {
            ".exe", ".dll", ".com", ".bat", ".cmd", ".ps1", ".psm1", ".psd1", ".vbs", ".vbe", ".wsf", ".wsh", ".msi", ".msp", ".scr", ".cpl", ".hta", ".jar",
            ".config", ".cshtml", ".vbhtml", ".razor", ".aspx", ".asp", ".ascx", ".ashx", ".asmx", ".axd", ".asax", ".svc", ".soap", ".rem", ".shtml", ".shtm", ".stm",
            ".php", ".phtml", ".jsp", ".cgi", ".pl", ".sh"
        };
        private static readonly char[] _kyTuCam = { '<', '>', ':', '"', '|', '?', '*', '/', '\\', '\0' };

        public static bool LaThuMucTam(string? ten) => !string.IsNullOrWhiteSpace(ten) && _thuMucTam.IsMatch(ten.Trim());

        /// <summary>Đường dẫn đầy đủ của thư mục tạm wwwroot/Files/Temp/UploadFile/{ten}; tên sai dạng → ArgumentException.</summary>
        public static string ThuMucTam(string webRoot, string? ten)
        {
            if (!LaThuMucTam(ten)) throw new ArgumentException("Tên thư mục tải lên không hợp lệ.");
            return TrongGoc(Path.Combine(webRoot, "Files", "Temp", "UploadFile"), ten!.Trim());
        }

        /// <summary>Ghép goc + duongTuongDoi; kết quả phải nằm trong goc (chặn «..», đường dẫn tuyệt đối «C:\…», «\\máy\…»).</summary>
        public static string TrongGoc(string goc, string? duongTuongDoi)
        {
            var g = Path.GetFullPath(goc).TrimEnd(Path.DirectorySeparatorChar, Path.AltDirectorySeparatorChar) + Path.DirectorySeparatorChar;
            var tg = (duongTuongDoi ?? "").Trim();
            if (tg.Length == 0 || tg.IndexOf('\0') >= 0 || tg.Contains(':') || tg.StartsWith("\\\\") || tg.StartsWith("//")) throw new ArgumentException("Đường dẫn tệp không hợp lệ.");
            var d = Path.GetFullPath(Path.Combine(g, tg.TrimStart('/', '\\')));
            if (!d.StartsWith(g, StringComparison.OrdinalIgnoreCase)) throw new ArgumentException("Đường dẫn tệp không hợp lệ.");
            return d;
        }

        /// <summary>Tên tệp gửi lên → chỉ phần tên (bỏ thư mục), không ký tự cấm, không loại tệp chạy được; giữ tên tiếng Việt.</summary>
        public static string TenTep(string? ten)
        {
            var t = (ten ?? "").Replace('\\', '/');
            t = t.Substring(t.LastIndexOf('/') + 1).Trim().TrimEnd('.', ' ');   // Windows tự bỏ «.» / khoảng trắng cuối → «a.aspx.» thành «a.aspx»
            if (t.Length == 0 || t == "." || t == ".." || t.IndexOfAny(_kyTuCam) >= 0 || t.Any(char.IsControl)) throw new ArgumentException("Tên tệp không hợp lệ.");
            if (string.Equals(t, "web.config", StringComparison.OrdinalIgnoreCase) || t.StartsWith(".ht", StringComparison.OrdinalIgnoreCase)) throw new ArgumentException("Không nhận tệp «" + t + "».");
            var duoi = Path.GetExtension(t);
            if (_duoiCam.Contains(duoi)) throw new ArgumentException("Không nhận loại tệp «" + duoi + "» (tệp chạy được trên máy chủ).");
            if (t.Length > 200) t = t.Substring(0, 200 - duoi.Length) + duoi;
            return t;
        }
    }
}
