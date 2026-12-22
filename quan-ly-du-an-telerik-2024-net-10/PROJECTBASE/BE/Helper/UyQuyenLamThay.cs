using REPONSITORY.HETHONG.UYQUYEN;
using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Text.RegularExpressions;

namespace BE.Helper
{
    /// <summary>
    /// 06/12/2026 — «Làm thay» theo uỷ quyền tài khoản (thiết kế: DOCUMENTS/HeThong/UyQuyen_TaiKhoan_06-12.md).
    /// FE gửi header X-SB-LAMTHAY = TAIKHOAN.Id người uỷ quyền khi người dùng bật «đang làm thay cho X».
    /// Middleware (đặt SAU UseAuthorization — đặt trước thì [Authorize(AuthenticationSchemes)] của BaseController xác thực lại và ghi đè danh tính):
    ///   1. Kiểm uỷ quyền còn hiệu lực, TOÀN BỘ + cho làm thay, từ X đến người đăng nhập thật (sp_HT_UYQUYEN_KiemLamThay, nhớ 30 giây).
    ///      Không hợp lệ → từ chối lệnh (không lặng lẽ chạy dưới tên người đăng nhập).
    ///   2. Chặn thao tác không làm thay được (quản trị tài khoản / phân quyền / uỷ quyền / mật khẩu / mở khoá / huỷ vĩnh viễn).
    ///   3. Đổi danh tính lệnh thành X (claim "name" = X.Id, Identity.Name = X.UserName) → mọi service/SP xử lý như X;
    ///      giữ người thật ở claim sb_thuchien_id / sb_thuchien_user và HttpContext.Items[KHOA].
    ///   4. Ghi HT_UYQUYEN_NHATKY mỗi lệnh ghi (người thật + người được làm thay + đường dẫn).
    /// AttributePermission đọc Items[KHOA] để xét quyền = quyền vai trò của X ∩ phạm vi (không cộng quyền người thật, không bắc cầu).
    /// </summary>
    public class UyQuyenLamThayMiddleware
    {
        public const string HEADER = "X-SB-LAMTHAY";
        public const string KHOA = "sb_lamthay";
        private readonly RequestDelegate _next;
        public UyQuyenLamThayMiddleware(RequestDelegate next) { _next = next; }

        // Màn quản trị không làm thay (khớp dbo.fn_HT_UYQUYEN_LoaiTru) — chặn cả đọc lẫn ghi
        private static readonly HashSet<string> _chanController = new(StringComparer.OrdinalIgnoreCase)
        { "menu", "nhomquyen", "vaitro", "caidatbaomat", "license", "loaitaikhoan", "taikhoanchuyen", "phanquyen" };
        // Controller chỉ chặn GHI (trang khác vẫn đọc combobox / cấu hình của chúng)
        private static readonly HashSet<string> _chanGhiController = new(StringComparer.OrdinalIgnoreCase) { "taikhoan", "cauhinhhethong" };
        // Lệnh chỉ đọc / hiện diện của hai controller trên mà tên không giống lệnh đọc — vẫn cho chạy khi làm thay
        private static readonly HashSet<string> _choPhep = new(StringComparer.OrdinalIgnoreCase) { "is-truongphong", "online-roi-di", "online-heartbeat", "huongdan-phien-ban" };
        // Thao tác không làm thay ở mọi controller
        private static readonly Regex _chanThaoTac = new(@"uy-?quyen|uyquyen|mat-?khau|matkhau|password|doi-?pass|mo-?khoa|mokhoa|vinh-?vien|vinhvien|chu-?ky|chuky|login|logout|dang-?nhap",
            RegexOptions.IgnoreCase | RegexOptions.Compiled);
        private static readonly Regex _ghi = new(@"insert|update|delete|create|save|import|approve|assign|move|change|reset|post-|luu|xoa|them|sua|duyet|gui|chot|xac-?nhan|giao|chuyen|cap-?nhat|dong-?bo|tra-?lai|huy|khoa|ky|nop|trinh|tao|ghi|upload|tai-?len|dinh-?kem|phuc-?hoi|mo-?lai|ket-?thuc|hoan-?thanh",
            RegexOptions.IgnoreCase | RegexOptions.Compiled);
        private static readonly Regex _doc = new(@"(^|[/-])(get|list|danh-?sach|combo-?box|tim|tra-?cuu|xem|doc|thong-?ke|download|chi-?tiet|by-?id|heartbeat|dem|dashboard|bao-?cao|tong-?hop|lich-?su|nhat-?ky)",
            RegexOptions.IgnoreCase | RegexOptions.Compiled);

        /// <summary>Lệnh có ghi dữ liệu (để ghi nhật ký làm thay): khớp từ khoá ghi, hoặc không giống lệnh đọc</summary>
        public static bool LaGhi(string action) => _ghi.IsMatch(action) || !_doc.IsMatch(action);

