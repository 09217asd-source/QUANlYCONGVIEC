using FE.Models;
using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers.DUAN
{
    // 16/12/2026 — «Tuần này ai làm gì» (tab ở Dashboard công việc, #tuan): chuyển tiếp sang BE; quyền + phạm vi kiểm trong sp_QCV_TuanAiLamGi.
    public partial class QuanLyCongViecController
    {
        /// <summary>id: quyen | ds | ct | canlam | ai | xuat</summary>
        [HttpPost]
        public async Task<IActionResult> TuanLamGiApi(string id, [FromBody] System.Text.Json.JsonElement body)
        {
            try
            {
                id = (id ?? "").ToLowerInvariant(); if (id is not ("quyen" or "ds" or "ct" or "canlam" or "ai" or "xuat")) throw new Exception("Chức năng không hợp lệ.");
                var r = await PostAPIAsync("quanlycongviec/tuanlamgi-" + id, body); var d = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(d) ? null : (object)new Newtonsoft.Json.Linq.JRaw(d) }), "application/json");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
