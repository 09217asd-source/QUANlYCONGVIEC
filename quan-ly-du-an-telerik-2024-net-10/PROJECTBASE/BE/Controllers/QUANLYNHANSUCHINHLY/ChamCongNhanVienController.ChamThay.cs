using BE.Helper;
using ENCRYPT;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using MODELS.COMMON;
using System.Data;

namespace BE.Controllers.QUANLYNHANSUCHINHLY
{
    // 16/12/2026 — GIAO NGƯỜI LAO ĐỘNG CHẤM THAY BẰNG MÃ QR CÁ NHÂN (không cần tài khoản hệ thống) → dbo.sp_CL_CHAMTHAY (DOCUMENTS/ChamCong/ChamThayQr/chamthay_qr_16-12.sql).
    //  - chamthay-{giao|bo|ct|ls}: quản lý đã đăng nhập; SQL kiểm quyền chấm công dự án + chức năng «Giao chấm thay bằng QR» (SYS_MENU, admin bật / tắt).
    //  - chamthaycong-{xem|xacminh|vaora|dd|khai|bosung}: [AllowAnonymous] — chỉ bằng mã QR cá nhân + điện thoại đã xác nhận; SQL kiểm phạm vi, khoá tháng và tự ghi lịch sử từng lượt.
    public partial class ChamCongNhanVienController
    {
        private static readonly HashSet<string> _chamThayLenh = new(StringComparer.OrdinalIgnoreCase) { "giao", "bo", "ct", "ls" };
        private static readonly HashSet<string> _chamThayCong = new(StringComparer.OrdinalIgnoreCase) { "xem", "xacminh", "vaora", "dd", "khai", "bosung" };

        [HttpPost, Route("chamthay-{lenh}")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult ChamThay(string lenh, [FromBody] System.Text.Json.JsonElement? r)
        {
            var nguoi = (User?.Identity?.Name ?? "").Trim();
            if (string.IsNullOrWhiteSpace(lenh) || !_chamThayLenh.Contains(lenh)) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.BadRequest, "Chức năng không hợp lệ."));
            if (nguoi.Length == 0) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.BadRequest, "Vui lòng đăng nhập."));
            return ChamThaySp("cthay-" + lenh.ToLowerInvariant(), r, nguoi);
        }

        [HttpPost, Route("chamthaycong-{lenh}")]
        [AllowAnonymous]
        [RequestSizeLimit(512 * 1024)]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult ChamThayCong(string lenh, [FromBody] System.Text.Json.JsonElement? r)
        {
            if (string.IsNullOrWhiteSpace(lenh) || !_chamThayCong.Contains(lenh)) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.BadRequest, "Chức năng không hợp lệ."));
            return ChamThaySp("cthay-qr-" + lenh.ToLowerInvariant(), r, null);
        }

        private IActionResult ChamThaySp(string lenh, System.Text.Json.JsonElement? r, string? nguoi)
        {
            try
            {
                string json = "{}"; string? ip = null, tb = null;
                if (r.HasValue && r.Value.ValueKind == System.Text.Json.JsonValueKind.Object)
                {
                    // IP / thiết bị do máy chủ FE ghi vào (_ip, _tb); gọi thẳng BE thì lấy theo kết nối
                    if (r.Value.TryGetProperty("_ip", out var a) && a.ValueKind == System.Text.Json.JsonValueKind.String) ip = a.GetString();
                    if (r.Value.TryGetProperty("_tb", out var b) && b.ValueKind == System.Text.Json.JsonValueKind.String) tb = b.GetString();
                    json = r.Value.GetRawText();
                }
                ip ??= HttpContext.Connection.RemoteIpAddress?.ToString();
                tb ??= Request.Headers.UserAgent.ToString();
                var enc = HttpContext.RequestServices.GetRequiredService<IEncryptDecrypt>();
                var cfg = HttpContext.RequestServices.GetRequiredService<IConfiguration>();
                using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
                cn.Open();
                using var cmd = new SqlCommand("dbo.sp_CL_CHAMTHAY", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 120 };
                cmd.Parameters.Add("@iLenh", SqlDbType.VarChar, 30).Value = lenh;
                cmd.Parameters.Add("@iJson", SqlDbType.NVarChar, -1).Value = json;
                cmd.Parameters.Add("@iNguoi", SqlDbType.NVarChar, 100).Value = (object?)nguoi ?? DBNull.Value;
                cmd.Parameters.Add("@iIP", SqlDbType.VarChar, 64).Value = (object?)(ip?.Length > 64 ? ip[..64] : ip) ?? DBNull.Value;
                cmd.Parameters.Add("@iThietBi", SqlDbType.NVarChar, 400).Value = (object?)(tb?.Length > 400 ? tb[..400] : tb) ?? DBNull.Value;
                var sb = new System.Text.StringBuilder();
                using (var rd = cmd.ExecuteReader()) { while (rd.Read()) if (!rd.IsDBNull(0)) sb.Append(rd.GetString(0)); }
                return Ok(new ApiOkResponse(System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(sb.Length == 0 ? "null" : sb.ToString())));
            }
            catch (SqlException ex) when (ex.Number >= 50000) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.BadRequest, ex.Errors[0].Message)); }
            catch (Exception ex)
            {
                LogError($"{nguoi ?? "qr"} / Lỗi {lenh}", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Máy chủ chưa xử lý được, thử lại sau."));   // trang công khai: không lộ lỗi hệ thống
            }
        }
    }
}
