using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DUAN.HOSODUAN.Dtos;
using MODELS.DUAN.HOSODUAN.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.DUAN;

public partial class HoSoDuAnController : BaseController<HoSoDuAnController>
{
    public IActionResult Index()
    {
        var breadcrumbs = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Quản lý hồ sơ dự án", Url = "#", IsActive = true  }

            };

        ViewData["Breadcrumbs"] = breadcrumbs;
        return View("~/Views/DuAn/HoSoDuAn/Index.cshtml", GetPhanQuyen());
    }

    public IActionResult GetList([DataSourceRequest] DataSourceRequest request, PostHoSoDuAnGetListRequest param)
    {
        try
        {
            var result = new List<MODELHoSoDuAn>();
            param.PageIndex = request.Page - 1;
            param.RowPerPage = request.PageSize;
            param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


            ResponseData response = this.PostAPI(URL_API.HOSODUAN_GETLIST, param);
            DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
            if (response.Status)
            {
                var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                result = JsonConvert.DeserializeObject<List<MODELHoSoDuAn>>(dataResult.Data.ToString());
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

    public ActionResult ShowViewPopup(Guid id)
    {
        try
        {
            MODELHoSoDuAn obj = new();

            if (id != null)
            {
                ResponseData response = this.PostAPI(URL_API.HOSODUAN_GETBYID, new { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<MODELHoSoDuAn>(response.Data.ToString());
                }
            }

            return PartialView("~/Views/DuAn/HoSoDuAn/PopupView.cshtml", obj);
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
            PostHoSoDuAnRequest obj = new();

            ResponseData response = this.PostAPI(URL_API.HOSODUAN_GETBYPOST, new { Id = Guid.Empty });

            if (response.Status)
            {
                obj = JsonConvert.DeserializeObject<PostHoSoDuAnRequest>(response.Data.ToString());
            }

            return PartialView("~/Views/DuAn/HoSoDuAn/PopupDetail.cshtml", obj);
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
            PostHoSoDuAnRequest obj = new();

            ResponseData response = this.PostAPI(URL_API.HOSODUAN_GETBYPOST, new { Id = id });

            if (response.Status)
            {
                obj = JsonConvert.DeserializeObject<PostHoSoDuAnRequest>(response.Data.ToString());
            }

            return PartialView("~/Views/DuAn/HoSoDuAn/PopupDetail.cshtml", obj);
        }
        catch (Exception ex)
        {
            ViewBag.ErrorMessage = ex.Message;
            return PartialView("~/Views/Shared/ErrorPartial.cshtml");
        }
    }

    [HttpPost]
    public JsonResult Post([DataSourceRequest] DataSourceRequest dataSourceRequest, PostHoSoDuAnRequest param)
    {
        try
        {
            if (param != null && ModelState.IsValid)
            {
                ResponseData response;
                if (param.IsEdit)
                {
                    response = this.PostAPI(URL_API.HOSODUAN_UPDATE, param);
                }
                else
                {
                    response = this.PostAPI(URL_API.HOSODUAN_INSERT, param);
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
            ResponseData response = this.PostAPI(URL_API.HOSODUAN_DELETELIST, new { ids = listSelectedId }); ;
            return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
        }
        catch (Exception ex)
        {
            string message = "Lỗi xóa thông tin: " + ex.Message;
            return Json(new { IsSuccess = false, Message = message, Data = "" });
        }
    }

    #region HoSoDuAn_TepDinhKem

    public IActionResult GetListTepDinhKem([DataSourceRequest] DataSourceRequest request, PostHoSoDuAn_TepDinhKemGetListRequest param)
    {
        try
        {
            var result = new List<MODELHoSoDuAn_TepDinhKem>();

            ResponseData response = this.PostAPI(URL_API.HOSODUAN_TEPDINHKEM_GETLIST, param);

            DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
            if (response.Status)
            {
                var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                result = JsonConvert.DeserializeObject<List<MODELHoSoDuAn_TepDinhKem>>(dataResult.Data.ToString());
                dataSourceResult = result.ToDataSourceResult(request);
            }
            return Json(dataSourceResult);
        }
        catch (Exception ex)
        {
            return Json(new DataSourceResult
            {
                Errors = "Lỗi tải danh sách biểu mẫu: " + ex.Message
            });
        }
    }

    [HttpPost]
    public JsonResult PostTepDinhKem(PostHoSoDuAn_TepDinhKemRequest param)
    {
        try
        {
            //if (ModelState.IsValid)
            //{
            ResponseData response;
            if (param.IsEdit)
            {
                response = this.PostAPI(URL_API.HOSODUAN_TEPDINHKEM_UPDATE, param);
            }
            else
            {
                response = this.PostAPI(URL_API.HOSODUAN_TEPDINHKEM_INSERT, param);
            }

            if (!response.Status)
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
        catch (Exception ex)
        {
            return Json(new DataSourceResult
            {
                Errors = ex.Message
            });
        }
    }

    [HttpPost]
    public JsonResult DeleteTepDinhKem(List<Guid> listSelectedId)
    {
        try
        {
            ResponseData response = this.PostAPI(URL_API.HOSODUAN_TEPDINHKEM_DELETELIST, new { ids = listSelectedId });
            if (!response.Status)
            {
                throw new Exception(response.Message);
            }
            return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
        }
        catch (Exception ex)
        {
            string message = ex.Message;
            return Json(new { IsSuccess = false, Message = message, Data = "" });
        }
    }

    public JsonResult ExportTepDinhKem(PostHoSoDuAn_TepDinhKemGetListRequest param)
    {
        ResponseData response = new ResponseData();
        try
        {
            param.PageIndex = 0;
            param.RowPerPage = int.MaxValue;
            param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();

            ResponseData responseData = this.PostAPI(URL_API.HOSODUAN_TEPDINHKEM_EXPORT, param);

            var result = JsonConvert.DeserializeObject<ResponseData>(responseData.Data.ToString());
            response.Status = result.Status;
            response.Message = result.Message;
            if (result.Status)
            {
                response.Data = new
                {
                    Host = GetBEFileUrl(),
                    DocumentUrl = result.Data.ToString()
                };
            }
            return Json(response);
        }
        catch (Exception ex)
        {
            response.Status = false;
            response.Message = MODELS.COMMON.CustomException.ConvertExceptionToMessage(ex, "Lỗi hệ thống");
        }

        return Json(response);
    }

    #endregion
}