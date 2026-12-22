using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Authentication.Cookies;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.DataProtection;
using Microsoft.AspNetCore.Mvc;
using MODELS.HETHONG;
using Newtonsoft.Json;
using Newtonsoft.Json.Linq;
using System.Security.Claims;
using System.Security.Cryptography;
using System.Text;

namespace FE.Controllers.HETHONG
{
    /// <summary>
    /// 12/12/2026 — «Đăng nhập với Google» + «Liên kết tài khoản Google» (đặc tả Google SSO phần II; BE TaiKhoanController.Google.cs, BE/Helper/GoogleDangNhap.cs).
    ///   GET /Account/GoogleCauHinh            — trang đăng nhập hỏi có hiện nút không (nhớ 60 giây)
    ///   GET /Account/GoogleBatDau?cheDo=dangnhap|lienket&ReturnUrl=   — tạo state + nonce + PKCE (cookie bảo vệ 10 phút) rồi chuyển tới Google
    ///   GET /Account/GoogleCallback?code&state — kiểm state, BE đổi mã → phiếu → đăng nhập (cookie FE như đăng nhập mật khẩu) hoặc liên kết.
    /// Kết quả / lỗi trả cho trình duyệt qua cookie ngắn «sb_gg_kq» (không đặt thông điệp lên URL); Login.cshtml / sb-google.js đọc rồi xoá.
    /// Không tự tạo tài khoản; Client Secret chỉ ở BE.
    /// </summary>
    public partial class AccountController
    {
        private const string COOKIE_PHIEN = "sb_gg";
        private const string COOKIE_KQ = "sb_gg_kq";
        // nhớ 60 giây theo tên miền (mỗi tên miền có thể là CSDL riêng)
        private static readonly System.Collections.Concurrent.ConcurrentDictionary<string, (DateTime Luc, bool Bat, string? ClientId, string? Hd)> _ggNho = new(StringComparer.OrdinalIgnoreCase);
        /// <summary>Quản trị vừa lưu cấu hình → trang đăng nhập hỏi lại BE ngay.</summary>
        public static void XoaNhoGoogle() => _ggNho.Clear();

        private IDataProtector BaoVe() => HttpContext.RequestServices.GetRequiredService<IDataProtectionProvider>().CreateProtector("SmartBee.GoogleDangNhap.v1");
        private string DiaChiTraVe() => $"{Request.Scheme}://{Request.Host}/Account/GoogleCallback";
        private static string B64Url(byte[] b) => Convert.ToBase64String(b).TrimEnd('=').Replace('+', '-').Replace('/', '_');
        private static string NgauNhien(int n = 32) => B64Url(RandomNumberGenerator.GetBytes(n));
        private static bool LaDuongNoiBo(string? u) => !string.IsNullOrWhiteSpace(u) && u.StartsWith("/") && !u.StartsWith("//") && !u.StartsWith("/\\") && !u.StartsWith("/Account/", StringComparison.OrdinalIgnoreCase);

        private (bool Bat, string? ClientId, string? Hd) GgCauHinh()
        {
            var host = Request.Host.Host ?? "";
            if (_ggNho.TryGetValue(host, out var nho) && DateTime.UtcNow - nho.Luc < TimeSpan.FromSeconds(60)) return (nho.Bat, nho.ClientId, nho.Hd);
            var r = this.LoginAPI("taikhoan/google-cauhinh", new { }, "", Request.Host.Host);
            bool bat = false; string? id = null, hd = null;
            if (r.Status && r.Data != null)
            {
                var o = JObject.Parse(r.Data.ToString()!);
                bat = o.Value<bool?>("Bat") ?? false; id = o.Value<string>("ClientId"); hd = o.Value<string>("Hd");
            }
            if (r.Status || r.Message?.Contains("Lỗi hệ thống") != true) _ggNho[host] = (DateTime.UtcNow, bat, id, hd);
            return (bat, id, hd);
        }

