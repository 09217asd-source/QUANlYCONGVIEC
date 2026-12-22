using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.BASE;
using MODELS;
using MODELS.COMMON;
using MODELS.DUAN.DinhKem.Requests;
using REPONSITORY.DUAN.DinhKem;
using System;

namespace BE.Controllers.DUAN
{
    // QLDA Phase 7 - API đính kèm dùng chung (polymorphic RefId/RefType) cho mọi phân hệ QLDA mới.
    [Route("api/[controller]")]
    [ApiController]
    public class DinhKemController : BaseController<DinhKemController>
    {
        private readonly IDinhKemService _service;

        public DinhKemController(IDinhKemService service)
        {
            _service = service;
        }

        private IActionResult Wrap<T>(BaseResponse<T> result)
        {
            if (result.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, result.Message));
            return Ok(new ApiOkResponse(result.Data));
        }

        [AttributePermission(Action = ActionType.XEM, Controller = "quanlyduan")]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("get-list")]
        public IActionResult GetList(GetDinhKemRequest request)
        { try { return Wrap(_service.GetList(request)); } catch (Exception ex) { LogError("dinhkem/get-list", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        [AttributePermission(Action = ActionType.CAPNHAT, Controller = "quanlyduan")]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("save")]
        public IActionResult Save(SaveDinhKemRequest request)
        { try { return Wrap(_service.Save(request)); } catch (Exception ex) { LogError("dinhkem/save", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        [AttributePermission(Action = ActionType.CAPNHAT, Controller = "quanlyduan")]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("delete")]
        public IActionResult Delete(DeleteDinhKemRequest request)
        { try { return Wrap(_service.Delete(request)); } catch (Exception ex) { LogError("dinhkem/delete", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }
    }
}
