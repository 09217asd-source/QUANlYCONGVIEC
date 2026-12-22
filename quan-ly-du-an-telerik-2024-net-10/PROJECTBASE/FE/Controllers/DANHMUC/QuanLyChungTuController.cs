using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DANHMUC.QUANLYCHUNGTU.Dtos;
using MODELS.DANHMUC.QUANLYCHUNGTU.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.DANHMUC
{
    public class QuanLyChungTuController : BaseController<QuanLyChungTuController>
    {
        public IActionResult Index()
        {
            var chan = ChanMan(); if (chan != null) return chan;   // 16/12/2026: chưa có quyền Xem → trang báo, không để trắng
            return View("~/Views/DanhMuc/QuanLyChungTu/Index.cshtml", GetPhanQuyen());
        }

        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, GetListQuanLyChungTuRequest param)
        {
            try
            {
                var result = new List<MODELQuanLyChungTu>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.QUANLYCHUNGTU_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELQuanLyChungTu>>(dataResult.Data.ToString());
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
                MODELQuanLyChungTu obj = new();

                if (id != null)
                {
                    ResponseData response = this.PostAPI(URL_API.QUANLYCHUNGTU_GETBYID, new { Id = id });

                    if (response.Status)
                    {
                        obj = JsonConvert.DeserializeObject<MODELQuanLyChungTu>(response.Data.ToString());
                    }
                }

                return PartialView("~/Views/DanhMuc/QuanLyChungTu/PopupView.cshtml", obj);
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
                PostQuanLyChungTuRequest obj = new();

                ResponseData response = this.PostAPI(URL_API.QUANLYCHUNGTU_GETBYPOST, new { Id = Guid.Empty });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostQuanLyChungTuRequest>(response.Data.ToString());
                }
                obj.LoaiChungTuId = 1;
                return PartialView("~/Views/DanhMuc/QuanLyChungTu/PopupDetail.cshtml", obj);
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
                PostQuanLyChungTuRequest obj = new();

                ResponseData response = this.PostAPI(URL_API.QUANLYCHUNGTU_GETBYPOST, new { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostQuanLyChungTuRequest>(response.Data.ToString());
                }
                return PartialView("~/Views/DanhMuc/QuanLyChungTu/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        [HttpPost]
        public JsonResult Post([DataSourceRequest] DataSourceRequest dataSourceRequest, PostQuanLyChungTuRequest param)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    ResponseData response;
                    if (param.IsEdit)
                    {
                        response = this.PostAPI(URL_API.QUANLYCHUNGTU_UPDATE, param);
                    }
                    else
                    {
                        response = this.PostAPI(URL_API.QUANLYCHUNGTU_INSERT, param);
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
                ResponseData response = this.PostAPI(URL_API.QUANLYCHUNGTU_DELETELIST, new { ids = listSelectedId }); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }
        public ActionResult GetAllComBoBox_LoaiChungTu(GetListQuanLyChungTuRequest param)
        {
            ResponseData response = this.PostAPI(URL_API.QUANLYCHUNGTU_GETALLCOMBOBOXLOAICHUNGTU, param);
            if (response == null || response.Data == null)
            {
                return Json(new List<MODELCombobox>());
            }
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
        public ActionResult GetAllComBoBox_ChungTu(GetListQuanLyChungTuRequest param)
        {
            ResponseData response = this.PostAPI(URL_API.QUANLYCHUNGTU_GETALLCOMBOBOXCHUNGTU, param);
            if (response == null || response.Data == null)
            {
                return Json(new List<MODELCombobox>()); // hoặc Json(null)
            }
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
    }
}
