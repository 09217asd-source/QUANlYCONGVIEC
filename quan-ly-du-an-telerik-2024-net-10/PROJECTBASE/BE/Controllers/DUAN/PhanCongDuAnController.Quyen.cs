using BE.Helper;
using ENCRYPT;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using MODELS.COMMON;
using System.Data;

namespace BE.Controllers.DUAN
{
    // 06/12/2026 — PHÂN QUYỀN PHÂN CÔNG THEO DỰ ÁN + LỊCH SỬ NGÀY GIỜ PHÂN CÔNG.
    // SP cổng JSON dbo.sp_DUAN_PHANCONG (DOCUMENTS/DuAn/phancong_quyen_lichsu_06-12.sql); quyền chi tiết xét trong SQL
    // (ceo/admin, chủ trì dự án, người được cấp DUAN_PHANCONG_QUYEN) — cùng quyền màn Phân công dự án, không tạo quyền mới.
    //  - api/phancongduan/phancong-{quyen|ls|q-ds|tk|q-cap|q-thu|batbuoc|bando} (bando = bản đồ người lao động trong ngày, chỉ đọc)
    //  - update: gọi lệnh kiemtra trước khi lưu (chỉ chặn khi CEO bật kiểm soát; SP chưa có → cho qua như cũ).
    public partial class PhanCongDuAnController
    {
        private static readonly HashSet<string> _pcLenh = new(StringComparer.OrdinalIgnoreCase) { "quyen", "ls", "q-ds", "tk", "q-cap", "q-thu", "batbuoc", "bando", "nsinfo", "thanhphan" };   // 09/12: thanhphan = đếm đủ thành phần lao động (chỉ đọc)

        private string GoiPhanCongSp(string lenh, string json, string nguoi)
        {
            var enc = HttpContext.RequestServices.GetRequiredService<IEncryptDecrypt>();
            var cfg = HttpContext.RequestServices.GetRequiredService<IConfiguration>();
            using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
            cn.Open();
            using var cmd = new SqlCommand("dbo.sp_DUAN_PHANCONG", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 60 };
            cmd.Parameters.AddWithValue("@iLenh", lenh);
            cmd.Parameters.Add("@iJson", SqlDbType.NVarChar, -1).Value = json;
            cmd.Parameters.Add("@iNguoi", SqlDbType.NVarChar, 100).Value = nguoi;
            var ip = HttpContext.Connection.RemoteIpAddress?.ToString();
            cmd.Parameters.Add("@iIP", SqlDbType.VarChar, 64).Value = (object?)(ip?.Length > 64 ? ip[..64] : ip) ?? DBNull.Value;
            var sb = new System.Text.StringBuilder();
            using (var rd = cmd.ExecuteReader()) { while (rd.Read()) if (!rd.IsDBNull(0)) sb.Append(rd.GetString(0)); }
            return sb.Length == 0 ? "null" : sb.ToString();
        }

        /// <summary>null = được lưu; chuỗi = lý do chặn.</summary>
        private string? KiemTraQuyenPhanCong(Guid duAnId)
        {
            try
            {
                var nguoi = (User?.Identity?.Name ?? "").Trim();
                var kq = GoiPhanCongSp("kiemtra", System.Text.Json.JsonSerializer.Serialize(new { DuAnId = duAnId }), nguoi);
                using var d = System.Text.Json.JsonDocument.Parse(kq);
                if (d.RootElement.ValueKind == System.Text.Json.JsonValueKind.Object && d.RootElement.TryGetProperty("Duoc", out var v) && v.ValueKind == System.Text.Json.JsonValueKind.False)
                    return "Bạn chưa được phân quyền phân công dự án này — liên hệ CEO hoặc người được giao quyền.";
                return null;
            }
            catch (SqlException ex) when (ex.Number == 2812) { return null; }   // SP chưa tạo (deploy BE trước SQL) → như cũ
            catch (Exception ex) { LogError($"{HttpContext.User.Identity?.Name} / Lỗi kiểm quyền phân công", ex); return null; }
        }

        [HttpPost, Route("phancong-{lenh}")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult PhanCongQuyen(string lenh, [FromBody] System.Text.Json.JsonElement? r)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(lenh) || !_pcLenh.Contains(lenh)) throw new Exception("Chức năng không hợp lệ.");
                var nguoi = (User?.Identity?.Name ?? "").Trim();
                if (nguoi.Length == 0) throw new Exception("Vui lòng đăng nhập.");
                var json = r.HasValue && r.Value.ValueKind == System.Text.Json.JsonValueKind.Object ? r.Value.GetRawText() : "{}";
                var kq = GoiPhanCongSp(lenh.ToLowerInvariant(), json, nguoi);
                return Ok(new ApiOkResponse(System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(kq)));
            }
            catch (SqlException ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Errors.Count > 0 ? ex.Errors[0].Message : ex.Message)); }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User.Identity?.Name} / Lỗi phancong-{lenh}", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
    }
}
