using BE.Helper;
using ENCRYPT;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using MODELS.COMMON;
using System.Data;

namespace BE.Controllers.QUANLYNHANSUCHINHLY
{
    // 13/12/2026 — NGƯỜI LAO ĐỘNG NGHỈ → KHOÁ CHẤM CÔNG THEO DỰ ÁN, THEO NGÀY (wwwroot/js/sb-nghilam.js).
    //  api/chamcongnhanvien/nghilam-{ds|ls|khoa|mo|hoantac} → dbo.sp_CL_NGHILAM (DOCUMENTS/ChamCong/NghiLam/nghilam_A_bang_sp_13-12.sql).
    //  Như chamnhanh-*: cần đăng nhập, quyền xét trong SQL theo dự án (fn_CL_CHAMNHANH_Quyen: ceo / «Chấm công · mọi dự án» / người quản lý chấm công /
    //  chủ trì; xem > 0, khoá / mở / hoàn tác cần quyền chấm hộ). Không quyền mới.
    public partial class ChamCongNhanVienController
    {
        private static readonly HashSet<string> _nghiLamLenh = new(StringComparer.OrdinalIgnoreCase) { "ds", "ls", "khoa", "mo", "hoantac" };

        [HttpPost, Route("nghilam-{lenh}")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult NghiLam(string lenh, [FromBody] System.Text.Json.JsonElement? r)
        {
            var nguoi = (User?.Identity?.Name ?? "").Trim();
            try
            {
                if (string.IsNullOrWhiteSpace(lenh) || !_nghiLamLenh.Contains(lenh)) throw new Exception("Chức năng không hợp lệ.");
                if (nguoi.Length == 0) throw new Exception("Vui lòng đăng nhập.");
                var json = r.HasValue && r.Value.ValueKind == System.Text.Json.JsonValueKind.Object ? r.Value.GetRawText() : "{}";
                var enc = HttpContext.RequestServices.GetRequiredService<IEncryptDecrypt>();
                var cfg = HttpContext.RequestServices.GetRequiredService<IConfiguration>();
                using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
                cn.Open();
                using var cmd = new SqlCommand("dbo.sp_CL_NGHILAM", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 120 };
                cmd.Parameters.AddWithValue("@iLenh", lenh.ToLowerInvariant());
                cmd.Parameters.Add("@iJson", SqlDbType.NVarChar, -1).Value = json;
                cmd.Parameters.Add("@iNguoi", SqlDbType.NVarChar, 100).Value = nguoi;
                var sb = new System.Text.StringBuilder();
                using (var rd = cmd.ExecuteReader()) { while (rd.Read()) if (!rd.IsDBNull(0)) sb.Append(rd.GetString(0)); }
                var kq = sb.Length == 0 ? "null" : sb.ToString();
                return Ok(new ApiOkResponse(System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(kq)));
            }
            catch (SqlException ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.BadRequest, ex.Errors.Count > 0 ? ex.Errors[0].Message : ex.Message)); }
            catch (Exception ex)
            {
                LogError($"{nguoi} / Lỗi nghilam-{lenh}", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
    }
}
