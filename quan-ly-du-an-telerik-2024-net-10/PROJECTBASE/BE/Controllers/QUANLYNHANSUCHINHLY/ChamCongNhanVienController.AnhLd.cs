using BE.Helper;
using ENCRYPT;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using MODELS.COMMON;
using System.Data;

namespace BE.Controllers.QUANLYNHANSUCHINHLY
{
    // 05/12/2026 — NGƯỜI LAO ĐỘNG TỰ GẮN ẢNH ĐẠI DIỆN từ điện thoại (trang quét mã chấm công, không tài khoản).
    //  api/chamcongnhanvien/anhld-ai  : ai đang cầm thẻ / điện thoại + ảnh hiện tại
    //  api/chamcongnhanvien/anhld-luu : {Token | ThietBi + Diem, Anh = base64 JPEG/PNG/WEBP ≤ 3MB} → lưu wwwroot/Files/HINHANH/<NhanSuId>/tu_<thời gian>.<đuôi>
    //                                  (cùng thư mục ảnh màn Nhân sự) → sp_CL_LAODONG_ANH 'luu' ghi THONGTINNHANSU.HinhAnh + lịch sử (giữ ảnh cũ).
    // Xác định người CHỈ bằng token thẻ / điện thoại đã khoá (SQL kiểm) — DOCUMENTS/DuAn/laodong_anhdaidien_05-12.sql.
    public partial class ChamCongNhanVienController
    {
        private string AnhLdSp(string lenh, string json, string? ip)
        {
            var enc = HttpContext.RequestServices.GetRequiredService<IEncryptDecrypt>();
            var cfg = HttpContext.RequestServices.GetRequiredService<IConfiguration>();
            using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
            cn.Open();
            using var cmd = new SqlCommand("dbo.sp_CL_LAODONG_ANH", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 60 };
            cmd.Parameters.AddWithValue("@iLenh", lenh);
            cmd.Parameters.Add("@iJson", SqlDbType.NVarChar, -1).Value = json;
            cmd.Parameters.Add("@iIP", SqlDbType.VarChar, 64).Value = (object?)(ip?.Length > 64 ? ip[..64] : ip) ?? DBNull.Value;
            var sb = new System.Text.StringBuilder();
            using (var rd = cmd.ExecuteReader()) { while (rd.Read()) if (!rd.IsDBNull(0)) sb.Append(rd.GetString(0)); }
            return sb.Length == 0 ? "null" : sb.ToString();
        }

        private static string? AnhLdDuoi(byte[] b)
        {
            if (b.Length > 3 && b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF) return ".jpg";
            if (b.Length > 8 && b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47) return ".png";
            if (b.Length > 12 && b[0] == 'R' && b[1] == 'I' && b[2] == 'F' && b[3] == 'F' && b[8] == 'W' && b[9] == 'E' && b[10] == 'B' && b[11] == 'P') return ".webp";
            return null;
        }

        [HttpPost, Route("anhld-{lenh}")]
        [AllowAnonymous]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult AnhLd(string lenh, [FromBody] System.Text.Json.JsonElement? r)
        {
            string? tepMoi = null;
            try
            {
                if (lenh != "ai" && lenh != "luu") throw new Exception("Chức năng không hợp lệ.");
                if (!r.HasValue || r.Value.ValueKind != System.Text.Json.JsonValueKind.Object) throw new Exception("Thiếu thông tin.");
                string? Doc(string k) => r.Value.TryGetProperty(k, out var v) && v.ValueKind == System.Text.Json.JsonValueKind.String ? v.GetString() : null;
                // 10/12/2026: _ip do FE ghi đè (IP thật người dùng); gọi thẳng BE từ máy khác thì kèm địa chỉ thật của bên gọi để nhật ký không bị giả
                var goiTu = HttpContext.Connection.RemoteIpAddress;
                string? ip = Doc("_ip");
                if (string.IsNullOrWhiteSpace(ip)) ip = goiTu?.ToString();
                else if (goiTu != null && !System.Net.IPAddress.IsLoopback(goiTu) && !ip.Contains(goiTu.ToString())) ip = ip + " via " + goiTu;
                // chỉ chuyển token xuống SQL — không nhận NhanSuId / đường dẫn từ máy người dùng
                var xacDinh = System.Text.Json.JsonSerializer.Serialize(new { Token = Doc("Token"), ThietBi = Doc("ThietBi"), Diem = Doc("Diem") });
                var ai = AnhLdSp("ai", xacDinh, ip);
                if (lenh == "ai") return Ok(new ApiOkResponse(System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(ai)));

                var b64 = Doc("Anh") ?? "";
                var phay = b64.IndexOf(',');
                if (b64.StartsWith("data:") && phay > 0) b64 = b64[(phay + 1)..];
                if (b64.Length < 100 || b64.Length > 4_200_000) throw new Exception("Ảnh trống hoặc quá lớn (tối đa 3MB).");
                byte[] bytes;
                try { bytes = Convert.FromBase64String(b64); } catch { throw new Exception("Ảnh không hợp lệ."); }
                var duoi = AnhLdDuoi(bytes) ?? throw new Exception("Chỉ nhận ảnh JPG, PNG hoặc WEBP.");

                var nsId = System.Text.Json.JsonDocument.Parse(ai).RootElement.GetProperty("NhanSuId").GetString()!.ToLowerInvariant();
                if (!Guid.TryParse(nsId, out _)) throw new Exception("Không xác định được người lao động.");
                var env = HttpContext.RequestServices.GetRequiredService<IWebHostEnvironment>();
                var thuMuc = Path.Combine(env.WebRootPath, "Files", "HINHANH", nsId);
                Directory.CreateDirectory(thuMuc);
                var ten = "tu_" + DateTime.Now.ToString("yyyyMMddHHmmssfff") + duoi;
                tepMoi = Path.Combine(thuMuc, ten);
                System.IO.File.WriteAllBytes(tepMoi, bytes);
                var duongDan = "Files\\HINHANH\\" + nsId + "\\" + ten;   // cùng dạng màn Nhân sự lưu (UploadAvata)
                var kq = AnhLdSp("luu", System.Text.Json.JsonSerializer.Serialize(new { Token = Doc("Token"), ThietBi = Doc("ThietBi"), Diem = Doc("Diem"), HinhAnh = duongDan }), ip);
                tepMoi = null;   // đã ghi DB → giữ tệp
                return Ok(new ApiOkResponse(System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(kq)));
            }
            catch (SqlException ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Errors.Count > 0 ? ex.Errors[0].Message : ex.Message)); }
            catch (Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
            finally { if (tepMoi != null) try { System.IO.File.Delete(tepMoi); } catch { } }
        }
    }
}
