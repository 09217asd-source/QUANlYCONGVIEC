using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.QUANLYTAISAN.TAISANCANXULY.Dtos;
using MODELS.QUANLYTAISAN.TAISANCANXULY.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.QUANLYTAISAN
{
    public class TaiSanCanXuLyController : BaseController<TaiSanCanXuLyController>
    {
        public IActionResult Index()
        {
            return View("~/Views/QuanLyTaiSan/TaiSanCanXuLy/Index.cshtml", GetPhanQuyen());
        }

        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, POSTTaiSanCanXuLyGetListPagingRequest param)
        {
            try
            {
                var result = new List<MODELTaiSanCanXuLyGetListPaging>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();

                ResponseData response = this.PostAPI(URL_API.TAISANCANXULY_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELTaiSanCanXuLyGetListPaging>>(dataResult.Data.ToString());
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
                MODELTaiSanCanXuLy obj = new MODELTaiSanCanXuLy();

                if (id != null)
                {
                    ResponseData response = this.PostAPI(URL_API.TAISANCANXULY_GETBYID, new { Id = id });

                    if (response.Status)
                    {
                        obj = JsonConvert.DeserializeObject<MODELTaiSanCanXuLy>(response.Data.ToString());
                    }
                }

                return PartialView("~/Views/QuanLyTaiSan/TaiSanCanXuLy/PopupView.cshtml", obj);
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
                POSTTaiSanCanXuLyRequest obj = new POSTTaiSanCanXuLyRequest();

                ResponseData response = this.PostAPI(URL_API.TAISANCANXULY_GETBYPOST, new { Id = Guid.Empty });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<POSTTaiSanCanXuLyRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/QuanLyTaiSan/TaiSanCanXuLy/PopupDetail.cshtml", obj);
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
                POSTTaiSanCanXuLyRequest obj = new POSTTaiSanCanXuLyRequest();

                ResponseData response = this.PostAPI(URL_API.TAISANCANXULY_GETBYPOST, new { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<POSTTaiSanCanXuLyRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/QuanLyTaiSan/TaiSanCanXuLy/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        [HttpPost]
        public JsonResult Post(POSTTaiSanCanXuLyRequest param)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    ResponseData response;
                    if (param.IsEdit)
                    {
                        response = this.PostAPI(URL_API.TAISANCANXULY_UPDATE, param);
                    }
                    else
                    {
                        response = this.PostAPI(URL_API.TAISANCANXULY_INSERT, param);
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
        public JsonResult Delete(List<Guid> listSelectedId)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.TAISANCANXULY_DELETELIST, new { ids = listSelectedId }); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        public ActionResult GetList_Combobox_LoaiXuLy()
        {
            ResponseData response = this.PostAPI(URL_API.TAISANCANXULY_GETALLLOAIXULYFORCOMBOBOX, new GetAllRequest());
            if (response.Status)
            {
                var s = response.Data?.ToString();
                try { return Json(string.IsNullOrWhiteSpace(s) ? new List<MODELCombobox>() : (JsonConvert.DeserializeObject<List<MODELCombobox>>(s) ?? new List<MODELCombobox>())); }
                catch { return Json(new List<MODELCombobox>()); }
            }

            return Json(new List<MODELCombobox>());
        }
    }
}
