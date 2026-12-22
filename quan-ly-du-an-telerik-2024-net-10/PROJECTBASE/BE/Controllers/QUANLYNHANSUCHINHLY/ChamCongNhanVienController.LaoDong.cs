using BE.Helper;
using ENCRYPT;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using MODELS.COMMON;
using System.Data;

namespace BE.Controllers.QUANLYNHANSUCHINHLY
{
    // 05/12/2026 — PHÂN CÔNG DỰ ÁN › NGƯỜI LAO ĐỘNG (quy trình chi phí mục II): ai vừa đăng ký / đã duyệt (ai, khi nào) / bị trả lại,
    // bổ sung người lao động, cho nghỉ (thu hồi thẻ) / nhận lại, tin nhắn người quản lý ↔ người lao động theo thời gian.
    // SP cổng JSON dbo.sp_DUAN_LAODONG (DOCUMENTS/DuAn/phancong_laodong_05-12.sql). Quyền xét trong SQL theo dự án
    // (fn_CL_CHAMNHANH_Quyen dùng chung chấm công nhanh + chủ trì dự án) — không tạo quyền mới.
    //  - api/chamcongnhanvien/laodong-{lệnh}: cần đăng nhập.
    //  - api/chamcongnhanvien/laodongcong-{cong-xem|cong-gui}: [AllowAnonymous] — người lao động trên trang quét mã, chỉ bằng token thẻ / điện thoại đã khoá.
    public partial class ChamCongNhanVienController
    {
        private static readonly HashSet<string> _laoDongLenh = new(StringComparer.OrdinalIgnoreCase) { "tq", "ds", "ls", "tim", "them", "nghi", "nhanlai", "tn-ds", "tn-gui" };
        private static readonly HashSet<string> _laoDongCong = new(StringComparer.OrdinalIgnoreCase) { "cong-xem", "cong-gui" };

        private IActionResult LaoDongSp(string lenh, System.Text.Json.JsonElement? thamSo, string? nguoi)
        {
            try
            {
                string? ip = null; var json = "{}";
                if (thamSo.HasValue && thamSo.Value.ValueKind == System.Text.Json.JsonValueKind.Object)
                {
                    if (thamSo.Value.TryGetProperty("_ip", out var a) && a.ValueKind == System.Text.Json.JsonValueKind.String) ip = a.GetString();
                    json = thamSo.Value.GetRawText();
                }
                ip ??= HttpContext.Connection.RemoteIpAddress?.ToString();
                var enc = HttpContext.RequestServices.GetRequiredService<IEncryptDecrypt>();
                var cfg = HttpContext.RequestServices.GetRequiredService<IConfiguration>();
                using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
                cn.Open();
                using var cmd = new SqlCommand("dbo.sp_DUAN_LAODONG", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 120 };
                cmd.Parameters.AddWithValue("@iLenh", lenh);
                cmd.Parameters.Add("@iJson", SqlDbType.NVarChar, -1).Value = json;
                cmd.Parameters.Add("@iNguoi", SqlDbType.NVarChar, 100).Value = (object?)nguoi ?? DBNull.Value;
                cmd.Parameters.Add("@iIP", SqlDbType.VarChar, 64).Value = (object?)(ip?.Length > 64 ? ip[..64] : ip) ?? DBNull.Value;
                var sb = new System.Text.StringBuilder();
                using (var rd = cmd.ExecuteReader()) { while (rd.Read()) if (!rd.IsDBNull(0)) sb.Append(rd.GetString(0)); }
                var kq = sb.Length == 0 ? "null" : sb.ToString();
                return Ok(new ApiOkResponse(System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(kq)));
            }
            catch (SqlException ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Errors.Count > 0 ? ex.Errors[0].Message : ex.Message)); }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User.Identity?.Name} / Lỗi laodong-{lenh}", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Lỗi quản lý người lao động: " + ex.Message));
            }
        }

        [HttpPost, Route("laodong-{lenh}")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult LaoDong(string lenh, [FromBody] System.Text.Json.JsonElement? r)
        {
            if (string.IsNullOrWhiteSpace(lenh) || !_laoDongLenh.Contains(lenh))
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Chức năng không hợp lệ."));
            var nguoi = (User?.Identity?.Name ?? "").Trim();
            if (nguoi.Length == 0) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Vui lòng đăng nhập."));
            return LaoDongSp(lenh.ToLowerInvariant(), r, nguoi);
        }

        [HttpPost, Route("laodongcong-{lenh}")]
        [AllowAnonymous]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult LaoDongCong(string lenh, [FromBody] System.Text.Json.JsonElement? r)
        {
            if (string.IsNullOrWhiteSpace(lenh) || !_laoDongCong.Contains(lenh))
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Chức năng không hợp lệ."));
            return LaoDongSp(lenh.ToLowerInvariant(), r, null);   // công khai: KHÔNG truyền tài khoản — SQL chỉ nhận token
        }
    }
}
