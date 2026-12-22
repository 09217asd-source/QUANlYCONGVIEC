using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.COMMON;
using System.Data;

namespace BE.Controllers.DUAN;

// 09/12/2026 — Cấu hình NGƯỜI BÁO CÁO ĐỊNH KỲ + lịch nhắc theo từng dự án (nằm trong chức năng Phân công).
// Quyền: chủ trì dự án hoặc ceo (SP tự kiểm bằng fn_DUAN_LaChuTri / fn_HT_LaCeo) — KHÔNG tạo quyền mới.
// Nhắc tự động hằng tuần do sp_DUAN_BaoCao_NhacTuan (chạy trong NhacVanHanh), người nhận = fn_DUAN_BaoCao_NguoiPhuTrach.
public partial class QuanLyDuAnController
{
    public class BaoCaoCauHinhRequest { public string? ThaoTac { get; set; } public string? Json { get; set; } }

    [HttpPost, Route("bao-cao-cau-hinh")]
    [AttributePermission(Action = ActionType.NONE)]
    public IActionResult BaoCaoCauHinh([FromBody] BaoCaoCauHinhRequest req)
    {
        try
        {
            var user = HttpContext.User.Identity?.Name ?? "";
            var enc = HttpContext.RequestServices.GetRequiredService<ENCRYPT.IEncryptDecrypt>();
            var cfg = HttpContext.RequestServices.GetRequiredService<IConfiguration>();
            using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
            cn.Open();
            using var cmd = new SqlCommand("dbo.sp_DUAN_BaoCao_CauHinh", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 60 };
            cmd.Parameters.Add("@iUserName", SqlDbType.VarChar, 256).Value = user;
            cmd.Parameters.Add("@iThaoTac", SqlDbType.VarChar, 20).Value = string.Equals(req?.ThaoTac, "LUU", StringComparison.OrdinalIgnoreCase) ? "LUU" : "DOC";
            cmd.Parameters.Add("@iJson", SqlDbType.NVarChar, -1).Value = (object?)req?.Json ?? "{}";

            var cauHinh = new Dictionary<string, object?>();
            var ungVien = new List<Dictionary<string, object?>>();
            using (var rd = cmd.ExecuteReader())
            {
                if (rd.Read()) for (int i = 0; i < rd.FieldCount; i++) cauHinh[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i);
                if (rd.NextResult()) while (rd.Read()) { var d = new Dictionary<string, object?>(); for (int i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i); ungVien.Add(d); }
            }
            return Ok(new ApiOkResponse(new { CauHinh = cauHinh, UngVien = ungVien }));
        }
        catch (SqlException ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.BadRequest, ex.Message)); }
        catch (Exception ex) { LogError((HttpContext.User.Identity?.Name ?? "") + " / BaoCaoCauHinh", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
    }
}
