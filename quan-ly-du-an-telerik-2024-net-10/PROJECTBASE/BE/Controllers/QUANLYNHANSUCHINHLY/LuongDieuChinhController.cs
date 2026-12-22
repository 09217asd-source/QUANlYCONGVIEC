using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using MODELS.QUANLYNHANSUCHINHLY.BANGLUONG.Dtos;
using REPONSITORY.QUANLYNHANSUCHINHLY.BANGLUONG;

namespace BE.Controllers.QUANLYNHANSUCHINHLY
{
    // api/LuongDieuChinh/* (09/12/2026) — ĐIỀU CHỈNH TAY «Thành tiền» trên Bảng tiền công sản lượng dự án.
    // Giữ bản gốc + lịch sử + phục hồi (CL_BANGLUONG_DIEUCHINH); tháng ĐÃ CHỐT thì SP chặn.
    // KHÔNG tạo quyền mới: mượn quyền màn Bảng tiền công (Controller = "bangluongchinhly") — sửa = CẬP NHẬT, xem = XEM.
    // FE gọi qua BangLuongChinhLyController (SaveDieuChinh/RestoreDieuChinh/GetDieuChinh/ImportDieuChinh).
    [Route("api/[controller]")]
    [ApiController]
    public class LuongDieuChinhController : BaseController<LuongDieuChinhController>
    {
        private readonly IBangLuongChinhLyService _service;
        public LuongDieuChinhController(IBangLuongChinhLyService service) { _service = service; }

        [HttpPost, Route("save")]
        [AttributePermission(Action = ActionType.CAPNHAT, Controller = "bangluongchinhly")]
        public IActionResult Save([FromBody] LuongDieuChinhRequest req)
        {
            try
            {
                var kq = _service.LuuDieuChinh(req);
                if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
                LogInfo(HttpContext.User.Identity.Name + " / LuongDieuChinh.Save", new System.Exception(Newtonsoft.Json.JsonConvert.SerializeObject(req)));
                return Ok(new ApiOkResponse(kq.Data));
            }
            catch (System.Exception ex)
            {
                LogError(HttpContext.User.Identity.Name + " / LuongDieuChinh.Save", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("restore")]
        [AttributePermission(Action = ActionType.CAPNHAT, Controller = "bangluongchinhly")]
        public IActionResult Restore([FromBody] LuongDieuChinhRequest req)
        {
            try
            {
                var kq = _service.PhucHoiDieuChinh(req);
                if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
                LogInfo(HttpContext.User.Identity.Name + " / LuongDieuChinh.Restore", new System.Exception(Newtonsoft.Json.JsonConvert.SerializeObject(req)));
                return Ok(new ApiOkResponse(kq.Data));
            }
            catch (System.Exception ex)
            {
                LogError(HttpContext.User.Identity.Name + " / LuongDieuChinh.Restore", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-list")]
        [AttributePermission(Action = ActionType.XEM, Controller = "bangluongchinhly")]
        public IActionResult GetList([FromBody] LuongDieuChinhRequest req)
        {
            try
            {
                { var pvBl = BE.Helper.PhamViDuAn.Loi(HttpContext, BE.Helper.PhamViDuAn.XEM, req?.DuAnId); if (pvBl != null) throw new System.Exception(pvBl); }   // 10/12/2026 phạm vi dự án: chỉ dự án được giao
                var kq = _service.DSDieuChinh(req);
                if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
                return Ok(new ApiOkResponse(kq.Data));
            }
            catch (System.Exception ex)
            {
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("import")]
        [AttributePermission(Action = ActionType.CAPNHAT, Controller = "bangluongchinhly")]
        public IActionResult Import([FromBody] LuongDieuChinhImportRequest req)
        {
            try
            {
                var kq = _service.ImportDieuChinh(req);
                if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
                LogInfo(HttpContext.User.Identity.Name + " / LuongDieuChinh.Import", new System.Exception("rows=" + (req?.Rows?.Count ?? 0) + " ok=" + kq.Data));
                return Ok(new ApiOkResponse(kq.Data));
            }
            catch (System.Exception ex)
            {
                LogError(HttpContext.User.Identity.Name + " / LuongDieuChinh.Import", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
    }
}
