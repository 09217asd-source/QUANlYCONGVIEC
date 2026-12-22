using Microsoft.AspNetCore.Mvc;
using System;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers.DUAN
{
    // 04/12/2026 — «Theo dõi phân công» (hình Drive #180) trong màn Điều phối nguồn lực (/QuanLyDuAn/NguonLuc?xem=phancong).
    // POST /QuanLyDuAn/TdpcApi → BE api/quanlyduan/theo-doi-pc (quyền XEM «Quản lý dự án», chỉ đọc).
    public partial class QuanLyDuAnController
    {
        // id (tuỳ chọn): "nhom-viec" → popup Chi tiết công việc của 1 dự án (BE api/quanlyduan/nhom-viec); mặc định = bảng theo dõi phân công.
        [HttpPost]
        public async Task<IActionResult> TdpcApi(string id)
        {
            try
            {
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                var r = await PostAPIAsync(string.Equals(id, "nhom-viec", StringComparison.OrdinalIgnoreCase) ? "quanlyduan/nhom-viec" : "quanlyduan/theo-doi-pc", thamSo);
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
