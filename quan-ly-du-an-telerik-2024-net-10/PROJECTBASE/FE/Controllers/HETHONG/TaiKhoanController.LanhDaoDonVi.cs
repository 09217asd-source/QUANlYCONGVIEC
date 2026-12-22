using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers.HETHONG
{
    // 12/12/2026 — ĐA ĐƠN VỊ ĐỢT 4d: «Lãnh đạo đơn vị» (gán CEO / Ban giám đốc của đơn vị) — menu tài khoản đầu trang, chỉ ceo.
    // POST /TaiKhoan/LanhDaoDonViApi/{chon|ds|gan|bo|ls} → BE api/taikhoan/lanhdao-donvi-* (BE kiểm ceo / admin thật; thủ tục kiểm ceo tập đoàn xem tất cả).
    // JS: site.js (window.sbLanhDaoDonVi). SQL: DOCUMENTS/HeThong/dadonvi_dot4d_ceo_donvi_12-12.sql
    public partial class TaiKhoanController
    {
        private static readonly HashSet<string> _lddv = new(StringComparer.OrdinalIgnoreCase) { "chon", "ds", "gan", "bo", "ls" };

        [HttpPost]
        public async Task<IActionResult> LanhDaoDonViApi(string id)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(id) || !_lddv.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                var r = await PostAPIAsync("taikhoan/lanhdao-donvi-" + id.ToLowerInvariant(), thamSo);
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
