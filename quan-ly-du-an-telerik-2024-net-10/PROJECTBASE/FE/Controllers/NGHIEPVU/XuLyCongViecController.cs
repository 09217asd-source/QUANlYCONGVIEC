using FE.Constants;
using FE.Helpers;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.DANHMUC.QUANLYDENGHITHANHTOAN.Dtos;
using MODELS.DANHMUC.QUANLYTAMUNG.Dtos;
using MODELS.DANHMUC.QUANLYTHANHTOANTAMUNG.Dtos;
using MODELS.DUAN.QUANLYCONGVIEC.Dtos;
using MODELS.HETHONG;
using MODELS.HETHONG.TAIKHOAN.Requests;
using MODELS.NGHIEPVU.XULYCONGVIEC.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.NGHIEPVU
{
    public partial class XuLyCongViecController : BaseController<XuLyCongViecController>
    {
        ICacheService _cacheService;

        public XuLyCongViecController()
        {
            _cacheService = new InMemoryCache();
        }

        // 01/12/2026 — "Xử lý công việc" = màn XỬ LÝ (hộp "Việc của tôi" kiểu Base Wework / AMIS / 1Office / ClickUp My Work / Jira),
        // không còn là bảng thống kê. Bảng thống kê cũ (dùng chung với Trang chủ) chuyển sang XuLyCongViec/ThongKe.
        public IActionResult Index()
        {
            try
            {
                string cacheInfo = InfoHienHanh(_cacheService.Get<string>(User.Identity.Name + "_info"));   // 06/12: làm thay → người được làm thay
                MODELTaiKhoan? tk = string.IsNullOrEmpty(cacheInfo) ? null : JsonConvert.DeserializeObject<MODELTaiKhoan>(cacheInfo);
                if (tk == null || tk.Id == Guid.Empty)
                {
                    ResponseData r = this.PostAPI(URL_API.TAIKHOAN_GETBYUSERNAME, new GetByUserNameRequest { UserName = User.Identity?.Name });
                    if (r.Status && r.Data != null) tk = JsonConvert.DeserializeObject<MODELTaiKhoan>(r.Data.ToString());
                }
                ViewBag.UserId = tk?.Id ?? Guid.Empty;
                ViewBag.HoTen = tk == null ? User.Identity?.Name : ((tk.HoLot + " " + tk.Ten).Trim());
                GetPhanQuyen();
                return View("~/Views/NghiepVu/XuLyCongViec/XuLy.cshtml");
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        // 04/12/2026 — Tab «Việc hôm nay» trên Trang chủ (phục hồi Index-bk.cshtml thành partial nạp lười khi bấm tab).
        // phan=taichinh (Tạm ứng · Thanh toán tạm ứng · Đề nghị thanh toán) | nhansu (Nghỉ phép · Làm việc tại nhà) → lưới bản bk của tab con tương ứng.
        [HttpGet]
        public IActionResult ViecHomNay(string phan)
        {
            try
            {
                if (phan == "taichinh" || phan == "nhansu")
                {
                    ViewBag.Phan = phan;
                    return PartialView("~/Views/NghiepVu/XuLyCongViec/_DeNghiChoXuLy.cshtml");
                }
                string cacheInfo = InfoHienHanh(_cacheService.Get<string>(User.Identity.Name + "_info"));   // 06/12: làm thay → người được làm thay
                MODELTaiKhoan? tk = string.IsNullOrEmpty(cacheInfo) ? null : JsonConvert.DeserializeObject<MODELTaiKhoan>(cacheInfo);
                if (tk == null || tk.Id == Guid.Empty)
                {
                    ResponseData r = this.PostAPI(URL_API.TAIKHOAN_GETBYUSERNAME, new GetByUserNameRequest { UserName = User.Identity?.Name });
                    if (r.Status && r.Data != null) tk = JsonConvert.DeserializeObject<MODELTaiKhoan>(r.Data.ToString());
                }
                ViewBag.UserId = tk?.Id ?? Guid.Empty;
                return PartialView("~/Views/NghiepVu/XuLyCongViec/_ViecHomNay.cshtml");
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        // 04/12/2026 — Đề nghị chờ xử lý (Tạm ứng / Thanh toán / Nghỉ phép / WFH của bản bk) nằm trong tab «Việc hôm nay» của Trang chủ;
        // giữ đường dẫn cũ, chuyển thẳng về tab con. Dữ liệu: GetListTamUng · GetListThanhToanTamUng · GetListDeNghiThanhToan (dưới) + nghiphep / lamviectainha GetList.
        public IActionResult DeNghi(string muc) => Redirect("/Home/Index?tab=viec&muc=" + (muc == "nhansu" ? "nhansu" : "taichinh"));

        // Bảng thống kê cũ (trước 01/12/2026 là trang Xử lý công việc)
        public IActionResult ThongKe()
        {
            try
            {
                // Tối ưu (30/11/2026): KHÔNG chờ bảng nhắc việc (4 thủ tục + ~600 dòng) mới mở trang — mở ngay với khung trống,
                // phần nhắc việc/lãnh đạo tự lấy sau qua /Home/BangTin (ViewBag.BangTinSau, cùng cơ chế Trang chủ).
                string cacheInfo = InfoHienHanh(_cacheService.Get<string>(User.Identity.Name + "_info"));   // 06/12: làm thay → người được làm thay
                var userId = Guid.Empty;
                if (!string.IsNullOrEmpty(cacheInfo))
                {
                    var taiKhoan = JsonConvert.DeserializeObject<MODELTaiKhoan>(cacheInfo);
                    userId = taiKhoan.Id;
                }
                ViewBag.UserId = userId;
                var data = new ReminderAdvancedDashboardVm { IsLeader = CeoHoacCo("xulycongviec_goclanhdaocontroller") };   // 12/12/2026 P1-1
                ViewBag.BangTinSau = true;
                GetPhanQuyen();   // nạp quyền vào bộ nhớ để header hiện đúng các nút theo quyền (người dùng online, cảnh báo…)
                // Gọi bảng nhắc việc NGAY lúc dựng trang (chạy nền) và giữ lại: /Home/BangTin dùng đúng lệnh này → chỉ gọi BE 1 lần, không chờ trang tải xong mới bắt đầu
                GiuLai(URL_API.QUANLYCONGVIEC_GetAdvancedDashboardAsync, LayTruoc(URL_API.QUANLYCONGVIEC_GetAdvancedDashboardAsync, new GetAllRequest()));

                ViewBag.MacDinhTab = "thong-ke"; // man XuLyCongViec mo thang tab Thong ke
                return View("~/Views/NghiepVu/XuLyCongViec/Index.cshtml", data);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        public IActionResult GetListTamUng([DataSourceRequest] DataSourceRequest request, POSTGetListTamUngRequest param)
        {
            try
            {
                var result = new List<MODELQuanLyTamUng>();
                // 04/12/2026: SP phân trang từ 0 — trước đây "request?.Page??1 - 1" = Page (ưu tiên toán tử) → trang đầu gửi PageIndex=1, lưới trống
                param.PageIndex = Math.Max((request?.Page ?? 1) - 1, 0);
                param.RowPerPage = request?.PageSize > 0 ? request.PageSize : 20;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.XULYCONGVIEC_GETLISTTAMUNG, param);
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

        public IActionResult GetListThanhToanTamUng([DataSourceRequest] DataSourceRequest request, POSTGetListTamUngRequest param)
        {
            try
            {
                var result = new List<MODELQuanLyThanhToanTamUng>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.XULYCONGVIEC_GETLISTTHANHTOANTAMUNG, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (!response.Status)
                {
                    throw new Exception(response.Message);
                }

                var dataResult = JsonConvert.DeserializeObject<MODELQuanLyThanhToanTamUngGetListPagingResponse>(response.Data.ToString());
                result = JsonConvert.DeserializeObject<List<MODELQuanLyThanhToanTamUng>>(dataResult.Data.ToString());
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

        public IActionResult GetListDeNghiThanhToan([DataSourceRequest] DataSourceRequest request, POSTGetListTamUngRequest param)
        {
            try
            {
                var result = new List<MODELQuanLyDeNghiThanhToan>();
                // 04/12/2026: SP phân trang từ 0 — trước đây "request?.Page??1 - 1" = Page (ưu tiên toán tử) → trang đầu gửi PageIndex=1, lưới trống
                param.PageIndex = Math.Max((request?.Page ?? 1) - 1, 0);
                param.RowPerPage = request?.PageSize > 0 ? request.PageSize : 20;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.XULYCONGVIEC_GETLISTDENGHITHANHTOANTAMUNG, param);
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
    }
}
