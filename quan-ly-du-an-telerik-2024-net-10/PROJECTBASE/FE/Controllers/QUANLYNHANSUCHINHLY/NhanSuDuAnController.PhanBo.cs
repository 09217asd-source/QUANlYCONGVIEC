using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers.QUANLYNHANSUCHINHLY
{
    // 05/12/2026 — Phân bổ nhanh người lao động ↔ công việc (wwwroot/js/sb-phanbo.js, tab «Phân bổ nhanh» ở Cấu hình nhân sự Dự Án).
    //  POST /NhanSuDuAn/PhanBoApi/{duan|ds|ls|luu|phuchoi} → BE nhansuchinhly/phanbo-{xem|ghi}-{lệnh} (quyền màn Cấu hình nhân sự).
    public partial class NhanSuDuAnController
    {
        // 08/12: nlv-thieu (xem thiếu nơi làm việc) / nlv-gan (gán nơi trực tiếp) — cùng quyền màn Cấu hình nhân sự.
        private static readonly HashSet<string> _phanBoXem = new(StringComparer.OrdinalIgnoreCase) { "duan", "ds", "ls", "nlv-thieu" };
        private static readonly HashSet<string> _phanBoGhi = new(StringComparer.OrdinalIgnoreCase) { "luu", "phuchoi", "nlv-gan" };

        [HttpPost]
        public async Task<IActionResult> PhanBoApi(string id)
        {
            try
            {
                id = (id ?? "").Trim().ToLowerInvariant();
                var nhom = _phanBoXem.Contains(id) ? "xem" : _phanBoGhi.Contains(id) ? "ghi" : throw new Exception("Chức năng không hợp lệ.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = (string.IsNullOrWhiteSpace(body) ? null : System.Text.Json.Nodes.JsonNode.Parse(body) as System.Text.Json.Nodes.JsonObject) ?? new System.Text.Json.Nodes.JsonObject();
                var r = await PostAPIAsync($"NhanSuDuAn/phanbo-{nhom}-{id}", thamSo);
                var duLieu = r.Data?.ToString();
                Response.Headers["Cache-Control"] = "no-store";
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
