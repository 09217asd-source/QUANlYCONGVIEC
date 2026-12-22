using BE.Helper;
using ENCRYPT;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using MODELS.COMMON;
using System.Data;

namespace BE.Controllers.QUANLYNHANSUCHINHLY
{
    // 13/12/2026 — «ĐĂNG KÝ LÀM THÊM NGOÀI GIỜ» (Chấm công – Thu nhập).
    //  api/chamcongnhanvien/dkot-{ds|chon|luu|huy|xn|duyet|huyduyet|dcgio|ls} — cần đăng nhập; quyền + phạm vi xét trong SQL dbo.sp_HR_OT_DANGKY:
    //  dòng SYS_MENU 'chamcongnhanvien_dangkyotcontroller' (Xem/Thêm cấp sẵn vai trò nền; Duyệt = toàn công ty; Thống kê = xem toàn công ty),
    //  cấp dưới (fn_DG_CapDuoi) + lãnh đạo phòng (fn_HR_LaLanhDao). Phê duyệt → ghi nhận 1 việc + việc con IsOT đã duyệt (Sổ lương tự tính).
    //  SQL: DOCUMENTS/ChamCong/DangKyOT/dangky_ot_13-12.sql
    public partial class ChamCongNhanVienController
    {
        private static readonly HashSet<string> _dkotLenh = new(StringComparer.OrdinalIgnoreCase) { "ds", "chon", "luu", "huy", "xn", "duyet", "huyduyet", "dcgio", "ls" };

        [HttpPost, Route("dkot-{lenh}")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult DangKyOT(string lenh, [FromBody] System.Text.Json.JsonElement? r)
        {
            if (string.IsNullOrWhiteSpace(lenh) || !_dkotLenh.Contains(lenh))
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Chức năng không hợp lệ."));
            var nguoi = (User?.Identity?.Name ?? "").Trim();
            if (nguoi.Length == 0) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Vui lòng đăng nhập."));
            try
            {
                var enc = HttpContext.RequestServices.GetRequiredService<IEncryptDecrypt>();
                var cfg = HttpContext.RequestServices.GetRequiredService<IConfiguration>();
                using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
                cn.Open();
                using var cmd = new SqlCommand("dbo.sp_HR_OT_DANGKY", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 120 };
                cmd.Parameters.Add("@iLenh", SqlDbType.VarChar, 20).Value = lenh.ToLowerInvariant();
                cmd.Parameters.Add("@iJson", SqlDbType.NVarChar, -1).Value = r.HasValue ? r.Value.GetRawText() : "{}";
                cmd.Parameters.Add("@iNguoi", SqlDbType.NVarChar, 100).Value = nguoi;
                var sb = new System.Text.StringBuilder();
                using (var rd = cmd.ExecuteReader())
                    do   // lấy tập JSON cuối cùng
                    {
                        var t = new System.Text.StringBuilder();
                        while (rd.Read()) if (rd.FieldCount > 0 && !rd.IsDBNull(0) && rd.GetFieldType(0) == typeof(string)) t.Append(rd.GetString(0));
                        if (t.Length > 0 && (t[0] == '{' || t[0] == '[')) { sb.Clear(); sb.Append(t); }
                    } while (rd.NextResult());
                var json = sb.Length == 0 ? "null" : sb.ToString();
                return Ok(new ApiOkResponse(System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(json)));
            }
            catch (SqlException ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Errors.Count > 0 ? ex.Errors[0].Message : ex.Message)); }
            catch (Exception ex)
            {
                LogError($"{nguoi} / Lỗi dkot-{lenh}", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Lỗi Đăng ký làm thêm: " + ex.Message));
            }
        }
    }
}
