using BE.Helper;
using ENCRYPT;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using MODELS.COMMON;
using System.Data;

namespace BE.Controllers.QUANLYNHANSUCHINHLY
{
    // 06/12/2026 — NHẬP NHANH SẢN LƯỢNG của người quản lý cho người lao động (lưới người × công việc theo ngày / khoảng ngày).
    //  api/chamcongnhanvien/sanluong-{ds|tinh|ghi} — cần đăng nhập; quyền theo dự án xét trong SQL bằng dbo.fn_CL_CHAMNHANH_Quyen
    //  (cùng quyền chấm công nhanh: PHANQUYEN màn chấm công lao động + CEO phân công dự án; bit 1 xem, bit 2 ghi) — không tạo quyền mới.
    //  Ghi đi đường chuẩn dbo.sp_CL_CHAMNHANH_GhiCong (DOCUMENTS/ChamCong/ChamNhanh/sanluong_nhanh_quanly_06-12.sql).
    public partial class ChamCongNhanVienController
    {
        private static readonly HashSet<string> _sanLuongLenh = new(StringComparer.OrdinalIgnoreCase) { "duan", "ds", "mau", "tinh", "ghi", "gia", "pc-ds", "pc-tim", "pc-gan", "pc-bo", "pc-chep", "pc-ls", "pc-phuchoi", "ss-tong", "ss-ds", "ss-kiem", "ss-khacphuc", "ss-giaitrinh", "ss-molai", "quyen", "anh" };   // 07/12 đợt 2: «anh» ảnh minh chứng đóng dấu giờ + GPS gắn dòng chấm công

        [HttpPost, Route("sanluong-{lenh}")]
        [RequestSizeLimit(4 * 1024 * 1024)]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult SanLuongNhanh(string lenh, [FromBody] System.Text.Json.JsonElement? r)
        {
            if (string.IsNullOrWhiteSpace(lenh) || !_sanLuongLenh.Contains(lenh))
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Chức năng không hợp lệ."));
            var nguoi = (User?.Identity?.Name ?? "").Trim();
            if (nguoi.Length == 0) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Vui lòng đăng nhập."));
            try
            {
                var enc = HttpContext.RequestServices.GetRequiredService<IEncryptDecrypt>();
                var cfg = HttpContext.RequestServices.GetRequiredService<IConfiguration>();
                using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
                cn.Open();
                // 06/12: ss-* = SAI SÓT chấm công ↔ chi phí (dbo.sp_CL_SAISOT — cảnh báo, khắc phục, giải trình); cùng quyền dự án
                var laSaiSot = lenh.StartsWith("ss-", StringComparison.OrdinalIgnoreCase);
                using var cmd = new SqlCommand(laSaiSot ? "dbo.sp_CL_SAISOT" : "dbo.sp_CL_SANLUONG_NHANH", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 300 };
                cmd.Parameters.Add("@iLenh", SqlDbType.VarChar, 20).Value = lenh.ToLowerInvariant();
                cmd.Parameters.Add("@iJson", SqlDbType.NVarChar, -1).Value = r.HasValue ? r.Value.GetRawText() : "{}";
                cmd.Parameters.Add("@iNguoi", SqlDbType.NVarChar, 100).Value = nguoi;
                var sb = new System.Text.StringBuilder();
                using (var rd = cmd.ExecuteReader())
                {
                    if (!laSaiSot) { while (rd.Read()) if (!rd.IsDBNull(0)) sb.Append(rd.GetString(0)); }
                    else do   // khắc phục gọi SP con có thể trả kết quả phụ → lấy tập kết quả JSON cuối cùng
                        {
                            var t = new System.Text.StringBuilder();
                            while (rd.Read()) if (rd.FieldCount > 0 && !rd.IsDBNull(0) && rd.GetFieldType(0) == typeof(string)) t.Append(rd.GetString(0));
                            if (t.Length > 0 && (t[0] == '{' || t[0] == '[')) { sb.Clear(); sb.Append(t); }
                        } while (rd.NextResult());
                }
                var json = sb.Length == 0 ? "null" : sb.ToString();
                return Ok(new ApiOkResponse(System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(json)));
            }
            catch (SqlException ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Errors.Count > 0 ? ex.Errors[0].Message : ex.Message)); }
            catch (Exception ex)
            {
                LogError($"{nguoi} / Lỗi sanluong-{lenh}", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Lỗi nhập nhanh sản lượng: " + ex.Message));
            }
        }
    }
}
