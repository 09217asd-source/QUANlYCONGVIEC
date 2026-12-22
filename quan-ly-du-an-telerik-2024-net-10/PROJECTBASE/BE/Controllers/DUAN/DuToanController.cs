using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.BASE;
using MODELS;
using MODELS.COMMON;
using MODELS.DUAN.DuToan.Requests;
using REPONSITORY.DUAN.DuToan;
using System;

namespace BE.Controllers.DUAN
{
    // QLDA Phase 3 - API dự toán + hạng mục/BOQ. Mọi thực thể gắn DuAnId.
    // Chưa gắn [AttributePermission] (giống các API QLDA mới) — thêm quyền khi lên production.
    [Route("api/[controller]")]
    [ApiController]
    public class DuToanController : BaseController<DuToanController>
    {
        private readonly IDuToanService _service;

        public DuToanController(IDuToanService service)
        {
            _service = service;
        }

        private IActionResult Wrap<T>(BaseResponse<T> result)
        {
            if (result.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, result.Message));
            return Ok(new ApiOkResponse(result.Data));
        }

        // DỰ TOÁN
        [AttributePermission(Action = ActionType.XEM, Controller = "quanlyduan")]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("dutoan/get-list")]
        public IActionResult GetListDuToan(GetDuToanByParentRequest request)
        { try { return Wrap(_service.GetListDuToan(request)); } catch (Exception ex) { LogError("dutoan/get-list", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        [AttributePermission(Action = ActionType.CAPNHAT, Controller = "quanlyduan")]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("dutoan/save")]
        public IActionResult SaveDuToan(DuToanRequest request)
        { try { return Wrap(_service.SaveDuToan(request)); } catch (Exception ex) { LogError("dutoan/save", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        [AttributePermission(Action = ActionType.CAPNHAT, Controller = "quanlyduan")]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("dutoan/delete")]
        public IActionResult DeleteDuToan(DeleteDuToanRequest request)
        { try { return Wrap(_service.DeleteDuToan(request)); } catch (Exception ex) { LogError("dutoan/delete", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        // HẠNG MỤC / BOQ
        [AttributePermission(Action = ActionType.XEM, Controller = "quanlyduan")]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("hangmuc/get-list")]
        public IActionResult GetListHangMuc(GetDuToanByParentRequest request)
        { try { return Wrap(_service.GetListHangMuc(request)); } catch (Exception ex) { LogError("hangmuc/get-list", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        [AttributePermission(Action = ActionType.CAPNHAT, Controller = "quanlyduan")]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("hangmuc/save")]
        public IActionResult SaveHangMuc(DuToanHangMucRequest request)
        { try { return Wrap(_service.SaveHangMuc(request)); } catch (Exception ex) { LogError("hangmuc/save", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        [AttributePermission(Action = ActionType.CAPNHAT, Controller = "quanlyduan")]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("hangmuc/delete")]
        public IActionResult DeleteHangMuc(DeleteDuToanRequest request)
        { try { return Wrap(_service.DeleteHangMuc(request)); } catch (Exception ex) { LogError("hangmuc/delete", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }
    }
}
