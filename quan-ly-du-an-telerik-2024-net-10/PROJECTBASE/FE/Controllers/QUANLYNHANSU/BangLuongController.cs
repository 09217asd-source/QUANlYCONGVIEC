using FE.Models;
using FE.Constants;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.QUANLYNHANSU.PAYROLL.Dtos;

namespace FE.Controllers.QUANLYNHANSU
{
    /// <summary>
    /// Màn "Bảng lương tổng hợp" (roster point-in-time) + lớp điều chỉnh có đánh dấu / phục hồi.
    /// Route: /BangLuong/Index (tab trong cụm Payroll).
    /// </summary>
    public class BangLuongController : BaseController<BangLuongController>
    {
        public IActionResult Index()
        {
            var chanDong = ChanTheoDong("bangluongcontroller"); if (chanDong != null) return chanDong;   // 12/12/2026: dòng SYS_MENU riêng — admin phân quyền (sysmenu_dich_link_12-12.sql)
            return View("~/Views/QuanLyNhanSu/BangLuong/Index.cshtml", GetPhanQuyen());
        }

        /// <summary>Lưu điều chỉnh có đánh dấu + phục hồi chỉ tiêu bỏ trống.</summary>
        [HttpPost]
        public JsonResult LuuDieuChinh([FromBody] PostLuongDieuChinhRequest request)
        {
            if (request == null)
                return Json(new { success = false, message = "Thiếu dữ liệu." });
            ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_LUONG_DIEUCHINH_SAVE, request);
            return Json(new { success = response != null && response.Status, message = response?.Message ?? "" });
        }

        /// <summary>Phục hồi toàn bộ (hoặc 1 chỉ tiêu) về số liệu tính theo nguyên tắc.</summary>
        [HttpPost]
        public JsonResult PhucHoiDieuChinh([FromBody] PostLuongPhucHoiRequest request)
        {
            if (request == null)
                return Json(new { success = false, message = "Thiếu dữ liệu." });
            ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_LUONG_DIEUCHINH_RESTORE, request);
            return Json(new { success = response != null && response.Status, message = response?.Message ?? "" });
        }
    }
}
