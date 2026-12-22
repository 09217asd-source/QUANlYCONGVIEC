using BE.Helper;
using ENCRYPT;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using MODELS.COMMON;
using System.Data;

namespace BE.Controllers.DANHMUC
{
    // 05/12/2026 — CÁCH QUY ĐỔI công việc → chi phí + nhân công (giờ, sản lượng, khoán gói, theo kỳ, lũy tiến, %, khoán cả dự án, khoản chi phí).
    // Mọi định nghĩa ở «Thiết lập công việc Dự Án» (CongViecController). SP cổng JSON dbo.sp_DM_CONGVIEC_QUYDOI (DOCUMENTS/DuAn/quydoi_congviec_05-12.sql):
    // doc · ls · baocao (xem, quyền XEM màn Công việc) / luu · phuchoi (ghi, quyền CẬP NHẬT màn Công việc) — không tạo quyền mới.
    public partial class CongViecController
    {
        private static readonly HashSet<string> _quyDoiXem = new(StringComparer.OrdinalIgnoreCase) { "doc", "ls", "baocao", "goiy" };
        private static readonly HashSet<string> _quyDoiGhi = new(StringComparer.OrdinalIgnoreCase) { "luu", "phuchoi", "taomoi", "heso" };   // 10/12/2026: heso = hệ số OT / CN mặc định của công việc

        private IActionResult QuyDoiSp(string lenh, System.Text.Json.JsonElement? thamSo)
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
                using var cmd = new SqlCommand("dbo.sp_DM_CONGVIEC_QUYDOI", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 120 };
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
                LogError($"{nguoi} / Lỗi quydoi-{lenh}", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Lỗi cách quy đổi: " + ex.Message));
            }
        }

        [HttpPost, Route("quydoi-xem-{lenh}")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult QuyDoiXem(string lenh, [FromBody] System.Text.Json.JsonElement? r)
        {
            if (string.IsNullOrWhiteSpace(lenh) || !_quyDoiXem.Contains(lenh))
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Chức năng không hợp lệ."));
            return QuyDoiSp(lenh, r);
        }

        [HttpPost, Route("quydoi-ghi-{lenh}")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult QuyDoiGhi(string lenh, [FromBody] System.Text.Json.JsonElement? r)
        {
            if (string.IsNullOrWhiteSpace(lenh) || !_quyDoiGhi.Contains(lenh))
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Chức năng không hợp lệ."));
            return QuyDoiSp(lenh, r);
        }
    }
}
