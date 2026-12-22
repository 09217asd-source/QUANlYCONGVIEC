using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DANHMUC.TAIKHOANCHUYEN.Dtos;
using MODELS.DANHMUC.TAIKHOANCHUYEN.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.DANHMUC
{
    public class TAIKHOANCHUYENController : BaseController<TAIKHOANCHUYENController>
    {
        public IActionResult Index()
        {
            var chan = ChanMan(); if (chan != null) return chan;   // 16/12/2026: chưa có quyền Xem → trang báo, không để trắng
            return View("~/Views/DanhMuc/TAIKHOANCHUYEN/Index.cshtml", GetPhanQuyen());
        }

        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, GetListPagingRequest param)
        {
            try
            {
                var result = new List<MODELTAIKHOANCHUYEN>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.TAIKHOANCHUYEN_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELTAIKHOANCHUYEN>>(dataResult.Data.ToString());
                    dataSourceResult = result.ToDataSourceResult(request);
                    dataSourceResult.Total = dataResult.TotalRow;
                    dataSourceResult.Data = result;
                }
                else
                {
                    throw new Exception(response.Message);
                }

                return Json(dataSourceResult);
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult
                {
                    Errors = "Lỗi tải danh sách: " + ex.Message
                });
            }
        }

        public IActionResult GetListAll()
        {
            try
            {
                var result = new List<MODELTAIKHOANCHUYEN>();
                ResponseData response = this.PostAPI(URL_API.TAIKHOANCHUYEN_GETLIST, new GetAllRequest());

                if (response.Status)
                {
                    result = JsonConvert.DeserializeObject<List<MODELTAIKHOANCHUYEN>>(response.Data.ToString());
                }
                else
                {
                    throw new Exception(response.Message);
                }

                return Json(result);
            }
            catch
            {
                return Json(new List<MODELTAIKHOANCHUYEN>());
            }
        }

        public ActionResult ShowViewPopup(Guid id)
        {
            try
            {
                MODELTAIKHOANCHUYEN obj = new MODELTAIKHOANCHUYEN();

                if (id != null)
                {
                    ResponseData response = this.PostAPI(URL_API.TAIKHOANCHUYEN_GETBYID, new { Id = id });

                    if (response.Status)
                    {
                        obj = JsonConvert.DeserializeObject<MODELTAIKHOANCHUYEN>(response.Data.ToString());
                    }
                }

                return PartialView("~/Views/DanhMuc/TAIKHOANCHUYEN/PopupView.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        public ActionResult ShowInsertPopup()
        {
            try
            {
                PostTAIKHOANCHUYENRequest obj = new PostTAIKHOANCHUYENRequest();

                ResponseData response = this.PostAPI(URL_API.TAIKHOANCHUYEN_GETBYPOST, new { Id = Guid.Empty });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostTAIKHOANCHUYENRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/DanhMuc/TAIKHOANCHUYEN/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        public ActionResult ShowUpdatePopup(Guid id)
        {
            try
            {
                PostTAIKHOANCHUYENRequest obj = new PostTAIKHOANCHUYENRequest();

                ResponseData response = this.PostAPI(URL_API.TAIKHOANCHUYEN_GETBYPOST, new { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostTAIKHOANCHUYENRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/DanhMuc/TAIKHOANCHUYEN/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        [HttpPost]
        public JsonResult Post([DataSourceRequest] DataSourceRequest dataSourceRequest, PostTAIKHOANCHUYENRequest param)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    ResponseData response;
                    if (param.IsEdit)
                    {
                        response = this.PostAPI(URL_API.TAIKHOANCHUYEN_UPDATE, param);
                    }
                    else
                    {
                        response = this.PostAPI(URL_API.TAIKHOANCHUYEN_INSERT, param);
                    }
                    if (!response.Status)
                    {
                        return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
                    }
                }
                else
                {
                    return Json(new { IsSuccess = false, Message = CommonFunc.GetModelState(this.ModelState), Data = "" });
                }
                return Json(new { IsSuccess = true, Message = "", Data = param.IsEdit });
            }
            catch (Exception ex)
            {
                string message = "Lỗi cập nhật thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        [HttpPost]
        public JsonResult Delete([DataSourceRequest] DataSourceRequest dataSourceRequest, List<Guid> listSelectedId)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.TAIKHOANCHUYEN_DELETELIST, new { ids = listSelectedId }); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        public ActionResult GetList_Combobox()
        {
            ResponseData response = this.PostAPI(URL_API.TAIKHOANCHUYEN_GETALLFORCOMBOBOX, new GetAllRequest());
            var result = JsonConvert.DeserializeObject<List<MODELTAIKHOANCHUYENCombobox>>(response.Data.ToString());
            return Json(result);
        }
    }
}