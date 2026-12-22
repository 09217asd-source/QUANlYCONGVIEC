using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.Threading.Tasks;

namespace FE.Controllers
{
    // 16/12/2026 — «Chấm công – Thu nhập» MỞ RỘNG (Đợt 1: Xuất Excel mẫu mở rộng). Partial — không controller FE mới.
    // Cầu nối /Luong/MoRongApi/{lenh} → BE api/thunhap-morong/{lenh} (quyen · kpi · xuat). Quyền xét ở BE + SQL (sp_HR_TN_MoRong):
    // chức năng SYS_MENU «luong_thunhap_xuatexcelmorongcontroller» (admin / CEO tick ở /VaiTro). JS: wwwroot/js/sb-tn-morong.js.
    public partial class LuongController
    {
        private static readonly HashSet<string> _moRongLenh = new(StringComparer.OrdinalIgnoreCase) { "quyen", "kpi", "xuat", "tb-xemtruoc", "tb-gui", "tb-nhatky", "kpi-quytac", "kpi-luuquytac", "kpi-duyetquytac", "kpi-tinh", "kpi-chot", "kpi-huychot" };

        [HttpPost]
        [RequestSizeLimit(30 * 1024 * 1024)]
        public async Task<IActionResult> MoRongApi(string id)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(id) || !_moRongLenh.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                string body; using (var sr = new System.IO.StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var d = (string.IsNullOrWhiteSpace(body) ? null : System.Text.Json.Nodes.JsonNode.Parse(body) as System.Text.Json.Nodes.JsonObject) ?? new System.Text.Json.Nodes.JsonObject();
                var r = await PostAPIAsync("thunhap-morong/" + id.ToLowerInvariant(), d);
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new
                {
                    IsSuccess = r.Status, Message = r.Status ? "" : r.Message,
                    Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu)
                }), "application/json");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
