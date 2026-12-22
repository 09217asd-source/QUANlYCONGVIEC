using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using MODELS.DUAN.QUANLYCONGVIEC_LOI.Requests;
using REPONSITORY.DUAN.QUANLYCONGVIEC_LOI.QUANLICONGVIEC_LOI_TEST;

namespace BE.Controllers.DUAN
{
    [Route("api/[controller]")]
    [ApiController]
    public class QuanLyCongViec_Loi_TestController : BaseController<QuanLyCongViec_Loi_TestController>
    {
        private readonly IQUANLYCONGVIEC_LOI_TESTService _service;
        public QuanLyCongViec_Loi_TestController(IQUANLYCONGVIEC_LOI_TESTService service)
        {
            _service = service;
        }
        // lấy list danh sách test
        [HttpPost, Route("get-list-test-loi-thong-ke")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetListTestLoiThongKe(GetListTestLoiThongKeRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListTestLoiThongKe(request);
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
    }
}
