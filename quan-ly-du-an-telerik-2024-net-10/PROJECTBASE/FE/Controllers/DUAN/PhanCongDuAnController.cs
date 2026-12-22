using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DUAN.HOSODUAN.Dtos;
using MODELS.DUAN.HOSODUAN.Requests;
using MODELS.DUAN.PHANCONGDUAN.Request;
using MODELS.DUAN.QUANLYDUAN.Dtos;
using MODELS.DUAN.QUANLYDUAN.Requests;
using MODELS.DUAN.QUANLYDUAN_BAOCAOHOANTHANHHOPDONG.Requests;
using MODELS.DUAN.QUANLYDUAN_BAOCAOKIEMTHU.Requests;
using MODELS.DUAN.QUANLYDUAN_BBKIEMPHANMEMNOIBOTRUOCKHICAIDAT.Requests;
using MODELS.DUAN.QUANLYDUAN_BIENBANBANGIAOMANGUON.Requests;
using MODELS.DUAN.QUANLYDUAN_BIENBANNGHIEMTHU.Requests;
using MODELS.DUAN.QUANLYDUAN_BIENBANNGHIEMTHUCAIDAT.Requests;
using MODELS.DUAN.QUANLYDUAN_BIENBANXACNHANHDSD.Requests;
using MODELS.DUAN.QUANLYDUAN_CVDENGHITRIENKHAIKIEMTHU.Requests;
using MODELS.DUAN.QUANLYDUAN_KEHOACHTRIENKHAITAPHUAN.Requests;
using MODELS.DUAN.QUANLYDUAN_KEHOACHVANHANHTHUNGHIEM.Requests;
using MODELS.DUAN.QUANLYDUAN_KEHOACHXAYDUNG.Requests;
using MODELS.DUAN.QUANLYDUAN_KICHBANVANHANHTHUNGHIEM.Requests;
using MODELS.DUAN.QUANLYDUAN_VATTUTHIETBIPHANMEM.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.DUAN
{
    public partial class PhanCongDuAnController : BaseController<PhanCongDuAnController>
    {
        public IActionResult Index()
        {
            var breadcrumbs = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Quản lý phân công dự án", Url = "#", IsActive = true  }
            };

            ViewData["Breadcrumbs"] = breadcrumbs;
            return View("~/Views/DuAn/PhanCongDuAn/Index.cshtml", GetPhanQuyen());
        }

        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, GetListPhanCongDuAnRequest param)
        {
            try
            {
                var result = new List<MODELQuanLyDuAn>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.DA_PHANCONGDUAN_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELQuanLyDuAn>>(dataResult.Data.ToString());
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

        public ActionResult ShowUpdatePopup(Guid id)
        {
            try
            {
                PostQuanLyDuAnRequest obj = new();

                ResponseData response = this.PostAPI(URL_API.DA_PHANCONGDUAN_GETBYPOST, new { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostQuanLyDuAnRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/DuAn/PhanCongDuAn/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        [HttpPost]
        public JsonResult Post([DataSourceRequest] DataSourceRequest dataSourceRequest, PostPhanCongDuAnRequest param)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    ResponseData response = this.PostAPI(URL_API.DA_PHANCONGDUAN_UPDATE, param);

                    if (!response.Status)
                    {
                        return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
                    }
                }
                else
                {
                    return Json(new { IsSuccess = false, Message = CommonFunc.GetModelState(this.ModelState), Data = "" });
                }
                return Json(new { IsSuccess = true });
            }
            catch (Exception ex)
            {
                string message = "Lỗi cập nhật thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

// Bản đồ vị trí theo địa chỉ chủ đầu tư (dùng chung dữ liệu với Quản lý dự án)
        public IActionResult BanDoChuDauTu()
        {
            ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_BANDOCHUDAUTU, new GetAllRequest());
            return Json(new { IsSuccess = response.Status, response.Message, Data = response.Status && response.Data != null ? JsonConvert.DeserializeObject<List<MODELS.DUAN.QUANLYDUAN.Dtos.MODELChuDauTuBanDo>>(response.Data.ToString()) : null });
        }

        [HttpPost]
        public IActionResult LuuToaDoChuDauTu([FromBody] MODELS.DUAN.QUANLYDUAN.Dtos.LuuToaDoChuDauTuRequest param)
        {
            ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_LUUTOADOCHUDAUTU, param);
            return Json(new { IsSuccess = response.Status, Message = response.Status ? response.Data?.ToString() : response.Message });
        }

        // [04/12] Đọc danh sách từ API: chỉ nhận mảng; lỗi / dữ liệu khác → rỗng (trước đây API giờ công trả lỗi làm cả màn Phân công dự án báo 500)
        private static List<T> DocDs<T>(ResponseData r)
        {
            try
            {
                var s = r != null && r.Status ? r.Data?.ToString() : null;
                if (string.IsNullOrWhiteSpace(s) || !s.TrimStart().StartsWith("[")) return new List<T>();
                return JsonConvert.DeserializeObject<List<T>>(s) ?? new List<T>();
            }
            catch { return new List<T>(); }
        }

        public IActionResult ProjectPartialView(Guid? id)
        {
            ViewBag.GiaiDoanId = id ?? Guid.Empty;

            ResponseData responseVTCV = this.PostAPI(URL_API.LOAICONGVIEC_GETALLFORCOMBOBOX, new GetAllRequest());
            ViewBag.columnsVitricongviec = DocDs<MODELCombobox>(responseVTCV);

            var responseGiocongvtvl = this.PostAPI(URL_API.QUANLYDUAN_GETGIOCONGTHEOVITRIVIECLAM, new PostGioCongDuAnRequest());
            ViewBag.listGioCongTheoVitriCongviec = DocDs<MODELGetGioCongDuAn>(responseGiocongvtvl);   // [04/12] API lỗi / không trả mảng → danh sách trống, trang vẫn mở

            return PartialView("~/Views/DuAn/PhanCongDuAn/ProjectPartialView.cshtml", GetPhanQuyen());
        }


    }
}
