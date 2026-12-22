using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.QUANLYNHANSU.QUYETDINHDAOTAOBOIDUONG.Dtos;
using MODELS.QUANLYNHANSU.QUYETDINHDAOTAOBOIDUONG.Requests;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;

namespace FE.Controllers.QUANLYNHANSU
{
    public partial class QuyetDinhDaoTaoBoiDuongController : BaseController<QuyetDinhDaoTaoBoiDuongController>   // 06/12/2026: partial — thêm QuyetDinhDaoTaoBoiDuongController.QddtDinhKem.cs
    {
        public IActionResult Index()
        {
            var chan = ChanMan(); if (chan != null) return chan;   // 16/12/2026: chưa có quyền Xem → trang báo, không để trắng
            return View("~/Views/QuanLyNhanSu/QuyetDinhDaoTaoBoiDuong/Index.cshtml", GetPhanQuyen());
        }

        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, GetListQuyetDinhDaoTaoBoiDuongRequest param)
        {
            try
            {
                var result = new List<MODELQuyetDinhDaoTaoBoiDuong>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();

                ResponseData response = PostAPI(URL_API.QUYETDINHDAOTAOBOIDUONG_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (!response.Status)
                {
                    throw new Exception(response.Message);
                }

                var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                result = JsonConvert.DeserializeObject<List<MODELQuyetDinhDaoTaoBoiDuong>>(dataResult.Data.ToString());
                dataSourceResult = result.ToDataSourceResult(request);
                dataSourceResult.Total = dataResult.TotalRow;
                dataSourceResult.Data = result;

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
                POSTQuyetDinhDaoTaoBoiDuongRequest obj = new POSTQuyetDinhDaoTaoBoiDuongRequest();

                if (id != Guid.Empty)
                {
                    ResponseData response = PostAPI(URL_API.QUYETDINHDAOTAOBOIDUONG_GETBYPOST, new { Id = id });
                    if (response.Status)
                    {
                        obj = JsonConvert.DeserializeObject<POSTQuyetDinhDaoTaoBoiDuongRequest>(response.Data.ToString());
                    }
                }

                return PartialView("~/Views/QuanLyNhanSu/QuyetDinhDaoTaoBoiDuong/PopupView.cshtml", obj);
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
                POSTQuyetDinhDaoTaoBoiDuongRequest obj = new POSTQuyetDinhDaoTaoBoiDuongRequest();

                ResponseData response = PostAPI(URL_API.QUYETDINHDAOTAOBOIDUONG_GETBYPOST, new { Id = Guid.Empty });
                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<POSTQuyetDinhDaoTaoBoiDuongRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/QuanLyNhanSu/QuyetDinhDaoTaoBoiDuong/PopupDetail.cshtml", obj);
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
                POSTQuyetDinhDaoTaoBoiDuongRequest obj = new POSTQuyetDinhDaoTaoBoiDuongRequest();

                ResponseData response = PostAPI(URL_API.QUYETDINHDAOTAOBOIDUONG_GETBYPOST, new { Id = id });
                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<POSTQuyetDinhDaoTaoBoiDuongRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/QuanLyNhanSu/QuyetDinhDaoTaoBoiDuong/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        [HttpPost]
        public JsonResult Post(POSTQuyetDinhDaoTaoBoiDuongRequest param, List<Guid>? listNhanSuId)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    if (listNhanSuId != null && listNhanSuId.Any())
                    {
                        param.listNhanSuId = listNhanSuId;
                    }

                    ResponseData response;
                    if (param.IsEdit)
                    {
                        response = PostAPI(URL_API.QUYETDINHDAOTAOBOIDUONG_UPDATE, param);
                    }
                    else
                    {
                        response = PostAPI(URL_API.QUYETDINHDAOTAOBOIDUONG_INSERT, param);
                    }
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

        [HttpPost]
        public JsonResult Delete(List<Guid> listSelectedId)
        {
            try
            {
                ResponseData response = PostAPI(URL_API.QUYETDINHDAOTAOBOIDUONG_DELETELIST, new { ids = listSelectedId });
                return Json(new { IsSuccess = response.Status, response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        public JsonResult GetListLopDaoTao()
        {
            try
            {
                ResponseData response = PostAPI(URL_API.QUYETDINHDAOTAOBOIDUONG_GETLISTLOPDAOTAO, new GetAllRequest());
                var result = new List<MODELCombobox>();
                if (response.Status)
                {
                    result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
                }
                return Json(result);
            }
            catch
            {
                return Json(new List<MODELCombobox>());
            }
        }

        public IActionResult GetListNhanSuForQuaTrinhDaoTaoBoiDuong([DataSourceRequest] DataSourceRequest request, GetListNhanSuForDaoTaoRequest param)
        {
            try
            {
                var result = new List<MODELNhanSuForDaoTao>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();

                ResponseData response = PostAPI(URL_API.QUYETDINHDAOTAOBOIDUONG_GETLISTNHANSU, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (!response.Status)
                {
                    throw new Exception(response.Message);
                }

                var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                result = JsonConvert.DeserializeObject<List<MODELNhanSuForDaoTao>>(dataResult.Data.ToString());
                dataSourceResult = result.ToDataSourceResult(request);
                dataSourceResult.Total = dataResult.TotalRow;
                dataSourceResult.Data = result;

                return Json(dataSourceResult);
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult
                {
                    Errors = "Lỗi tải danh sách nhân sự: " + ex.Message
                });
            }
        }
    }
}
