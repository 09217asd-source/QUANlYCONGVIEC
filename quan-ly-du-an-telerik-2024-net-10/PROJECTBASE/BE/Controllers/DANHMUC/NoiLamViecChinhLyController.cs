using BE.Helper;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using REPONSITORY.DANHMUC.NOILAMVIECCHINHLY;

namespace BE.Controllers.DANHMUC
{
    [Route("api/[controller]")]
    [ApiController]
    public class NoiLamViecChinhLyController : BaseController<NoiLamViecChinhLyController>
    {
        INoiLamViecChinhLyService _service;

        public NoiLamViecChinhLyController(INoiLamViecChinhLyService service)
        {
            _service = service;
        }
        [HttpPost, Route("get-all-combobox")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetAllForCombobox()
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetAllForCombobox();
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetAllForCombobox"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        // 07/12/2026 — màn sửa tại chỗ (xem / thêm / sửa / xoá / phục hồi): BE.Helper.DanhMucDonApi + REPONSITORY.DANHMUC.DMDON
        [HttpPost, Route("dm-{thaoTac}")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult DanhMucDon(string thaoTac, [FromBody] MODELS.DANHMUC.DMDON.DMDonRequest r,
            [FromServices] REPONSITORY.DANHMUC.DMDON.IDMDONService dm) => DanhMucDonApi.Chay(HttpContext, "noilamviecchinhly", thaoTac, r, dm);
    }
}
