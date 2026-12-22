using BE.Helper;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using REPONSITORY.DANHMUC.MOIQUANHE;
using System;

namespace BE.Controllers.DANHMUC
{
    [Route("api/[controller]")]
    [ApiController]
    public class MoiQuanHeController : BaseController<MoiQuanHeController>
    {
        private readonly IMOIQUANHEService _service;

        public MoiQuanHeController(IMOIQUANHEService service)
        {
            _service = service;
        }

        [HttpPost, Route("get-all-combobox")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetAllForCombobox(GetAllRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetAllForCombobox(request);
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
                LogError(string.Format("{0} / {1}", HttpContext?.User?.Identity?.Name ?? "system", "Lỗi GetAllForCombobox MoiQuanHe"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        // 07/12/2026 — màn sửa tại chỗ (xem / thêm / sửa / xoá / phục hồi): BE.Helper.DanhMucDonApi + REPONSITORY.DANHMUC.DMDON
        [HttpPost, Route("dm-{thaoTac}")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult DanhMucDon(string thaoTac, [FromBody] MODELS.DANHMUC.DMDON.DMDonRequest r,
            [FromServices] REPONSITORY.DANHMUC.DMDON.IDMDONService dm) => DanhMucDonApi.Chay(HttpContext, "moiquanhe", thaoTac, r, dm);
    }
}
