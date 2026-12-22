using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers.DANHMUC
{
    // 05/12/2026 — Cách quy đổi công việc (wwwroot/js/sb-quydoi.js: mục «Cách quy đổi» trong popup Thêm/Sửa công việc + «Quy đổi chi phí – nhân công»).
    //  POST /CongViec/QuyDoiApi/{doc|ls|baocao|luu|phuchoi} → BE congviec/quydoi-{xem|ghi}-{lệnh} (quyền màn Công việc).
    public partial class CongViecController
    {
        private static readonly HashSet<string> _quyDoiXem = new(StringComparer.OrdinalIgnoreCase) { "doc", "ls", "baocao", "goiy" };
        private static readonly HashSet<string> _quyDoiGhi = new(StringComparer.OrdinalIgnoreCase) { "luu", "phuchoi", "taomoi", "heso" };   // 10/12/2026: heso = hệ số OT / CN mặc định

        [HttpPost]
        public async Task<IActionResult> QuyDoiApi(string id)
        {
            try
            {
                id = (id ?? "").Trim().ToLowerInvariant();
                var nhom = _quyDoiXem.Contains(id) ? "xem" : _quyDoiGhi.Contains(id) ? "ghi" : throw new Exception("Chức năng không hợp lệ.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = (string.IsNullOrWhiteSpace(body) ? null : System.Text.Json.Nodes.JsonNode.Parse(body) as System.Text.Json.Nodes.JsonObject) ?? new System.Text.Json.Nodes.JsonObject();
                var r = await PostAPIAsync($"congviec/quydoi-{nhom}-{id}", thamSo);
                var duLieu = r.Data?.ToString();
                Response.Headers["Cache-Control"] = "no-store";
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
