using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.BASE;
using MODELS;
using MODELS.COMMON;
using MODELS.DUAN.TienDo.Requests;
using REPONSITORY.DUAN.TienDo;
using System;

namespace BE.Controllers.DUAN
{
    // QLDA Phase 4 - API tiến độ/Gantt (công tác WBS) + phụ thuộc. Mọi thực thể gắn DuAnId.
    [Route("api/[controller]")]
    [ApiController]
    public class TienDoGanttController : BaseController<TienDoGanttController>
    {
        private readonly ITienDoGanttService _service;

        public TienDoGanttController(ITienDoGanttService service)
        {
            _service = service;
        }

        private IActionResult Wrap<T>(BaseResponse<T> result)
        {
            if (result.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, result.Message));
            return Ok(new ApiOkResponse(result.Data));
        }

        // CÔNG TÁC TIẾN ĐỘ
        [AttributePermission(Action = ActionType.XEM, Controller = "quanlyduan")]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("tiendo/get-list")]
        public IActionResult GetListTienDo(GetTienDoByParentRequest request)
        { try { return Wrap(_service.GetListTienDo(request)); } catch (Exception ex) { LogError("tiendo/get-list", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        [AttributePermission(Action = ActionType.CAPNHAT, Controller = "quanlyduan")]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("tiendo/save")]
        public IActionResult SaveTienDo(TienDoRequest request)
        { try { return Wrap(_service.SaveTienDo(request)); } catch (Exception ex) { LogError("tiendo/save", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        [AttributePermission(Action = ActionType.CAPNHAT, Controller = "quanlyduan")]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("tiendo/delete")]
        public IActionResult DeleteTienDo(DeleteTienDoRequest request)
        { try { return Wrap(_service.DeleteTienDo(request)); } catch (Exception ex) { LogError("tiendo/delete", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        // PHỤ THUỘC
        [AttributePermission(Action = ActionType.XEM, Controller = "quanlyduan")]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("phuthuoc/get-list")]
        public IActionResult GetListPhuThuoc(GetTienDoByParentRequest request)
        { try { return Wrap(_service.GetListPhuThuoc(request)); } catch (Exception ex) { LogError("phuthuoc/get-list", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        [AttributePermission(Action = ActionType.CAPNHAT, Controller = "quanlyduan")]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("phuthuoc/save")]
        public IActionResult SavePhuThuoc(TienDoPhuThuocRequest request)
        { try { return Wrap(_service.SavePhuThuoc(request)); } catch (Exception ex) { LogError("phuthuoc/save", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        [AttributePermission(Action = ActionType.CAPNHAT, Controller = "quanlyduan")]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("phuthuoc/delete")]
        public IActionResult DeletePhuThuoc(DeleteTienDoRequest request)
        { try { return Wrap(_service.DeletePhuThuoc(request)); } catch (Exception ex) { LogError("phuthuoc/delete", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }
    }
}
