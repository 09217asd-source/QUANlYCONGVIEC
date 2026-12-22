using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS;

namespace FE.Controllers.DUAN
{
    // QLDA - action DASHBOARD TÀI CHÍNH DỰ ÁN, thêm vào QuanLyDuAnController (partial, không controller FE mới).
    // View() trả trang Razor nhúng dashboard; DashboardTaiChinh_Data proxy đọc VIEW qua BE.
    public partial class QuanLyDuAnController
    {
        // ===== PHÂN HỆ QUẢN LÝ DỰ ÁN (giống phân hệ Lương, Kế toán): trung tâm + cửa sổ nhiều chức năng (sb-ketoan.js → openDuAn) =====
        // Gom các màn dự án sẵn có theo vòng đời dự án; KHÔNG đổi màn gốc, chỉ mở lại/nhúng (sbembed=1).
        [HttpGet]
        public IActionResult PhanHe()
        {
            var quyen = GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen();
            return View("~/Views/DuAn/QuanLyDuAn/PhanHe.cshtml", quyen);
        }

        // Các khối trước đây chỉ gắn ở trang chủ (Đấu thầu & hợp đồng, P&L dự án, Điểm hiệu quả) → trang riêng để nhúng vào cửa sổ phân hệ.
        // w: dauthau | pl | diemhq
        [HttpGet]
        public IActionResult PhanHeKhoi(string w)
        {
            var quyen = GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen();
            ViewBag.Khoi = (w ?? "").ToLowerInvariant();
            return View("~/Views/DuAn/QuanLyDuAn/PhanHeKhoi.cshtml", quyen);
        }

        [HttpGet]
        public IActionResult DashboardTaiChinh()
        {
            // 11/12/2026 khuya chủ dự án «bỏ luôn tab Tài chính dự án: thiết kế thành chức năng riêng»: không còn là tab #tai-chinh của Tổng quan dự án
            // (bỏ chuyển hướng 07/12). Màn riêng theo quyền riêng sẵn có quanlyduan_dashboardtaichinhcontroller (SYS_MENU «Lãi lỗ – Phân phối dự án»);
            // chưa đổi phân quyền tài khoản nào («khoan cấu hình cho tài khoản nào dùng»).
            if (!(GetPhanQuyen("quanlyduan_dashboardtaichinhcontroller")?.IsXem ?? false)) return View("~/Views/Shared/NoPermission.cshtml");
            return View("~/Views/DuAn/QuanLyDuAn/DashboardTaiChinh.cshtml");
        }

        [HttpPost]
        public JsonResult DashboardTaiChinh_Data()
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.DASHBOARD_TAICHINH_GETALL, new { });
                if (!response.Status)
                    return Json(new { IsSuccess = false, Message = response.Message });
                return Json(new { IsSuccess = true, Data = response.Data });
            }
            catch (System.Exception ex)
            {
                return Json(new { IsSuccess = false, Message = ex.Message });
            }
        }
    }
}
