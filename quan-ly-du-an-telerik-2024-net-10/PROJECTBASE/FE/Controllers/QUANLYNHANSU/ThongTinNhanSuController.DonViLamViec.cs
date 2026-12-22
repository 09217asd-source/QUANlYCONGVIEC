using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers.QUANLYNHANSU
{
    // 12/12/2026 — ĐA ĐƠN VỊ CÁCH B, ĐỢT B2: một người làm ở nhiều đơn vị (quan hệ làm việc).
    // POST /ThongTinNhanSu/NsdvApi/{tim|denghi|huy|ds|choduyet|ls|dong|molai|duyet|tuchoi|luong} → BE api/thongtinnhansu/nsdv-*
    // (BE kiểm quyền màn Thông tin nhân sự; duyệt chỉ ceo — kiểm trong sp_HR_NhanSu_DonVi). JS: wwwroot/js/sb-nsdonvi.js (SBNsDonVi).
    // SQL: DOCUMENTS/HeThong/dadonvi_B2_quanhe_lamviec_12-12.sql
    public partial class ThongTinNhanSuController
    {
        private static readonly HashSet<string> _nsdv = new(StringComparer.OrdinalIgnoreCase) { "tim", "denghi", "huy", "ds", "choduyet", "ls", "dong", "molai", "duyet", "tuchoi", "luong", "sua", "dvphu" };

        [HttpPost]
        public async Task<IActionResult> NsdvApi(string id)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(id) || !_nsdv.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                var r = await PostAPIAsync("thongtinnhansu/nsdv-" + id.ToLowerInvariant(), thamSo);
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
