using MODELS.DUAN.GIOCONG;
using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DUAN.DauThauHopDong.Requests;
using REPONSITORY.DUAN.DauThauHopDong;
using System;
using MODELS;
namespace BE.Controllers.DUAN
{
    // QLDA 360 Phase 2 - API đấu thầu/hợp đồng. Mọi thực thể gắn DuAnId (DUAN_QUANLYDUAN).
    // 10/12/2026: gắn quyền DÙNG CHUNG màn Quản lý dự án (đọc = Xem, ghi / xoá = Sửa). Trước đây không gắn → SercurityFilter
    // trả «Không có quyền truy cập» cho MỌI người (form Sửa dự án báo lỗi). Số đấu thầu / hợp đồng / đợt thanh toán là thông tin
    // hợp đồng → chỉ người CanViewProjectContract (CEO / toàn quyền QLDA / Kế toán): người khác đọc ra danh sách rỗng, ghi bị 403.
    [Route("api/[controller]")]
    [ApiController]
    public class DauThauHopDongController : BaseController<DauThauHopDongController>, Microsoft.AspNetCore.Mvc.Filters.IActionFilter
    {
        private readonly IDauThauHopDongService _service;

        public DauThauHopDongController(IDauThauHopDongService service)
        {
            _service = service;
        }

        [NonAction]
        public void OnActionExecuting(Microsoft.AspNetCore.Mvc.Filters.ActionExecutingContext context)
        {
            var ten = (context.ActionDescriptor as Microsoft.AspNetCore.Mvc.Controllers.ControllerActionDescriptor)?.ActionName ?? "";
            if (ten == nameof(GetListLoaiHopDong) || QuanLyDuAnController.CanViewProjectContract(HttpContext)) return;
            context.Result = ten.StartsWith("Get")
                ? Ok(new ApiOkResponse(Array.Empty<object>()))
                : StatusCode(403, new ApiResponse(false, 403, "Chỉ CEO, người toàn quyền Quản lý dự án hoặc Kế toán được sửa thông tin đấu thầu / hợp đồng."));
        }
        [NonAction]
        public void OnActionExecuted(Microsoft.AspNetCore.Mvc.Filters.ActionExecutedContext context) { }

        private IActionResult Wrap<T>(BaseResponse<T> result)
        {
            if (result.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, result.Message));
            return Ok(new ApiOkResponse(result.Data));
        }

