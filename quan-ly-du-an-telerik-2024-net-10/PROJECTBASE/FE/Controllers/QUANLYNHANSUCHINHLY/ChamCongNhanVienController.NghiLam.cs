using Microsoft.AspNetCore.Mvc;
using System;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers.QUANLYNHANSUCHINHLY
{
    // 13/12/2026 — Nghỉ / khoá chấm công người lao động theo dự án (wwwroot/js/sb-nghilam.js):
    //  POST /ChamCongNhanVien/NghiLamApi/{ds|ls|khoa|mo|hoantac} → BE api/chamcongnhanvien/nghilam-{lệnh} → dbo.sp_CL_NGHILAM (SQL tự xét quyền theo dự án).
    public partial class ChamCongNhanVienController
    {
        private static readonly System.Collections.Generic.HashSet<string> _nghiLamLenh = new(StringComparer.OrdinalIgnoreCase) { "ds", "ls", "khoa", "mo", "hoantac" };

        [HttpPost]
        public async Task<IActionResult> NghiLamApi(string id)
        {
            try
            {
                id = (id ?? "").Trim().ToLowerInvariant();
                if (!_nghiLamLenh.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = (string.IsNullOrWhiteSpace(body) ? null : System.Text.Json.Nodes.JsonNode.Parse(body) as System.Text.Json.Nodes.JsonObject) ?? new System.Text.Json.Nodes.JsonObject();
                var r = await PostAPIAsync($"chamcongnhanvien/nghilam-{id}", thamSo);
                var duLieu = r.Data?.ToString();
                Response.Headers["Cache-Control"] = "no-store";
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = !r.Status || string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
