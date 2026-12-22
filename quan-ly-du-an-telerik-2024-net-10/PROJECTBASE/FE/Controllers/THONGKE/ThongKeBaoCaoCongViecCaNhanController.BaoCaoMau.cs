using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers.THONGKE;

// 04/12/2026 — tab «Báo cáo theo mẫu» (hình Drive #32–#39/#45/#137). POST /ThongKeBaoCaoCongViecCaNhan/BcMauApi/bc-mau → BE api/thongkebaocaocongvieccanhan/bc-mau (quyền XEM màn này).
// /BcMauApi/da-toi → tab «Dự án của tôi» (chủ trì · tham gia · duy trì).
public partial class ThongKeBaoCaoCongViecCaNhanController
{
    private static readonly HashSet<string> _BcMauApiHop = new(StringComparer.OrdinalIgnoreCase) { "bc-mau", "da-toi", "dien-bien", "nhom-viec", "ds-nguoi", "ban-th", "viec-da", "theo-han", "ban-db" };

    [HttpPost]
    public async Task<IActionResult> BcMauApi(string id)
    {
        try
        {
            id = (id ?? "").Trim().ToLowerInvariant();
            if (!_BcMauApiHop.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
            string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
            var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
            var r = await PostAPIAsync("thongkebaocaocongvieccanhan/" + id, thamSo);
            var duLieu = r.Data?.ToString();
            return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
        }
        catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
    }
}
