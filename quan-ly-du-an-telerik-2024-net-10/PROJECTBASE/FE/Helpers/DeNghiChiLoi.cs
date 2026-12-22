using Microsoft.AspNetCore.Http;

namespace FE.Helpers
{
    /// <summary>16/12/2026 — ba màn cũ (Tạm ứng, Thanh toán tạm ứng, Đề nghị thanh toán) chuyển sang «Đề nghị chi».
    /// Người được admin cấp «Đề nghị chi · Mở lại 3 màn cũ» vẫn mở được màn cũ; link sâu tới một phiếu (chuông, Telegram) luôn sang màn mới.</summary>
    public static class DeNghiChiLoi
    {
        public const string QUYEN = "quanlytamung_denghichicontroller";
        public const string QUYEN_CU = "quanlytamung_mancucontroller";

        /// <summary>Lỗi khi mở phiếu: câu nghiệp vụ của máy chủ thì giữ, lỗi kỹ thuật (mạng, mã HTTP, HTML) thì đổi sang câu dễ hiểu.</summary>
        public static string LoiNap(string? m)
        {
            bool kyThuat = string.IsNullOrWhiteSpace(m) || m.Length > 200 || m.Contains('<') || m.StartsWith("Lỗi API") || m.StartsWith("Lỗi hệ thống") || m.StartsWith("Lỗi kết nối") || m.Contains("timeout");
            return kyThuat ? "Chưa tải được phiếu. Kiểm tra mạng rồi tải lại trang; nếu vẫn lỗi, báo quản trị." : m!;
        }

        public static string? Dich(HttpRequest r, string loai, bool moManCu)
        {
            bool linkSau = r.Query.ContainsKey("sbXem");
            if (moManCu && !linkSau) return null;
            var ds = new List<string> { "loai=" + loai };
            foreach (var kv in r.Query)
            {
                if (kv.Key.Equals("loai", StringComparison.OrdinalIgnoreCase)) continue;
                var ten = kv.Key.Equals("sbXem", StringComparison.OrdinalIgnoreCase) ? "phieu" : kv.Key;
                foreach (var v in kv.Value) ds.Add(Uri.EscapeDataString(ten) + "=" + Uri.EscapeDataString(v ?? ""));
            }
            return "/QuanLyTamUng/DeNghiChi?" + string.Join("&", ds);
        }
    }
}
