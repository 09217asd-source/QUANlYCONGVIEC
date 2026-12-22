using Microsoft.AspNetCore.Http;
using Newtonsoft.Json.Linq;
using System;
using System.Collections.Concurrent;
using System.Linq;
using System.Net.Http;
using System.Threading.Tasks;

namespace FE.Helpers
{
    /// <summary>
    /// 06/12/2026 — LicenseValidationMiddleware: bản quyền kiểm THẲNG từ Google Apps Script, stateless (BE REPONSITORY/HETHONG/BanQuyenService.cs
    /// gọi Google, nhớ kết quả ĐƯỢC PHÉP 15 phút trong IMemoryCache theo bound; không lưu khoá / DB / ổ đĩa).
    /// Hỏi BE api/License/trangthai-moi theo TÊN MIỀN người dùng đang mở (header X-SB-Host); FE chỉ nhớ kết quả được phép 1 phút, bị từ chối không nhớ.
    /// Khi Google Sheet bật «Chặn» cho máy chủ (Google trả enforce = true) và Google trả allowed == false (PENDING / EXPIRED / LOCKED / mất kết nối) → mọi trang (kể cả
    /// đăng nhập) chuyển về /License/Waiting (trang tĩnh, không ô nhập, tự hỏi lại mỗi 10 giây); lệnh AJAX nhận 403 + JSON (BanQuyen=true).
    /// Luôn cho qua: localhost/127.0.0.1, /License/Waiting, /License/Kiem, /Account/Logout, /Home/Error, tệp tĩnh,
    /// action [AllowAnonymous] ngoài AccountController (chấm công QR công khai của thời vụ, webhook Zalo…), lệnh AJAX phát ra từ trang /License.
    /// Người đã đăng nhập vẫn mở được /License (xem trạng thái, «Kiểm tra lại ngay»).
    /// BE không trả lời được → cho qua (BE SercurityFilter vẫn tự chặn lệnh nghiệp vụ).
    /// </summary>
    public class BanQuyenMiddleware
    {
        public class TrangThaiBQ
        {
            public string TrangThai { get; set; } = "";
            public string LyDo { get; set; } = "";
            public bool HopLe { get; set; }
            public bool BoQua { get; set; }
            public bool Enforce { get; set; }
            public bool ChoPhep { get; set; } = true;
            public string CanhBao { get; set; } = "";
            public int? ConNgay { get; set; }
            public string Bound { get; set; } = "";
            public bool ChoKichHoat => TrangThai == "PENDING";
        }

        private static readonly ConcurrentDictionary<string, (DateTime Luc, TrangThaiBQ? Kq)> _nho = new(StringComparer.OrdinalIgnoreCase);
        public static void XoaNho() => _nho.Clear();

        private static readonly string[] _mien = { "/license", "/account/logout", "/home/error", "/cauhinhhethong/banquyen", "/lib/", "/css/", "/js/", "/images/", "/img/", "/fonts/", "/uploads/", "/favicon", "/notificationhub" };

        private readonly RequestDelegate _next;
        public BanQuyenMiddleware(RequestDelegate next) { _next = next; }

        public static bool LaLocalhost(string? host) => !string.IsNullOrEmpty(host) && (host.Equals("localhost", StringComparison.OrdinalIgnoreCase) || host.EndsWith(".localhost", StringComparison.OrdinalIgnoreCase) || host == "127.0.0.1" || host == "::1" || host == "[::1]");

        public static async Task<TrangThaiBQ?> HoiTrangThai(string host)
        {
            host = (host ?? "").Trim();
            if (_nho.TryGetValue(host, out var n) && DateTime.UtcNow - n.Luc < TimeSpan.FromMinutes(n.Kq == null ? 0.25 : (n.Kq.ChoPhep ? 1 : 0))) return n.Kq;
            var kq = await GoiBE("License/trangthai-moi", host);
            if (_nho.Count > 100) _nho.Clear();
            _nho[host] = (DateTime.UtcNow, kq);
            return kq;
        }

        /// <summary>Trang chờ hỏi mỗi 10 giây: BE hỏi lại thẳng Google (bỏ qua bộ nhớ RAM) rồi trả trạng thái (không nhớ)</summary>
        public static async Task<TrangThaiBQ?> KiemKichHoat(string host)
        {
            var kq = await GoiBE("License/kiem-kichhoat", (host ?? "").Trim());
            if (kq != null && kq.ChoPhep) XoaNho();
            return kq;
        }

