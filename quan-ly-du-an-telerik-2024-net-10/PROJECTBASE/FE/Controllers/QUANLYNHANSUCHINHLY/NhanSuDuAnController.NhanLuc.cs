using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers.QUANLYNHANSUCHINHLY
{
    // 12/12/2026 — Nhân lực dự án quy mô lớn (Đợt 1, wwwroot/js/sb-nhanluc.js):
    //  POST /NhanSuDuAn/NhanLucApi/{lệnh} → BE NhanSuDuAn/nhanluc-{xem|ghi}-{lệnh}; hàng loạt «bỏ khỏi dự án» → nhanluc-xoa-bo (quyền Xoá).
    public partial class NhanSuDuAnController
    {
        private static readonly HashSet<string> _nhanLucXem = new(StringComparer.OrdinalIgnoreCase) { "tq", "nl-ds", "nl-ids", "cv-ds", "ns-tim", "dan-xem", "ls" };
        private static readonly HashSet<string> _nhanLucGhi = new(StringComparer.OrdinalIgnoreCase) { "to-luu", "to-xoa", "hl", "them", "dan-luu", "phuchoi" };

        [HttpPost]
        public async Task<IActionResult> NhanLucApi(string id)
        {
            try
            {
                id = (id ?? "").Trim().ToLowerInvariant();
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = (string.IsNullOrWhiteSpace(body) ? null : System.Text.Json.Nodes.JsonNode.Parse(body) as System.Text.Json.Nodes.JsonObject) ?? new System.Text.Json.Nodes.JsonObject();
                string duong;
                if (_nhanLucXem.Contains(id)) duong = $"NhanSuDuAn/nhanluc-xem-{id}";
                else if (id == "hl" && string.Equals(thamSo["Kieu"]?.ToString(), "bo", StringComparison.OrdinalIgnoreCase)) duong = "NhanSuDuAn/nhanluc-xoa-bo";
                else if (_nhanLucGhi.Contains(id)) duong = $"NhanSuDuAn/nhanluc-ghi-{id}";
                else throw new Exception("Chức năng không hợp lệ.");
                var r = await PostAPIAsync(duong, thamSo);
                var duLieu = r.Data?.ToString();
                Response.Headers["Cache-Control"] = "no-store";
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
