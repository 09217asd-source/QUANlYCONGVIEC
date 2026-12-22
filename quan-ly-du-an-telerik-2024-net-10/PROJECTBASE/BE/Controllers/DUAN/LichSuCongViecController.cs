using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.DUAN.LICHSUCONGVIEC;
using REPONSITORY.DUAN.LICHSUCONGVIEC;

namespace BE.Controllers.DUAN
{
    [ApiController]
    [Route("api/[controller]")]
    public class LichSuCongViecController : BaseController<LichSuCongViecController>
    {
        private ILICHSUCONGVIECService _service;
        public LichSuCongViecController(ILICHSUCONGVIECService service)
        {
            _service = service;
        }

        [HttpPost, Route("get-list")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetList(GetByIdRequest requets)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }

                var result = _service.GetList(requets);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception e)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi get list"),e);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, e.Message));
            }
        }
    }
}
