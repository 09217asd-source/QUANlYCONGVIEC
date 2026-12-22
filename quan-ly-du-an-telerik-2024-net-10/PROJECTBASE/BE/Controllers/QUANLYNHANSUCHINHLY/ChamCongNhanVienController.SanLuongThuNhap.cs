using BE.Helper;
using ENCRYPT;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using MODELS.COMMON;
using System.Data;

namespace BE.Controllers.QUANLYNHANSUCHINHLY
{
    // 13/12/2026 — «SẢN LƯỢNG – THU NHẬP» theo dự án × tháng (nhóm menu Chấm công – Sản lượng dự án).
    //  api/chamcongnhanvien/sltn-{ds} — cần đăng nhập; quyền xét trong SQL dbo.sp_CL_SANLUONG_THUNHAP:
    //  dòng SYS_MENU 'chamcongnhanvien_sanluongthunhapcontroller' (admin bật/tắt) + quyền dự án dbo.fn_CL_SL_Quyen (cùng Nhập nhanh sản lượng).
    //  Chỉ đọc; số tiền = số đã lưu của chấm công sản lượng (tiền công một nguồn), đã chi = HR_THOIVU_CHITRA.
    //  SQL: DOCUMENTS/ChamCong/SanLuongThuNhap/sanluong_thunhap_13-12.sql
    public partial class ChamCongNhanVienController
    {
        private static readonly HashSet<string> _sltnLenh = new(StringComparer.OrdinalIgnoreCase) { "ds", "rs", "ky" };   // bản 3: rs rà soát · ky làm tròn / trình / xác nhận (quyền kiểm ở SP)

        [HttpPost, Route("sltn-{lenh}")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult SanLuongThuNhap(string lenh, [FromBody] System.Text.Json.JsonElement? r)
        {
            if (string.IsNullOrWhiteSpace(lenh) || !_sltnLenh.Contains(lenh))
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Chức năng không hợp lệ."));
            var nguoi = (User?.Identity?.Name ?? "").Trim();
            if (nguoi.Length == 0) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Vui lòng đăng nhập."));
            try
            {
                var enc = HttpContext.RequestServices.GetRequiredService<IEncryptDecrypt>();
                var cfg = HttpContext.RequestServices.GetRequiredService<IConfiguration>();
                using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
                cn.Open();
                using var cmd = new SqlCommand("dbo.sp_CL_SANLUONG_THUNHAP", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 300 };
                cmd.Parameters.Add("@iLenh", SqlDbType.VarChar, 20).Value = lenh.ToLowerInvariant();
                cmd.Parameters.Add("@iJson", SqlDbType.NVarChar, -1).Value = r.HasValue ? r.Value.GetRawText() : "{}";
                cmd.Parameters.Add("@iNguoi", SqlDbType.NVarChar, 100).Value = nguoi;
                var sb = new System.Text.StringBuilder();
                using (var rd = cmd.ExecuteReader())
                    do   // bước đồng bộ thành tiền có thể trả tập kết quả phụ → lấy tập JSON cuối cùng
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
                LogError($"{nguoi} / Lỗi sltn-{lenh}", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Lỗi Sản lượng – Thu nhập: " + ex.Message));
            }
        }
    }
}
