using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using MODELS.DUAN.CAYDUAN.Requests;
using REPONSITORY.DUAN.CAYDUAN;

namespace BE.Controllers.DUAN
{
    [Route("api/[controller]")]
    [ApiController]
    public class CayDuAnController : BaseController<CayDuAnController>
    {
        private readonly ICAYDUANService _service;

        public CayDuAnController(ICAYDUANService service)
        {
            _service = service;
        }

        [HttpPost, Route("get-list-du-an")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetListDuAn(POSTCayDuAnGetListRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListDuAn(request);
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListDuAn"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

    }
}
