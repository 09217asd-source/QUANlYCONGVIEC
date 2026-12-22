using BE.Controllers.QUANLYNHANSU;
using BE.Helper;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.DUAN.QUANLYCONGVIEC.Requests;
using MODELS.QUANLYNHANSU.PHIEUINLUONG.Requests;
using MODELS.THONGKE.QUANLICONGVIEC.Requests;
using REPONSITORY.HETHONG;
using REPONSITORY.QUANLYNHANSU.PHIEUINLUONG;
using REPONSITORY.THONGKE.BAOCAOCONGVIECCANHAN;

namespace BE.Controllers.THONGKE
{
    [Route("api/[controller]")]
    [ApiController]
    public partial class ThongKeBaoCaoCongViecCaNhanController : BaseController<ThongKeBaoCaoCongViecCaNhanController>
    {
        private readonly ITHONGKECONGVIECCANHANService _service;
        private INotificationHub _notificationHub;
        private readonly IPhieuInLuongService _phieuInLuongService;
        private readonly IWebHostEnvironment _webHostEnvironment;

        public ThongKeBaoCaoCongViecCaNhanController(
            ITHONGKECONGVIECCANHANService service,
            INotificationHub notificationHub,
            IPhieuInLuongService phieuInLuongService,
            IWebHostEnvironment webHostEnvironment)
        {
            _service = service;
            _notificationHub = notificationHub;
            _phieuInLuongService = phieuInLuongService;
            _webHostEnvironment = webHostEnvironment;
        }
        [HttpPost, Route("bao-cao-cong-viec-tung-ca-nhan-theo-thang")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult ThongKeCongViecCaNhan(PostThongKeBaoCaoCongViecCaNhangGetListRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.ThongKeBaoCaoCongViecCaNhan(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetList"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("thong-ke-xu-ly")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult ThongKeXuLy(GetListQuanLyCongViecRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.ThongKeXuLy(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi ThongKeXuLy"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }



        [HttpPost, Route("bao-cao-cong-viec-tung-ca-nhan-theo-thang-new")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult ThongKeCongViecCaNhanNew(PostThongKeCongViecCaNhanRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.ThongKeBaoCaoCongViecCaNhanNew(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetList"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        [HttpPost, Route("bao-cao-cong-viec-cap-duoi")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult ThongKeBaoCaoCongViecCapDuoi(GetListPagingRequest request)
        {


            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.ThongKeBaoCaoCongViecCapDuoi(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi ThongKeBaoCaoCongViecCapDuoi"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-phieu-luong-ca-nhan")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetPhieuLuongCaNhan(GetPhieuInLuongRequest request)
        {
            try
            {
                var nhanSuId = _service.GetCurrentNhanSuId();
                var thangNam = request == null || request.ThangNam == default ? DateTime.Now : request.ThangNam;

                var result = _phieuInLuongService.GetPhieuInLuong(new GetPhieuInLuongRequest
                {
                    NhanSuId = nhanSuId,
                    ThangNam = thangNam
                });

                if (result.Error)
                {
                    throw new Exception(result.Message);
                }

                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User?.Identity?.Name, "Lỗi GetPhieuLuongCaNhan"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("export-phieu-luong-ca-nhan")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult ExportPhieuLuongCaNhan(GetPhieuInLuongRequest request)
        {
            try
            {
                var nhanSuId = _service.GetCurrentNhanSuId();
                var thangNam = request == null || request.ThangNam == default ? DateTime.Now : request.ThangNam;

                var exportResponse = PhieuInLuongController.BuildExportExcelResponse(
                    _phieuInLuongService,
                    _webHostEnvironment,
                    new GetPhieuInLuongRequest
                    {
                        NhanSuId = nhanSuId,
                        ThangNam = thangNam
                    });

                return Ok(exportResponse);
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User?.Identity?.Name, "Lỗi ExportPhieuLuongCaNhan"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
    }
}
