using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DUAN.NghiemThu.Requests;
using REPONSITORY.DUAN.NghiemThu;
using System;
using MODELS;
namespace BE.Controllers.DUAN
{
    // QLDA Phase 3 - API nghiệm thu khối lượng + chi tiết. Mọi thực thể gắn DuAnId.
    // Chưa gắn [AttributePermission] (giống các API QLDA mới) — thêm quyền khi lên production.
    [Route("api/[controller]")]
    [ApiController]
    public class NghiemThuController : BaseController<NghiemThuController>
    {
        private readonly INghiemThuService _service;

        public NghiemThuController(INghiemThuService service)
        {
            _service = service;
        }

        private IActionResult Wrap<T>(BaseResponse<T> result)
        {
            if (result.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, result.Message));
            return Ok(new ApiOkResponse(result.Data));
        }

        // PHIẾU NGHIỆM THU
        [AttributePermission(Action = ActionType.XEM, Controller = "quanlyduan")]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("nghiemthu/get-list")]
        public IActionResult GetListNghiemThu(GetNghiemThuByParentRequest request)
        { try { return Wrap(_service.GetListNghiemThu(request)); } catch (Exception ex) { LogError("nghiemthu/get-list", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        [AttributePermission(Action = ActionType.CAPNHAT, Controller = "quanlyduan")]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("nghiemthu/save")]
        public IActionResult SaveNghiemThu(NghiemThuRequest request)
        { try { return Wrap(_service.SaveNghiemThu(request)); } catch (Exception ex) { LogError("nghiemthu/save", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        [AttributePermission(Action = ActionType.CAPNHAT, Controller = "quanlyduan")]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("nghiemthu/delete")]
        public IActionResult DeleteNghiemThu(DeleteNghiemThuRequest request)
        { try { return Wrap(_service.DeleteNghiemThu(request)); } catch (Exception ex) { LogError("nghiemthu/delete", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        // CHI TIẾT KHỐI LƯỢNG
        [AttributePermission(Action = ActionType.XEM, Controller = "quanlyduan")]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("chitiet/get-list")]
        public IActionResult GetListChiTiet(GetNghiemThuByParentRequest request)
        { try { return Wrap(_service.GetListChiTiet(request)); } catch (Exception ex) { LogError("chitiet/get-list", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        [AttributePermission(Action = ActionType.CAPNHAT, Controller = "quanlyduan")]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("chitiet/save")]
        public IActionResult SaveChiTiet(NghiemThuChiTietRequest request)
        { try { return Wrap(_service.SaveChiTiet(request)); } catch (Exception ex) { LogError("chitiet/save", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        [AttributePermission(Action = ActionType.CAPNHAT, Controller = "quanlyduan")]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("chitiet/delete")]
        public IActionResult DeleteChiTiet(DeleteNghiemThuRequest request)
        { try { return Wrap(_service.DeleteChiTiet(request)); } catch (Exception ex) { LogError("chitiet/delete", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }
    }
}
