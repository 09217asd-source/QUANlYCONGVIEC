using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DUAN.QUANLYCONGVIEC.Dtos;
using MODELS.DUAN.QUANLYCONGVIEC.Requests;
using MODELS.DUAN.QUANLYDUAN.Dtos;
using MODELS.DUAN.TRANGTHAICONGVIEC.Dtos;
using MODELS.DUAN.TRANGTHAICONGVIEC.Request;
using MODELS.HETHONG;
using MODELS.HETHONG.TAIKHOAN.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.DUAN
{
    public class TrangThaiCongViecController : BaseController<TrangThaiCongViecController>
    {
        private readonly IHttpContextAccessor _contextAccessor;

        public TrangThaiCongViecController(IHttpContextAccessor contextAccessor)
        {
            _contextAccessor = contextAccessor;
        }

        public IActionResult Index(Guid? duAnId = null, Guid? congViecId = null)
        {

            var breadcrumbs = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },

                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trạng thái công việc", Url = "#", IsActive = true  }

            };

            ViewData["Breadcrumbs"] = breadcrumbs;



            var tabs = new List<MODELS.HETHONG.TAB.Tab>
            {
                new MODELS.HETHONG.TAB.Tab { Id = "TrangThaiCongViecIndexTab", Name = "Trạng thái công việc", ControllerName = "TrangThaiCongViec" ,ActionName="IndexTab"},
                new MODELS.HETHONG.TAB.Tab { Id = "ThongKeKetQuaCongViecIndexTabT", Name = "Kết quả Tuần", ControllerName = "ThongKeKetQuaCongViec" ,ActionName="IndexTabT" },
                new MODELS.HETHONG.TAB.Tab { Id = "ThongKeKetQuaCongViecIndexTab", Name = "Kết quả tháng", ControllerName = "ThongKeKetQuaCongViec" ,ActionName="IndexTab" },
                new MODELS.HETHONG.TAB.Tab { Id = "ThongKeKetQuaCongViecIndexTabY", Name = "Kết quả năm", ControllerName = "ThongKeKetQuaCongViec" ,ActionName="IndexTabY" },


            };

            ViewData["tabs"] = tabs;
            GetPhanQuyen();

            var result = new MODELCheckPhanQuyen();
            var temp = new GetListPagingRequest();
            ResponseData response = this.PostAPI(URL_API.TRANGTHAICONGVIEC_CHECKROLE, temp);
            if (response.Status)
            {
                result = JsonConvert.DeserializeObject<MODELCheckPhanQuyen>(response.Data.ToString());
            }
            var user = _contextAccessor.HttpContext.User.Identity.Name;
            ResponseData response1 = this.PostAPI(URL_API.TAIKHOAN_GETBYUSERNAME, new GetByUserNameRequest { UserName = user });
            MODELTaiKhoan result1 = new();
            if (response1.Status)
            {
                result1 = JsonConvert.DeserializeObject<MODELTaiKhoan>(response1.Data.ToString());
            }
            if (result1.VaiTroId != Guid.Parse("F8ED5B61-4E04-4AE5-B84D-B21C42D4F7B3")) // Quản trị
            {
                ViewBag.UserId = result1.Id;
            }
            else
            {
                ViewBag.UserId = "";
            }



            ViewBag.DuAnId = duAnId;
            ViewBag.CongViecId = congViecId;






            ///
            ResponseData responseUser = this.PostAPI(URL_API.TAIKHOAN_GETBYUSERNAME, new GetByUserNameRequest { UserName = user });
            MODELTaiKhoan tk = new MODELTaiKhoan();
            if (responseUser.Status)
            {
                tk = JsonConvert.DeserializeObject<MODELTaiKhoan>(responseUser.Data.ToString());
            }


            ResponseData responseTP = this.PostAPI(URL_API.TAIKHOAN_ISTRUONGPHONG, new GetAllRequest());

            ViewBag.IsTruongPhong = responseTP.Data;
            ViewBag.UserId = tk?.Id;
            ViewBag.UserName = user;
            ViewBag.IsCEO = CeoHoacCo("qlcv_giaoviectoancongtycontroller");   // 12/12/2026 P1-1
            //return View("~/Views/DuAn/TrangThaiCongViec/Index.cshtml", result);
            //return View("~/Views/DuAn/TrangThaiCongViec/Index.cshtml", GetPhanQuyen());
            return View("~/Views/DuAn/QuanLyCongViecPro/Index.cshtml", GetPhanQuyen());
        }
        public ActionResult PopupCongViec(Guid id)
        {
            try
            {
                MODELQuanLyDuAn obj = new();

                if (id != null)
                {
                    ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GETBYID, new { Id = id });

                    if (response.Status)
                    {
                        obj = JsonConvert.DeserializeObject<MODELQuanLyDuAn>(response.Data.ToString());
                    }
                }

                return PartialView("~/Views/DuAn/TrangThaiCongViec/PopupCongViec.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }
        public IActionResult GetTaskDuAn([DataSourceRequest] DataSourceRequest request, GetByIdRequest param)
        {
            try
            {
                var result = new List<MODELCongViecDuAn>();
                param ??= new GetByIdRequest();

                ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GETLIST_CONGVIEC_DUAN_FROM_BUOC, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    result = JsonConvert.DeserializeObject<List<MODELCongViecDuAn>>(response.Data.ToString());
                    dataSourceResult = result.ToDataSourceResult(request);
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
        public ActionResult GetTaskStatusesDuAn([DataSourceRequest] DataSourceRequest request, GetByIdRequest param)
        {
            try
            {
                var result = new List<MODELTrangThaiBuoc>();
                ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GETLIST_BUOC, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    result = JsonConvert.DeserializeObject<List<MODELTrangThaiBuoc>>(response.Data.ToString());
                    dataSourceResult = result.ToDataSourceResult(request);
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
        public IActionResult GetTask([DataSourceRequest] DataSourceRequest request, PostTrangThaiCongViecGetListPagingRequest param)
        {
            try
            {
                var result = new List<MODELCongViec>();
                param ??= new PostTrangThaiCongViecGetListPagingRequest();


                param.TextSearch = param.TextSearch?.Trim() ?? string.Empty;



                ResponseData response = this.PostAPI(URL_API.TRANGTHAICONGVIEC_GETLISTCONGVIEC, param);
                if (response == null || response.Data == null)
                {
                    return Json(new List<MODELCongViec>()); // hoặc Json(null)
                }

                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELCongViec>>(dataResult.Data.ToString());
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
        public ActionResult GetTaskStatuses([DataSourceRequest] DataSourceRequest request, PostTrangThaiCongViecGetListPagingRequest param)
        {
            try
            {
                var result = new List<MODELTrangThaiCongViec>();
                ResponseData response = this.PostAPI(URL_API.TRANGTHAICONGVIEC_GETLISTTRANGTHAICONGVIEC, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    result = JsonConvert.DeserializeObject<List<MODELTrangThaiCongViec>>(response.Data.ToString());
                    dataSourceResult = result.ToDataSourceResult(request);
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
        [HttpPost]
        public JsonResult UpdateCongViec(PostCongViecByTrangThaiRequest request)
        {
            try
            {
                if (request != null && ModelState.IsValid)
                {
                    ResponseData response;
                    response = this.PostAPI(URL_API.TRANGTHAICONGVIEC_UPDATECONGVIEC, request);
                    if (!response.Status)
                    {
                        return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
                    }
                }
                else
                {
                    return Json(new { IsSuccess = false, Message = CommonFunc.GetModelState(this.ModelState), Data = "" });
                }
                return Json(new { IsSuccess = true, Message = "", Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi cập nhật thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }
        [HttpPost]
        public JsonResult UpdateTask(PostTrangThaiCongViecRequest request)
        {
            try
            {
                if (request != null && ModelState.IsValid)
                {
                    ResponseData response;
                    response = this.PostAPI(URL_API.TRANGTHAICONGVIEC_UPDATETRANGTHAICONGVIEC, request);
                    if (!response.Status)
                    {
                        return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
                    }
                }
                else
                {
                    return Json(new { IsSuccess = false, Message = CommonFunc.GetModelState(this.ModelState), Data = "" });
                }
                return Json(new { IsSuccess = true, Message = "", Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi cập nhật thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }
        public IActionResult GetById(Guid Id)
        {
            try
            {
                var result = new MODELQuanLyCongViec();
                ResponseData response = this.PostAPI(URL_API.TRANGTHAICONGVIEC_GETBYID, new { Id = Id });
                if (response.Status)
                {
                    result = JsonConvert.DeserializeObject<MODELQuanLyCongViec>(response.Data.ToString());
                }
                else
                {
                    throw new Exception(response.Message);
                }

                return PartialView("~/Views/DuAn/TrangThaiCongViec/PartialTrangThaiCongViecChiTiet.cshtml", result);
            }
            catch (Exception ex)
            {
                return Json("Lỗi công việc theo id");

            }
        }

        #region  TabDuAn
        public ActionResult TabDuAn()
        {
            var result = new MODELCheckPhanQuyen();
            var temp = new GetListPagingRequest();
            ResponseData response = this.PostAPI(URL_API.TRANGTHAICONGVIEC_CHECKROLE, temp);
            if (response.Status)
            {
                result = JsonConvert.DeserializeObject<MODELCheckPhanQuyen>(response.Data.ToString());
            }
            var user = _contextAccessor.HttpContext.User.Identity.Name;
            ResponseData response1 = this.PostAPI(URL_API.TAIKHOAN_GETBYUSERNAME, new GetByUserNameRequest { UserName = user });
            MODELTaiKhoan result1 = new();
            if (response1.Status)
            {
                result1 = JsonConvert.DeserializeObject<MODELTaiKhoan>(response1.Data.ToString());
            }
            if (result1.VaiTroId != Guid.Parse("F8ED5B61-4E04-4AE5-B84D-B21C42D4F7B3")) // Quản trị
            {
                ViewBag.UserId = result1.Id;
            }
            else
            {
                ViewBag.UserId = "";
            }
            return PartialView("~/Views/DuAn/TrangThaiCongViec/TabDuAn.cshtml", result);
        }
        #endregion
        #region  TabTrangThai
        public ActionResult TabTrangThai()
        {
            var result = new MODELCheckPhanQuyen();
            var temp = new GetListPagingRequest();
            ResponseData response = this.PostAPI(URL_API.TRANGTHAICONGVIEC_CHECKROLE, temp);
            if (response.Status)
            {
                result = JsonConvert.DeserializeObject<MODELCheckPhanQuyen>(response.Data.ToString());
            }
            var user = _contextAccessor.HttpContext.User.Identity.Name;
            ResponseData response1 = this.PostAPI(URL_API.TAIKHOAN_GETBYUSERNAME, new GetByUserNameRequest { UserName = user });
            MODELTaiKhoan result1 = new();
            if (response1.Status)
            {
                result1 = JsonConvert.DeserializeObject<MODELTaiKhoan>(response1.Data.ToString());
            }
            if (result1.VaiTroId != Guid.Parse("F8ED5B61-4E04-4AE5-B84D-B21C42D4F7B3")) // Quản trị
            {
                ViewBag.UserId = result1.Id;
            }
            else
            {
                ViewBag.UserId = "";
            }
            return PartialView("~/Views/DuAn/TrangThaiCongViec/TabTrangThai.cshtml", result);
        }
        #endregion
        #region  TabBaoCao
        public ActionResult TabBaoCao()
        {
            var user = _contextAccessor.HttpContext.User.Identity.Name;
            ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GETBYUSERNAME, new GetByUserNameRequest { UserName = user });
            MODELTaiKhoan result = new();
            if (response.Status)
            {
                result = JsonConvert.DeserializeObject<MODELTaiKhoan>(response.Data.ToString());
            }
            if (result.VaiTroId != Guid.Parse("F8ED5B61-4E04-4AE5-B84D-B21C42D4F7B3")) // Quản trị
            {
                ViewBag.UserId = result.Id;
                ViewBag.PhongBanId = result.PhongBanId;
            }
            else
            {
                ViewBag.UserId = "";
                ViewBag.PhongBanId = "";
            }
            ViewBag.userme = result.Id;



            return PartialView("~/Views/DuAn/TrangThaiCongViec/TabBaoCao.cshtml", GetPhanQuyen());
        }
        [HttpPost]
        public IActionResult GetListTabBaoCao([DataSourceRequest] DataSourceRequest request, GetListQuanLyCongViecRequest param)
        {
            try
            {
                // ====== map param theo request ======
                param.PageIndex = (request.Page <= 0 ? 0 : request.Page - 1);
                param.RowPerPage = (request.PageSize <= 0 ? 20 : request.PageSize);

                param.TextSearch = (param.TextSearch ?? string.Empty).Trim();
                param.ChuDauTu = (param.ChuDauTu ?? string.Empty).Trim();

                // ====== call API ======
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_GETLISTBAOCAO, param);

                if (response?.Data == null)
                {
                    return Json(new DataSourceResult { Errors = "Refesh F5" });
                }

                if (!response.Status)
                {
                    return Json(new DataSourceResult { Errors = response.Message ?? "Lỗi tải danh sách" });
                }

                // ====== parse API response ======
                var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                var rows = JsonConvert.DeserializeObject<List<MODELBaoCaoDto>>(dataResult.Data.ToString(), new JsonSerializerSettings { NullValueHandling = NullValueHandling.Ignore })
                           ?? new List<MODELBaoCaoDto>();

                // =========================================================
                // QUAN TRỌNG:
                // - Khi Grid có Group, ToDataSourceResult sẽ tạo cấu trúc Group (có items).
                // - KHÔNG được gán Data = rows (sẽ phá group => items undefined => lỗi length).
                // - Đồng thời tránh "double paging" (API đã paging rồi).
                // =========================================================
                var reqNoPaging = new DataSourceRequest
                {
                    Page = 1,
                    PageSize = Math.Max(1, rows.Count), // để không bị chia trang lần 2
                    Sorts = request.Sorts,
                    Groups = request.Groups,
                    Filters = request.Filters,
                    Aggregates = request.Aggregates
                };

                var ds = rows.ToDataSourceResult(reqNoPaging);
                ds.Total = dataResult.TotalRow;

                return Json(ds);
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult
                {
                    Errors = "Lỗi tải danh sách: " + ex.Message
                });
            }
        }
        [HttpPost]
        public IActionResult GetListTabBaoCaoChiTiet([DataSourceRequest] DataSourceRequest request, GetListQuanLyCongViecRequest param)
        {
            try
            {
                // ====== map param theo request ======
                param.PageIndex = (request.Page <= 0 ? 0 : request.Page - 1);
                param.RowPerPage = (request.PageSize <= 0 ? 20 : request.PageSize);

                param.TextSearch = (param.TextSearch ?? string.Empty).Trim();
                param.ChuDauTu = (param.ChuDauTu ?? string.Empty).Trim();

                // ====== call API ======
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_GETLISTBAOCAOCHITIET, param);

                if (response?.Data == null)
                {
                    return Json(new DataSourceResult { Errors = "Refesh F5" });
                }

                if (!response.Status)
                {
                    return Json(new DataSourceResult { Errors = response.Message ?? "Lỗi tải danh sách" });
                }

                // ====== parse API response ======
                var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                var rows = JsonConvert.DeserializeObject<List<MODELBaoCaoDto>>(dataResult.Data.ToString(), new JsonSerializerSettings { NullValueHandling = NullValueHandling.Ignore })
                           ?? new List<MODELBaoCaoDto>();

                // =========================================================
                // QUAN TRỌNG:
                // - Khi Grid có Group, ToDataSourceResult sẽ tạo cấu trúc Group (có items).
                // - KHÔNG được gán Data = rows (sẽ phá group => items undefined => lỗi length).
                // - Đồng thời tránh "double paging" (API đã paging rồi).
                // =========================================================
                var reqNoPaging = new DataSourceRequest
                {
                    Page = 1,
                    PageSize = Math.Max(1, rows.Count), // để không bị chia trang lần 2
                    Sorts = request.Sorts,
                    Groups = request.Groups,
                    Filters = request.Filters,
                    Aggregates = request.Aggregates
                };

                var ds = rows.ToDataSourceResult(reqNoPaging);
                ds.Total = dataResult.TotalRow;

                return Json(ds);
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult
                {
                    Errors = "Lỗi tải danh sách: " + ex.Message
                });
            }
        }

        #endregion
        #region  TabToDay
        public ActionResult TabToDay()
        {
            var user = _contextAccessor.HttpContext.User.Identity.Name;
            ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GETTIMELINEGROUPNGAYALLDETAIL, new GetAllRequest());
            List<MODELTimelineGroupNgayDto> result = new List<MODELTimelineGroupNgayDto>();
            if (response.Status)
            {
                result = JsonConvert.DeserializeObject<List<MODELTimelineGroupNgayDto>>(response.Data.ToString());
            }


            var HostBE = FE.Helpers.Common.CauHinh("BEFileUrl");



            ResponseData response1 = this.PostAPI(URL_API.TAIKHOAN_GETINFOUSER, new GetByUserNameRequest { UserName = user });
            MODELTaiKhoan model = new MODELTaiKhoan();
            if (response1.Status)
            {
                model = JsonConvert.DeserializeObject<MODELTaiKhoan>(response1.Data.ToString());

            }
            ViewBag.UserInfo = model;

            return PartialView("~/Views/DuAn/TrangThaiCongViec/TabToDay.cshtml", result);
        }
        #endregion
    }
}
