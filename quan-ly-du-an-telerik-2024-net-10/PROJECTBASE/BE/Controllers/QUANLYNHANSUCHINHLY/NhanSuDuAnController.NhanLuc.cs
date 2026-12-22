using BE.Helper;
using ENCRYPT;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using MODELS.COMMON;
using System.Data;

namespace BE.Controllers.QUANLYNHANSUCHINHLY
{
    // 12/12/2026 — NHÂN LỰC DỰ ÁN QUY MÔ LỚN (Đợt 1): danh sách phân trang máy chủ, tổ trong dự án, thao tác hàng loạt một lần, dán danh sách, phục hồi theo lần.
    // SP cổng JSON dbo.sp_CL_NHANLUC (DOCUMENTS/ChamCong/NhanLuc/nhanluc_quymolon_dot1_12-12.sql).
    // Quyền dùng chung màn «Nhân lực dự án» (nhansuchinhlycontroller): xem = Xem · ghi = Thêm (như Phân bổ nhanh) · bỏ người khỏi dự án = Xoá.
    public partial class NhanSuDuAnController
    {
        private static readonly HashSet<string> _nhanLucXem = new(StringComparer.OrdinalIgnoreCase) { "tq", "nl-ds", "nl-ids", "cv-ds", "ns-tim", "dan-xem", "ls" };
        private static readonly HashSet<string> _nhanLucGhi = new(StringComparer.OrdinalIgnoreCase) { "to-luu", "to-xoa", "hl", "them", "dan-luu", "phuchoi" };

        private IActionResult NhanLucSp(string lenh, string json)
        {
            var nguoi = (User?.Identity?.Name ?? "").Trim();
            if (nguoi.Length == 0) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Vui lòng đăng nhập."));
            try
            {
                var enc = HttpContext.RequestServices.GetRequiredService<IEncryptDecrypt>();
                var cfg = HttpContext.RequestServices.GetRequiredService<IConfiguration>();
                using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
                cn.Open();
                using var cmd = new SqlCommand("dbo.sp_CL_NHANLUC", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 180 };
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
                LogError($"{nguoi} / Lỗi nhanluc-{lenh}", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Lỗi nhân lực dự án: " + ex.Message));
            }
        }

        private static string NhanLucJson(System.Text.Json.JsonElement? r)
            => r.HasValue && r.Value.ValueKind == System.Text.Json.JsonValueKind.Object ? r.Value.GetRawText() : "{}";

        private static bool NhanLucLaBo(string json)
        {
            try { using var d = System.Text.Json.JsonDocument.Parse(json); return d.RootElement.TryGetProperty("Kieu", out var k) && string.Equals(k.GetString(), "bo", StringComparison.OrdinalIgnoreCase); }
            catch { return false; }
        }

        [HttpPost, Route("nhanluc-xem-{lenh}")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult NhanLucXem(string lenh, [FromBody] System.Text.Json.JsonElement? r)
        {
            if (string.IsNullOrWhiteSpace(lenh) || !_nhanLucXem.Contains(lenh))
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Chức năng không hợp lệ."));
            return NhanLucSp(lenh, NhanLucJson(r));
        }

        [HttpPost, Route("nhanluc-ghi-{lenh}")]
        [AttributePermission(Action = ActionType.THEMMOI)]
        public IActionResult NhanLucGhi(string lenh, [FromBody] System.Text.Json.JsonElement? r)
        {
            if (string.IsNullOrWhiteSpace(lenh) || !_nhanLucGhi.Contains(lenh))
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Chức năng không hợp lệ."));
            var json = NhanLucJson(r);
            if (string.Equals(lenh, "hl", StringComparison.OrdinalIgnoreCase) && NhanLucLaBo(json))
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Bỏ người khỏi dự án cần quyền Xoá."));
            return NhanLucSp(lenh, json);
        }

        // bỏ người khỏi nhân lực dự án (chỉ người chưa có chấm công) — quyền Xoá của màn
        [HttpPost, Route("nhanluc-xoa-bo")]
        [AttributePermission(Action = ActionType.XOA)]
        public IActionResult NhanLucBo([FromBody] System.Text.Json.JsonElement? r)
        {
            var json = NhanLucJson(r);
            if (!NhanLucLaBo(json)) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Chức năng không hợp lệ."));
            return NhanLucSp("hl", json);
        }
    }
}
