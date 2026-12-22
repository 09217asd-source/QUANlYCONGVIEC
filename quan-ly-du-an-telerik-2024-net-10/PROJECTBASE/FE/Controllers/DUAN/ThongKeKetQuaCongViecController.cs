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

namespace FE.Controllers.DUAN
{
    public class ThongKeKetQuaCongViecController : BaseController<ThongKeKetQuaCongViecController>
    {
        private readonly IHttpContextAccessor _contextAccessor;

        public ThongKeKetQuaCongViecController(IHttpContextAccessor contextAccessor)
        {
            _contextAccessor = contextAccessor;
        }

        public IActionResult Index()
        {
            var breadcrumbs = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Quản lý công việc",Url = "/HomeCongViec/Index" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Thống kê kết quả công việc theo tháng", Url = "#", IsActive = true  }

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
            return View("~/Views/DuAn/ThongKeKetQuaCongViec/Index.cshtml");
		}
		public IActionResult IndexTab()
		{
			return PartialView("~/Views/DuAn/ThongKeKetQuaCongViec/IndexTab.cshtml");
		}
	

		public IActionResult IndexP()
        {
            var breadcrumbs = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Quản lý công việc",Url = "/HomeCongViec/Index" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Thống kê kết quả công việc theo tháng", Url = "#", IsActive = true  }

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
            return View("~/Views/DuAn/ThongKeKetQuaCongViec/IndexP.cshtml");
        }
        public IActionResult IndexY()
        {
            var breadcrumbs = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Quản lý công việc",Url = "/HomeCongViec/Index" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Thống kê kết quả theo năm", Url = "#", IsActive = true  }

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
            return View("~/Views/DuAn/ThongKeKetQuaCongViec/IndexY.cshtml");
        }
		public IActionResult IndexTabY()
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
			return PartialView("~/Views/DuAn/ThongKeKetQuaCongViec/IndexTabY.cshtml");
		}

		public IActionResult IndexYP()
        {
            var breadcrumbs = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Quản lý công việc",Url = "/HomeCongViec/Index" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Thống kê kết quả theo năm", Url = "#", IsActive = true  }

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
            return View("~/Views/DuAn/ThongKeKetQuaCongViec/IndexYP.cshtml");
        }
		public IActionResult IndexTabYP()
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
			return PartialView("~/Views/DuAn/ThongKeKetQuaCongViec/IndexTabYP.cshtml");
		}
		public IActionResult IndexT(int? nam,int? thang)
        {
            var breadcrumbs = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Quản lý công việc",Url = "/HomeCongViec/Index" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Thống kê kết quả công việc theo tuần", Url = "#", IsActive = true  }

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
            ViewBag.nam = nam??DateTime.Now.Year;
            ViewBag.thang = thang??DateTime.Now.Month;
            return View("~/Views/DuAn/ThongKeKetQuaCongViec/IndexT.cshtml");
        }
		public IActionResult IndexTabT(int? nam, int? thang)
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
			ViewData["nam"] = nam ?? DateTime.Now.Year;
			ViewData["thang"] = thang ?? DateTime.Now.Month;
			return PartialView("~/Views/DuAn/ThongKeKetQuaCongViec/IndexTabT.cshtml");
		}
		public IActionResult IndexTP(int? nam, int? thang)
        {
            var breadcrumbs = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Quản lý công việc",Url = "/HomeCongViec/Index" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Thống kê kết quả công việc theo tuần", Url = "#", IsActive = true  }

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
            ViewBag.nam = nam ?? DateTime.Now.Year;
            ViewBag.thang = thang ?? DateTime.Now.Month;
            return View("~/Views/DuAn/ThongKeKetQuaCongViec/IndexTP.cshtml");
        }
		public IActionResult IndexTabTP(int? nam, int? thang)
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

			ViewData["nam"] = nam ?? DateTime.Now.Year;
			ViewData["thang"] = thang ?? DateTime.Now.Month;
			return View("~/Views/DuAn/ThongKeKetQuaCongViec/IndexTP.cshtml");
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
                var response = this.PostAPI(URL_API.THONGKEKETQUACONGVIEC_GETKETQUA, param);

                if (!response.Status || response.Data == null)
                {
                    return Json(new { Error = true, Message = "Không tìm thấy dữ liệu" });
                }

                // Kiểm tra dữ liệu JSON trả về
                var jsonData = Convert.ToString(response.Data);

                var data = string.IsNullOrEmpty(jsonData)
                    ? new List<MODELThongKeKetQuaCongViec>()
                    : JsonConvert.DeserializeObject<List<MODELThongKeKetQuaCongViec>>(jsonData) ?? new List<MODELThongKeKetQuaCongViec>();

                return Ok(data);
            }
            catch (Exception ex)
            {
                return Json(new { Error = true, Message = ex.Message });
            }
        }
        public IActionResult GetKetQuaP(int? nam)
        {
            try
            {
                GetByYearRequest param = new GetByYearRequest()
                {
                    Id = nam
                };
                var response = this.PostAPI(URL_API.THONGKEKETQUACONGVIEC_GETKETQUAP, param);

                if (!response.Status || response.Data == null)
                {
                    return Json(new { Error = true, Message = "Không tìm thấy dữ liệu" });
                }

                // Kiểm tra dữ liệu JSON trả về
                var jsonData = Convert.ToString(response.Data);

                var data = string.IsNullOrEmpty(jsonData)
                    ? new List<MODELThongKeKetQuaCongViec>()
                    : JsonConvert.DeserializeObject<List<MODELThongKeKetQuaCongViec>>(jsonData) ?? new List<MODELThongKeKetQuaCongViec>();

                return Ok(data);
            }
            catch (Exception ex)
            {
                return Json(new { Error = true, Message = ex.Message });
            }
        }
        public IActionResult GetKetQuaTuanP(int? nam,int? thang)
        {
            try
            {
                GetByThangYearRequest param = new GetByThangYearRequest()
                {
                    Year = nam,
                    Thang=thang
                };
                var response = this.PostAPI(URL_API.THONGKEKETQUACONGVIEC_GETKETQUATUANP, param);

                if (!response.Status || response.Data == null)
                {
                    return Json(new { Error = true, Message = "Không tìm thấy dữ liệu" });
                }

                // Kiểm tra dữ liệu JSON trả về
                var jsonData = Convert.ToString(response.Data);

                var data = string.IsNullOrEmpty(jsonData)
                    ? new List<MODELThongKeKetQuaCongViecTuan>()
                    : JsonConvert.DeserializeObject<List<MODELThongKeKetQuaCongViecTuan>>(jsonData) ?? new List<MODELThongKeKetQuaCongViecTuan>();

                return Ok(data);
            }
            catch (Exception ex)
            {
                return Json(new { Error = true, Message = ex.Message });
            }
        }

        public IActionResult GetKetQuaTuan(int? nam, int? thang)
        {
            try
            {
                GetByThangYearRequest param = new GetByThangYearRequest()
                {
                    Year = nam,
                    Thang = thang
                };
                var response = this.PostAPI(URL_API.THONGKEKETQUACONGVIEC_GETKETQUATUAN, param);

                if (!response.Status || response.Data == null)
                {
                    return Json(new { Error = true, Message = "Không tìm thấy dữ liệu" });
                }

                // Kiểm tra dữ liệu JSON trả về
                var jsonData = Convert.ToString(response.Data);

                var data = string.IsNullOrEmpty(jsonData)
                    ? new List<MODELThongKeKetQuaCongViecTuan>()
                    : JsonConvert.DeserializeObject<List<MODELThongKeKetQuaCongViecTuan>>(jsonData) ?? new List<MODELThongKeKetQuaCongViecTuan>();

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
