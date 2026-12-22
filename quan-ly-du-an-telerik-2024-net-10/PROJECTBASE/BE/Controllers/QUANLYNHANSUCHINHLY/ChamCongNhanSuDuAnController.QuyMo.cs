using BE.Helper;
using ENCRYPT;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using MODELS.COMMON;
using System.Data;

namespace BE.Controllers.QUANLYNHANSUCHINHLY
{
    // 12/12/2026 — CHẤM CÔNG DỰ ÁN QUY MÔ LỚN (Đợt 2): tổng quan ngày theo tổ, hàng đợi «Cần xử lý» gộp, điểm danh theo tổ.
    // api/ChamCongNhanSuDuAn/quymo-{tq-to|cxl|dd-to|coto|sl-to} — CHỈ ĐỌC, quyền Xem của màn (không quyền mới) + phạm vi dự án + SQL tự xét quyền chấm công dự án.
    // SP: dbo.sp_CL_CHAMCONG_QUYMO (DOCUMENTS/ChamCong/NhanLuc/chamcong_quymolon_dot2_12-12.sql). Ghi vẫn qua lệnh sẵn có (ChamNhanhApi dd-luu / tk-duyet / dk-duyet / dx-duyet / Sai sót).
    public partial class ChamCongNhanSuDuAnController
    {
        private static readonly HashSet<string> _quyMoXem = new(StringComparer.OrdinalIgnoreCase) { "tq-to", "cxl", "dd-to", "coto", "sl-to" };

        [HttpPost, Route("quymo-{lenh}")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult QuyMoXem(string lenh, [FromBody] System.Text.Json.JsonElement? r)
        {
            var nguoi = (User?.Identity?.Name ?? "").Trim();
            try
            {
                if (string.IsNullOrWhiteSpace(lenh) || !_quyMoXem.Contains(lenh)) throw new Exception("Chức năng không hợp lệ.");
                if (nguoi.Length == 0) throw new Exception("Vui lòng đăng nhập.");
                var json = r.HasValue && r.Value.ValueKind == System.Text.Json.JsonValueKind.Object ? r.Value.GetRawText() : "{}";
                Guid? duAn = null;
                if (r.HasValue && r.Value.ValueKind == System.Text.Json.JsonValueKind.Object && r.Value.TryGetProperty("DuAnId", out var d) && Guid.TryParse(d.GetString(), out var g)) duAn = g;
                if (duAn == null) throw new Exception("Chọn dự án.");
                { var pv = PhamViLoi(PV_XEM, duAn); if (pv != null) throw new Exception(pv); }
                var enc = HttpContext.RequestServices.GetRequiredService<IEncryptDecrypt>();
                var cfg = HttpContext.RequestServices.GetRequiredService<IConfiguration>();
                using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
                cn.Open();
                using var cmd = new SqlCommand("dbo.sp_CL_CHAMCONG_QUYMO", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 120 };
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
                LogError($"{nguoi} / Lỗi ChamCongNhanSuDuAn quymo-{lenh}", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
    }
}