        private void GhiKetQua(object kq)
        {
            Response.Cookies.Append(COOKIE_KQ, Uri.EscapeDataString(JsonConvert.SerializeObject(kq)), new CookieOptions
            { HttpOnly = false, Secure = Request.IsHttps, SameSite = SameSiteMode.Lax, Path = "/", MaxAge = TimeSpan.FromMinutes(2) });
        }

        [AllowAnonymous, HttpGet]
        public JsonResult GoogleCauHinh()
        {
            try { var c = GgCauHinh(); return Json(new { Bat = c.Bat }); }
            catch { return Json(new { Bat = false }); }
        }

        [AllowAnonymous, HttpGet]
        public IActionResult GoogleBatDau(string cheDo, string? ReturnUrl)
        {
            var lienKet = string.Equals(cheDo, "lienket", StringComparison.OrdinalIgnoreCase);
            var veDau = lienKet ? (LaDuongNoiBo(ReturnUrl) ? ReturnUrl! : "/") : "/Account/Index" + (LaDuongNoiBo(ReturnUrl) ? "?ReturnUrl=" + Uri.EscapeDataString(ReturnUrl!) : "");
            var c = GgCauHinh();
            if (!c.Bat || string.IsNullOrWhiteSpace(c.ClientId)) { GhiKetQua(new { Loi = "Đăng nhập Google chưa được bật trên hệ thống." }); return Redirect(veDau); }
            if (lienKet && User?.Identity?.IsAuthenticated != true) return Redirect("/Account/Index");

            var state = NgauNhien(); var nonce = NgauNhien(); var verifier = NgauNhien(48);
            var challenge = B64Url(SHA256.HashData(Encoding.ASCII.GetBytes(verifier)));
            var goi = JsonConvert.SerializeObject(new { s = state, n = nonce, v = verifier, c = lienKet ? "lienket" : "dangnhap", r = LaDuongNoiBo(ReturnUrl) ? ReturnUrl : null, u = User?.Identity?.Name });
            Response.Cookies.Append(COOKIE_PHIEN, BaoVe().Protect(goi), new CookieOptions
            { HttpOnly = true, Secure = Request.IsHttps, SameSite = SameSiteMode.Lax, Path = "/Account", MaxAge = TimeSpan.FromMinutes(10) });

            var q = new Dictionary<string, string?>
            {
                ["client_id"] = c.ClientId, ["redirect_uri"] = DiaChiTraVe(), ["response_type"] = "code", ["scope"] = "openid email profile",
                ["state"] = state, ["nonce"] = nonce, ["code_challenge"] = challenge, ["code_challenge_method"] = "S256", ["prompt"] = "select_account"
            };
            if (!string.IsNullOrWhiteSpace(c.Hd)) q["hd"] = c.Hd;
            return Redirect("https://accounts.google.com/o/oauth2/v2/auth?" + string.Join("&", q.Select(x => x.Key + "=" + Uri.EscapeDataString(x.Value ?? ""))));
        }

