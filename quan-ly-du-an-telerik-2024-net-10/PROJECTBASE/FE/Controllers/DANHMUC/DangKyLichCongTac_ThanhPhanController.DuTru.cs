using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers.DANHMUC;

// 04/12/2026 — dự trù chi phí + người duyệt trong Đăng ký lịch công tác (hình Drive #22/23).
// POST /DangKyLichCongTac_ThanhPhan/DuTruApi/{dutru|dutru-ghi} → BE api/DangKyLichCongTac_ThanhPhan/dutru[-ghi] (quyền màn này: XEM / THEMMOI).
public partial class DangKyLichCongTac_thanhPhanController
{
    private static readonly HashSet<string> _DuTruApiHop = new(StringComparer.OrdinalIgnoreCase) { "dutru", "dutru-ghi" };

    [HttpPost]
    public async Task<IActionResult> DuTruApi(string id)
    {
        try
        {
            id = (id ?? "").Trim().ToLowerInvariant();
            if (!_DuTruApiHop.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
            string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
            var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
            var r = await PostAPIAsync("DangKyLichCongTac_ThanhPhan/" + id, thamSo);
            var duLieu = r.Data?.ToString();
            return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
        }
        catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
    }
}
