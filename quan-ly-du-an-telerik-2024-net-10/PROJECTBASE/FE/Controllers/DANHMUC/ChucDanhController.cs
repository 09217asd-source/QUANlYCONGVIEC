using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DANHMUC.CHUCDANH.Dtos;
using MODELS.DANHMUC.CHUCDANH.Requests;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;

namespace FE.Controllers.DANHMUC
{
    public class ChucDanhController : BaseController<ChucDanhController>
    {
        public IActionResult Index()
        {
            return View("~/Views/DanhMuc/ChucDanh/Index.cshtml", GetPhanQuyen());
        }

        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, GetListChucDanhRequest param)
        {
            try
            {
                var result = new List<MODELChucDanh>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();

                ResponseData response = this.PostAPI(URL_API.CHUCDANH_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELChucDanh>>(dataResult.Data.ToString());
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

        public ActionResult ShowInsertPopup()
        {
            try
            {
                PostChucDanhRequest obj = new PostChucDanhRequest();
                ResponseData response = this.PostAPI(URL_API.CHUCDANH_GETBYPOST, new { Id = Guid.Empty });
                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostChucDanhRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/DanhMuc/ChucDanh/PopupDetail.cshtml", obj);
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
                PostChucDanhRequest obj = new PostChucDanhRequest();
                ResponseData response = this.PostAPI(URL_API.CHUCDANH_GETBYPOST, new { Id = id });
                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostChucDanhRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/DanhMuc/ChucDanh/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        [HttpPost]
        public JsonResult Post([DataSourceRequest] DataSourceRequest dataSourceRequest, PostChucDanhRequest param)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    ResponseData response;
                    if (param.IsEdit)
                    {
                        response = this.PostAPI(URL_API.CHUCDANH_UPDATE, param);
                    }
                    else
                    {
                        response = this.PostAPI(URL_API.CHUCDANH_INSERT, param);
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
                return Json(new { IsSuccess = false, Message = "Lỗi cập nhật thông tin: " + ex.Message, Data = "" });
            }
        }

        [HttpPost]
        public JsonResult Delete([DataSourceRequest] DataSourceRequest dataSourceRequest, List<Guid> listSelectedId)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.CHUCDANH_DELETELIST, new { ids = listSelectedId });
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = "Lỗi xóa thông tin: " + ex.Message, Data = "" });
            }
        }

        public ActionResult GetList_Combobox()
        {
            ResponseData response = this.PostAPI(URL_API.CHUCDANH_GETALLFORCOMBOBOX, new GetAllRequest());
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }

        public ActionResult GetList_ComboboxGroupNhomChucDanh(GetAllChucDanhRequest param)
        {
            ResponseData response = this.PostAPI(URL_API.CHUCDANH_GETALLFORCOMBOBOX_GROUPNHOMCHUCDANH, param ?? new GetAllChucDanhRequest());
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }

        [HttpPost]
        public JsonResult GetHeSoChucDanh(Guid ChucDanhId)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.CHUCDANH_GETBYID, new GetByIdRequest { Id = ChucDanhId });
                if (response.Status && response.Data != null)
                {
                    var data = JsonConvert.DeserializeObject<MODELChucDanh>(response.Data.ToString());
                    return Json(new { IsSuccess = true, Data = data?.HeSo ?? 1.0 });
                }
                return Json(new { IsSuccess = false, Message = response.Message, Data = 1.0 });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = ex.Message, Data = 1.0 });
            }
        }
    }
}
