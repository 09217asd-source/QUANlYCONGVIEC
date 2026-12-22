using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Caching.Memory;
using System.Data;
using System.IdentityModel.Tokens.Jwt;

namespace BE.Helper
{
    /// <summary>
    /// 12/12/2026 — CHẶN PHIÊN KHI TÀI KHOẢN BỊ KHOÁ / NHÂN SỰ NGHỈ VIỆC (đặc tả Google SSO phần II; DOCUMENTS/HeThong/dangnhap_google_chanphien_12-12.sql).
    /// Trước đây: khoá tài khoản thì lệnh có kiểm quyền bị chặn sau ≤ 60 giây (quyền rỗng) nhưng ~822 lệnh ActionType.NONE và trang FE chạy tới hết JWT (8 giờ);
    /// nghỉ việc không tự khoá. Nay mọi lệnh mang JWT hỏi dbo.sp_HT_TaiKhoan_KiemPhien (nhớ 30 giây / CSDL × tài khoản):
    ///   - tài khoản khoá / xoá / nghỉ việc (trừ admin, ceo, chưa tới ngày vào làm) → 401 + X-SB-TKKhoa: 1;
    ///   - JWT phát trước dấu phiên (HT_TAIKHOAN_PHIEN.MocHuy — ghi khi phát hiện bị chặn) → 401: mở khoá lại phải đăng nhập lại.
    /// FE không cần sửa: CustomAuthorizeAttribute hỏi BE «ping» mỗi phút → 401 → màn khoá phiên (sb-khoaphien.js); đăng nhập lại bị BE từ chối kèm lời báo.
    /// Công tắc HT_DANGNHAP_GOOGLE_CAUHINH.ChanPhienKhoa (Cấu hình chung › Đăng nhập Google) = 0 → như cũ. Thiếu thủ tục (BE deploy trước SQL) / lỗi CSDL → CHO QUA (không khoá nhầm cả công ty).
    /// Đặt SAU UseAuthorization (ctx.User đã xác thực) và TRƯỚC UyQuyenLamThayMiddleware (xét NGƯỜI THẬT, chưa đổi danh tính).
    /// </summary>
    public class KiemPhienTaiKhoanMiddleware
    {
        public const string THONG_DIEP = "Tài khoản của bạn đã bị khóa hoặc ngừng hoạt động. Vui lòng liên hệ quản trị viên.";
        private static readonly TimeSpan NHO = TimeSpan.FromSeconds(30);
        private readonly RequestDelegate _next;
        public KiemPhienTaiKhoanMiddleware(RequestDelegate next) { _next = next; }

        public sealed record KetQua(bool ConHoatDong, string? LyDo, bool ChanPhien, DateTime? MocHuyUtc);

        /// <summary>Kiểm một tài khoản (dùng cả ở đăng nhập mật khẩu / Google / liên kết). null = không kiểm được (thiếu SP, lỗi) → người gọi cho qua.</summary>
        public static KetQua? Kiem(HttpContext http, Guid taiKhoanId, bool boQuaNho = false)
        {
            try
            {
                var enc = http.RequestServices.GetRequiredService<ENCRYPT.IEncryptDecrypt>();
                var cfg = http.RequestServices.GetRequiredService<IConfiguration>();
                var chuoi = enc.DecryptText(cfg.GetConnectionString("DatabaseContext"));
                var cache = http.RequestServices.GetRequiredService<IMemoryCache>();
                var khoa = "kiemphien:" + (chuoi?.GetHashCode() ?? 0) + ":" + taiKhoanId;
                if (!boQuaNho && cache.TryGetValue(khoa, out KetQua? nho) && nho != null) return nho;
                using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(chuoi);
                cn.Open();
                using var cmd = new SqlCommand("dbo.sp_HT_TaiKhoan_KiemPhien", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 15 };
                cmd.Parameters.Add("@iTaiKhoanId", SqlDbType.UniqueIdentifier).Value = taiKhoanId;
                using var rd = cmd.ExecuteReader();
                if (!rd.Read()) return null;
                var kq = new KetQua(rd.GetBoolean(0), rd.IsDBNull(1) ? null : rd.GetString(1), rd.GetBoolean(2), rd.IsDBNull(3) ? null : DateTime.SpecifyKind(rd.GetDateTime(3), DateTimeKind.Utc));
                cache.Set(khoa, kq, NHO);
                return kq;
            }
            catch { return null; }
        }

        /// <summary>Xoá bản nhớ (khoá / mở tài khoản, huỷ liên kết) — lệnh sau hỏi lại CSDL ngay.</summary>
        public static void XoaNho(HttpContext http, Guid taiKhoanId)
        {
            try
            {
                var enc = http.RequestServices.GetRequiredService<ENCRYPT.IEncryptDecrypt>();
                var cfg = http.RequestServices.GetRequiredService<IConfiguration>();
                var chuoi = enc.DecryptText(cfg.GetConnectionString("DatabaseContext"));
                http.RequestServices.GetRequiredService<IMemoryCache>().Remove("kiemphien:" + (chuoi?.GetHashCode() ?? 0) + ":" + taiKhoanId);
            }
            catch { }
        }

        /// <summary>true = tài khoản bị chặn (công tắc bật + không còn hoạt động).</summary>
        public static bool BiChan(KetQua? kq) => kq != null && kq.ChanPhien && !kq.ConHoatDong;

        public async Task InvokeAsync(HttpContext ctx)
        {
            var u = ctx.User;
            if (u?.Identity?.IsAuthenticated == true)
            {
                var idClaim = u.Claims.FirstOrDefault(c => c.Type == JwtRegisteredClaimNames.Name)?.Value;
                if (Guid.TryParse(idClaim, out var id) && id != Guid.Empty)
                {
                    var kq = Kiem(ctx, id);
                    bool chan = BiChan(kq);
                    if (!chan && kq != null && kq.ChanPhien && kq.MocHuyUtc.HasValue)
                    {
                        // JWT phát trước dấu phiên → token cũ của lần bị khoá trước, không cho sống lại (lệch đồng hồ máy BE / SQL: chừa 5 giây;
                        // không thể có token mới phát giữa lúc khoá và lúc ghi dấu vì đăng nhập đã bị chặn)
                        var iat = u.Claims.FirstOrDefault(c => c.Type == JwtRegisteredClaimNames.Iat)?.Value;
                        var phat = long.TryParse(iat, out var giay) ? DateTimeOffset.FromUnixTimeSeconds(giay).UtcDateTime : DateTime.MinValue;
                        chan = phat < kq.MocHuyUtc.Value.AddSeconds(-5);
                    }
                    if (chan)
                    {
                        ctx.Response.StatusCode = StatusCodes.Status401Unauthorized;
                        ctx.Response.Headers["X-SB-TKKhoa"] = "1";
                        await ctx.Response.WriteAsJsonAsync(new { status = 401, HetPhien = true, TaiKhoanKhoa = true, Message = THONG_DIEP });
                        return;
                    }
                }
            }
            await _next(ctx);
        }
    }
}
