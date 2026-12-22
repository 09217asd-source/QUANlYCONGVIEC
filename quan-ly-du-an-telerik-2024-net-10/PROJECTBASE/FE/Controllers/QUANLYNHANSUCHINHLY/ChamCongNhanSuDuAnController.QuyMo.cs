using Microsoft.AspNetCore.Mvc;
using System;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers.QUANLYNHANSUCHINHLY
{
    // 12/12/2026 — Chấm công dự án quy mô lớn (Đợt 2, wwwroot/js/sb-chamcong-to.js):
    //  POST /ChamCongNhanSuDuAn/QuyMoApi/{tq-to|cxl|dd-to} → BE api/ChamCongNhanSuDuAn/quymo-{lệnh}. CHỈ ĐỌC, quyền Xem của màn.
    public partial class ChamCongNhanSuDuAnController
    {
        private static readonly System.Collections.Generic.HashSet<string> _quyMoXem = new(StringComparer.OrdinalIgnoreCase) { "tq-to", "cxl", "dd-to", "coto", "sl-to" };

        [HttpPost]
        public async Task<IActionResult> QuyMoApi(string id)
        {
            try
            {
                id = (id ?? "").Trim().ToLowerInvariant();
                if (!_quyMoXem.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                var q = GetPhanQuyen();
                if (q == null || !q.IsXem) throw new Exception("Bạn chưa được cấp quyền xem chấm công.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = (string.IsNullOrWhiteSpace(body) ? null : System.Text.Json.Nodes.JsonNode.Parse(body) as System.Text.Json.Nodes.JsonObject) ?? new System.Text.Json.Nodes.JsonObject();
                var r = await PostAPIAsync($"ChamCongNhanSuDuAn/quymo-{id}", thamSo);
                var duLieu = r.Data?.ToString();
                Response.Headers["Cache-Control"] = "no-store";
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = !r.Status || string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
