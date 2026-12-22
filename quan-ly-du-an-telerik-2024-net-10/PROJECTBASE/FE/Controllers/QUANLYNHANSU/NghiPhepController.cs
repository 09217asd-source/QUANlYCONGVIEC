using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.QUANLYNHANSU.NGHIPHEP.Dtos;
using MODELS.QUANLYNHANSU.NGHIPHEP.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.QUANLYNHANSU
{
    public class NghiPhepController : BaseController<NghiPhepController>
    {
        public IActionResult Index()
        {
            return View("~/Views/QuanLyNhanSu/nghiphep/Index.cshtml", GetPhanQuyen());
        }
        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, POSTNghiPhepGetListPagingRequest param)
        {
            try
            {
                var result = new List<MODELNghiPhepGetListPaging>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.NGHIPHEP_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELNghiPhepGetListPaging>>(dataResult.Data.ToString());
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
        public ActionResult GetById(Guid id)
        {
            try
            {
                MODELNghiPhep obj = new MODELNghiPhep();
                ResponseData response = this.PostAPI(URL_API.NGHIPHEP_GETBYID, new GetByIdRequest { Id = id });
                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<MODELNghiPhep>(response.Data.ToString());
                    if (obj != null)
                        obj.PhanQuyen = GetPhanQuyen();
                    return Json(new { IsSuccess = response.Status, Message = response.Message, Data = obj });
                }

                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }
        public ActionResult ShowViewPopup(Guid id, string ManHinh = "")
        {
            try
            {
                MODELNghiPhep obj = new MODELNghiPhep();
                ResponseData response = this.PostAPI(URL_API.NGHIPHEP_GETBYPOST, new { Id = id });
                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<MODELNghiPhep>(response.Data.ToString());
                    if (obj != null)
                        obj.PhanQuyen = GetPhanQuyen();
                }
                ViewBag.ManHinh = ManHinh;

                return PartialView("~/Views/QuanLyNhanSu/nghiphep/PopupView.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        // 10/12/2026 Đợt 10 chấm công: «Gửi đơn nghỉ bù» mở form chọn sẵn loại phép + số giờ gợi ý (?loaiPhepId=&gio=) — chỉ điền sẵn, người dùng vẫn sửa được; gọi không tham số như cũ.
        public ActionResult ShowInsertPopup(Guid? loaiPhepId = null, double? gio = null)
        {
            try
            {
                POSTNghiPhepRequest obj = new POSTNghiPhepRequest();

                ResponseData response = this.PostAPI(URL_API.NGHIPHEP_GETBYPOST, new { Id = Guid.Empty });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<POSTNghiPhepRequest>(response.Data.ToString());
                }
                if (loaiPhepId.HasValue && loaiPhepId.Value != Guid.Empty) obj.LoaiPhepId = loaiPhepId.Value;
                if (gio.HasValue && gio.Value > 0 && gio.Value <= 24) obj.GioHuongLuong = gio.Value;

                return PartialView("~/Views/QuanLyNhanSu/nghiphep/PopupDetail.cshtml", obj);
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
                POSTNghiPhepRequest obj = new POSTNghiPhepRequest();

                ResponseData response = this.PostAPI(URL_API.NGHIPHEP_GETBYPOST, new { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<POSTNghiPhepRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/QuanLyNhanSu/nghiphep/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        [HttpPost]
        public JsonResult Post([DataSourceRequest] DataSourceRequest dataSourceRequest, POSTNghiPhepRequest param)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    ResponseData response;
                    if (param.IsEdit)
                    {
                        response = this.PostAPI(URL_API.NGHIPHEP_UPDATE, param);
                    }
                    else
                    {
                        response = this.PostAPI(URL_API.NGHIPHEP_INSERT, param);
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
                ResponseData response = this.PostAPI(URL_API.NGHIPHEP_DELETELIST, new { ids = listSelectedId }); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        public JsonResult ExportWord(GetByIdRequest request)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.NGHIPHEP_EXPORT_WORD, request);
                var result = JsonConvert.DeserializeObject<ResponseData>(response.Data.ToString());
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
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = response.Data });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xuất thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        #region DUYỆT THÔNG TIN
        [HttpPost]
        public JsonResult GuiDuyet(GetByIdRequest request)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.NGHIPHEP_GUIDUYET, request); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi gửi duyệt thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        [HttpPost]
        public JsonResult UpdateTrangThaiDuyetForList(PostNghiPhepUpdateTrangThaiDuyetForListRequest request)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.NGHIPHEP_UPDATETRANGTHAIDUYETFORLIST, request); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {

                string message = "Lỗi cập nhật trạng thái duyệt thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        [HttpPost]
        public JsonResult UpdateTrangThaiDuyetForAll(PostNghiPhepUpdateTrangThaiDuyetForAllRequest request)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.NGHIPHEP_UPDATETRANGTHAIDUYETFORALL, request); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {

                string message = "Lỗi cập nhật trạng thái duyệt thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }
        #endregion

    }
}
