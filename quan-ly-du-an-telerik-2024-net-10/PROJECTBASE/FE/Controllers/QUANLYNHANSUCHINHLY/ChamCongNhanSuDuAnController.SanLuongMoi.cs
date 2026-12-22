using Microsoft.AspNetCore.Mvc;
using System;
using System.IO;
using System.Text.Json.Nodes;
using System.Threading.Tasks;

namespace FE.Controllers.QUANLYNHANSUCHINHLY
{
    // 16/12/2026 — /ChamCongNhanSuDuAn/SanLuongMoi = «Chấm công sản lượng (New)», chạy song song màn cũ (Index).
    //  POST /ChamCongNhanSuDuAn/SanLuongMoiApi/{duan|xem|ls|dd|ghi|duyet|tk} → BE api/ChamCongNhanSuDuAn/moi-{lệnh}. Quyền xét ở BE (chức năng × dự án).
    public partial class ChamCongNhanSuDuAnController
    {
        private const string MA_SL_MOI = "chamcongnhansuchinhly_sanluongmoicontroller";
        private static readonly System.Collections.Generic.HashSet<string> _slMoiLenh = new(StringComparer.Ordinal) { "duan", "xem", "ls", "dd", "ghi", "duyet", "tk", "khoang", "lo", "lo-xem" };

        public IActionResult SanLuongMoi() => ChanTrangCon(MA_SL_MOI) ?? View("~/Views/ChamCongNhanSuDuAn/SanLuongMoi.cshtml");

        [HttpPost]
        public async Task<IActionResult> SanLuongMoiApi(string id)
        {
            try
            {
                id = (id ?? "").Trim().ToLowerInvariant();
                if (!_slMoiLenh.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var ts = (string.IsNullOrWhiteSpace(body) ? null : JsonNode.Parse(body) as JsonObject) ?? new JsonObject();
                ts["_ip"] = HttpContext.Connection.RemoteIpAddress?.ToString(); ts["_tb"] = Request.Headers.UserAgent.ToString();
                var r = await PostAPIAsync($"ChamCongNhanSuDuAn/moi-{id}", ts);
                var duLieu = r.Data?.ToString();
                Response.Headers["Cache-Control"] = "no-store";
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = !r.Status || string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
