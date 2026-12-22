using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DANHMUC.QUANLYDENGHITHANHTOAN.Dtos;
using MODELS.DANHMUC.QUANLYDENGHITHANHTOAN.Requests;
using MODELS.DANHMUC.QUANLYTHANHTOANTAMUNG.Requests;
using Newtonsoft.Json;
namespace FE.Controllers.DANHMUC
{
    public partial class QuanLyDeNghiThanhToanController : BaseController<QuanLyDeNghiThanhToanController>
    {
        public IActionResult Index()
        {
            // 16/12/2026: ba màn cũ gộp thành «Đề nghị chi» — chỉ người được cấp «Mở lại 3 màn cũ» còn mở màn này
            var dich = FE.Helpers.DeNghiChiLoi.Dich(Request, "DN", CoQuyenPhanCong(FE.Helpers.DeNghiChiLoi.QUYEN_CU));
            if (dich != null) return Redirect(dich);
            var chan = ChanMan(); if (chan != null) return chan;   // 16/12/2026: chưa có quyền Xem → trang báo, không để trắng
            ViewBag.IsPartialView = false;
            return View("~/Views/DanhMuc/QuanLyDeNghiThanhToan/Index.cshtml", GetPhanQuyen());
        }

        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, GetListQuanLyDeNghiThanhToanRequest param)
        {
            try
            {
                var t = GetPhanQuyen();
                var result = new List<MODELQuanLyDeNghiThanhToan>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();
                param.IsDuyet = t.IsDuyet;
                ResponseData response = this.PostAPI(URL_API.QUANLYDENGHITHANHTOAN_GETLIST, param);

                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (!response.Status)
                {
                    throw new Exception(response.Message);
                }

                var dataResult = JsonConvert.DeserializeObject<MODELQuanLyDeNghiThanhToanGetListPagingResponse>(response.Data.ToString());
                result = JsonConvert.DeserializeObject<List<MODELQuanLyDeNghiThanhToan>>(dataResult.Data.ToString());
                dataSourceResult = result.ToDataSourceResult(request);
                dataSourceResult.Total = dataResult.TotalRow;
                dataSourceResult.Data = result;

                return Json(new
                {
                    Total = dataSourceResult.Total,
                    Data = dataSourceResult.Data,
                    TongTienThanhToan = dataResult.TongTienThanhToan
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
                PostQuanLyDeNghiThanhToanRequest obj = new();

                ResponseData response = this.PostAPI(URL_API.QUANLYDENGHITHANHTOAN_GETBYPOST, new { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostQuanLyDeNghiThanhToanRequest>(response.Data.ToString());
                }
                obj.IsEdit = false;
                ViewBag.ManHinh = ManHinh;
                return PartialView("~/Views/DanhMuc/QuanLyDeNghiThanhToan/PopupView.cshtml", obj);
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
                PostQuanLyDeNghiThanhToanRequest obj = new();

                ResponseData response = this.PostAPI(URL_API.QUANLYDENGHITHANHTOAN_GETBYPOST, new { Id = Guid.Empty });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostQuanLyDeNghiThanhToanRequest>(response.Data.ToString());
                }
                var user = GetUser();
                if (user != null)
                {
                    obj.NguoiDeNghi = user.HoVaTen;
                    obj.BoPhan = user.PhongBan;
                }

                ViewBag.XacNhanNguoiTao = true;
                ViewBag.QuyenKeToan = obj.IsTaiKhoanKeToan;
                ViewBag.DaHoanThanh = false;
                ViewBag.UserId = user.Id;
                ViewBag.ManHinh = ManHinh;
                obj.DuAnId = DuAnId.HasValue ? DuAnId.Value : Guid.Empty;
                ViewBag.Username = user.UserName;
                ViewBag.HieuChinhHo = CoQuyenPhanCong("taichinh_hieuchinhhocontroller");   // 12/12/2026 P0-3: thay viết cứng userName == "hieutc"

                return PartialView("~/Views/DanhMuc/QuanLyDeNghiThanhToan/PopupDetail.cshtml", obj);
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
                PostQuanLyDeNghiThanhToanRequest obj = new();

                ResponseData response = this.PostAPI(URL_API.QUANLYDENGHITHANHTOAN_GETBYPOST, new { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostQuanLyDeNghiThanhToanRequest>(response.Data.ToString());
                }

                ViewBag.XacNhanNguoiTao = obj.XacNhanNguoiTao;
                ViewBag.QuyenKeToan = obj.IsTaiKhoanKeToan;
                ViewBag.DaHoanThanh = obj.IsDuyet;
                ViewBag.UserId = user.Id;
                ViewBag.ManHinh = ManHinh;
                ViewBag.Username = user.UserName;
                ViewBag.HieuChinhHo = CoQuyenPhanCong("taichinh_hieuchinhhocontroller");   // 12/12/2026 P0-3: thay viết cứng userName == "hieutc"

                return PartialView("~/Views/DanhMuc/QuanLyDeNghiThanhToan/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        [HttpPost]
        public JsonResult Post([DataSourceRequest] DataSourceRequest dataSourceRequest, PostQuanLyDeNghiThanhToanRequest param)
        {
            try
            {
                var resultData = new PostQuanLyDeNghiThanhToanRequest();

                if (param != null && ModelState.IsValid)
                {
                    //if (!string.IsNullOrEmpty(Json_ListSubTask))
                    //{
                    //    param.listchitiet = JsonConvert.DeserializeObject<List<PostDeNghiThanhToanChiTietRequest>>(Json_ListSubTask);
                    //}
                    ResponseData response;
                    if (param.IsEdit)
                    {
                        response = this.PostAPI(URL_API.QUANLYDENGHITHANHTOAN_UPDATE, param);
                        if (response.Status == true)
                        {
                            resultData = JsonConvert.DeserializeObject<PostQuanLyDeNghiThanhToanRequest>(response.Data.ToString());
                        }
                    }
                    else
                    {
                        response = this.PostAPI(URL_API.QUANLYDENGHITHANHTOAN_INSERT, param);
                        if (response.Status == true)
                        {
                            resultData = JsonConvert.DeserializeObject<PostQuanLyDeNghiThanhToanRequest>(response.Data.ToString());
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
        public JsonResult Delete(List<Guid> listSelectedId)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYDENGHITHANHTOAN_DELETELIST, new { ids = listSelectedId }); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        [HttpPost]
        public JsonResult XetDuyet(PostQuanLyDeNghiThanhToanRequest param)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    //if (!string.IsNullOrEmpty(Json_ListSubTask))
                    //{
                    //    param.listchitiet = JsonConvert.DeserializeObject<List<PostDeNghiThanhToanChiTietRequest>>(Json_ListSubTask);
                    //}

                    ResponseData response = this.PostAPI(URL_API.QUANLYDENGHITHANHTOAN_XETDUYET, param);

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

        public IActionResult IndexPartialView()
        {
            ViewBag.IsPartialView = true;
            return PartialView("~/Views/DanhMuc/QuanLyDeNghiThanhToan/Index.cshtml", GetPhanQuyen());
        }

        public ActionResult CheckIsTraVe(POSTQuanLyDeNghiThanhToan_KiemTraTraVeRequest request)
        {
            ResponseData response = this.PostAPI(URL_API.QUANLYDENGHITHANHTOAN_CHECKISTRAVE, request);
            if (response == null || response.Data == null)
            {
                return Json(false);
            }
            var result = response.Data.ToString();
            return Json(result);
        }

        [HttpPost]
        public JsonResult GuiChoNguoiTiepTheo(GetByIdRequest param)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYDENGHITHANHTOAN_GUICHONGUOITIEPTHEO, param); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi gửi thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        public ActionResult GetAllComboboxForQuanLyChi(POSTGetAllThanhToanTamUngForComboboxRequest request)
        {
            ResponseData response = this.PostAPI(URL_API.QUANLYDENGHITHANHTOAN_GETALLCOMBOBOXFORQUANLYCHI, request);
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data == null ? "[]" : response.Data.ToString());
            return Json(result);
        }
    }
}
