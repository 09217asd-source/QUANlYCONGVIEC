using BE.Helper;
using ENCRYPT;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using MODELS.COMMON;
using System.Data;

namespace BE.Controllers.QUANLYNHANSUCHINHLY
{
    // 05/12/2026 — PHÂN BỔ NHANH người lao động ↔ công việc được trả công (Cấu hình nhân sự Dự Án, quy trình chi phí mục II).
    // SP cổng JSON dbo.sp_DUAN_PHANBO_CONGVIEC (DOCUMENTS/DuAn/phanbo_nhanh_congviec_05-12.sql): duan · ds · ls (xem) / luu · phuchoi (ghi).
    // Dùng chung quyền màn «Cấu hình nhân sự» (nhansuchinhlycontroller): xem = IsXem, lưu/phục hồi = IsThem (như Post sẵn có) — không tạo quyền mới.
    public partial class NhanSuDuAnController
    {
        // 08/12: nlv-thieu (xem người lao động thiếu nơi làm việc) / nlv-gan (gán nơi trực tiếp, bổ sung sau) — vẫn quyền màn Cấu hình nhân sự.
        private static readonly HashSet<string> _phanBoXem = new(StringComparer.OrdinalIgnoreCase) { "duan", "ds", "ls", "nlv-thieu" };
        private static readonly HashSet<string> _phanBoGhi = new(StringComparer.OrdinalIgnoreCase) { "luu", "phuchoi", "nlv-gan" };

        private IActionResult PhanBoSp(string lenh, System.Text.Json.JsonElement? thamSo)
        {
            var nguoi = (User?.Identity?.Name ?? "").Trim();
            if (nguoi.Length == 0) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Vui lòng đăng nhập."));
            try
            {
                var json = thamSo.HasValue && thamSo.Value.ValueKind == System.Text.Json.JsonValueKind.Object ? thamSo.Value.GetRawText() : "{}";
                var enc = HttpContext.RequestServices.GetRequiredService<IEncryptDecrypt>();
                var cfg = HttpContext.RequestServices.GetRequiredService<IConfiguration>();
                using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
                cn.Open();
                using var cmd = new SqlCommand("dbo.sp_DUAN_PHANBO_CONGVIEC", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 120 };
                cmd.Parameters.AddWithValue("@iLenh", lenh.ToLowerInvariant());
                cmd.Parameters.Add("@iJson", SqlDbType.NVarChar, -1).Value = json;
                cmd.Parameters.Add("@iNguoi", SqlDbType.NVarChar, 100).Value = nguoi;
                var sb = new System.Text.StringBuilder();
                using (var rd = cmd.ExecuteReader()) { while (rd.Read()) if (!rd.IsDBNull(0)) sb.Append(rd.GetString(0)); }
                var kq = sb.Length == 0 ? "null" : sb.ToString();
                return Ok(new ApiOkResponse(System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(kq)));
            }
            catch (SqlException ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Errors.Count > 0 ? ex.Errors[0].Message : ex.Message)); }
            catch (Exception ex)
            {
                LogError($"{nguoi} / Lỗi phanbo-{lenh}", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Lỗi phân bổ nhanh: " + ex.Message));
            }
        }

        [HttpPost, Route("phanbo-xem-{lenh}")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult PhanBoXem(string lenh, [FromBody] System.Text.Json.JsonElement? r)
        {
            if (string.IsNullOrWhiteSpace(lenh) || !_phanBoXem.Contains(lenh))
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Chức năng không hợp lệ."));
            return PhanBoSp(lenh, r);
        }

        [HttpPost, Route("phanbo-ghi-{lenh}")]
        [AttributePermission(Action = ActionType.THEMMOI)]
        public IActionResult PhanBoGhi(string lenh, [FromBody] System.Text.Json.JsonElement? r)
        {
            if (string.IsNullOrWhiteSpace(lenh) || !_phanBoGhi.Contains(lenh))
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Chức năng không hợp lệ."));
            return PhanBoSp(lenh, r);
        }
    }
}
