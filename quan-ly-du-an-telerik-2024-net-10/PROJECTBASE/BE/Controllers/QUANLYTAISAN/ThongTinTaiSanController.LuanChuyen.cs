using BE.Helper;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;

namespace BE.Controllers.QUANLYTAISAN
{
    // 09/12/2026 — Tài sản luân chuyển + QR mobile: lưu ẢNH chụp trực tiếp (báo hỏng / kiểm kê chống gian lận).
    //   POST api/thongtintaisan/ts-anh : {TaiSanId, Anh = base64 JPEG/PNG/WEBP ≤ 3MB} → lưu wwwroot/Files/HINHANH/TAISAN/<TaiSanId>/...
    //   → trả {Url} để truyền làm AnhUrl trong lệnh kiemke-ghi / bao-hong (ql-toi → sp_TS_LUANCHUYEN).
    //   Không tạo quyền mới (mọi tài khoản đăng nhập; SP sp_TS_LUANCHUYEN tự kiểm quyền thao tác trên tài sản).
    public partial class ThongTinTaiSanController
    {
        private static string? TsAnhDuoi(byte[] b)
        {
            if (b.Length > 3 && b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF) return ".jpg";
            if (b.Length > 8 && b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47) return ".png";
            if (b.Length > 12 && b[0] == (byte)'R' && b[1] == (byte)'I' && b[2] == (byte)'F' && b[3] == (byte)'F' && b[8] == (byte)'W' && b[9] == (byte)'E' && b[10] == (byte)'B' && b[11] == (byte)'P') return ".webp";
            return null;
        }

        [HttpPost, Route("ts-anh")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult TsAnh([FromBody] System.Text.Json.JsonElement? r)
        {
            string? tepMoi = null;
            try
            {
                if (SpJsonCong.NguoiDung(this).Length == 0) throw new Exception("Vui lòng đăng nhập.");
                if (!r.HasValue || r.Value.ValueKind != System.Text.Json.JsonValueKind.Object) throw new Exception("Thiếu thông tin ảnh.");
                string? Doc(string k) => r.Value.TryGetProperty(k, out var v) && v.ValueKind == System.Text.Json.JsonValueKind.String ? v.GetString() : null;
                var tsId = (Doc("TaiSanId") ?? "").Trim().ToLowerInvariant();
                if (!Guid.TryParse(tsId, out _)) throw new Exception("Thiếu mã tài sản.");
                var b64 = Doc("Anh") ?? "";
                var phay = b64.IndexOf(',');
                if (b64.StartsWith("data:") && phay > 0) b64 = b64[(phay + 1)..];
                if (b64.Length < 100 || b64.Length > 4_200_000) throw new Exception("Ảnh trống hoặc quá lớn (tối đa 3MB).");
                byte[] bytes;
                try { bytes = Convert.FromBase64String(b64); } catch { throw new Exception("Ảnh không hợp lệ."); }
                var duoi = TsAnhDuoi(bytes) ?? throw new Exception("Chỉ nhận ảnh JPG, PNG hoặc WEBP.");

                var env = HttpContext.RequestServices.GetRequiredService<IWebHostEnvironment>();
                var thuMuc = Path.Combine(env.WebRootPath, "Files", "HINHANH", "TAISAN", tsId);
                Directory.CreateDirectory(thuMuc);
                var ten = "lc_" + DateTime.Now.ToString("yyyyMMddHHmmssfff") + duoi;
                tepMoi = Path.Combine(thuMuc, ten);
                System.IO.File.WriteAllBytes(tepMoi, bytes);
                var duongDan = "Files/HINHANH/TAISAN/" + tsId + "/" + ten;
                tepMoi = null;   // giữ tệp
                return Ok(new ApiOkResponse(System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(
                    System.Text.Json.JsonSerializer.Serialize(new { Url = duongDan }))));
            }
            catch (Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
            finally { if (tepMoi != null) try { System.IO.File.Delete(tepMoi); } catch { } }
        }

        // 09/12 — Trang quét CÔNG KHAI: chưa đăng nhập vẫn XEM CƠ BẢN (tên, mã, đang ở dự án nào / ai giữ) theo QrToken RIÊNG.
        //   Chỉ dữ liệu công khai, KHÔNG hành động. Người đã đăng nhập dùng scan-ngucanh (ql-toi) để có hành động theo quyền.
        [HttpPost, Route("ts-scancongkhai")]
        [AllowAnonymous]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult TsScanCongKhai([FromBody] System.Text.Json.JsonElement? r)
        {
            var nguoi = SpJsonCong.NguoiDung(this);   // "" nếu ẩn danh — SP không cần người cho lệnh công khai
            return SpJsonCong.Goi(this, "sp_TS_LUANCHUYEN", "scan-congkhai", r, nguoi);
        }
    }
}
