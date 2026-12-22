using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers.QUANLYNHANSU
{
    // 13/12/2026 — hướng B: mọi chức năng đã dời sang LuongController (Controllers/LuongController.Payroll*.cs).
    // Lớp này chỉ còn chuyển tiếp đường dẫn cũ /Payroll/* (liên kết đã lưu, trang mở từ trước khi cập nhật):
    // GET chuyển 302, POST chuyển 308 (giữ phương thức + thân yêu cầu) sang /Luong/<cùng tên>; /Payroll/Index → /Luong/QuanLyLuong (màn cũ «Quản lý lương»).
    [Route("Payroll")]
    public class PayrollController : Controller
    {
        private static readonly Dictionary<string, string> DOI_TEN = new(StringComparer.OrdinalIgnoreCase)
        {
            [""] = "QuanLyLuong", ["Index"] = "QuanLyLuong", ["PhieuLuong"] = "PhieuLuongNguoi"
        };

        [AcceptVerbs("GET", "POST")]
        [Route("")]
        [Route("{ten}")]
        [Route("{ten}/{id}")]
        public IActionResult ChuyenTiep(string? ten, string? id)
        {
            ten ??= "";
            var dich = DOI_TEN.TryGetValue(ten, out var m) ? m : ten;
            var url = "/Luong/" + dich + (string.IsNullOrEmpty(id) ? "" : "/" + Uri.EscapeDataString(id)) + Request.QueryString.Value;
            return HttpMethods.IsGet(Request.Method) ? Redirect(url) : RedirectPreserveMethod(url);
        }
    }
}
