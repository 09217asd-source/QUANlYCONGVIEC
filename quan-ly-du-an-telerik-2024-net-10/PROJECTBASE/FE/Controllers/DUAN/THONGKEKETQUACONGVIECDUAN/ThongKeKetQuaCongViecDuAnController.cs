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
using MODELS.DUAN.THONGKEKETQUACONGVIEC.Dtos;

using Newtonsoft.Json;
using MODELS.HETHONG;
using MODELS.HETHONG.TAIKHOAN.Requests;
using MODELS.DUAN.QUANLICONGVIEC_CHITIET.Requests;
using MODELS.DUAN.QUANLYDUAN_QUAHAN.Dtos;
using MODELS.DUAN.QUANLYDUAN_QUAHAN.Requests;
using static System.Runtime.InteropServices.JavaScript.JSType;
using MODELS.DUAN.QUANLYDUAN.Requests;

namespace FE.Controllers.DUAN.THONGKEKETQUACONGVIECDUAN
{
    public class ThongKeKetQuaCongViecDuanController : BaseController<ThongKeKetQuaCongViecDuanController>
    {
        private readonly IHttpContextAccessor _contextAccessor;

        public ThongKeKetQuaCongViecDuanController(IHttpContextAccessor contextAccessor)
        {
            _contextAccessor = contextAccessor;
        }

      
        public IActionResult Index()
        {
            var breadcrumbs = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Thống kê kết quả dự án", Url = "#", IsActive = true  }

            };

            ViewData["Breadcrumbs"] = breadcrumbs;
            var user = _contextAccessor.HttpContext.User.Identity.Name;
            ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GETBYUSERNAME, new GetByUserNameRequest { UserName = user });
            MODELTaiKhoan result = new();
            if (response.Status)
            {
                result = JsonConvert.DeserializeObject<MODELTaiKhoan>(response.Data.ToString());
            }
            if (result.VaiTroId != Guid.Parse("F8ED5B61-4E04-4AE5-B84D-B21C42D4F7B3")) // Quản trị
            {
                ViewBag.UserId = result.Id;
            }
            else
            {
                ViewBag.UserId = "";
            }
            return View("~/Views/DuAn/ThongKeKetQuaCongViecDuAn/Index.cshtml");
        }
        public IActionResult IndexTab()
        {
          
            var user = _contextAccessor.HttpContext.User.Identity.Name;
            ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GETBYUSERNAME, new GetByUserNameRequest { UserName = user });
            MODELTaiKhoan result = new();
            if (response.Status)
            {
                result = JsonConvert.DeserializeObject<MODELTaiKhoan>(response.Data.ToString());
            }
            if (result.VaiTroId != Guid.Parse("F8ED5B61-4E04-4AE5-B84D-B21C42D4F7B3")) // Quản trị
            {
                ViewBag.UserId = result.Id;
            }
            else
            {
                ViewBag.UserId = "";
            }
            return PartialView("~/Views/DuAn/ThongKeKetQuaCongViecDuAn/IndexTab.cshtml");
        }
        public IActionResult IndexTabCT()
        {

            var user = _contextAccessor.HttpContext.User.Identity.Name;
            ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GETBYUSERNAME, new GetByUserNameRequest { UserName = user });
            MODELTaiKhoan result = new();
            if (response.Status)
            {
                result = JsonConvert.DeserializeObject<MODELTaiKhoan>(response.Data.ToString());
            }
            if (result.VaiTroId != Guid.Parse("F8ED5B61-4E04-4AE5-B84D-B21C42D4F7B3")) // Quản trị
            {
                ViewBag.UserId = result.Id;
            }
            else
            {
                ViewBag.UserId = "";
            }
            return PartialView("~/Views/DuAn/ThongKeKetQuaCongViecDuAn/IndexTabCT.cshtml");
        }

        #region Thong ke Tong


        public IActionResult GetKetQua(int? nam)
        {
            try
            {
                GetByYearRequest param = new GetByYearRequest()
                {
                    Id = nam
                };
                var response = this.PostAPI(URL_API.THONGKEKETQUACONGVIEC_GETKETQUADUAN, param);

                if (!response.Status || response.Data == null)
                {
                    return Json(new { Error = true, Message = "Không tìm thấy dữ liệu" });
                }

                // Kiểm tra dữ liệu JSON trả về
                var jsonData = Convert.ToString(response.Data);

                var data = string.IsNullOrEmpty(jsonData)
                    ? new List<MODELThongKeKetQuaCongViecDuAn>()
                    : JsonConvert.DeserializeObject<List<MODELThongKeKetQuaCongViecDuAn>>(jsonData) ?? new List<MODELThongKeKetQuaCongViecDuAn>();

                return Ok(data);
            }
            catch (Exception ex)
            {
                return Json(new { Error = true, Message = ex.Message });
            }
        }
       
        #endregion

    }
}
