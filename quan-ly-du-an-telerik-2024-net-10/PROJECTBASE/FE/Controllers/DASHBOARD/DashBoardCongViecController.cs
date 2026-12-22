using FE.Constants;
using FE.Helpers;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.DUAN.QUANLYCONGVIEC.Dtos;
using Newtonsoft.Json;


namespace FE.Controllers
{
    public class DashBoardCongViecController : BaseController<DashBoardCongViecController>
    {
        ICacheService _cacheService;



        public DashBoardCongViecController()
        {

            _cacheService = new InMemoryCache();

        }
        public IActionResult Index()
        {

            // return View("~/Views/DuAn/QuanLyCongViec/NhacViecDuKien.cshtml");
            return View("~/Views/DashBoard/DashBoardCongViec/Index.cshtml");
        }

        // 11/12/2026 — menu «Quản lý Việc › Chốt công việc» theo thiết kế «Mô tả smartbee» (hình 1, màn 1.5): menu dựng link bằng
        // Url.Action nên không gắn được #tab → chuyển hướng sang tab «Chốt định kỳ» sẵn có. Quyền = màn gốc (SYS_MENU dòng riêng chép PHANQUYEN).
        // 11/12/2026 khuya chủ dự án: «chức năng chốt việc định kỳ tạo thành chức năng riêng và gắn vào menu thuộc Nhóm Công việc» → màn riêng
        // (không còn chuyển sang tab của Dashboard công việc; «Tổng kết theo kỳ» ở lại /DashBoardCongViec/Index#chot-ky).
        public IActionResult MenuChotKy() => View("~/Views/DashBoard/DashBoardCongViec/ChotKy.cshtml");

        [HttpGet]
        public IActionResult ChotKy() => RedirectToAction(nameof(MenuChotKy));

        public IActionResult ReminderAdvancedDashboard()
        {

            ReminderAdvancedDashboardVm data = new ReminderAdvancedDashboardVm();

            ResponseData response = this.PostAPI(
                URL_API.QUANLYCONGVIEC_GetAdvancedDashboardAsync,
                new GetAllRequest()
            );

            if (response == null || !response.Status || response.Data == null)
            {
                return Json(new
                {
                    success = false,
                    message = response?.Message ?? "Không lấy được dữ liệu.",
                    data = new ReminderAdvancedDashboardVm()
                });
            }

            data = JsonConvert.DeserializeObject<ReminderAdvancedDashboardVm>(response.Data.ToString())
                   ?? new ReminderAdvancedDashboardVm();

            return PartialView("~/Views/DuAn/QuanLyCongViec/Reminder/_ReminderDashboardAdvanced.cshtml", data);
        }
    }
}