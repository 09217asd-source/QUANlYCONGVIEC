using Microsoft.AspNetCore.Mvc;
using System;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers.DUAN;

// 13/12/2026 — KHO HỒ SƠ DỰ ÁN (Quản lý dự án › Hồ sơ dự án theo hình): /HoSoDuAn/KhoHoSoDuAn[?duAnId=]
// Chức năng SYS_MENU 'hosoduan_khohosoduancontroller' (admin bật / tắt ở /VaiTro; cấp sẵn theo quyền «Hồ sơ dự án»).
// Danh sách tệp: /QuanLyDuAn/TepTatCa?duAnId= (sẵn có); thông tin lưu trữ / danh mục / lịch sử: POST /HoSoDuAn/KhoHsApi → BE hosoduan/khohs;
// thêm tệp: /Home/UploadFile (thư mục tạm) → POST /HoSoDuAn/KhoHsThem → BE hosoduan/khohs-them. SQL DOCUMENTS/DuAn/kho_hoso_duan_13-12.sql
public partial class HoSoDuAnController
{
    public IActionResult KhoHoSoDuAn() => ChanTrangCon("hosoduan_khohosoduancontroller")
        ?? View("~/Views/DuAn/HoSoDuAn/KhoHoSoDuAn.cshtml", GetPhanQuyen("hosoduan_khohosoduancontroller") ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());

    [HttpPost] public Task<IActionResult> KhoHsApi() => KhoHsCauNoi("hosoduan/khohs");
    [HttpPost] public Task<IActionResult> KhoHsThem() => KhoHsCauNoi("hosoduan/khohs-them");

    private async Task<IActionResult> KhoHsCauNoi(string duong)
    {
        try
        {
            string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
            var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
            var r = await PostAPIAsync(duong, thamSo);
            var duLieu = r.Data?.ToString();
            return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
        }
        catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
    }
}
