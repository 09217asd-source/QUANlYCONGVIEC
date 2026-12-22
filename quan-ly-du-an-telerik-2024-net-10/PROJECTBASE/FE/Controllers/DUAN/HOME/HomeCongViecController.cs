using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DUAN.LICHSUCONGVIEC.Dtos;
using MODELS.DUAN.QUANLYCONGVIEC.Dtos;
using MODELS.DUAN.QUANLYCONGVIEC.Requests;
using Newtonsoft.Json;
using MODELS.HETHONG;
using MODELS.HETHONG.TAIKHOAN.Requests;
using MODELS.DUAN.QUANLICONGVIEC_CHITIET.Requests;
using MODELS.DUAN.QUANLYDUAN_QUAHAN.Dtos;
using MODELS.DUAN.QUANLYDUAN_QUAHAN.Requests;
using static System.Runtime.InteropServices.JavaScript.JSType;

namespace FE.Controllers.DUAN.HOME
{
    public class HomeCongViecController : BaseController<HomeCongViecController>
    {
        private readonly IHttpContextAccessor _contextAccessor;

        public HomeCongViecController(IHttpContextAccessor contextAccessor)
        {
            _contextAccessor = contextAccessor;
        }
        public IActionResult Index()
        {
            var breadcrumbs = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Quản lý công việc", Url = "#", IsActive = true  }

            };
            ViewData["Breadcrumbs"] = breadcrumbs;
            return View("~/Views/DuAn/Home/HomeCongViec/Index.cshtml", GetPhanQuyen());
        }
        #region Report ds

        private static List<MODELS.HETHONG.REPORT.MODELReport> reports = new List<MODELS.HETHONG.REPORT.MODELReport>
        {
            new MODELS.HETHONG.REPORT.MODELReport { Id = 1, Name = "Trạng thái công việc", Url = "/TrangThaiCongViec/index" },
            new MODELS.HETHONG.REPORT.MODELReport { Id = 2, Name = "Quản lý công việc", Url = "/QuanLyCongViec/Index" },
            new MODELS.HETHONG.REPORT.MODELReport { Id = 3, Name = "Chi tiết công việc thực hiện", Url = "/ThongKeKetQuaCongViec/Index" },
            new MODELS.HETHONG.REPORT.MODELReport { Id = 4, Name = "Kết quả hàng tháng", Url = "/ThongKeKetQuaCongViec/Index" },
            new MODELS.HETHONG.REPORT.MODELReport { Id = 5, Name = "Kết quả hàng tuần", Url = "/ThongKeKetQuaCongViec/IndexT" },
            new MODELS.HETHONG.REPORT.MODELReport { Id = 6, Name = "Kết quả năm", Url = "/ThongKeKetQuaCongViec/IndexY" },

        };


        public IActionResult GetReports(string search)
        {
            var filteredReports = reports.AsQueryable();

            if (!string.IsNullOrEmpty(search))
            {
                filteredReports = filteredReports.Where(r => r.Name.Contains(search));
            }

            return Json(filteredReports.ToList());
        }

        #endregion
      
    }
}