        [AllowAnonymous, HttpGet]
        public async Task<IActionResult> GoogleCallback(string? code, string? state, string? error)
        {
            dynamic? goi = null;
            try { var raw = Request.Cookies[COOKIE_PHIEN]; if (!string.IsNullOrEmpty(raw)) goi = JsonConvert.DeserializeObject<JObject>(BaoVe().Unprotect(raw)); } catch { goi = null; }
            Response.Cookies.Delete(COOKIE_PHIEN, new CookieOptions { Path = "/Account" });
            string cheDo = goi?.c ?? "dangnhap"; string? tro = goi?.r;
            bool lienKet = cheDo == "lienket";
            string veLoi = lienKet ? (LaDuongNoiBo(tro) ? tro! : "/") : "/Account/Index" + (LaDuongNoiBo(tro) ? "?ReturnUrl=" + Uri.EscapeDataString(tro!) : "");
            try
            {
                if (!string.IsNullOrEmpty(error)) throw new Exception(error == "access_denied" ? "Bạn đã huỷ đăng nhập Google." : "Google báo lỗi: " + error);
                if (goi == null || string.IsNullOrEmpty(code) || !string.Equals((string?)goi.s, state, StringComparison.Ordinal))
                    throw new Exception("Phiên đăng nhập Google đã hết hạn hoặc không hợp lệ. Vui lòng thử lại.");

                var xt = this.LoginAPI("taikhoan/google-xacthuc", new { Code = code, RedirectUri = DiaChiTraVe(), CodeVerifier = (string)goi.v, Nonce = (string)goi.n }, "", Request.Host.Host);
                if (!xt.Status) throw new Exception(xt.Message);
                var phieu = JObject.Parse(xt.Data!.ToString()!).Value<string>("Phieu");

                if (lienKet)
                {
                    var ten = User?.Identity?.Name;
                    if (string.IsNullOrEmpty(ten) || !string.Equals(ten, (string?)goi.u, StringComparison.OrdinalIgnoreCase)) throw new Exception("Phiên đăng nhập đã thay đổi. Vui lòng đăng nhập lại rồi liên kết.");
                    var info = _cacheService.Get<string>(ten.Trim().ToLower() + "_info");
                    var token = string.IsNullOrEmpty(info) ? "" : JsonConvert.DeserializeObject<MODELTaiKhoan>(info)!.Token;
                    if (string.IsNullOrEmpty(token)) throw new Exception("Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại rồi liên kết.");
                    var lk = this.LoginAPI("taikhoan/google-lienket", new { Phieu = phieu }, token, Request.Host.Host);
                    if (!lk.Status) throw new Exception(lk.Message);
                    var email = JObject.Parse(lk.Data!.ToString()!).Value<string>("Email");
                    GhiKetQua(new { LienKet = true, Email = email });
                    return Redirect(LaDuongNoiBo(tro) ? tro! : "/");
                }

                var dn = this.LoginAPI("taikhoan/google-dangnhap", new { Phieu = phieu }, "", Request.Host.Host);
                if (!dn.Status) throw new Exception(dn.Message);
                // từ đây giống hệt Login mật khẩu (AccountController.Login)
                var userData = JsonConvert.DeserializeObject<MODELTaiKhoan>(dn.Data!.ToString()!)!;
                _cacheService.Set(userData.UserName.ToLower() + "_info", JsonConvert.SerializeObject(userData), 60 * 12);
                FE.Controllers.HETHONG.VaiTroController.XoaNhoQuyenFe(userData.UserName);
                var cfgPhien = this.LoginAPI(URL_API.CAIDATBAOMAT_GETSESSIONTIME, new { }, userData.Token);
                if (cfgPhien.Status) FE.Helpers.Common.SessionTime = JsonConvert.DeserializeObject<int>(cfgPhien.Data!.ToString()!);
                var id = new ClaimsIdentity(new[] { new Claim(ClaimTypes.Name, userData.UserName.ToLower()) }, CookieAuthenticationDefaults.AuthenticationScheme);
                await HttpContext.SignInAsync(new ClaimsPrincipal(id));
                // 14/12/2026: đánh dấu vừa đăng nhập → trang đầu tiên hỏi chọn đơn vị nếu tài khoản thuộc ≥ 2 đơn vị (Header/Default.cshtml)
                Response.Cookies.Append("sb_chon_dv", "1", new CookieOptions { HttpOnly = false, SameSite = SameSiteMode.Lax, Path = "/", Secure = Request.IsHttps, MaxAge = TimeSpan.FromMinutes(10) });
                // về trang đăng nhập để chạy đúng logic chọn trang đầu (trang dùng lần trước / mẫu bố cục / ReturnUrl) như đăng nhập mật khẩu
                GhiKetQua(new { DangNhap = true, UserName = userData.UserName, Data = userData.IsChangePass });
                return Redirect("/Account/Index" + (LaDuongNoiBo(tro) ? "?ReturnUrl=" + Uri.EscapeDataString(tro!) : ""));
            }
            catch (Exception ex)
            {
                GhiKetQua(new { Loi = ex.Message });
                return Redirect(veLoi);
            }
        }
    }
}
