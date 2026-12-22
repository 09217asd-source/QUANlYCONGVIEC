using Microsoft.AspNetCore.Http.Features;
using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers
{
    // 15/12/2026 — Trợ lý AI theo quyền (Đợt 2, sb-ai.js): chuyển câu hỏi tới BE cauhinhhethong/trolyai-hoidap và chuyển NGUYÊN luồng trả lời (SSE) về trình duyệt.
    // Quyền, hạn mức, khoá AI đều ở BE (danh tính lấy từ token). Trình duyệt ngắt (nút Dừng / đóng trang) → huỷ luôn lượt gọi ở BE.
    public partial class HomeController
    {
        [HttpPost]
        [RequestSizeLimit(16 * 1024)]
        public async Task<IActionResult> TroLyHoiDap()
        {
            string than; using (var sr = new StreamReader(Request.Body, System.Text.Encoding.UTF8)) than = await sr.ReadToEndAsync();
            HttpContext.Features.Get<IHttpResponseBodyFeature>()?.DisableBuffering();
            Response.Headers["X-Accel-Buffering"] = "no";
            Response.Headers["Content-Encoding"] = "identity";   // IIS nén động gom dữ liệu → chữ không chạy dần
            try { return await LuongBE("cauhinhhethong/trolyai-hoidap", null, HttpContext.RequestAborted, true, new StringContent(than, System.Text.Encoding.UTF8, "application/json")); }
            catch (OperationCanceledException) { return new EmptyResult(); }
            catch (Exception) when (!Response.HasStarted) { return StatusCode(502, "Không kết nối được trợ lý."); }
            catch (Exception) { return new EmptyResult(); }   // đứt giữa chừng: trình duyệt thấy thiếu sự kiện «xong» và tự báo
        }
    }
}
