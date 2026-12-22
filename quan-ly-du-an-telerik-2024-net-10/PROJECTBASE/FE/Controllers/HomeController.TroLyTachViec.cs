using Microsoft.AspNetCore.Mvc;
using System;
using System.Threading.Tasks;

namespace FE.Controllers
{
    // 12/12/2026 — «Tạo công việc từ tệp» (sb-cv-tutep.js): chuyển tiếp phần CHỮ của tài liệu (đã đọc trên trình duyệt) tới BE cauhinhhethong/trolyai-tachviec.
    // Chỉ gọi khi người dùng bấm «Tách bằng trợ lý AI»; BE trả «CHUA_BAT» khi chưa đặt khoá → FE dùng bộ tách cục bộ.
    public partial class HomeController
    {
        [HttpPost]
        [RequestSizeLimit(160 * 1024)]
        public async Task<IActionResult> TroLyTachViec()
        {
            try
            {
                string body; using (var sr = new System.IO.StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                var r = await PostAPIAsync("cauhinhhethong/trolyai-tachviec", thamSo);
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)Newtonsoft.Json.Linq.JToken.Parse(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
