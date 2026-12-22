using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers.DUAN;

// 03/12/2026 — Phiếu giao nhận hồ sơ quyết toán (mẫu Figma «Hồ sơ chung › Hồ sơ dự án»): /HoSoDuAn/QuyetToan[?duAnId=]
// Cầu nối JSON POST /HoSoDuAn/QtApi/{id} → BE api/hosoduan/hsqt-*. Dùng chung quyền «Hồ sơ dự án» (xem/cập nhật) — không tạo quyền mới.
public partial class HoSoDuAnController
{
    private static readonly HashSet<string> _qtApi = new(StringComparer.OrdinalIgnoreCase) { "hsqt-ds", "hsqt-doc", "hsqt-luu", "hsqt-nguon" };

    public IActionResult QuyetToan() => View("~/Views/DuAn/HoSoDuAn/QuyetToan.cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());   // trong phân hệ Dự án: /QuanLyDuAn/... ?sbph=duan

    [HttpPost]
    public async Task<IActionResult> QtApi(string id)
    {
        try
        {
            if (string.IsNullOrWhiteSpace(id) || !_qtApi.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
            string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
            var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
            var r = await PostAPIAsync("hosoduan/" + id.ToLowerInvariant(), thamSo);
            var duLieu = r.Data?.ToString();
            return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
        }
        catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
    }
}
