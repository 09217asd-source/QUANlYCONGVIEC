using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.TAICHINH.QUYTRINHXULYPHIEUTAICHINH.Dtos;
using MODELS.TAICHINH.QUYTRINHXULYPHIEUTAICHINH.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.TAICHINH
{
    public class QuyTrinhXuLyPhieuTaiChinhController : BaseController<QuyTrinhXuLyPhieuTaiChinhController>
    {
        public IActionResult Index()
        {
            var breadcrumbs = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Quy trình xử lý phiếu tài chính", Url = "#", IsActive = true  }

            };

            ViewData["Breadcrumbs"] = breadcrumbs;
            return View("~/Views/TaiChinh/QuyTrinhXuLyPhieuTaiChinh/Index.cshtml", GetPhanQuyen());
        }

        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, POSTQuyTrinhXuLyPhieuTaiChinhGetListPagingRequest param)
        {
            try
            {
                var result = new List<MODELQuyTrinhXuLyPhieuTaiChinh>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.QUYTRINHXULYPHIEUTAICHINH_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELQuyTrinhXuLyPhieuTaiChinh>>(dataResult.Data.ToString());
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
                MODELQuyTrinhXuLyPhieuTaiChinh obj = new MODELQuyTrinhXuLyPhieuTaiChinh();

                if (id != null)
                {
                    ResponseData response = this.PostAPI(URL_API.QUYTRINHXULYPHIEUTAICHINH_GETBYPOST, new { Id = id });

                    if (response.Status)
                    {
                        obj = JsonConvert.DeserializeObject<MODELQuyTrinhXuLyPhieuTaiChinh>(response.Data.ToString());
                    }
                }

                return PartialView("~/Views/TaiChinh/QuyTrinhXuLyPhieuTaiChinh/PopupView.cshtml", obj);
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
                POSTQuyTrinhXuLyPhieuTaiChinhRequest obj = new POSTQuyTrinhXuLyPhieuTaiChinhRequest();

                ResponseData response = this.PostAPI(URL_API.QUYTRINHXULYPHIEUTAICHINH_GETBYPOST, new { Id = Guid.Empty });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<POSTQuyTrinhXuLyPhieuTaiChinhRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/TaiChinh/QuyTrinhXuLyPhieuTaiChinh/PopupDetail.cshtml", obj);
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
                POSTQuyTrinhXuLyPhieuTaiChinhRequest obj = new POSTQuyTrinhXuLyPhieuTaiChinhRequest();

                ResponseData response = this.PostAPI(URL_API.QUYTRINHXULYPHIEUTAICHINH_GETBYPOST, new { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<POSTQuyTrinhXuLyPhieuTaiChinhRequest>(response.Data.ToString());
                }
                return PartialView("~/Views/TaiChinh/QuyTrinhXuLyPhieuTaiChinh/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        [HttpPost]
        public JsonResult Post([DataSourceRequest] DataSourceRequest dataSourceRequest, POSTQuyTrinhXuLyPhieuTaiChinhRequest param)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    ResponseData response;
                    if (param.IsEdit)
                    {
                        response = this.PostAPI(URL_API.QUYTRINHXULYPHIEUTAICHINH_UPDATE, param);
                    }
                    else
                    {
                        response = this.PostAPI(URL_API.QUYTRINHXULYPHIEUTAICHINH_INSERT, param);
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
                ResponseData response = this.PostAPI(URL_API.QUYTRINHXULYPHIEUTAICHINH_DELETELIST, new { ids = listSelectedId }); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        public ActionResult GetList_Combobox_LoaiPhieuTaiChinh()
        {
            ResponseData response = this.PostAPI(URL_API.QUYTRINHXULYPHIEUTAICHINH_GETALLFORCOMBOBOX_LOAIPHIEUTAICHINH, new GetAllRequest());
            if (response == null || response.Data == null)
            {
                return Json(new List<MODELCombobox>()); // hoặc Json(null)
            }
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }

        public ActionResult GetList_Combobox_VaiTro()
        {
            ResponseData response = this.PostAPI(URL_API.QUYTRINHXULYPHIEUTAICHINH_GETALLFORCOMBOBOX_VAITRO, new GetAllRequest());
            if (response == null || response.Data == null)
            {
                return Json(new List<MODELCombobox>()); // hoặc Json(null)
            }
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
    }
}
