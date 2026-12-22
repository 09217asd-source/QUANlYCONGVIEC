using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.QUANLYNHANSU.PAYROLL.Dtos;
using MODELS.QUANLYNHANSU.THONGTINNHANSU.Requests;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;

namespace FE.Controllers.QUANLYNHANSU
{
    public class PayrollAllowanceController : BaseController<PayrollAllowanceController>
    {
        public IActionResult Index()
        {
            return View("~/Views/QuanLyNhanSu/PayrollAllowance/Index.cshtml", GetPhanQuyen());
        }

        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, PostPayrollAllowanceGetListPagingRequest param)
        {
            try
            {
                var result = new List<PayrollAllowanceModel>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.Keyword = string.IsNullOrWhiteSpace(param.Keyword) ? (param.TextSearch ?? string.Empty).Trim() : param.Keyword.Trim();

                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_ALLOWANCE_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<PayrollAllowanceModel>>(dataResult.Data.ToString());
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
                PostPayrollAllowanceRequest obj = new PostPayrollAllowanceRequest();
                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_ALLOWANCE_GETBYPOST, new { Id = Guid.Empty });
                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostPayrollAllowanceRequest>(response.Data.ToString());
                }
                else
                {
                    obj.Id = Guid.NewGuid();
                    obj.IsEdit = false;
                    obj.IsActived = true;
                    obj.LoaiPhuCap = 1;
                }

                return PartialView("~/Views/QuanLyNhanSu/PayrollAllowance/PopupDetail.cshtml", obj);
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
                PostPayrollAllowanceRequest obj = new PostPayrollAllowanceRequest();
                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_ALLOWANCE_GETBYPOST, new { Id = id });
                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostPayrollAllowanceRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/QuanLyNhanSu/PayrollAllowance/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        [HttpPost]
        public JsonResult Post([DataSourceRequest] DataSourceRequest dataSourceRequest, PostPayrollAllowanceRequest param)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_ALLOWANCE_SAVE, param);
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
                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_ALLOWANCE_DELETELIST, new { ids = listSelectedId });
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = "Lỗi xóa thông tin: " + ex.Message, Data = "" });
            }
        }

        #region Rates
        [HttpGet]
        public IActionResult GetRates(Guid phuCapId)
        {
            var response = this.PostAPI(URL_API.THONGTINNHANSU_ALLOWANCE_GETRATES, new GetByIdRequest { Id = phuCapId });
            if (response == null || !response.Status || response.Data == null)
                return Json(new List<PayrollAllowanceRateModel>());

            var dataResult = JsonConvert.DeserializeObject<List<PayrollAllowanceRateModel>>(response.Data.ToString());
            return Json(new
            {
                success = response.Status,
                data = dataResult ?? new List<PayrollAllowanceRateModel>(),
                message = response.Message
            });
        }

        [HttpPost]
        public IActionResult SaveRate(PostPayrollAllowanceRateRequest request)
        {
            StoreResultModel obj = new StoreResultModel();
            try
            {
                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_ALLOWANCE_SAVERATE, request);
                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<StoreResultModel>(response.Data.ToString());
                }
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
            }
            return Json(obj ?? new StoreResultModel
            {
                Success = false,
                Message = "Không thể lưu dữ liệu."
            });
        }

        [HttpPost]
        public IActionResult DeleteRate(Guid id)
        {
            StoreResultModel obj = new StoreResultModel();
            try
            {
                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_ALLOWANCE_DELETERATE, new GetByIdRequest { Id = id });
                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<StoreResultModel>(response.Data.ToString());
                }
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
            }
            return Json(obj ?? new StoreResultModel
            {
                Success = false,
                Message = "Không thể lưu dữ liệu."
            });
        }
        #endregion

        public ActionResult GetAllCombobox()
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_ALLOWANCE_GETCOMBOBOX, new { });
                if (response.Status && response.Data != null)
                {
                    var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
                    return Json(result);
                }
                return Json(new List<MODELCombobox>());
            }
            catch
            {
                return Json(new List<MODELCombobox>());
            }
        }
    }
}
