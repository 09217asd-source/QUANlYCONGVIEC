using FE.Models;
using Microsoft.AspNetCore.Mvc;
using Newtonsoft.Json;
using Newtonsoft.Json.Linq;
using System.Runtime.Caching;

namespace FE.Controllers.HETHONG
{
    // 06/12/2026 — UỶ QUYỀN TÀI KHOẢN (màn /TaiKhoan/UyQuyen): mọi tài khoản dùng được, không thêm quyền mới.
    // Lối vào: menu cá nhân (header) «Uỷ quyền», Cấu hình hệ thống › tab Uỷ quyền, thông báo chuông.
    // BE: api/taikhoan/uyquyen-* (BE/Controllers/HETHONG/TaiKhoanController.UyQuyen.cs) — người đăng nhập lấy từ token.
    // Thiết kế: DOCUMENTS/HeThong/UyQuyen_TaiKhoan_06-12.md
    public partial class TaiKhoanController
    {
        private static readonly HashSet<string> _uqLenh = new(StringComparer.OrdinalIgnoreCase)
        { "danh-sach", "chi-tiet", "luu", "thu-hoi", "quyen-cua-toi", "tai-khoan", "nhat-ky" };

        public IActionResult UyQuyen()
        {
            ViewData["Breadcrumbs"] = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Uỷ quyền", Url = "#", IsActive = true }
            };
            var u = GetUserThat();
            ViewBag.UqLaQuanTri = CeoHoacCo("taikhoan_uyquyenquantricontroller") || FE.Helpers.Common.LaToanQuyen(GetUserName());   // 12/12/2026: + «Toàn quyền như admin»
            ViewBag.UqToi = u?.Id.ToString();
            var lt = FE.Helpers.Common.LamThay(HttpContext, u?.Id.ToString());
            ViewBag.UqLamThayId = lt?.Id.ToString();
            ViewBag.UqLamThayTen = lt?.Ten;
            return View("~/Views/HeThong/TaiKhoan/UyQuyen.cshtml");
        }

        /// <summary>Cầu nối các lệnh uỷ quyền (chỉ danh sách trắng _uqLenh). Luôn gọi BE bằng tài khoản THẬT (kể cả khi đang làm thay).</summary>
        [HttpPost]
        public async Task<IActionResult> UyQuyenGoi(string lenh)
        {
            if (string.IsNullOrWhiteSpace(lenh) || !_uqLenh.Contains(lenh)) return Json(new { IsSuccess = false, Message = "Lệnh không hợp lệ.", Data = "" });
            HttpContext.Items["sb_khonglamthay"] = true;
            System.Text.Json.JsonElement body;
            try
            {
                using var sr = new StreamReader(Request.Body);
                var txt = await sr.ReadToEndAsync();
                body = System.Text.Json.JsonDocument.Parse(string.IsNullOrWhiteSpace(txt) ? "{}" : txt).RootElement.Clone();
                if (body.ValueKind != System.Text.Json.JsonValueKind.Object) throw new FormatException();
            }
            catch { return Json(new { IsSuccess = false, Message = "Dữ liệu gửi lên không hợp lệ.", Data = "" }); }
            var r = await PostAPIAsync("taikhoan/uyquyen-" + lenh.ToLowerInvariant(), body);
            if (r.Status && (lenh.Equals("luu", StringComparison.OrdinalIgnoreCase) || lenh.Equals("thu-hoi", StringComparison.OrdinalIgnoreCase)))
            {
                // Người nhận thấy menu / nút mới ngay (bộ nhớ quyền FE của họ giữ 60 phút)
                try { UqXoaNhoFe(JObject.Parse(r.Data?.ToString() ?? "{}")["NguoiNhanUserName"]?.ToString()); } catch { }
                UqXoaNhoFe(GetUserName());
            }
            return Json(new { IsSuccess = r.Status, r.Message, Data = r.Status ? r.Data?.ToString() : "" });
        }

        /// <summary>Bật «làm thay cho X»: BE xác nhận uỷ quyền (toàn bộ + cho làm thay, còn hạn) rồi mới đặt cookie</summary>
        [HttpPost]
        public async Task<IActionResult> UyQuyenLamThay(Guid id)
        {
            HttpContext.Items["sb_khonglamthay"] = true;
            var r = await PostAPIAsync("taikhoan/uyquyen-bat-lam-thay", new { Id = id });
            if (!r.Status) return Json(new { IsSuccess = false, r.Message });
            var d = JObject.Parse(r.Data?.ToString() ?? "{}");
            var ten = d["LamThayChoTen"]?.ToString(); if (string.IsNullOrWhiteSpace(ten)) ten = d["LamThayChoUser"]?.ToString();
            Response.Cookies.Append(FE.Helpers.Common.COOKIE_LAMTHAY, GetUserIdThat() + "|" + id + "|" + Uri.EscapeDataString(ten ?? ""),
                new CookieOptions { HttpOnly = true, SameSite = SameSiteMode.Lax, Secure = Request.IsHttps, IsEssential = true, Path = "/" });
            UqXoaNhoFe(GetUserName());
            return Json(new { IsSuccess = true, Message = "Đang làm thay cho " + ten });
        }

        [HttpPost]
        public async Task<IActionResult> UyQuyenThoatLamThay()
        {
            var lt = FE.Helpers.Common.LamThay(HttpContext, GetUserIdThat());
            HttpContext.Items["sb_khonglamthay"] = true;
            Response.Cookies.Delete(FE.Helpers.Common.COOKIE_LAMTHAY, new CookieOptions { Path = "/" });
            if (lt != null) await PostAPIAsync("taikhoan/uyquyen-tat-lam-thay", new { Id = lt.Value.Id });
            UqXoaNhoFe(GetUserName());
            return Json(new { IsSuccess = true });
        }

        /// <summary>Xoá bộ nhớ quyền + menu FE của một người (role, roleLT…, menu, menu_bk)</summary>
        private static void UqXoaNhoFe(string? userName)
        {
            if (string.IsNullOrWhiteSpace(userName)) return;
            foreach (var k in MemoryCache.Default.Select(x => x.Key).ToList())
            {
                if (!MODELS.COMMON.UserCacheKey.BelongsTo(k, userName) && !k.StartsWith(userName.Trim().ToLowerInvariant() + "_menu_", StringComparison.OrdinalIgnoreCase)) continue;
                var u = userName.Trim();
                if (k.Length <= u.Length + 1) continue;
                var duoi = k[(u.Length + 1)..];
                if (duoi.StartsWith("role", StringComparison.OrdinalIgnoreCase) || duoi.StartsWith("menu", StringComparison.OrdinalIgnoreCase)) MemoryCache.Default.Remove(k);
            }
        }
    }
}
