using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DUAN.HoSoRuiRo.Requests;
using REPONSITORY.DUAN.HoSoRuiRo;
using System;
using MODELS;
namespace BE.Controllers.DUAN
{
    // QLDA Phase 5 - API hồ sơ pháp lý + nhật ký + rủi ro. Mọi thực thể gắn DuAnId.
    [Route("api/[controller]")]
    [ApiController]
    public class HoSoRuiRoController : BaseController<HoSoRuiRoController>
    {
        private readonly IHoSoRuiRoService _service;

        public HoSoRuiRoController(IHoSoRuiRoService service)
        {
            _service = service;
        }

        private IActionResult Wrap<T>(BaseResponse<T> result)
        {
            if (result.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, result.Message));
            return Ok(new ApiOkResponse(result.Data));
        }

        // HỒ SƠ PHÁP LÝ
        [AttributePermission(Action = ActionType.XEM, Controller = "quanlyduan")]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("hoso/get-list")]
        public IActionResult GetListHoSo(GetByDuAnRequest request)
        { try { return Wrap(_service.GetListHoSo(request)); } catch (Exception ex) { LogError("hoso/get-list", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        [AttributePermission(Action = ActionType.CAPNHAT, Controller = "quanlyduan")]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("hoso/save")]
        public IActionResult SaveHoSo(HoSoPhapLyRequest request)
        { try { return Wrap(_service.SaveHoSo(request)); } catch (Exception ex) { LogError("hoso/save", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        [AttributePermission(Action = ActionType.CAPNHAT, Controller = "quanlyduan")]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("hoso/delete")]
        public IActionResult DeleteHoSo(DeleteHoSoRuiRoRequest request)
        { try { return Wrap(_service.DeleteHoSo(request)); } catch (Exception ex) { LogError("hoso/delete", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        // NHẬT KÝ
        [AttributePermission(Action = ActionType.XEM, Controller = "quanlyduan")]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("nhatky/get-list")]
        public IActionResult GetListNhatKy(GetByDuAnRequest request)
        { try { return Wrap(_service.GetListNhatKy(request)); } catch (Exception ex) { LogError("nhatky/get-list", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        [AttributePermission(Action = ActionType.CAPNHAT, Controller = "quanlyduan")]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("nhatky/save")]
        public IActionResult SaveNhatKy(NhatKyRequest request)
        { try { return Wrap(_service.SaveNhatKy(request)); } catch (Exception ex) { LogError("nhatky/save", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        [AttributePermission(Action = ActionType.CAPNHAT, Controller = "quanlyduan")]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("nhatky/delete")]
        public IActionResult DeleteNhatKy(DeleteHoSoRuiRoRequest request)
        { try { return Wrap(_service.DeleteNhatKy(request)); } catch (Exception ex) { LogError("nhatky/delete", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        // RỦI RO / VẤN ĐỀ
        [AttributePermission(Action = ActionType.XEM, Controller = "quanlyduan")]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("ruiro/get-list")]
        public IActionResult GetListRuiRo(GetByDuAnRequest request)
        { try { return Wrap(_service.GetListRuiRo(request)); } catch (Exception ex) { LogError("ruiro/get-list", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        [AttributePermission(Action = ActionType.CAPNHAT, Controller = "quanlyduan")]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("ruiro/save")]
        public IActionResult SaveRuiRo(RuiRoRequest request)
        { try { return Wrap(_service.SaveRuiRo(request)); } catch (Exception ex) { LogError("ruiro/save", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        [AttributePermission(Action = ActionType.CAPNHAT, Controller = "quanlyduan")]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("ruiro/delete")]
        public IActionResult DeleteRuiRo(DeleteHoSoRuiRoRequest request)
        { try { return Wrap(_service.DeleteRuiRo(request)); } catch (Exception ex) { LogError("ruiro/delete", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }
    }
}
