using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DUAN.KeHoachVon.Requests;
using REPONSITORY.DUAN.KeHoachVon;
using System;
using MODELS;

namespace BE.Controllers.DUAN
{
    // QLDA Phase 3 - API kế hoạch vốn + giải ngân. Mọi thực thể gắn DuAnId.
    // Chưa gắn [AttributePermission] (giống các API QLDA mới) — thêm quyền khi lên production.
    [Route("api/[controller]")]
    [ApiController]
    public class KeHoachVonController : BaseController<KeHoachVonController>
    {
        private readonly IKeHoachVonService _service;

        public KeHoachVonController(IKeHoachVonService service)
        {
            _service = service;
        }

        private IActionResult Wrap<T>(BaseResponse<T> result)
        {
            if (result.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, result.Message));
            return Ok(new ApiOkResponse(result.Data));
        }

        // KẾ HOẠCH VỐN
        [AttributePermission(Action = ActionType.XEM, Controller = "quanlyduan")]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("kehoachvon/get-list")]
        public IActionResult GetListKeHoachVon(GetKeHoachVonByParentRequest request)
        { try { return Wrap(_service.GetListKeHoachVon(request)); } catch (Exception ex) { LogError("kehoachvon/get-list", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        [AttributePermission(Action = ActionType.CAPNHAT, Controller = "quanlyduan")]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("kehoachvon/save")]
        public IActionResult SaveKeHoachVon(KeHoachVonRequest request)
        { try { return Wrap(_service.SaveKeHoachVon(request)); } catch (Exception ex) { LogError("kehoachvon/save", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        [AttributePermission(Action = ActionType.CAPNHAT, Controller = "quanlyduan")]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("kehoachvon/delete")]
        public IActionResult DeleteKeHoachVon(DeleteKeHoachVonRequest request)
        { try { return Wrap(_service.DeleteKeHoachVon(request)); } catch (Exception ex) { LogError("kehoachvon/delete", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        // GIẢI NGÂN
        [AttributePermission(Action = ActionType.XEM, Controller = "quanlyduan")]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("giaingan/get-list")]
        public IActionResult GetListGiaiNgan(GetKeHoachVonByParentRequest request)
        { try { return Wrap(_service.GetListGiaiNgan(request)); } catch (Exception ex) { LogError("giaingan/get-list", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        [AttributePermission(Action = ActionType.CAPNHAT, Controller = "quanlyduan")]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("giaingan/save")]
        public IActionResult SaveGiaiNgan(GiaiNganRequest request)
        { try { return Wrap(_service.SaveGiaiNgan(request)); } catch (Exception ex) { LogError("giaingan/save", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        [AttributePermission(Action = ActionType.CAPNHAT, Controller = "quanlyduan")]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("giaingan/delete")]
        public IActionResult DeleteGiaiNgan(DeleteKeHoachVonRequest request)
        { try { return Wrap(_service.DeleteGiaiNgan(request)); } catch (Exception ex) { LogError("giaingan/delete", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }
    }
}
