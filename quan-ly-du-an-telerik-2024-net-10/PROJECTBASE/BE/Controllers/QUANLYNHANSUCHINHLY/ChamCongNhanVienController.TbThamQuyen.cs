using BE.Helper;
using ENCRYPT;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using MODELS.COMMON;
using System.Data;

namespace BE.Controllers.QUANLYNHANSUCHINHLY
{
    // 12/12/2026 — THÔNG BÁO CHO NGƯỜI CÓ THẨM QUYỀN DỰ ÁN (chủ trì, quản lý chấm công, phụ trách chính, đối tác có tài khoản):
    // hộp «Thông báo dự án của tôi» — mỗi người tự chọn cách nhận (Đầy đủ / Chỉ tóm tắt / Chỉ việc cần xử lý / Tắt), chung hoặc từng dự án.
    // SP dbo.sp_DUAN_TB_ThamQuyen (DOCUMENTS/ChamCong/ChamNhanh/thongbao_thamquyen_duan_12-12.sql). Chỉ đọc / ghi tuỳ chọn của CHÍNH người đăng nhập
    // (tên lấy từ token, không nhận từ tham số) → không cần quyền chức năng, không tạo quyền mới.
    //  - api/chamcongnhanvien/tbtq-{tc-doc|tc-luu}
    public partial class ChamCongNhanVienController
    {
        private static readonly HashSet<string> _tbTqLenh = new(StringComparer.OrdinalIgnoreCase) { "tc-doc", "tc-luu" };

        [HttpPost, Route("tbtq-{lenh}")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult TbThamQuyen(string lenh, [FromBody] System.Text.Json.JsonElement? r)
        {
            if (string.IsNullOrWhiteSpace(lenh) || !_tbTqLenh.Contains(lenh))
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Chức năng không hợp lệ."));
            var nguoi = (User?.Identity?.Name ?? "").Trim();
            if (nguoi.Length == 0) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Vui lòng đăng nhập."));
            try
            {
                var json = r.HasValue && r.Value.ValueKind == System.Text.Json.JsonValueKind.Object ? r.Value.GetRawText() : "{}";
                var enc = HttpContext.RequestServices.GetRequiredService<IEncryptDecrypt>();
                var cfg = HttpContext.RequestServices.GetRequiredService<IConfiguration>();
                using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
                cn.Open();
                using var cmd = new SqlCommand("dbo.sp_DUAN_TB_ThamQuyen", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 60 };
                cmd.Parameters.Add("@iLenh", SqlDbType.VarChar, 20).Value = lenh.ToLowerInvariant();
                cmd.Parameters.Add("@iUserName", SqlDbType.NVarChar, 100).Value = nguoi;
                cmd.Parameters.Add("@iJson", SqlDbType.NVarChar, -1).Value = json;
                var sb = new System.Text.StringBuilder();
                using (var rd = cmd.ExecuteReader()) { while (rd.Read()) if (!rd.IsDBNull(0)) sb.Append(rd.GetString(0)); }
                var kq = sb.Length == 0 ? "null" : sb.ToString();
                return Ok(new ApiOkResponse(System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(kq)));
            }
            catch (SqlException ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Errors.Count > 0 ? ex.Errors[0].Message : ex.Message)); }
            catch (Exception ex)
            {
                LogError($"{nguoi} / Lỗi tbtq-{lenh}", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Lỗi cài đặt thông báo dự án: " + ex.Message));
            }
        }
    }
}
