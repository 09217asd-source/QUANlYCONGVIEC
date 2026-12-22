using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.NGHIEPVU.NHOMQUANLYNHANSU.CHAMCONG.Dtos;
using MODELS.NGHIEPVU.NHOMQUANLYNHANSU.CHAMCONG.Requests;
using Newtonsoft.Json;
namespace FE.Controllers.NGHIEPVU.NHOMQUANLYNHANSU.CHAMCONG
{
    public partial class QuanLyChamCongController : BaseController<QuanLyChamCongController>
    {
        public IActionResult Index()
        {
            ViewBag.User = GetUser();
            return View("~/Views/NghiepVu/NhomQuanLyNhanSu/QuanLyChamCong/Index.cshtml", GetPhanQuyen());
        }
        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, GetListChamCongRequest param)
        {
            try
            {
                if (!ModelState.IsValid)
                    return Json(new DataSourceResult { Errors = "Bộ lọc không hợp lệ." });

                param.PageIndex = Math.Max(0, request.Page - 1);
                param.RowPerPage = request.PageSize >= 1 && request.PageSize <= 5000 ? request.PageSize : 50;
                param.TextSearch = (param.TextSearch ?? string.Empty).Trim();
                // DonViId/PhongBanId được bind vào request gửi BE, BE kiểm tra quyền và truyền SP.
                ResponseData response = this.PostAPI(URL_API.QUANLYCHAMCONGCHAMCONG_GETLIST, param);
                if (!response.Status)
                    throw new Exception(response.Message);

                var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                var result = JsonConvert.DeserializeObject<List<MODELChamCongGetListPaging>>(dataResult.Data.ToString());
                // SQL đã phân trang; không áp dụng ToDataSourceResult lần thứ hai.
                return Json(new DataSourceResult { Data = result, Total = dataResult.TotalRow });
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult { Errors = "Lỗi tải danh sách: " + ex.Message });
            }
        }

        public IActionResult GetList_LichSu([DataSourceRequest] DataSourceRequest request, GetListChamCongRequest param)
        {
            try
            {
                if (param.PageIndex == 0)
                {
                    param.PageIndex = 1;
                }
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();
                ResponseData response = this.PostAPI(URL_API.QUANLYCHAMCONGCHAMCONG_GETLIST_LICHSU, param);
                DataSourceResult dataSourceResult = new DataSourceResult();
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    var result = JsonConvert.DeserializeObject<List<MODELChamCongGetListPaging>>(dataResult.Data.ToString());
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
        public IActionResult ShowInsertPopup()
        {
            ViewBag.User = GetUser(); //LẤY THÔNG TIN USER ĐANG ĐĂNG NHẬP
            try
            {
                PostChamCongRequest obj = new PostChamCongRequest();
                ResponseData response = this.PostAPI(URL_API.CHAMCONG_GETBYPOST, new GetByIdRequest { Id = Guid.Empty });
                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostChamCongRequest>(response.Data.ToString());
                }
                ViewBag.NguoiTao = true;
                return PartialView("~/Views/NghiepVu/NhomQuanLyNhanSu/QuanLyChamCong/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }
        public IActionResult ShowUpdatePopup(Guid id)
        {
            ViewBag.User = GetUser(); //LẤY THÔNG TIN USER ĐANG ĐĂNG NHẬP
            try
            {
                PostChamCongRequest obj = new PostChamCongRequest();
                ResponseData response = this.PostAPI(URL_API.CHAMCONG_GETBYPOST, new GetByIdRequest { Id = id });
                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostChamCongRequest>(response.Data.ToString());
                }
                ViewBag.NguoiTao = obj.NguoiTaoThongTin;
                return PartialView("~/Views/NghiepVu/NhomQuanLyNhanSu/QuanLyChamCong/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }
        public IActionResult ShowViewPopup(Guid id)
        {
            ViewBag.User = GetUser(); //LẤY THÔNG TIN USER ĐANG ĐĂNG NHẬP
            try
            {
                PostChamCongRequest obj = new PostChamCongRequest();
                ResponseData response = this.PostAPI(URL_API.CHAMCONG_GETBYPOST, new GetByIdRequest { Id = id });
                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostChamCongRequest>(response.Data.ToString());
                }
                return PartialView("~/Views/NghiepVu/NhomQuanLyNhanSu/QuanLyChamCong/PopupView.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }
        [HttpPost]
        public JsonResult Post(PostChamCongRequest param)
        {
            try
            {
                ResponseData response;
                var response_Model = new MODELChamCong(); //model trả về từ api
                if (param != null && ModelState.IsValid)
                {
                    if (param.IsEdit)
                    {
                        response = this.PostAPI(URL_API.CHAMCONG_UPDATE, param);
                    }
                    else
                    {
                        response = this.PostAPI(URL_API.CHAMCONG_INSERT, param);
                    }
                    if (!response.Status)
                    {
                        return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
                    }
                    if (response.Data != null)
                    {
                        response_Model = JsonConvert.DeserializeObject<MODELChamCong>(response.Data.ToString());
                    }
                }
                else
                {
                    return Json(new { IsSuccess = false, Message = CommonFunc.GetModelState(this.ModelState), Data = "" });
                }
                return Json(new { IsSuccess = true, Message = "", Data = response_Model });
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
                ResponseData response = this.PostAPI(URL_API.CHAMCONG_DELETELIST, new { ids = listSelectedId });
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }
    }
}

//using FE.Constants;
//using FE.Models;
//using Kendo.Mvc.Extensions;
//using Kendo.Mvc.UI;
//using Microsoft.AspNetCore.Mvc;
//using MODELS;
//using MODELS.BASE;
//using MODELS.COMMON;
//using MODELS.NGHIEPVU.NHOMQUANLYNHANSU.CHAMCONG.Dtos;
//using MODELS.NGHIEPVU.NHOMQUANLYNHANSU.CHAMCONG.Requests;
//using Newtonsoft.Json;

//namespace FE.Controllers.NGHIEPVU.NHOMQUANLYNHANSU.CHAMCONG
//{
//    public class QuanLyChamCongController : BaseController<QuanLyChamCongController>
//    {
//        public IActionResult Index()
//        {
//            ViewBag.User = GetUser();
//            return View("~/Views/NghiepVu/NhomQuanLyNhanSu/QuanLyChamCong/Index.cshtml", GetPhanQuyen());
//        }

//        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, GetListChamCongRequest param)
//        {
//            try
//            {
//                if (param.PageIndex == 0)
//                {
//                    param.PageIndex = 1;
//                }
//                param.PageIndex = request.Page - 1;
//                param.RowPerPage = request.PageSize;
//                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();

//                ResponseData response = this.PostAPI(URL_API.QUANLYCHAMCONGCHAMCONG_GETLIST, param);

//                DataSourceResult dataSourceResult = new DataSourceResult();
//                if (response.Status)
//                {
//                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
//                    var result = JsonConvert.DeserializeObject<List<MODELChamCongGetListPaging>>(dataResult.Data.ToString());
//                    dataSourceResult = result.ToDataSourceResult(request);
//                    dataSourceResult.Total = dataResult.TotalRow;
//                    dataSourceResult.Data = result;
//                }
//                else
//                {
//                    throw new Exception(response.Message);
//                }

//                return Json(dataSourceResult);
//            }
//            catch (Exception ex)
//            {
//                return Json(new DataSourceResult
//                {
//                    Errors = "Lỗi tải danh sách: " + ex.Message
//                });
//            }
//        }
//        public IActionResult GetList_LichSu([DataSourceRequest] DataSourceRequest request, GetListChamCongRequest param)
//        {
//            try
//            {
//                if (param.PageIndex == 0)
//                {
//                    param.PageIndex = 1;
//                }
//                param.PageIndex = request.Page - 1;
//                param.RowPerPage = request.PageSize;
//                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();

//                ResponseData response = this.PostAPI(URL_API.QUANLYCHAMCONGCHAMCONG_GETLIST_LICHSU, param);

//                DataSourceResult dataSourceResult = new DataSourceResult();
//                if (response.Status)
//                {
//                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
//                    var result = JsonConvert.DeserializeObject<List<MODELChamCongGetListPaging>>(dataResult.Data.ToString());
//                    dataSourceResult = result.ToDataSourceResult(request);
//                    dataSourceResult.Total = dataResult.TotalRow;
//                    dataSourceResult.Data = result;
//                }
//                else
//                {
//                    throw new Exception(response.Message);
//                }

//                return Json(dataSourceResult);
//            }
//            catch (Exception ex)
//            {
//                return Json(new DataSourceResult
//                {
//                    Errors = "Lỗi tải danh sách: " + ex.Message
//                });
//            }
//        }
//        public IActionResult ShowInsertPopup()
//        {
//            ViewBag.User = GetUser(); //LẤY THÔNG TIN USER ĐANG ĐĂNG NHẬP
//            try
//            {
//                PostChamCongRequest obj = new PostChamCongRequest();

//                ResponseData response = this.PostAPI(URL_API.CHAMCONG_GETBYPOST, new GetByIdRequest { Id = Guid.Empty });

//                if (response.Status)
//                {
//                    obj = JsonConvert.DeserializeObject<PostChamCongRequest>(response.Data.ToString());
//                }
//                ViewBag.NguoiTao = true;
//                return PartialView("~/Views/NghiepVu/NhomQuanLyNhanSu/QuanLyChamCong/PopupDetail.cshtml", obj);
//            }
//            catch (Exception ex)
//            {
//                ViewBag.ErrorMessage = ex.Message;
//                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
//            }
//        }

//        public IActionResult ShowUpdatePopup(Guid id)
//        {
//            ViewBag.User = GetUser(); //LẤY THÔNG TIN USER ĐANG ĐĂNG NHẬP
//            try
//            {
//                PostChamCongRequest obj = new PostChamCongRequest();

//                ResponseData response = this.PostAPI(URL_API.CHAMCONG_GETBYPOST, new GetByIdRequest { Id = id });

//                if (response.Status)
//                {
//                    obj = JsonConvert.DeserializeObject<PostChamCongRequest>(response.Data.ToString());
//                }
//                ViewBag.NguoiTao = obj.NguoiTaoThongTin;
//                return PartialView("~/Views/NghiepVu/NhomQuanLyNhanSu/QuanLyChamCong/PopupDetail.cshtml", obj);
//            }
//            catch (Exception ex)
//            {
//                ViewBag.ErrorMessage = ex.Message;
//                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
//            }
//        }

//        public IActionResult ShowViewPopup(Guid id)
//        {
//            ViewBag.User = GetUser(); //LẤY THÔNG TIN USER ĐANG ĐĂNG NHẬP
//            try
//            {
//                PostChamCongRequest obj = new PostChamCongRequest();

//                ResponseData response = this.PostAPI(URL_API.CHAMCONG_GETBYPOST, new GetByIdRequest { Id = id });

//                if (response.Status)
//                {
//                    obj = JsonConvert.DeserializeObject<PostChamCongRequest>(response.Data.ToString());
//                }

//                return PartialView("~/Views/NghiepVu/NhomQuanLyNhanSu/QuanLyChamCong/PopupView.cshtml", obj);
//            }
//            catch (Exception ex)
//            {
//                ViewBag.ErrorMessage = ex.Message;
//                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
//            }
//        }

//        [HttpPost]
//        public JsonResult Post(PostChamCongRequest param)
//        {
//            try
//            {
//                ResponseData response;
//                var response_Model = new MODELChamCong(); //model trả về từ api
//                if (param != null && ModelState.IsValid)
//                {
//                    if (param.IsEdit)
//                    {
//                        response = this.PostAPI(URL_API.CHAMCONG_UPDATE, param);
//                    }
//                    else
//                    {
//                        response = this.PostAPI(URL_API.CHAMCONG_INSERT, param);
//                    }

//                    if (!response.Status)
//                    {
//                        return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
//                    }

//                    if (response.Data != null)
//                    {
//                        response_Model = JsonConvert.DeserializeObject<MODELChamCong>(response.Data.ToString());
//                    }
//                }
//                else
//                {
//                    return Json(new { IsSuccess = false, Message = CommonFunc.GetModelState(this.ModelState), Data = "" });
//                }
//                return Json(new { IsSuccess = true, Message = "", Data = response_Model });
//            }
//            catch (Exception ex)
//            {
//                string message = "Lỗi cập nhật thông tin: " + ex.Message;
//                return Json(new { IsSuccess = false, Message = message, Data = "" });
//            }
//        }

//        [HttpPost]
//        public JsonResult Delete(List<Guid> listSelectedId)
//        {
//            try
//            {
//                ResponseData response = this.PostAPI(URL_API.CHAMCONG_DELETELIST, new { ids = listSelectedId });
//                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
//            }
//            catch (Exception ex)
//            {
//                string message = "Lỗi xóa thông tin: " + ex.Message;
//                return Json(new { IsSuccess = false, Message = message, Data = "" });
//            }
//        }
//    }
//}
