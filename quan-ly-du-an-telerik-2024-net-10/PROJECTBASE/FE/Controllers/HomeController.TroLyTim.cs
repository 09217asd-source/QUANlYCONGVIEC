using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers
{
    // 14/12/2026 — «Tìm bằng AI» ở bảng lệnh Ctrl+K (sb-khung.js) + ô tìm nói bằng giọng (sb-giongnoi.js): chỉ chuyển tiếp câu tìm + tên chức năng
    // người dùng được thấy tới BE cauhinhhethong/trolyai-tim (AI theo «Thứ tự gọi» ở Cấu hình chung). BE trả «CHUA_BAT» khi không hãng AI nào dùng được.
    public partial class HomeController
    {
        // 14/12: công tắc giọng nói ở ô tìm (AI_CONGVIEC.GiongNoi, quản trị đặt ở Cấu hình chung) — sb-giongnoi.js hỏi 1 lần, nhớ 10 phút
        [HttpPost]
        public async Task<IActionResult> GiongNoiBat()
        {
            try
            {
                var r = await PostAPIAsync("cauhinhhethong/trolyai-giongnoi", new { });
                var bat = !(r.Status && (r.Data?.ToString() ?? "").Replace(" ", "").Contains("\"Bat\":false", StringComparison.OrdinalIgnoreCase));
                return Json(new { IsSuccess = true, Data = new { Bat = bat } });
            }
            catch { return Json(new { IsSuccess = true, Data = new { Bat = true } }); }
        }

        [HttpPost]
        [RequestSizeLimit(64 * 1024)]
        public async Task<IActionResult> TroLyTim()
        {
            try
            {
                string body; using (var sr = new System.IO.StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                var r = await PostAPIAsync("cauhinhhethong/trolyai-tim", thamSo);
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)Newtonsoft.Json.Linq.JToken.Parse(duLieu) }), "application/json");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
