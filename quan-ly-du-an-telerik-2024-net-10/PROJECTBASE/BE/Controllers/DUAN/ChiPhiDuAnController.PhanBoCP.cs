using BE.Helper;
using ENCRYPT;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.DependencyInjection;
using MODELS.COMMON;
using MODELS.DUAN.LaiLoDuAn;
using System.Data;
using System.Text.Json.Nodes;

namespace BE.Controllers.DUAN
{
    /// <summary>
    /// 12/12/2026 — «Phân bổ chi phí» (Quản lý Tài chính › 01. Tổng quan; FE /ChiPhiDuAn/PhanBoChiPhi, sb-tc-phanbo.js): dự án × tháng
    /// nhân công (lương → dự án) · chi phí chung đã phân bổ · chi phí trực tiếp · thưởng dự án đã chốt + trạng thái tháng + kế hoạch. CHỈ ĐỌC.
    /// Quyền: SP dbo.sp_TC_PhanBoCP tự kiểm quyền Xem dòng SYS_MENU 'chiphiduan_phanbochiphicontroller' (admin bật/tắt ở Phân quyền) hoặc ceo —
    /// không theo quyền màn Chi phí dự án (kế toán / ban giám đốc không cần quyền màn đó). DOCUMENTS/TaiChinh/phanbo_chiphi_tonghop_12-12.sql
    /// </summary>
    public partial class ChiPhiDuAnController
    {
        [HttpPost, Route("phanbo-cp")]
        [AttributePermission(Action = ActionType.NONE)]   // quyền xét trong SQL theo dòng SYS_MENU riêng
        public IActionResult PhanBoCP(LaiLoDuAnRequest request)
        {
            var nguoi = (User?.Identity?.Name ?? "").Trim();
            if (nguoi.Length == 0) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Vui lòng đăng nhập."));
            try
            {
                var enc = HttpContext.RequestServices.GetRequiredService<IEncryptDecrypt>();
                var cfg = HttpContext.RequestServices.GetRequiredService<IConfiguration>();
                using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
                cn.Open();
                using var cmd = new SqlCommand("dbo.sp_TC_PhanBoCP", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 120 };
                cmd.Parameters.Add("@iNam", SqlDbType.Int).Value = (object?)request?.Nam ?? DBNull.Value;
                cmd.Parameters.Add("@iNguoi", SqlDbType.NVarChar, 100).Value = nguoi;
                var sb = new System.Text.StringBuilder();
                using (var rd = cmd.ExecuteReader()) { while (rd.Read()) if (!rd.IsDBNull(0)) sb.Append(rd.GetString(0)); }
                return Ok(new ApiOkResponse(JsonNode.Parse(sb.Length == 0 ? "null" : sb.ToString())));
            }
            catch (SqlException se)
            {
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, se.Errors.Count > 0 ? se.Errors[0].Message : se.Message));
            }
            catch (Exception ex)
            {
                LogError($"{nguoi} / Lỗi phanbo-cp", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Lỗi tổng hợp phân bổ chi phí: " + ex.Message));
            }
        }
    }
}
