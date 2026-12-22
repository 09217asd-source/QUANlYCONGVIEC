using Microsoft.AspNetCore.Mvc;
using System;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers.DUAN
{
    // 05/12/2026 — khối «Tổng hợp chi thưởng đóng góp thêm» (hình Drive «CN- THUONG») trong Thống kê công việc.
    // POST /QuanLyCongViec/DgtApi {Json} → BE api/quanlycongviec/dong-gop-them (XEM, chỉ đọc).
    public partial class QuanLyCongViecController
    {
        [HttpPost]
        public async Task<IActionResult> DgtApi()
        {
            try
            {
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                var r = await PostAPIAsync("quanlycongviec/dong-gop-them", thamSo);
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
