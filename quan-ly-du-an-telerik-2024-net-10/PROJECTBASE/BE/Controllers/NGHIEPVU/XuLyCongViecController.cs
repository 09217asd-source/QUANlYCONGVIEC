using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using MODELS.NGHIEPVU.XULYCONGVIEC.Requests;
using REPONSITORY.NGHIEPVU.XULYCONGVIEC;

namespace BE.Controllers.NGHIEPVU
{
    [Route("api/[controller]")]
    [ApiController]
    public class XuLyCongViecController : BaseController<XuLyCongViecController>
    {
        private readonly IXULYCONGVIECService _service;

        public XuLyCongViecController(IXULYCONGVIECService service)
        {
            _service = service;
        }

        [HttpPost, Route("get-list-tam-ung")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetListTamUng(POSTGetListTamUngRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListTamUng(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListTamUng"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-list-thanh-toan-tam-ung")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetListThanhToanTamUng(POSTGetListTamUngRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListThanhToanTamUng(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListThanhToanTamUng"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-list-de-nghi-thanh-toan-tam-ung")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetListDeNghiThanhToanTamUng(POSTGetListTamUngRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListDeNghiThanhToanTamUng(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListDeNghiThanhToanTamUng"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
    }
}