        [HttpPost, Route("loai-hop-dong")]
        [AttributePermission(Action = ActionType.XEM, Controller = "quanlyduan")]   // 10/12: quyền dùng chung màn Quản lý dự án (trước không gắn → SercurityFilter từ chối mọi người)
        public IActionResult GetListLoaiHopDong()
        {
            try { return Wrap(_service.GetListLoaiHopDong()); }
            catch (Exception ex) { LogError("DauThauHopDong/loai-hop-dong", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }

        // GÓI THẦU
        [HttpPost, Route("goithau/get-list")]
        [AttributePermission(Action = ActionType.XEM, Controller = "quanlyduan")]   // 10/12: quyền dùng chung màn Quản lý dự án (trước không gắn → SercurityFilter từ chối mọi người)
        public IActionResult GetListGoiThau(GetDauThauByParentRequest request)
        { try { return Wrap(_service.GetListGoiThau(request)); } catch (Exception ex) { LogError("goithau/get-list", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        [HttpPost, Route("goithau/save")]
        [AttributePermission(Action = ActionType.CAPNHAT, Controller = "quanlyduan")]   // 10/12: quyền dùng chung màn Quản lý dự án (trước không gắn → SercurityFilter từ chối mọi người)
        public IActionResult SaveGoiThau(GoiThauRequest request)
        { try { return Wrap(_service.SaveGoiThau(request)); } catch (Exception ex) { LogError("goithau/save", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        [HttpPost, Route("goithau/delete")]
        [AttributePermission(Action = ActionType.CAPNHAT, Controller = "quanlyduan")]   // 10/12: quyền dùng chung màn Quản lý dự án (trước không gắn → SercurityFilter từ chối mọi người)
        public IActionResult DeleteGoiThau(DeleteDauThauRequest request)
        { try { return Wrap(_service.DeleteGoiThau(request)); } catch (Exception ex) { LogError("goithau/delete", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        // HỢP ĐỒNG
        [HttpPost, Route("hopdong/get-list")]
        [AttributePermission(Action = ActionType.XEM, Controller = "quanlyduan")]   // 10/12: quyền dùng chung màn Quản lý dự án (trước không gắn → SercurityFilter từ chối mọi người)
        public IActionResult GetListHopDong(GetDauThauByParentRequest request)
        { try { return Wrap(_service.GetListHopDong(request)); } catch (Exception ex) { LogError("hopdong/get-list", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        [HttpPost, Route("goithau/get-all")]   // 04/12: màn Quản lý gói thầu (mọi dự án, chỉ đọc) — quyền dùng chung như goithau/get-list
        [AttributePermission(Action = ActionType.XEM, Controller = "quanlyduan")]   // 10/12: quyền dùng chung màn Quản lý dự án (trước không gắn → SercurityFilter từ chối mọi người)
        public IActionResult GetAllGoiThau()
        { try { return Wrap(_service.GetAllGoiThau()); } catch (Exception ex) { LogError("goithau/get-all", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        // 04/12: màn Quản lý hợp đồng (mọi dự án, chỉ đọc) — quyền dùng chung như hopdong/get-list
        [HttpPost, Route("hopdong/get-all")]
        [AttributePermission(Action = ActionType.XEM, Controller = "quanlyduan")]   // 10/12: quyền dùng chung màn Quản lý dự án (trước không gắn → SercurityFilter từ chối mọi người)
        public IActionResult GetAllHopDong()
        { try { return Wrap(_service.GetAllHopDong()); } catch (Exception ex) { LogError("hopdong/get-all", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        [HttpPost, Route("hopdong/save")]
        [AttributePermission(Action = ActionType.CAPNHAT, Controller = "quanlyduan")]   // 10/12: quyền dùng chung màn Quản lý dự án (trước không gắn → SercurityFilter từ chối mọi người)
        public IActionResult SaveHopDong(HopDongRequest request)
        { try { return Wrap(_service.SaveHopDong(request)); } catch (Exception ex) { LogError("hopdong/save", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        [HttpPost, Route("hopdong/delete")]
        [AttributePermission(Action = ActionType.CAPNHAT, Controller = "quanlyduan")]   // 10/12: quyền dùng chung màn Quản lý dự án (trước không gắn → SercurityFilter từ chối mọi người)
        public IActionResult DeleteHopDong(DeleteDauThauRequest request)
        { try { return Wrap(_service.DeleteHopDong(request)); } catch (Exception ex) { LogError("hopdong/delete", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        // PHỤ LỤC
        [HttpPost, Route("phuluc/get-list")]
        [AttributePermission(Action = ActionType.XEM, Controller = "quanlyduan")]   // 10/12: quyền dùng chung màn Quản lý dự án (trước không gắn → SercurityFilter từ chối mọi người)
        public IActionResult GetListPhuLuc(GetDauThauByParentRequest request)
        { try { return Wrap(_service.GetListPhuLuc(request)); } catch (Exception ex) { LogError("phuluc/get-list", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        [HttpPost, Route("phuluc/save")]
        [AttributePermission(Action = ActionType.CAPNHAT, Controller = "quanlyduan")]   // 10/12: quyền dùng chung màn Quản lý dự án (trước không gắn → SercurityFilter từ chối mọi người)
        public IActionResult SavePhuLuc(PhuLucRequest request)
        { try { return Wrap(_service.SavePhuLuc(request)); } catch (Exception ex) { LogError("phuluc/save", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        [HttpPost, Route("phuluc/delete")]
        [AttributePermission(Action = ActionType.CAPNHAT, Controller = "quanlyduan")]   // 10/12: quyền dùng chung màn Quản lý dự án (trước không gắn → SercurityFilter từ chối mọi người)
        public IActionResult DeletePhuLuc(DeleteDauThauRequest request)
        { try { return Wrap(_service.DeletePhuLuc(request)); } catch (Exception ex) { LogError("phuluc/delete", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        // ĐỢT THANH TOÁN
        [HttpPost, Route("dotthanhtoan/get-list")]
        [AttributePermission(Action = ActionType.XEM, Controller = "quanlyduan")]   // 10/12: quyền dùng chung màn Quản lý dự án (trước không gắn → SercurityFilter từ chối mọi người)
        public IActionResult GetListDotThanhToan(GetDauThauByParentRequest request)
        { try { return Wrap(_service.GetListDotThanhToan(request)); } catch (Exception ex) { LogError("dotthanhtoan/get-list", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        [HttpPost, Route("dotthanhtoan/save")]
        [AttributePermission(Action = ActionType.CAPNHAT, Controller = "quanlyduan")]   // 10/12: quyền dùng chung màn Quản lý dự án (trước không gắn → SercurityFilter từ chối mọi người)
        public IActionResult SaveDotThanhToan(DotThanhToanRequest request)
        { try { return Wrap(_service.SaveDotThanhToan(request)); } catch (Exception ex) { LogError("dotthanhtoan/save", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        // Phase 9: lập đợt T&M từ giờ công đã duyệt (XemTruoc = true chỉ tính)
        [HttpPost, Route("hopdong/lap-dot-tm")]
        [AttributePermission(Action = ActionType.CAPNHAT, Controller = "quanlyduan")]   // 10/12: quyền dùng chung màn Quản lý dự án (trước không gắn → SercurityFilter từ chối mọi người)
        public IActionResult LapDotTM(LapDotTMRequest request)
        { try { return Wrap(_service.LapDotTM(request)); } catch (Exception ex) { LogError("hopdong/lap-dot-tm", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        // Mốc thanh toán theo dự án (Gantt)
        [HttpPost, Route("dotthanhtoan/theo-du-an")]
        [AttributePermission(Action = ActionType.XEM, Controller = "quanlyduan")]   // 10/12: quyền dùng chung màn Quản lý dự án (trước không gắn → SercurityFilter từ chối mọi người)
        public IActionResult GetDotTheoDuAn(GetDauThauByParentRequest request)
        { try { return Wrap(_service.GetDotTheoDuAn(request?.ParentId ?? Guid.Empty)); } catch (Exception ex) { LogError("dotthanhtoan/theo-du-an", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }

        [HttpPost, Route("dotthanhtoan/delete")]
        [AttributePermission(Action = ActionType.CAPNHAT, Controller = "quanlyduan")]   // 10/12: quyền dùng chung màn Quản lý dự án (trước không gắn → SercurityFilter từ chối mọi người)
        public IActionResult DeleteDotThanhToan(DeleteDauThauRequest request)
        { try { return Wrap(_service.DeleteDotThanhToan(request)); } catch (Exception ex) { LogError("dotthanhtoan/delete", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); } }
    }
}
