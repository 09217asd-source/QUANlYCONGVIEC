using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using MODELS.HETHONG.EMAIL.Dtos;
using MODELS.HETHONG.EMAIL.Requests;
using MODELS.HETHONG.TAIKHOAN.Dtos;
using Newtonsoft.Json;

namespace FE.Controllers.HETHONG
{
    public class EmailController : BaseController<EmailController>
    {
        public IActionResult Index()
        {
            return View("~/Views/HeThong/Email/Index.cshtml", GetPhanQuyen());
        }

        public JsonResult GetEmailConfig()
        {
            try
            {
                var result = new MODELEmail();
                ResponseData response = this.GetAPI(URL_API.EMAIL_GET);
                if (response.Status)
                {
                    result = JsonConvert.DeserializeObject<MODELEmail>(response.Data.ToString());
                }

                return Json(new
                {
                    Data = result
                });
            }
            catch (Exception ex)
            {
                return Json(new
                {
                    Errors = "Lỗi tải config: " + ex.Message
                });
            }
        }

        public JsonResult GetCaiDatEmail()
        {
            try
            {
                var result = new MODELEmail();
                ResponseData response = this.GetAPI(URL_API.EMAIL_GET);
                if (response.Status)
                {
                    result = JsonConvert.DeserializeObject<MODELEmail>(response.Data.ToString());
                }

                return Json(new
                {
                    Data = result
                });
            }
            catch (Exception ex)
            {
                return Json(new
                {
                    Errors = "Lỗi tải config: " + ex.Message
                });
            }
        }

        [HttpPost]
        public JsonResult Update(PostEmailRequest request)
        {
            try
            {
                if (request != null && ModelState.IsValid)
                {
                    ResponseData response;
                    response = this.PostAPI(URL_API.EMAIL_UPDATE, request);
                    if (!response.Status)
                    {
                        return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
                    }
                }
                else
                {
                    return Json(new { IsSuccess = false, Message = CommonFunc.GetModelState(this.ModelState), Data = "" });
                }
                return Json(new { IsSuccess = true, Message = "", Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi cập nhật thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        [HttpPost]
        public JsonResult GuiMail_LayLaiMatKhau(MODELTaiKhoanQuenMatKhau request)
        {
            try
            {
                if (request != null && ModelState.IsValid)
                {
                    ResponseData response;
                    response = this.PostAPI(URL_API.EMAIL_POSTLAYLAIMATKHAU, request);
                    if (!response.Status)
                    {
                        return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
                    }
                }
                else
                {
                    return Json(new { IsSuccess = false, Message = CommonFunc.GetModelState(this.ModelState), Data = "" });
                }
                return Json(new { IsSuccess = true, Message = "", Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi gửi email: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }
    }
}
