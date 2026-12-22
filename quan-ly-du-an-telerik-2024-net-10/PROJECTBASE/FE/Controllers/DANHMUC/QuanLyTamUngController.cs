using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DANHMUC.QUANLYTAMUNG.Dtos;
using MODELS.DANHMUC.QUANLYTAMUNG.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.DANHMUC
{
    public partial class QuanLyTamUngController : BaseController<QuanLyTamUngController>
    {
        public IActionResult Index()
        {
            // 16/12/2026: ba màn cũ gộp thành «Đề nghị chi» — chỉ người được cấp «Mở lại 3 màn cũ» còn mở màn này
            var dich = FE.Helpers.DeNghiChiLoi.Dich(Request, "TU", CoQuyenPhanCong(FE.Helpers.DeNghiChiLoi.QUYEN_CU));
            if (dich != null) return Redirect(dich);
            var chan = ChanMan(); if (chan != null) return chan;   // 16/12/2026: chưa có quyền Xem → trang báo, không để trắng
            ViewBag.IsPartialView = false;
            return View("~/Views/DanhMuc/QuanLyTamUng/Index.cshtml", GetPhanQuyen());
        }

        public ActionResult GetById(Guid id)
        {
            try
            {
                MODELQuanLyTamUng obj = new MODELQuanLyTamUng();

                ResponseData response = this.PostAPI(URL_API.QUANLYTAMUNG_GETBYID, new GetByIdRequest { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<MODELQuanLyTamUng>(response.Data.ToString());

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

        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, GetListQuanLyTamUngRequest param)
        {
            try
            {
                var t = GetPhanQuyen();
                var result = new List<MODELQuanLyTamUng>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();
                param.IsDuyet = t.IsDuyet;
                ResponseData response = this.PostAPI(URL_API.QUANLYTAMUNG_GETLIST, param);

                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (!response.Status)
                {
                    throw new Exception(response.Message);
                }

                var dataResult = JsonConvert.DeserializeObject<MODELQuanLyTamUngGetListPagingResponse>(response.Data.ToString());
                result = JsonConvert.DeserializeObject<List<MODELQuanLyTamUng>>(dataResult.Data.ToString());
                dataSourceResult = result.ToDataSourceResult(request);
                dataSourceResult.Total = dataResult.TotalRow;
                dataSourceResult.Data = result;

                return Json(new
                {
                    Total = dataSourceResult.Total,
                    Data = dataSourceResult.Data,
                    TongTienTamUng = dataResult.TongTienTamUng
                });
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult
                {
                    Errors = "Lỗi tải danh sách: " + ex.Message
                });
            }
        }

        public ActionResult ShowViewPopup(Guid id, string ManHinh = "")
        {
            try
            {
                PostQuanLyTamUngRequest obj = new();

                ResponseData response = this.PostAPI(URL_API.QUANLYTAMUNG_GETBYPOST, new { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostQuanLyTamUngRequest>(response.Data.ToString());
                }
                obj.IsEdit = false;
                ViewBag.ManHinh = ManHinh;
                obj.IsView = true;
                return PartialView("~/Views/DanhMuc/QuanLyTamUng/PopupView.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        public ActionResult ShowInsertPopup(Guid? DuAnId, string ManHinh = "")
        {
            try
            {
                PostQuanLyTamUngRequest obj = new();

                ResponseData response = this.PostAPI(URL_API.QUANLYTAMUNG_GETBYPOST, new { Id = Guid.Empty });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostQuanLyTamUngRequest>(response.Data.ToString());
                }
                var user = GetUser();
                if (user != null)
                {
                    obj.NguoiYeuCau = user.HoVaTen;
                    obj.BoPhan = user.PhongBan;
                }

                ViewBag.XacNhanNguoiTao = true;
                ViewBag.QuyenKeToan = obj.IsTaiKhoanKeToan;
                ViewBag.DaHoanThanh = false;
                ViewBag.UserId = user.Id;
                ViewBag.ManHinh = ManHinh;
                ViewBag.Username = user.UserName;
                ViewBag.HieuChinhHo = CoQuyenPhanCong("taichinh_hieuchinhhocontroller");   // 12/12/2026 P0-3: thay viết cứng userName == "hieutc"
                obj.DuAnId = DuAnId.HasValue ? DuAnId.Value : Guid.Empty;

                return PartialView("~/Views/DanhMuc/QuanLyTamUng/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        public ActionResult ShowUpdatePopup(Guid id, string ManHinh = "")
        {
            try
            {
                var user = GetUser();
                PostQuanLyTamUngRequest obj = new();

                ResponseData response = this.PostAPI(URL_API.QUANLYTAMUNG_GETBYPOST, new { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostQuanLyTamUngRequest>(response.Data.ToString());
                }

                ViewBag.XacNhanNguoiTao = obj.XacNhanNguoiTao;
                ViewBag.QuyenKeToan = obj.IsTaiKhoanKeToan;
                ViewBag.DaHoanThanh = obj.IsDuyet;
                ViewBag.UserId = user.Id;
                ViewBag.ManHinh = ManHinh;
                ViewBag.Username = user.UserName;
                ViewBag.HieuChinhHo = CoQuyenPhanCong("taichinh_hieuchinhhocontroller");   // 12/12/2026 P0-3: thay viết cứng userName == "hieutc"

                return PartialView("~/Views/DanhMuc/QuanLyTamUng/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        [HttpPost]
        public JsonResult Post([DataSourceRequest] DataSourceRequest dataSourceRequest, PostQuanLyTamUngRequest param, string? Json_ListSubTask)
        {
            try
            {
                var resultData = new PostQuanLyTamUngRequest();
                if (param != null && ModelState.IsValid)
                {
                    if (!string.IsNullOrEmpty(Json_ListSubTask))
                    {
                        param.listTamUngChiTiet = JsonConvert.DeserializeObject<List<PostTamUngChiTietRequests>>(Json_ListSubTask);
                    }
                    ResponseData response;
                    if (param.IsEdit)
                    {
                        response = this.PostAPI(URL_API.QUANLYTAMUNG_UPDATE, param);
                        if (response.Status == true)
                        {
                            resultData = JsonConvert.DeserializeObject<PostQuanLyTamUngRequest>(response.Data.ToString());
                        }

                    }
                    else
                    {

                        response = this.PostAPI(URL_API.QUANLYTAMUNG_INSERT, param);
                        if (response.Status == true)
                        {
                            resultData = JsonConvert.DeserializeObject<PostQuanLyTamUngRequest>(response.Data.ToString());
                        }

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

                return Json(new { IsSuccess = true, Message = "", Data = resultData });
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
                ResponseData response = this.PostAPI(URL_API.QUANLYTAMUNG_DELETELIST, new { ids = listSelectedId }); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        [HttpPost]
        public JsonResult XetDuyet(PostQuanLyTamUngRequest param, string? Json_ListSubTask)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    if (!string.IsNullOrEmpty(Json_ListSubTask))
                    {
                        param.listTamUngChiTiet = JsonConvert.DeserializeObject<List<PostTamUngChiTietRequests>>(Json_ListSubTask);
                    }

                    ResponseData response = this.PostAPI(URL_API.QUANLYTAMUNG_XETDUYET, param);

                    return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
                }
                else
                {

                    return Json(new { IsSuccess = false, Message = CommonFunc.GetModelState(this.ModelState), Data = "" });
                }
            }
            catch (Exception ex)
            {
                string message = "Lỗi xét duyệt thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        [HttpPost]
        public JsonResult GuiChoNguoiTiepTheo(GetByIdRequest param)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYTAMUNG_GUICHONGUOITIEPTHEO, param); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi gửi thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        public IActionResult IndexPartialView()
        {
            ViewBag.IsPartialView = true;
            return PartialView("~/Views/DanhMuc/QuanLyTamUng/Index.cshtml", GetPhanQuyen());
        }

        public ActionResult CheckIsTraVe(POSTQuanLyTamUng_KiemTraTraVeRequest request)
        {
            ResponseData response = this.PostAPI(URL_API.QUANLYTAMUNG_CHECKISTRAVE, request);
            if (response == null || response.Data == null)
            {
                return Json(false);
            }
            var result = response.Data.ToString();
            return Json(result);
        }

        public ActionResult GetAllComboboxForQuanLyChi(POSTGetAllTamUngForComboboxRequest request)
        {
            ResponseData response = this.PostAPI(URL_API.QUANLYTAMUNG_GETALLCOMBOBOXFORQUANLYCHI, request);
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data == null ? "[]" : response.Data.ToString());
            return Json(result);
        }

        public IActionResult GetList_ChuaHoanUng([DataSourceRequest] DataSourceRequest request, GetListQuanLyTamUngRequest param)
        {
            try
            {
                var result = new List<ModelQuanLyTamUng_HoanUng>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();

                ResponseData response = this.PostAPI(URL_API.QUANLYTAMUNG_GETLIST_CHUAHOANUNG, param);

                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (!response.Status)
                {
                    throw new Exception(response.Message);
                }

                var dataResult = JsonConvert.DeserializeObject<MODELQuanLyTamUngGetListPagingResponse>(response.Data.ToString());
                result = JsonConvert.DeserializeObject<List<ModelQuanLyTamUng_HoanUng>>(dataResult.Data.ToString());
                dataSourceResult = result.ToDataSourceResult(request);
                dataSourceResult.Total = dataResult.TotalRow;
                dataSourceResult.Data = result;

                return Json(new
                {
                    Total = dataSourceResult.Total,
                    Data = dataSourceResult.Data,
                    TongTienTamUng = dataResult.TongTienTamUng
                });
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult
                {
                    Errors = "Lỗi tải danh sách: " + ex.Message
                });
            }
        }
    }
}
