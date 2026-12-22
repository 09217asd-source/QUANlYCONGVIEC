using Microsoft.AspNetCore.Mvc;
using System;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers.DUAN
{
    // 04/12/2026 — khối «Tình trạng công việc theo phòng ban» trong Thống kê công việc. POST /QuanLyCongViec/TtpbApi → BE api/quanlycongviec/tinh-trang-pb (XEM, chỉ đọc).
    public partial class QuanLyCongViecController
    {
        [HttpPost]
        public async Task<IActionResult> TtpbApi()
        {
            try
            {
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                var r = await PostAPIAsync("quanlycongviec/tinh-trang-pb", thamSo);
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
