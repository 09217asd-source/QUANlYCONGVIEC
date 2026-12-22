using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers.HETHONG
{
    // 12/12/2026 — Đăng nhập Google: POST /TaiKhoan/GoogleApi/{lệnh} → BE api/taikhoan/google-{lệnh} (BE lấy tài khoản từ token, xét quyền ở BE).
    //   trangthai / huy                       — người dùng (Hồ sơ của tôi, banner nhắc liên kết) — sb-google.js
    //   ds / huy-admin                        — quản trị tài khoản (quyền màn Tài khoản sẵn có)
    //   cauhinh-doc / cauhinh-luu / cauhinh-kiemtra — chỉ admin / ceo (Cấu hình chung › Đăng nhập Google)
    // Liên kết đi qua /Account/GoogleBatDau?cheDo=lienket (AccountController.Google.cs), không qua đây.
    public partial class TaiKhoanController
    {
        private static readonly HashSet<string> _google = new(StringComparer.OrdinalIgnoreCase)
        { "trangthai", "huy", "ds", "huy-admin", "cauhinh-doc", "cauhinh-luu", "cauhinh-kiemtra" };

        [HttpPost]
        public async Task<IActionResult> GoogleApi(string id)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(id) || !_google.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                var r = await PostAPIAsync("taikhoan/google-" + id.ToLowerInvariant(), thamSo);
                // JToken.ToString(None) cho JSON đúng cả khi dữ liệu là true / số (ToString() thường ra «True» — không phải JSON)
                var duLieu = r.Data == null ? null : r.Data is Newtonsoft.Json.Linq.JToken jt ? jt.ToString(Newtonsoft.Json.Formatting.None) : Newtonsoft.Json.JsonConvert.SerializeObject(r.Data);
                if (id.StartsWith("cauhinh-luu", StringComparison.OrdinalIgnoreCase)) AccountController.XoaNhoGoogle();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
