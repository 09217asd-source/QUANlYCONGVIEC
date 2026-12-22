using ENCRYPT;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using MODELS.COMMON;
using System.Data;

namespace BE.Helper
{
    // 06/12/2026 — Gọi SP «cổng JSON» (@iLenh, @iJson, @iNguoi [, @iQuanLy]) trả 1 cột JSON (có thể bị SQL Server chia nhiều dòng → nối lại).
    // Dùng chung cho các partial: ThongTinTaiSanController.GiaoNhan (sp_TS_GIAONHAN), QuanLyThuController.TheoDoiThu (sp_TC_THU_THEODOI),
    // QuanLyCongViecController.CuoiThang (sp_CV_CUOITHANG). Quyền xét bằng [AttributePermission] ở action gọi tới (quyền màn gốc / phân hệ).
    public static class SpJsonCong
    {
        public static IActionResult Goi(ControllerBase c, string sp, string lenh, System.Text.Json.JsonElement? thamSo, string? nguoi, bool? quanLy = null)
        {
            try
            {
                var json = thamSo.HasValue && thamSo.Value.ValueKind == System.Text.Json.JsonValueKind.Object ? thamSo.Value.GetRawText() : "{}";
                var enc = c.HttpContext.RequestServices.GetRequiredService<IEncryptDecrypt>();
                var cfg = c.HttpContext.RequestServices.GetRequiredService<IConfiguration>();
                using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
                cn.Open();
                using var cmd = new SqlCommand("dbo." + sp, cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 120 };
                cmd.Parameters.AddWithValue("@iLenh", lenh);
                cmd.Parameters.Add("@iJson", SqlDbType.NVarChar, -1).Value = json;
                cmd.Parameters.Add("@iNguoi", SqlDbType.NVarChar, 100).Value = (object?)nguoi ?? DBNull.Value;
                if (quanLy.HasValue) cmd.Parameters.Add("@iQuanLy", SqlDbType.Bit).Value = quanLy.Value;
                var sb = new System.Text.StringBuilder();
                using (var rd = cmd.ExecuteReader()) { while (rd.Read()) if (!rd.IsDBNull(0)) sb.Append(rd.GetString(0)); }
                var kq = sb.Length == 0 ? "null" : sb.ToString();
                return c.Ok(new ApiOkResponse(System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(kq)));
            }
            catch (SqlException ex)
            {
                // lỗi nghiệp vụ (THROW 5xxxx) → hiện nguyên thông báo tiếng Việt
                return c.Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Errors.Count > 0 ? ex.Errors[0].Message : ex.Message));
            }
            catch (Exception ex)
            {
                return c.Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Lỗi " + sp + "/" + lenh + ": " + ex.Message));
            }
        }

        public static string NguoiDung(ControllerBase c) => (c.User?.Identity?.Name ?? "").Trim();
    }
}
