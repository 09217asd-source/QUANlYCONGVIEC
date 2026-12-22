using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using Newtonsoft.Json;

namespace FE.Controllers.DUAN
{
    public class HoSoKyThuatController : BaseController<HoSoKyThuatController>
    {
        public IActionResult Index()
        {
            var breadcrumbs = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Quản lý hồ sơ kỹ thuật", Url = "#", IsActive = true  }

            };

            ViewData["Breadcrumbs"] = breadcrumbs;

            return View("~/Views/DuAn/HoSoKyThuat/Index.cshtml", GetPhanQuyen());
        }

        [HttpPost]
        public JsonResult ExportZip(GetByIdRequest request)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.HOSOKYTHUAT_EXPORT_ZIP, request);
                JsonResult ExportError(string? message) => Json(new
                {
                    IsSuccess = false,
                    Message = string.IsNullOrWhiteSpace(message) ? "Không nhận được tệp ZIP hồ sơ kỹ thuật." : message,
                    Data = ""
                });

                var json = response?.Data?.ToString();
                if (response?.Status != true || string.IsNullOrWhiteSpace(json))
                    return ExportError(response?.Message);

                var result = JsonConvert.DeserializeObject<ResponseData>(json);
                if (result?.Status != true)
                    return ExportError(result?.Message);

                var path = result.Data?.ToString();
                if (string.IsNullOrWhiteSpace(path))
                    return ExportError(null);

                return Json(new
                {
                    IsSuccess = true,
                    Message = result.Message,
                    Data = new { Host = GetBEFileUrl(), DocumentUrl = path }
                });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xuất thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }
    }
}
