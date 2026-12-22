using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.QUANLYNHANSU.KHENTHUONGKYLUAT.Dtos;
using MODELS.QUANLYNHANSU.KHENTHUONGKYLUAT.Requests;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;

namespace FE.Controllers.QUANLYNHANSU
{
    public partial class KhenThuongKyLuatController : BaseController<KhenThuongKyLuatController>   // 06/12/2026: partial — thêm KhenThuongKyLuatController.KtklDinhKem.cs
    {
        public IActionResult Index()
        {
            return View("~/Views/QuanLyNhanSu/KhenThuongKyLuat/Index.cshtml", GetPhanQuyen());
        }

        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, GetListKhenThuongKyLuatRequest param)
        {
            try
            {
                var result = new List<MODELKhenThuongKyLuat>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();

                ResponseData response = this.PostAPI(URL_API.KHENTHUONGKYLUAT_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELKhenThuongKyLuat>>(dataResult.Data.ToString());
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
                PostKhenThuongKyLuatRequest obj = new PostKhenThuongKyLuatRequest();
                ResponseData response = this.PostAPI(URL_API.KHENTHUONGKYLUAT_GETBYPOST, new { Id = Guid.Empty });
                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostKhenThuongKyLuatRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/QuanLyNhanSu/KhenThuongKyLuat/PopupDetail.cshtml", obj);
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
                PostKhenThuongKyLuatRequest obj = new PostKhenThuongKyLuatRequest();
                ResponseData response = this.PostAPI(URL_API.KHENTHUONGKYLUAT_GETBYPOST, new { Id = id });
                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostKhenThuongKyLuatRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/QuanLyNhanSu/KhenThuongKyLuat/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        public ActionResult ShowViewPopup(Guid id)
        {
            try
            {
                PostKhenThuongKyLuatRequest obj = new PostKhenThuongKyLuatRequest();
                ResponseData response = this.PostAPI(URL_API.KHENTHUONGKYLUAT_GETBYPOST, new { Id = id });
                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostKhenThuongKyLuatRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/QuanLyNhanSu/KhenThuongKyLuat/PopupView.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        [HttpPost]
        public JsonResult Post([DataSourceRequest] DataSourceRequest dataSourceRequest, PostKhenThuongKyLuatRequest param)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    ResponseData response;
                    if (param.IsEdit)
                    {
                        response = this.PostAPI(URL_API.KHENTHUONGKYLUAT_UPDATE, param);
                    }
                    else
                    {
                        response = this.PostAPI(URL_API.KHENTHUONGKYLUAT_INSERT, param);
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
                ResponseData response = this.PostAPI(URL_API.KHENTHUONGKYLUAT_DELETELIST, new { ids = listSelectedId });
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = "Lỗi xóa thông tin: " + ex.Message, Data = "" });
            }
        }

        public IActionResult GetListNhanSuForKhenThuongKyLuat([DataSourceRequest] DataSourceRequest request, GetListNhanSuForKhenThuongKyLuatRequest param)
        {
            try
            {
                var result = new List<MODELNhanSuForKhenThuongKyLuat>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();

                ResponseData response = this.PostAPI(URL_API.KHENTHUONGKYLUAT_GETLISTNHANSU, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (!response.Status)
                {
                    throw new Exception(response.Message);
                }

                var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                result = JsonConvert.DeserializeObject<List<MODELNhanSuForKhenThuongKyLuat>>(dataResult.Data.ToString());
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
