using FE.Constants;
using FE.Models;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using MODELS.HETHONG.CAUHINHHETHONG.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.QuanLyHeThong
{
    public partial class CauHinhHeThongController : BaseController<CauHinhHeThongController>
    {
        private readonly IHttpContextAccessor _contextAccessor;

        public CauHinhHeThongController(IHttpContextAccessor contextAccessor)
        {
            _contextAccessor = contextAccessor;
        }
        public IActionResult Index()
        {
            PostCauHinhHeThongRequest obj = new PostCauHinhHeThongRequest();

            ResponseData response = PostAPI(URL_API.CAUHINHHETHONG_GETBYPOST, new { });

            if (response.Status)
            {
                obj = JsonConvert.DeserializeObject<PostCauHinhHeThongRequest>(response.Data.ToString());
            }
            ViewBag.user = _contextAccessor.HttpContext.User.Identity.Name;
            ViewBag.PHANQUYEN = GetPhanQuyen();
            ViewBag.QuyenKhoLuuTru = QuyenKhoLuuTru();   // 15/12/2026: tab «Kho lưu trữ & Máy chủ» (Đợt 1 chỉ đọc, nhóm Hệ thống, admin mặc định)
            ViewBag.QuyenCapNhat = QuyenCapNhat();   // 11/12/2026: tab «Cập nhật & Phục hồi» theo quyền chức năng (nhóm Hệ thống, admin mặc định)
            var breadcrumbs = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Cài đặt hệ thống", Url = "#", IsActive = true  }

            };

            ViewData["Breadcrumbs"] = breadcrumbs;
            return View("~/Views/HeThong/CauHinhHeThong/Index.cshtml", obj);
        }

        [HttpPost]
        public JsonResult Post([DataSourceRequest] DataSourceRequest dataSourceRequest, PostCauHinhHeThongRequest param)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    ResponseData response = PostAPI(URL_API.CAUHINHHETHONG_UPDATE, param);
                    if (!response.Status)
                    {
                        return Json(new { IsSuccess = false, response.Message, Data = "" });
                    }
                }
                else
                {
                    return Json(new { IsSuccess = false, Message = CommonFunc.GetModelState(ModelState), Data = "" });
                }
                return Json(new { IsSuccess = true, Message = "", Data = param.IsEdit });
            }
            catch (Exception ex)
            {
                string message = "Lỗi cập nhật thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }
    }
}
