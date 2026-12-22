using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DANHMUC.CHUDAUTU.Dtos;
using MODELS.DANHMUC.CHUDAUTU.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.DANHMUC
{
    public class ChuDauTuController : BaseController<ChuDauTuController>
    {
        public IActionResult Index()
        {
            return View("~/Views/DanhMuc/ChuDauTu/Index.cshtml", GetPhanQuyen());
        }

        // Khách hàng nhìn theo dự án
        [HttpPost]
        public IActionResult KhachHang()
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCHI_KHACHHANG, new { });
                if (!response.Status) throw new Exception(response.Message);
                return Json(new { IsSuccess = true, Message = "", Data = JsonConvert.DeserializeObject<List<MODELS.TAICHINH.QUANLYCHI.Dtos.MODELKhachHang>>(response.Data.ToString()) });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = ex.Message, Data = "" });
            }
        }

        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, GetListPagingRequest param)
        {
            try
            {
                var result = new List<MODELChuDauTu>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();

                ResponseData response = this.PostAPI(URL_API.DM_CHUDAUTU_GETLIST, param);

                if (response.Status)
                {
                    DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELChuDauTu>>(dataResult.Data.ToString());
                    dataSourceResult = result.ToDataSourceResult(request);
                    dataSourceResult.Total = dataResult.TotalRow;
                    dataSourceResult.Data = result;
                    return Json(dataSourceResult);
                }
                else
                {
                    throw new Exception(response.Message);
                }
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
                MODELChuDauTu obj = new MODELChuDauTu();
                ResponseData response = this.PostAPI(URL_API.DM_CHUDAUTU_GETBYID, new { Id = id });
                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<MODELChuDauTu>(response.Data.ToString());
                    return PartialView("~/Views/DanhMuc/ChuDauTu/PopupView.cshtml", obj);
                }
                else
                {
                    throw new Exception(response.Message);
                }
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
                POSTChuDauTuRequest obj = new POSTChuDauTuRequest();
                ResponseData response = this.PostAPI(URL_API.DM_CHUDAUTU_GETBYPOST, new { Id = Guid.Empty });
                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<POSTChuDauTuRequest>(response.Data.ToString());
                    return PartialView("~/Views/DanhMuc/ChuDauTu/PopupDetail.cshtml", obj);
                }
                else
                {
                    throw new Exception(response.Message);
                }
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
                POSTChuDauTuRequest obj = new POSTChuDauTuRequest();
                ResponseData response = this.PostAPI(URL_API.DM_CHUDAUTU_GETBYPOST, new { Id = id });
                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<POSTChuDauTuRequest>(response.Data.ToString());
                    return PartialView("~/Views/DanhMuc/ChuDauTu/PopupDetail.cshtml", obj);
                }
                else
                {
                    throw new Exception(response.Message);
                }
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        [HttpPost]
        public JsonResult Post(POSTChuDauTuRequest param)
        {
            try
            {
                ResponseData response;
                if (param != null && ModelState.IsValid)
                {
                    if (param.IsEdit)
                    {
                        response = this.PostAPI(URL_API.DM_CHUDAUTU_UPDATE, param);
                    }
                    else
                    {
                        response = this.PostAPI(URL_API.DM_CHUDAUTU_INSERT, param);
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
                ResponseData response = this.PostAPI(URL_API.DM_CHUDAUTU_DELETELIST, new { ids = listSelectedId }); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        // Phase 21b: logo / tên đơn vị hiển thị — ids: chuỗi Id cách nhau dấu phẩy (trống = tất cả)
        [HttpPost]
        public IActionResult LogoList(string? ids)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.DM_CHUDAUTU_LOGO_LIST, new { Ids = ids });
                return Content(JsonConvert.SerializeObject(new { IsSuccess = response.Status, Data = response.Status && response.Data != null ? new Newtonsoft.Json.Linq.JRaw(response.Data.ToString()) : (object)new object[0] }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message, Data = new object[0] }); }
        }
        // Khách + logo theo dự án (thẻ dự án) — ids: Id dự án cách nhau dấu phẩy
        [HttpPost]
        public IActionResult LogoTheoDuAn(string? ids)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.DM_CHUDAUTU_LOGO_THEO_DUAN, new { Ids = ids });
                return Content(JsonConvert.SerializeObject(new { IsSuccess = response.Status, Data = response.Status && response.Data != null ? new Newtonsoft.Json.Linq.JRaw(response.Data.ToString()) : (object)new object[0] }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message, Data = new object[0] }); }
        }
        [HttpPost]
        [RequestSizeLimit(2_000_000)]
        public JsonResult LogoLuu(Guid id, string? logo, string? tenVietTat, bool xoaLogo = false)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.DM_CHUDAUTU_LOGO_LUU, new { Id = id, Logo = logo, TenVietTat = tenVietTat, XoaLogo = xoaLogo });
                return Json(new { IsSuccess = response.Status, Message = response.Message });
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = "Lỗi lưu logo: " + ex.Message }); }
        }

        // Phase 21: gộp khách trùng vào khách giữ lại
        [HttpPost]
        public JsonResult Gop(Guid idCu, Guid idMoi, string? lyDo)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.DM_CHUDAUTU_GOP, new { IdCu = idCu, IdMoi = idMoi, LyDo = lyDo });
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = response.Data?.ToString() });
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = "Lỗi gộp khách: " + ex.Message, Data = "" }); }
        }

        public ActionResult GetList_Combobox()
        {



            ResponseData response = this.PostAPI(URL_API.DM_CHUDAUTU_GETALLCOMBOBOX, new GetAllRequest());
            if (response == null || response.Data == null)
            {
                return Json(new List<MODELCombobox>()); // hoặc Json(null)
            }
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }

        public ActionResult GetAllForCombobox()
        {



            ResponseData response = this.PostAPI(URL_API.DM_CHUDAUTU_GETALLCOMBOBOX, new GetAllRequest());
            if (response == null || response.Data == null)
            {
                return Json(new List<MODELCombobox>()); // hoặc Json(null)
            }
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }

        public ActionResult GetAllForComboboxNguoiChuTri()
        {
            ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GETALLCOMBOBOX_NGUOICHUTRI, new GetAllRequest());
            if (response == null || response.Data == null)
            {
                return Json(new List<MODELCombobox>()); // hoặc Json(null)
            }
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
    }
}
