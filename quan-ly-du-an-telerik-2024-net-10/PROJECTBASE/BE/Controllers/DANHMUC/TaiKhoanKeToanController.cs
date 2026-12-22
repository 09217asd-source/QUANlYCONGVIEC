using BE.Helper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.DANHMUC.HESOLUONG.Requests;
using REPONSITORY.DANHMUC.TAIKHOANKETOAN;
using REPONSITORY.DANHMUC.TINHTHANH;

namespace BE.Controllers.DANHMUC
{
    [Route("api/[controller]")]
    [ApiController]
    public class TaiKhoanKeToanController : BaseController<TaiKhoanKeToanController>
    {
        ITaiKhoanKeToanService _service;
        public TaiKhoanKeToanController(ITaiKhoanKeToanService service)
        {
            _service = service;
        }

        [HttpPost, Route("get-all-combobox")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetAllCombobox(GetAllRequest request)
        {
            try
            {
                var result = _service.GetAllForCombobox(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError($"{HttpContext.User?.Identity?.Name} / Lỗi GetAllCombobox", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
    }
}
