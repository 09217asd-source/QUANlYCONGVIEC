using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DUAN.QUANLYCONGVIEC_LOI.Dtos;
using MODELS.DUAN.QUANLYCONGVIEC_LOI.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.DUAN
{
    public class QuanLyCongViec_LoiController : BaseController<QuanLyCongViec_LoiController>
    {
        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, PostQuanLyCongViec_LoiGetListRequest param)
        {
            try
            {
                var result = new List<MODELQuanLyCongViec_Loi>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_LOI_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELQuanLyCongViec_Loi>>(dataResult.Data.ToString());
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


        public IActionResult GetListDuyetCongViecLoi([DataSourceRequest] DataSourceRequest request, PostQuanLyCongViec_LoiGetListRequest param)
        {
            try
            {
                var result = new List<MODELQuanLyCongViec_Loi>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_LOI_GETLISTDUYETCONGVIECLOI, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELQuanLyCongViec_Loi>>(dataResult.Data.ToString());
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

        #region CapNhatViecTestFixLoi
        [HttpPost]
        public JsonResult CapNhatViecTestFixLoi([DataSourceRequest] DataSourceRequest dataSourceRequest, PostQuanLyCongViec_LoiRequest param)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_LOI_CAPNHATCONGVIECLOI, param); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi CapNhatViecTestFixLoi: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }
        #endregion

        #region PheDuyetCongViecTestFixLoi
        [HttpPost]
        public JsonResult PheDuyetCongViecTestFixLoi([DataSourceRequest] DataSourceRequest dataSourceRequest, Guid? id)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_LOI_PHEDUYETCONGVIECTESTLOI, new { Id = id }); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi PheDuyetCongViecTestFixLoi: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }
        #endregion

        //lay danh sach FIXBUG thong ke
        public IActionResult GetListLoiThongKe([DataSourceRequest] DataSourceRequest request, PostQuanLyCongViec_LoiGetListRequest param)
        {
            try
            {
                var result = new List<MODELQuanLyCongViec_Loi>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_LOI_GETLIST_THONGKE, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELQuanLyCongViec_Loi>>(dataResult.Data.ToString());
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
                PostQuanLyCongViec_LoiRequest obj = new();

                if (id != null)
                {
                    ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_LOI_GETBYPOST, new { Id = id });

                    if (response.Status)
                    {
                        obj = JsonConvert.DeserializeObject<PostQuanLyCongViec_LoiRequest>(response.Data.ToString());
                    }
                }

                return PartialView("~/Views/DuAn/QuanLyCongViec/Loi/PopupView.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        public ActionResult ShowInsertPopup(Guid congViecId)
        {
            try
            {
                PostQuanLyCongViec_LoiRequest obj = new();

                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_LOI_GETBYPOST, new { Id = congViecId });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostQuanLyCongViec_LoiRequest>(response.Data.ToString());
                    obj.CongViecId = congViecId;
                }

                return PartialView("~/Views/DuAn/QuanLyCongViec/Loi/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        public ActionResult ShowUpdatePopup(Guid id, Guid congViecId)
        {
            try
            {
                PostQuanLyCongViec_LoiRequest obj = new();

                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_LOI_GETBYPOST, new { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostQuanLyCongViec_LoiRequest>(response.Data.ToString());
                }
                obj.CongViecId = congViecId;
                return PartialView("~/Views/DuAn/QuanLyCongViec/Loi/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        [HttpPost]
        public JsonResult Post([DataSourceRequest] DataSourceRequest dataSourceRequest, PostQuanLyCongViec_LoiRequest param)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    ResponseData response;
                    if (param.IsEdit)
                    {
                        response = this.PostAPI(URL_API.QUANLYCONGVIEC_LOI_UPDATE, param);
                    }
                    else
                    {
                        response = this.PostAPI(URL_API.QUANLYCONGVIEC_LOI_INSERT, param);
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
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_LOI_DELETELIST, new { ids = listSelectedId }); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }
    }
}