        public static string? LyDoChan(string controller, string action)
        {
            if (_chanController.Contains(controller)) return "Màn quản trị tài khoản / phân quyền không làm thay được.";
            // Chat nội bộ là trao đổi riêng của người uỷ quyền: không đọc / gửi thay
            if (controller.Equals("chat", StringComparison.OrdinalIgnoreCase) || (controller.Equals("thongbao", StringComparison.OrdinalIgnoreCase) && action.StartsWith("chat", StringComparison.OrdinalIgnoreCase)))
                return "Chat nội bộ không làm thay được — dùng tài khoản của bạn.";
            if (_chanThaoTac.IsMatch(action)) return "Thao tác này (uỷ quyền, mật khẩu, chữ ký, mở khoá, huỷ vĩnh viễn) không làm thay được — người uỷ quyền tự thực hiện.";
            if (_chanGhiController.Contains(controller) && LaGhi(action) && !action.StartsWith("get-", StringComparison.OrdinalIgnoreCase) && !_choPhep.Contains(action))
                return "Không sửa tài khoản / cấu hình hệ thống khi đang làm thay.";
            return null;
        }

        private static async Task TuChoi(HttpContext ctx, string thongDiep)
        {
            ctx.Response.StatusCode = 200;   // FE đọc thông điệp như lỗi nghiệp vụ (giống AttributePermission)
            await ctx.Response.WriteAsJsonAsync(new { status = MODELS.COMMON.StatusCode.BadRequest, Message = thongDiep, Data = "" });
        }

        public async Task InvokeAsync(HttpContext ctx)
        {
            var h = ctx.Request.Headers[HEADER].FirstOrDefault();
            if (string.IsNullOrWhiteSpace(h) || ctx.User?.Identity?.IsAuthenticated != true) { await _next(ctx); return; }

            var idThat = ctx.User.Claims.FirstOrDefault(c => c.Type == JwtRegisteredClaimNames.Name)?.Value;
            if (!Guid.TryParse(h.Trim(), out var choId) || !Guid.TryParse(idThat, out var thatId)) { await TuChoi(ctx, "Chế độ làm thay không hợp lệ. Bấm «Thoát làm thay» rồi thử lại."); return; }
            if (choId == thatId) { await _next(ctx); return; }

            var svc = ctx.RequestServices.GetService<IUyQuyenService>();
            var lt = svc?.KiemLamThay(thatId, choId);
            var userThat = ctx.User.Identity?.Name;
            var duong = (ctx.Request.Path.Value ?? "").ToLowerInvariant();
            var ip = ctx.Connection.RemoteIpAddress?.ToString();
            var ph = ctx.Request.Headers["X-SB-PH"].FirstOrDefault();
            if (lt == null)
            {
                await TuChoi(ctx, "Uỷ quyền làm thay đã hết hiệu lực hoặc đã bị thu hồi. Bấm «Thoát làm thay» để làm việc bằng tài khoản của bạn.");
                return;
            }

            // /api/{controller}/{action}
            var phan = duong.Trim('/').Split('/');
            var controller = phan.Length > 1 && phan[0] == "api" ? phan[1] : (phan.FirstOrDefault() ?? "");
            var action = phan.Length > 2 && phan[0] == "api" ? string.Join('/', phan.Skip(2)) : (phan.Length > 1 ? string.Join('/', phan.Skip(1)) : "");
            var chan = LyDoChan(controller, action);
            if (chan != null)
            {
                svc!.GhiNhatKy(lt.UyQuyenId, thatId, userThat, choId, lt.LamThayChoUser, "TUCHOI", duong, ph, ip);
                await TuChoi(ctx, chan);
                return;
            }

            // Đổi danh tính lệnh thành người uỷ quyền, giữ người thật
            if (ctx.User.Identity is ClaimsIdentity goc)
            {
                var claims = goc.Claims.Where(c => c.Type != JwtRegisteredClaimNames.Name && c.Type != goc.NameClaimType
                                                && c.Type != JwtRegisteredClaimNames.UniqueName && !c.Type.StartsWith("sb_")).ToList();
                claims.Add(new Claim(JwtRegisteredClaimNames.Name, choId.ToString()));
                claims.Add(new Claim(goc.NameClaimType, lt.LamThayChoUser));
                if (goc.NameClaimType != JwtRegisteredClaimNames.UniqueName) claims.Add(new Claim(JwtRegisteredClaimNames.UniqueName, lt.LamThayChoUser));
                claims.Add(new Claim("sb_thuchien_id", thatId.ToString()));
                claims.Add(new Claim("sb_thuchien_user", userThat ?? ""));
                claims.Add(new Claim("sb_uyquyen_id", lt.UyQuyenId.ToString()));
                ctx.User = new ClaimsPrincipal(new ClaimsIdentity(claims, goc.AuthenticationType, goc.NameClaimType, goc.RoleClaimType));
            }
            ctx.Items[KHOA] = lt;
            if (LaGhi(action)) svc!.GhiNhatKy(lt.UyQuyenId, thatId, userThat, choId, lt.LamThayChoUser, "THAOTAC", duong, ph, ip);
            await _next(ctx);
        }
    }
}
