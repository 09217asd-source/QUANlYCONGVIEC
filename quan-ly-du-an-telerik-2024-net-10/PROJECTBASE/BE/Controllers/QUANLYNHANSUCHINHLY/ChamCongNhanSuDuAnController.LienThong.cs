using BE.Helper;
using ENCRYPT;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using MODELS.COMMON;
using System.Data;
using System.Text.Json.Nodes;

namespace BE.Controllers.QUANLYNHANSUCHINHLY
{
    // 16/12/2026 — «Đồng bộ sản lượng»: api/ChamCongNhanSuDuAn/lt-{lệnh} → dbo.sp_CL_SLLT (quyền chức năng × phạm vi dự án xét trong thủ tục).
    // Khoá truy cập: mã hoá ngay khi nhận, gỡ khỏi JSON trước khi xuống SQL, không bao giờ trả ngược. Việc gọi ra ngoài nằm ở BE/Helper/SanLuongLienThong.cs.
    public partial class ChamCongNhanSuDuAnController
    {
        private static readonly HashSet<string> _ltLenh = new(StringComparer.Ordinal) { "ds", "duan", "luu", "xoa", "nguoi", "viec", "o", "lan", "lan-ct", "ngay", "ghep", "ghep-viec", "ghi", "giu", "hoantac", "chapnhan" };

        [HttpPost, Route("lt-{lenh}")]
        [RequestSizeLimit(2 * 1024 * 1024)]
        [AttributePermission(Action = ActionType.NONE)]   // quyền: sp_CL_SLLT
        public IActionResult LienThongSanLuong(string lenh, [FromBody] System.Text.Json.JsonElement? r)
        {
            var nguoi = (User?.Identity?.Name ?? "").Trim(); lenh = (lenh ?? "").Trim().ToLowerInvariant();
            try
            {
                if (!_ltLenh.Contains(lenh)) throw new Exception("Chức năng không hợp lệ.");
                if (nguoi.Length == 0) throw new Exception("Vui lòng đăng nhập.");
                var j = (r.HasValue ? JsonNode.Parse(r.Value.GetRawText()) as JsonObject : null) ?? new JsonObject();
                var khoa = j["Khoa"]?.ToString()?.Trim(); j.Remove("Khoa");
                if (khoa != null && khoa.StartsWith("Bearer ", StringComparison.OrdinalIgnoreCase)) khoa = khoa[7..].Trim();
                if (!string.IsNullOrEmpty(khoa) && (khoa.Length < 16 || khoa.Length > 4000 || khoa.Any(c => c <= ' ' || c > '~'))) throw new Exception("Khoá truy cập không đúng dạng.");
                using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(HttpContext.RequestServices.GetRequiredService<IEncryptDecrypt>().DecryptText(HttpContext.RequestServices.GetRequiredService<IConfiguration>().GetConnectionString("DatabaseContext")));
                cn.Open();
                using var cmd = new SqlCommand("dbo.sp_CL_SLLT", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 300 };
                cmd.Parameters.Add("@iLenh", SqlDbType.VarChar, 20).Value = lenh;
                cmd.Parameters.Add("@iJson", SqlDbType.NVarChar, -1).Value = j.ToJsonString();
                cmd.Parameters.Add("@iNguoi", SqlDbType.NVarChar, 100).Value = nguoi;
                if (lenh == "luu" && !string.IsNullOrEmpty(khoa)) { cmd.Parameters.Add("@iKhoaMa", SqlDbType.VarChar, -1).Value = AiKhoa.MaHoa(khoa); cmd.Parameters.Add("@iKhoaDuoi", SqlDbType.VarChar, 8).Value = khoa[^4..]; }
                var sb = new System.Text.StringBuilder();
                using (var rd = cmd.ExecuteReader()) while (rd.Read()) if (!rd.IsDBNull(0)) sb.Append(rd.GetString(0));
                return Ok(new ApiOkResponse(System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(sb.Length == 0 ? "null" : sb.ToString())));
            }
            catch (SqlException ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.BadRequest, ex.Errors.Count > 0 ? ex.Errors[0].Message : ex.Message)); }
            catch (Exception ex) { LogError($"{nguoi} / Lỗi ChamCongNhanSuDuAn lt-{lenh}", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }
    }
}
