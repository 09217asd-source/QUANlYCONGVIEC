using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.NGHIEPVU.HOSOMAU.Dtos;
using MODELS.NGHIEPVU.HOSOMAU.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.NGHIEPVU;

public class HoSoMauController : BaseController<HoSoMauController>
{
    public IActionResult Index()
    {
        var breadcrumbs = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Quản lý hồ sơ mẫu", Url = "#", IsActive = true  }

            };

        ViewData["Breadcrumbs"] = breadcrumbs;
        return View("~/Views/NghiepVu/HoSoMau/Index.cshtml", GetPhanQuyen());
    }

    public IActionResult GetList([DataSourceRequest] DataSourceRequest request, GetListPagingRequest param)
    {
        try
        {
            var result = new List<MODELHoSoMau>();
            param.PageIndex = request.Page - 1;
            param.RowPerPage = request.PageSize;
            param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


            ResponseData response = this.PostAPI(URL_API.HOSOMAU_GETLIST, param);
            DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
            if(response.Status)
            {
                var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                result = JsonConvert.DeserializeObject<List<MODELHoSoMau>>(dataResult.Data.ToString());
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
        catch(Exception ex)
        {
            return Json(new DataSourceResult
            {
                Errors = "Lỗi tải danh sách: " + ex.Message
            });
        }
    }

    public ActionResult ShowViewPopup(Guid id)
    {
        try
        {
            MODELHoSoMau obj = new();

            if(id != null)
            {
                ResponseData response = this.PostAPI(URL_API.HOSOMAU_GETBYID, new { Id = id });

                if(response.Status)
                {
                    obj = JsonConvert.DeserializeObject<MODELHoSoMau>(response.Data.ToString());
                }
            }

            return PartialView("~/Views/NghiepVu/HoSoMau/PopupView.cshtml", obj);
        }
        catch(Exception ex)
        {
            ViewBag.ErrorMessage = ex.Message;
            return PartialView("~/Views/Shared/ErrorPartial.cshtml");
        }
    }

    public ActionResult ShowInsertPopup()
    {
        try
        {
            PostHoSoMauRequest obj = new();

            ResponseData response = this.PostAPI(URL_API.HOSOMAU_GETBYPOST, new { Id = Guid.Empty });

            if(response.Status)
            {
                obj = JsonConvert.DeserializeObject<PostHoSoMauRequest>(response.Data.ToString());
            }

            return PartialView("~/Views/NghiepVu/HoSoMau/PopupDetail.cshtml", obj);
        }
        catch(Exception ex)
        {
            ViewBag.ErrorMessage = ex.Message;
            return PartialView("~/Views/Shared/ErrorPartial.cshtml");
        }
    }

    public ActionResult ShowUpdatePopup(Guid id)
    {
        try
        {
            PostHoSoMauRequest obj = new();

            ResponseData response = this.PostAPI(URL_API.HOSOMAU_GETBYPOST, new { Id = id });

            if(response.Status)
            {
                obj = JsonConvert.DeserializeObject<PostHoSoMauRequest>(response.Data.ToString());
            }

            return PartialView("~/Views/NghiepVu/HoSoMau/PopupDetail.cshtml", obj);
        }
        catch(Exception ex)
        {
            ViewBag.ErrorMessage = ex.Message;
            return PartialView("~/Views/Shared/ErrorPartial.cshtml");
        }
    }

    [HttpPost]
    public JsonResult Post([DataSourceRequest] DataSourceRequest dataSourceRequest, PostHoSoMauRequest param)
    {
        try
        {
            if(param != null && ModelState.IsValid)
            {
                ResponseData response;
                if(param.IsEdit)
                {
                    response = this.PostAPI(URL_API.HOSOMAU_UPDATE, param);
                }
                else
                {
                    response = this.PostAPI(URL_API.HOSOMAU_INSERT, param);
                }
                if(!response.Status)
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
        catch(Exception ex)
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
            ResponseData response = this.PostAPI(URL_API.HOSOMAU_DELETELIST, new { ids = listSelectedId }); ;
            return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
        }
        catch(Exception ex)
        {
            string message = "Lỗi xóa thông tin: " + ex.Message;
            return Json(new { IsSuccess = false, Message = message, Data = "" });
        }
    }

    #region HoSoMau_BieuMau

    public IActionResult GetListBieuMau([DataSourceRequest] DataSourceRequest request, GetByIdRequest param)
    {
        try
        {
            var result = new List<MODELHoSoMau_BieuMau>();

            ResponseData response = this.PostAPI(URL_API.HOSOMAU_BIEUMAU_GETLIST, param);

            DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
            if(response.Status)
            {
                result = JsonConvert.DeserializeObject<List<MODELHoSoMau_BieuMau>>(response.Data.ToString());
                dataSourceResult = result.ToDataSourceResult(request);
            }
            return Json(dataSourceResult);
        }
        catch(Exception ex)
        {
            return Json(new DataSourceResult
            {
                Errors = "Lỗi tải danh sách biểu mẫu: " + ex.Message
            });
        }
    }

    [HttpPost]
    public JsonResult PostBieuMau(PostHoSoMau_BieuMauRequest param)
    {
        try
        {
            //if (ModelState.IsValid)
            //{
            ResponseData response;
            if(param.IsEdit)
            {
                response = this.PostAPI(URL_API.HOSOMAU_BIEUMAU_UPDATE, param);
            }
            else
            {
                response = this.PostAPI(URL_API.HOSOMAU_BIEUMAU_INSERT, param);
            }

            if(!response.Status)
            {
                throw new Exception(response.Message);
            }
            //}
            //else
            //{
            //    return Json(new { IsSuccess = false, Message = CommonFunc.GetModelState(this.ModelState), Data = "" });
            //}
            return Json(new { IsSuccess = true, Message = "", Data = "" });
        }
        catch(Exception ex)
        {
            return Json(new DataSourceResult
            {
                Errors = ex.Message
            });
        }
    }

    [HttpPost]
    public JsonResult DeleteBieuMau(List<Guid> listSelectedId)
    {
        try
        {
            ResponseData response = this.PostAPI(URL_API.HOSOMAU_BIEUMAU_DELETELIST, new { ids = listSelectedId });
            if(!response.Status)
            {
                throw new Exception(response.Message);
            }
            return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
        }
        catch(Exception ex)
        {
            string message = ex.Message;
            return Json(new { IsSuccess = false, Message = message, Data = "" });
        }
    }

    #endregion
}