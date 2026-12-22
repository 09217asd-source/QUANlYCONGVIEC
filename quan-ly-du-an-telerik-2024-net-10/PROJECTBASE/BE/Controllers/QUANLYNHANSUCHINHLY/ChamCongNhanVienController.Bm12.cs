using BE.Helper;
using ENCRYPT;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using MODELS.COMMON;
using System.Data;

namespace BE.Controllers.QUANLYNHANSUCHINHLY
{
    // 04/12/2026 — Sổ BM12 (nhân sự thời vụ dự án SỐ HOÁ – CHỈNH LÝ) trong chức năng «Chấm công lao động»: api/chamcongnhanvien/bm12-{lệnh}.
    // DÙNG CHUNG quyền màn «Chấm công lao động» (đọc = XEM, ghi = CAPNHAT) — không tạo quyền / controller mới.
    // Một SP cổng JSON dbo.sp_CL_BM12 (DOCUMENTS/ChamCong/BM12/bm12_sohoa_chinhly_04-12.sql — DEV + PROD).
    // Công thức tính chạy ở trình duyệt (wwwroot/js/sb-bm12-ct.js) bằng chính công thức file mẫu BM12.
    public partial class ChamCongNhanVienController
    {
        private IActionResult Bm12(string lenh, System.Text.Json.JsonElement? thamSo)
        {
            try
            {
                var enc = HttpContext.RequestServices.GetRequiredService<IEncryptDecrypt>();
                var cfg = HttpContext.RequestServices.GetRequiredService<IConfiguration>();
                using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
                cn.Open();
                using var cmd = new SqlCommand("dbo.sp_CL_BM12", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 300 };
                cmd.Parameters.AddWithValue("@iLenh", lenh);
                cmd.Parameters.Add("@iJson", SqlDbType.NVarChar, -1).Value = thamSo.HasValue ? thamSo.Value.GetRawText() : "{}";
                cmd.Parameters.AddWithValue("@iNguoi", (User?.Identity?.Name ?? "").Trim());
                var sb = new System.Text.StringBuilder();
                using (var rd = cmd.ExecuteReader()) { while (rd.Read()) if (!rd.IsDBNull(0)) sb.Append(rd.GetString(0)); }
                var json = sb.Length == 0 ? "null" : sb.ToString();
                return Ok(new ApiOkResponse(System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(json)));
            }
            catch (SqlException ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Errors.Count > 0 ? ex.Errors[0].Message : ex.Message)); }
            catch (Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "chamcongnhanvien/bm12-" + lenh + ": " + ex.Message)); }
        }
        [HttpPost, Route("bm12-duan")][AttributePermission(Action = ActionType.XEM)] public IActionResult Bm12DuAn([FromBody] System.Text.Json.JsonElement? r) => Bm12("duan", r);
        [HttpPost, Route("bm12-ds")][AttributePermission(Action = ActionType.XEM)] public IActionResult Bm12Ds([FromBody] System.Text.Json.JsonElement? r) => Bm12("ds", r);
        [HttpPost, Route("bm12-mo")][AttributePermission(Action = ActionType.XEM)] public IActionResult Bm12Mo([FromBody] System.Text.Json.JsonElement? r) => Bm12("mo", r);
        [HttpPost, Route("bm12-ls")][AttributePermission(Action = ActionType.XEM)] public IActionResult Bm12Ls([FromBody] System.Text.Json.JsonElement? r) => Bm12("ls", r);
        [HttpPost, Route("bm12-nhanluc")][AttributePermission(Action = ActionType.XEM)] public IActionResult Bm12NhanLuc([FromBody] System.Text.Json.JsonElement? r) => Bm12("nhanluc", r);
        [HttpPost, Route("bm12-chitra")][AttributePermission(Action = ActionType.XEM)] public IActionResult Bm12ChiTra([FromBody] System.Text.Json.JsonElement? r) => Bm12("chitra", r);
        [HttpPost, Route("bm12-kethua")][AttributePermission(Action = ActionType.XEM)] public IActionResult Bm12KeThua([FromBody] System.Text.Json.JsonElement? r) => Bm12("kethua", r);
        [HttpPost, Route("bm12-tao")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult Bm12Tao([FromBody] System.Text.Json.JsonElement? r) => Bm12("tao", r);
        [HttpPost, Route("bm12-luu")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult Bm12Luu([FromBody] System.Text.Json.JsonElement? r) => Bm12("luu", r);
        [HttpPost, Route("bm12-ghicc")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult Bm12GhiCc([FromBody] System.Text.Json.JsonElement? r) => Bm12("ghicc", r);   // 04/12: ghi ngược Nhap NS → Chấm công nhân sự chỉnh lý
        [HttpPost, Route("bm12-phuchoi")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult Bm12PhucHoi([FromBody] System.Text.Json.JsonElement? r) => Bm12("phuchoi", r);
        // 04/12: CHỐT cần quyền cập nhật màn; MỞ KHOÁ sổ đã chốt chỉ ceo hoặc tài khoản có quyền CẬP NHẬT «Kế toán» (SQL fn_CL_BM12_DuocMoKhoa kiểm lại lần nữa)
        [HttpPost, Route("bm12-khoa")][AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult Bm12Khoa([FromBody] System.Text.Json.JsonElement? r)
        {
            var moKhoa = r.HasValue && r.Value.ValueKind == System.Text.Json.JsonValueKind.Object && r.Value.TryGetProperty("Khoa", out var k)
                && ((k.ValueKind == System.Text.Json.JsonValueKind.Number && k.GetInt32() == 0) || (k.ValueKind == System.Text.Json.JsonValueKind.False) || (k.ValueKind == System.Text.Json.JsonValueKind.String && k.GetString() == "0"));
            if (moKhoa && !Bm12DuocMoKhoa())
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Chỉ ceo hoặc người có quyền cập nhật Kế toán mới mở khoá được sổ đã chốt."));
            return Bm12("khoa", r);
        }
        private bool Bm12DuocMoKhoa()
        {
            try
            {
                if (string.Equals((User?.Identity?.Name ?? "").Trim(), "ceo", StringComparison.OrdinalIgnoreCase)) return true;
                var id = User?.Claims.FirstOrDefault(c => c.Type == System.IdentityModel.Tokens.Jwt.JwtRegisteredClaimNames.Name)?.Value;
                if (!Guid.TryParse(id, out var uid)) return false;
                var tk = HttpContext.RequestServices.GetRequiredService<REPONSITORY.HETHONG.TAIKHOAN.ITAIKHOANService>()
                    .GetPhanQuyen(new MODELS.HETHONG.TAIKHOAN.Requests.GetPhanQuyenRequest { UserId = uid });
                return !tk.Error && (tk.Data?.Any(q => q.ControllerName == "ketoancontroller" && q.IsCapNhat) ?? false);
            }
            catch { return false; }
        }
    }
}
