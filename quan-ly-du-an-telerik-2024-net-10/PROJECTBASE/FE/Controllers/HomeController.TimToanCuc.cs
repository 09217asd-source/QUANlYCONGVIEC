using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers
{
    // 15/12/2026 — Tìm kiếm toàn cục ở bảng Ctrl+K (sb-khung.js): chỉ chuyển CHỮ CẦN TÌM tới BE cauhinhhethong/tim-toancuc.
    // BE lấy danh tính từ token, tự tính quyền + phạm vi từng nhóm (Dự án & Hợp đồng · Công việc · Nhân sự · Tệp). Không gửi gì tới AI.
    public partial class HomeController
    {
        [HttpPost]
        [RequestSizeLimit(8 * 1024)]
        public async Task<IActionResult> TimToanCuc(string chu)
        {
            try
            {
                var r = await PostAPIAsync("cauhinhhethong/tim-toancuc", new { Chu = chu ?? "" });
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)Newtonsoft.Json.Linq.JToken.Parse(duLieu) }), "application/json");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