        private static async Task<TrangThaiBQ?> GoiBE(string duongDan, string host)
        {
            TrangThaiBQ? kq = null;
            try
            {
                using var client = Common.TaoClient();
                client.Timeout = TimeSpan.FromSeconds(25);   // BE có thể đồng bộ với Apps Script (tối đa ~20 giây, 1 lần / 24 giờ)
                client.BaseAddress = new Uri(Common.CauHinh("BEUrl"));
                using var rq = new HttpRequestMessage(HttpMethod.Post, duongDan) { Content = new StringContent("{}", System.Text.Encoding.UTF8, "application/json") };
                rq.Headers.TryAddWithoutValidation("X-SB-Host", host);
                using var rs = await client.SendAsync(rq).ConfigureAwait(false);
                if (rs.IsSuccessStatusCode)
                {
                    var o = JObject.Parse(await rs.Content.ReadAsStringAsync().ConfigureAwait(false));
                    var ok = o.GetValue("success", StringComparison.OrdinalIgnoreCase)?.Value<bool>() ?? false;
                    var d = o.GetValue("result", StringComparison.OrdinalIgnoreCase) as JObject;
                    if (ok && d != null)
                        kq = new TrangThaiBQ
                        {
                            TrangThai = d.GetValue("TrangThai", StringComparison.OrdinalIgnoreCase)?.ToString() ?? "",
                            LyDo = d.GetValue("LyDo", StringComparison.OrdinalIgnoreCase)?.ToString() ?? "",
                            HopLe = d.GetValue("HopLe", StringComparison.OrdinalIgnoreCase)?.Value<bool>() ?? false,
                            BoQua = d.GetValue("BoQua", StringComparison.OrdinalIgnoreCase)?.Value<bool>() ?? false,
                            Enforce = d.GetValue("Enforce", StringComparison.OrdinalIgnoreCase)?.Value<bool>() ?? false,
                            ChoPhep = d.GetValue("ChoPhep", StringComparison.OrdinalIgnoreCase)?.Value<bool>() ?? true,
                            CanhBao = d.GetValue("CanhBao", StringComparison.OrdinalIgnoreCase)?.ToString() ?? "",
                            ConNgay = d.GetValue("ConNgay", StringComparison.OrdinalIgnoreCase)?.Type == JTokenType.Integer ? d.GetValue("ConNgay", StringComparison.OrdinalIgnoreCase)!.Value<int>() : null,
                            Bound = d.GetValue("Bound", StringComparison.OrdinalIgnoreCase)?.ToString() ?? ""
                        };
                }
            }
            catch { kq = null; }
            return kq;
        }

        public async Task InvokeAsync(HttpContext ctx)
        {
            var host = ctx.Request.Host.Host;
            var duong = (ctx.Request.Path.Value ?? "/").ToLowerInvariant();
            var ep = ctx.GetEndpoint();
            var tenCtl = ep?.Metadata.GetMetadata<Microsoft.AspNetCore.Mvc.Controllers.ControllerActionDescriptor>()?.ControllerName ?? "";
            bool daDangNhap = ctx.User?.Identity?.IsAuthenticated ?? false;
            bool trangQuanTri = duong == "/license" || duong.StartsWith("/license/index") || duong.StartsWith("/license/api") || duong.StartsWith("/license/trangthai") || duong.StartsWith("/cauhinhhethong/banquyen");
            bool choQua = LaLocalhost(host)
                || _mien.Any(m => duong.StartsWith(m)) && (!trangQuanTri || daDangNhap)
                || System.IO.Path.HasExtension(duong)
                || (ep?.Metadata.GetMetadata<Microsoft.AspNetCore.Authorization.IAllowAnonymous>() != null && !tenCtl.Equals("Account", StringComparison.OrdinalIgnoreCase));
            if (!choQua)
            {
                var refPath = "";
                try { if (Uri.TryCreate(ctx.Request.Headers.Referer.ToString(), UriKind.Absolute, out var u)) refPath = u.AbsolutePath.ToLowerInvariant(); } catch { }
                bool ajax = ctx.Request.Headers["X-Requested-With"] == "XMLHttpRequest" || ctx.Request.Headers.Accept.ToString().Contains("application/json") || ctx.Request.Headers["Sec-Fetch-Dest"] == "empty" || !HttpMethods.IsGet(ctx.Request.Method);
                if (ajax && (refPath.StartsWith("/license") || refPath.StartsWith("/cauhinhhethong/banquyen"))) choQua = true;   // lệnh layout/menu của chính trang License
                if (!choQua)
                {
                    var kq = await HoiTrangThai(host);
                    if (kq != null && !kq.ChoPhep)
                    {
                        if (ajax)
                        {
                            ctx.Response.StatusCode = StatusCodes.Status403Forbidden;
                            ctx.Response.Headers["X-SB-BanQuyen"] = "1";
                            ctx.Response.ContentType = "application/json; charset=utf-8";
                            await ctx.Response.WriteAsync(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = false, BanQuyen = true, Message = "Bản quyền phần mềm: " + kq.LyDo }));
                            return;
                        }
                        ctx.Response.Redirect("/License/Waiting");
                        return;
                    }
                }
            }
            await _next(ctx);
        }
    }
}
