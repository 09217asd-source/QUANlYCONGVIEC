using Microsoft.AspNetCore.Mvc;
using System;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers.DUAN;

// 04/12/2026 — «Hồ sơ chung» 5 tab (hình Drive nhóm 5): /HoSoDuAn/HoSoChung[?tab=mau|duan|dangqt|daqt|luutru]
// Cầu nối POST /HoSoDuAn/HscApi → BE api/hosoduan/hsc-ds (chỉ đọc). Dùng chung quyền «Hồ sơ dự án» — không tạo quyền mới.
// Lối vào: Hồ sơ dự án (nút «Hồ sơ chung»), Hồ sơ quyết toán (thanh tab), phân hệ Dự án.
public partial class HoSoDuAnController
{
    // Kho lưu trữ (hình «kho w/x») — /HoSoDuAn/KhoLuuTru[?muc=tong|hoso|kho|phong|giaonop|huy|khaithac]; cầu nối /HoSoDuAn/LtApi/{lt-doc|lt-ghi}
    public IActionResult KhoLuuTru() => View("~/Views/DuAn/HoSoDuAn/KhoLuuTru.cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());

    [HttpPost]
    public async Task<IActionResult> LtApi(string id)
    {
        try
        {
            id = (id ?? "").Trim().ToLowerInvariant();
            if (id != "lt-doc" && id != "lt-ghi" && id != "hsc-han-doc" && id != "hsc-han-ghi") throw new Exception("Chức năng không hợp lệ.");   // 11/12: + hạn sử dụng hồ sơ (Hồ sơ chung)
            string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
            var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
            var r = await PostAPIAsync("hosoduan/" + id, thamSo);
            var duLieu = r.Data?.ToString();
            return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
        }
        catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
    }

    // 11/12 (demo menu PROD, mục 2.4 «Kho lưu trữ hồ sơ»): menu trái «Hồ sơ dự án» trỏ action này (SYS_MENU Action = 'khohoso',
    //   cùng controller → cùng quyền) — menu dựng link bằng Url.Action nên không gắn được ?tab=; mở thẳng tab có hạn sử dụng.
    public IActionResult KhoHoSo() => RedirectToAction(nameof(HoSoChung), new { tab = "luutru" });

    public IActionResult HoSoChung() => View("~/Views/DuAn/HoSoDuAn/HoSoChung.cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());

    [HttpPost]
    public async Task<IActionResult> HscApi()
    {
        try
        {
            string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
            var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
            var r = await PostAPIAsync("hosoduan/hsc-ds", thamSo);
            var duLieu = r.Data?.ToString();
            return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
        }
        catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
    }
}
