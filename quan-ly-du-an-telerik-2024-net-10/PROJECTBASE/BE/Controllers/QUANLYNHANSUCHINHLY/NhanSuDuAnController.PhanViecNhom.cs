using BE.Helper;
using ENCRYPT;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using MODELS.COMMON;
using System.Data;

namespace BE.Controllers.QUANLYNHANSUCHINHLY
{
    // 16/12/2026 — «Nhân sự (New)» + «Phân bổ (New)»: phạm vi việc của dự án theo NHÓM VIỆC + việc phát sinh riêng dự án.
    // SP cổng JSON dbo.sp_CL_PHANVIEC_NHOM (DOCUMENTS/ChamCong/PhanViecNhom/phanviec_theonhom_16-12.sql).
    // Quyền dùng chung màn «Nhân lực dự án»: xem = Xem · đổi nhóm / việc phát sinh = Thêm (như Phân bổ nhanh). Giao việc vẫn qua phanbo-*, người qua nhanluc-*.
    public partial class NhanSuDuAnController
    {
        private static readonly HashSet<string> _pvNhomXem = new(StringComparer.OrdinalIgnoreCase) { "duan", "xem", "ls" };
        private static readonly HashSet<string> _pvNhomGhi = new(StringComparer.OrdinalIgnoreCase) { "nhom-luu", "viec-luu", "phuchoi" };

        private IActionResult PhanViecNhomSp(HashSet<string> choPhep, string lenh, System.Text.Json.JsonElement? r)
        {
            var nguoi = (User?.Identity?.Name ?? "").Trim();
            if (nguoi.Length == 0) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Vui lòng đăng nhập."));
            if (string.IsNullOrWhiteSpace(lenh) || !choPhep.Contains(lenh)) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Chức năng không hợp lệ."));
            try
            {
                var enc = HttpContext.RequestServices.GetRequiredService<IEncryptDecrypt>();
                var cfg = HttpContext.RequestServices.GetRequiredService<IConfiguration>();
                using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
                cn.Open();
                using var cmd = new SqlCommand("dbo.sp_CL_PHANVIEC_NHOM", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 60 };
                cmd.Parameters.AddWithValue("@iLenh", lenh.ToLowerInvariant());
                cmd.Parameters.Add("@iJson", SqlDbType.NVarChar, -1).Value = NhanLucJson(r);
                cmd.Parameters.Add("@iNguoi", SqlDbType.NVarChar, 100).Value = nguoi;
                var sb = new System.Text.StringBuilder();
                using (var rd = cmd.ExecuteReader()) { while (rd.Read()) if (!rd.IsDBNull(0)) sb.Append(rd.GetString(0)); }
                return Ok(new ApiOkResponse(System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(sb.Length == 0 ? "null" : sb.ToString())));
            }
            catch (SqlException ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Errors.Count > 0 ? ex.Errors[0].Message : ex.Message)); }
            catch (Exception ex)
            {
                LogError($"{nguoi} / Lỗi pvnhom-{lenh}", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Lỗi phân việc theo nhóm: " + ex.Message));
            }
        }

        [HttpPost, Route("pvnhom-xem-{lenh}")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult PhanViecNhomXem(string lenh, [FromBody] System.Text.Json.JsonElement? r) => PhanViecNhomSp(_pvNhomXem, lenh, r);

        [HttpPost, Route("pvnhom-ghi-{lenh}")]
        [AttributePermission(Action = ActionType.THEMMOI)]
        public IActionResult PhanViecNhomGhi(string lenh, [FromBody] System.Text.Json.JsonElement? r) => PhanViecNhomSp(_pvNhomGhi, lenh, r);
    }
}
