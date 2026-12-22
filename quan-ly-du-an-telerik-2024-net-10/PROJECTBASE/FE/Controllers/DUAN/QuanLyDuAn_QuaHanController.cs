using AngleSharp.Io;
using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DUAN.QUANLYDUAN_QUAHAN.Dtos;
using MODELS.DUAN.QUANLYDUAN_QUAHAN.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.DUAN
{
    public class QuanLyDuAn_QuaHanController : BaseController<QuanLyDuAn_QuaHanController>
    {

        public IActionResult Index(Guid? id)
        {
            var breadcrumbs = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Quản lý dự án quá hạn", Url = "#", IsActive = true  }

            };

            ViewData["Breadcrumbs"] = breadcrumbs;
            ViewBag.GiaiDoanId = id ?? Guid.Empty;
            return View("~/Views/DuAn/QuanLyDuAn_QuaHan/Index.cshtml", GetPhanQuyen());
        }

        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, GetListQuanLyDuAn_QuaHanRequest param)
        {
            try
            {
                if (request == null)
                {
                    return Json(new DataSourceResult
                    {
                        Errors = "Request is null. Vui lòng kiểm tra dữ liệu gửi lên."
                    });
                }

                var result = new List<MODELQuanLyDuAn_QuaHan>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch?.Trim() ?? string.Empty;

                ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_QUAHAN_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);

                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELQuanLyDuAn_QuaHan>>(dataResult.Data.ToString());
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

        #region Thong ke Tong
        public IActionResult Tong()
        {
            var result = new List<MODELQuanLyDuAn_QuaHan>();
            GetListQuanLyDuAn_QuaHanRequest param = new GetListQuanLyDuAn_QuaHanRequest();
            ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_QUAHAN_GETLIST, param);
            
            if (response.Status)
            {
                var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                result = JsonConvert.DeserializeObject<List<MODELQuanLyDuAn_QuaHan>>(dataResult.Data.ToString());
                return Json(dataResult.TotalRow);
            }

            return Json(0);
        }
        #endregion
        public ActionResult ShowViewPopup(Guid id)
        {
            try
            {
                MODELQuanLyDuAn_QuaHan obj = new();

                if (id != null)
                {
                    ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_QUAHAN_GETBYID, new { Id = id });

                    if (response.Status)
                    {
                        obj = JsonConvert.DeserializeObject<MODELQuanLyDuAn_QuaHan>(response.Data.ToString());
                    }
                }

                return PartialView("~/Views/DuAn/QuanLyDuAn_QuaHan/PopupView.cshtml", obj);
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
                PostQuanLyDuAn_QuaHanRequest obj = new();

                ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_QUAHAN_GETBYPOST, new { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostQuanLyDuAn_QuaHanRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/DuAn/QuanLyDuAn_QuaHan/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        [HttpPost]
        public JsonResult Post([DataSourceRequest] DataSourceRequest dataSourceRequest, PostQuanLyDuAn_QuaHanRequest param)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    ResponseData response;
                    if (param.IsEdit)
                    {
                        response = this.PostAPI(URL_API.QUANLYDUAN_QUAHAN_UPDATE, param);
                    }
                    else
                    {
                        response = this.PostAPI(URL_API.QUANLYDUAN_QUAHAN_INSERT, param);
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

      

        public ActionResult GetAllComboBox(GetAllRequest param)
        {
            var response = this.PostAPI(URL_API.QUANLYDUAN_QUAHAN_GETALLCOMBOBOX, param);
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }

    }
}
