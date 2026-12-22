using FE.Constants;
using FE.Models;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using MODELS.QUANLYNHANSU.PHIEUINLUONG.Dtos;
using MODELS.QUANLYNHANSU.PHIEUINLUONG.Requests;
using MODELS.THONGKE.QUANLICONGVIEC.Dtos;
using MODELS.THONGKE.QUANLICONGVIEC.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.THONGKE
{
    public partial class ThongKeBaoCaoCongViecCaNhanController : BaseController<ThongKeBaoCaoCongViecCaNhanController>
    {
        private readonly IHttpContextAccessor _contextAccessor;

        public ThongKeBaoCaoCongViecCaNhanController(IHttpContextAccessor contextAccessor)
        {
            _contextAccessor = contextAccessor;
        }


        public IActionResult Index()
        {
            var breadcrumbs = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Thống kê số giờ công việc cá nhân theo tháng", Url = "#", IsActive = true  }

            };
            //var congViecId = 
            ViewData["Breadcrumbs"] = breadcrumbs;
            ViewBag.UserId = GetUserId();
            ViewBag.UserName = GetUserName();
            return View("~/Views/DuAn/ThongKeCongViecCaNhan/Index.cshtml");
        }
        public IActionResult GetSoGioCongViecCaNhan(Guid? Id, DateTime? TuNgay, DateTime? DenNgay, string? UserName, bool IsHoanThanh = false)
        {
            try
            {
                var tongSoCongViec = this.PostAPI(URL_API.THONGKEBAOCAOCONGVIECCANHAN,
                    new PostThongKeBaoCaoCongViecCaNhangGetListRequest()
                    {
                        TaiKhoanDangNhapId = Id,
                        TuNgay = TuNgay,
                        DenNgay = DenNgay,
                        UserName = UserName,
                        IsHoanThanh = IsHoanThanh
                    });
                var tongSoGioCongCaNhan = new MODELThongKeCongViecCaNhan();
                if (tongSoCongViec.Status)
                {
                    tongSoGioCongCaNhan = JsonConvert.DeserializeObject<MODELThongKeCongViecCaNhan>(tongSoCongViec.Data.ToString());
                    return Json(tongSoGioCongCaNhan);
                }
                else
                {
                    throw new Exception(tongSoCongViec.Message);
                }
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult
                {
                    Errors = "Không xuất được dữ liệu! " + ex.Message
                });
            }
        }

        [HttpPost]
        public ActionResult GetPhieuLuongCaNhan(DateTime? thangNam)
        {
            try
            {
                var request = new GetPhieuInLuongRequest
                {
                    ThangNam = (!thangNam.HasValue || thangNam.Value == default) ? DateTime.Now : thangNam.Value
                };

                var response = this.PostAPI(URL_API.THONGKEBAOCAOCONGVIECCANHAN_GETPHIEULUONG, request);
                if (response != null && response.Status && response.Data != null)
                {
                    var data = JsonConvert.DeserializeObject<ModelPhieuInLuong>(response.Data.ToString());
                    return Json(new { IsSuccess = true, Data = data });
                }

                return Json(new { IsSuccess = false, Message = response?.Message ?? "Không tìm thấy dữ liệu phiếu lương." });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = ex.Message });
            }
        }

        [HttpPost]
        public IActionResult ExportPhieuLuongCaNhan(DateTime? thangNam)
        {
            try
            {
                var targetDate = (!thangNam.HasValue || thangNam.Value == default) ? DateTime.Now : thangNam.Value;
                var request = new GetPhieuInLuongRequest
                {
                    ThangNam = targetDate
                };

                ResponseData response = this.PostAPI(URL_API.THONGKEBAOCAOCONGVIECCANHAN_EXPORTPHIEULUONG, request);
                if (!response.Status)
                {
                    return BadRequest(response.Message);
                }

                var result = JsonConvert.DeserializeObject<ResponseData>(response.Data.ToString());
                var bytes = CommonFunc.ConvertBase64ToFile(result.Data);

                return File(
                    bytes,
                    "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
                    $"PhieuInLuong_{targetDate:MMyyyy}.xlsx"
                );
            }
            catch (Exception ex)
            {
                return StatusCode(
                    StatusCodes.Status500InternalServerError,
                    CustomException.ConvertExceptionToMessage(ex, "Lỗi hệ thống")
                );
            }
        }
    }
}
