using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using MODELS.THONGKE.THONGKEVIEC.Requests;
using REPONSITORY.THONGKE.THONGKEVIEC;

namespace BE.Controllers.THONGKE
{
    [Route("api/[controller]")]
    [ApiController]
    public class ThongKeViecController : BaseController<ThongKeViecController>
    {
        private readonly ITHONGKEVIECService _service;

        public ThongKeViecController(ITHONGKEVIECService service)
        {
            _service = service;
        }

        [HttpPost, Route("thong-ke-so-gio-cong-nhan-vien-so-voi-cong-ty")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult ThongKeSoGioCongNhanVienSoVoiCongTy(POSTSoGioCongNhanVienSoVoiCongTyRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.ThongKeSoGioCongNhanVienSoVoiCongTy(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi ThongKeSoGioCongNhanVienSoVoiCongTy"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("thong-ke-so-gio-ot-ca-nhan")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult ThongKeSoGioOTCaNhan(POSTSoGioOTCaNhanRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.ThongKeSoGioOTCaNhan(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi ThongKeSoGioOTCaNhan"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("thong-ke-so-gio-cong-phong-ban-so-voi-cong-ty")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult ThongKeSoGioCongPhongBanSoVoiCongTy(POSTSoGioCongPhongBanSoVoiCongTyRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.ThongKeSoGioCongPhongBanSoVoiCongTy(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi ThongKeSoGioCongPhongBanSoVoiCongTy"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("thong-ke-so-gio-cong-du-an-so-voi-cong-ty")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult ThongKeSoGioCongDuAnSoVoiCongTy(POSTSoGioCongDuAnSoVoiCongTyRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.ThongKeSoGioCongDuAnSoVoiCongTy(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi ThongKeSoGioCongDuAnSoVoiCongTy"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("thong-ke-so-du-an-qua-han-so-voi-cong-ty")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult ThongKeSoDuAnQuaHanSoVoiCongTy(POSTSoDuAnQuaHanSoVoiCongTyRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.ThongKeSoDuAnQuaHanSoVoiCongTy(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi ThongKeSoDuAnQuaHanSoVoiCongTy"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("thong-ke-so-gio-cong-qua-han-so-voi-cong-ty")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult ThongKeSoGioCongQuaHanSoVoiCongTy(POSTSoGioCongQuaHanSoVoiCongTyRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.ThongKeSoGioCongQuaHanSoVoiCongTy(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi ThongKeSoGioCongQuaHanSoVoiCongTy"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("thong-ke-so-gio-cong-qua-han-so-voi-phong-ban")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult ThongKeSoGioCongQuaHanSoVoiPhongBan(POSTSoGioCongQuaHanSoVoiPhongBanRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.ThongKeSoGioCongQuaHanSoVoiPhongBan(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi ThongKeSoGioCongQuaHanSoVoiPhongBan"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("thong-ke-ca-nhan-qua-han-2-thang-lien-tiep")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult ThongKeCaNhanQuaHan2ThangLienTiep(POSTCaNhanQuaHan2ThangLienTiepRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.ThongKeCaNhanQuaHan2ThangLienTiep(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi ThongKeCaNhanQuaHan2ThangLienTiep"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("thong-ke-nhan-vien-co-so-gio-vuot-muc-chuan")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult ThongKeNhanVienCoSoGioVuotMucChuan(POSTNhanVienCoSoGioVuotMucChuanRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.ThongKeNhanVienCoSoGioVuotMucChuan(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi ThongKeNhanVienCoSoGioVuotMucChuan"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
    }
}
