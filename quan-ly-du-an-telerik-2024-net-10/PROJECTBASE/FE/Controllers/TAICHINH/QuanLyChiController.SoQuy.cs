using Microsoft.AspNetCore.Mvc;
using System;
using System.Threading.Tasks;

namespace FE.Controllers.TAICHINH;

// 04/12/2026 lượt 22 — «Sổ quỹ» (hình Drive «sỗ quỹ»). POST /QuanLyChi/SoQuy {Json} → BE api/quanlychi/so-quy (quyền XEM màn Phiếu chi).
// Giao diện: wwwroot/js/sb-soquy.js (popup mở từ thanh nút danh sách phiếu).
public partial class QuanLyChiController
{
    [HttpPost]
    public async Task<IActionResult> SoQuy(string json)
    {
        try
        {
            var r = await PostAPIAsync("quanlychi/so-quy", new { Json = string.IsNullOrWhiteSpace(json) ? "{}" : json });
            var duLieu = r.Data?.ToString();
            return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
        }
        catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
    }
}
