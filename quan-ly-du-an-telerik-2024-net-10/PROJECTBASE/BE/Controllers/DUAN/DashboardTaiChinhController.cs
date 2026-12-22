using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.BASE;
using MODELS.COMMON;
using REPONSITORY.DUAN.Dashboard;
using System;
using MODELS;
namespace BE.Controllers.DUAN
{
    // QLDA - API dashboard tài chính dự án (đọc VIEW vw_DUAN_TAICHINH). Chỉ đọc.
    // Chưa gắn [AttributePermission] (giống các API QLDA mới) — thêm quyền XEM khi lên production.
    [Route("api/[controller]")]
    [ApiController]
    public class DashboardTaiChinhController : BaseController<DashboardTaiChinhController>
    {
        private readonly IDashboardTaiChinhService _service;

        public DashboardTaiChinhController(IDashboardTaiChinhService service)
        {
            _service = service;
        }

        private IActionResult Wrap<T>(BaseResponse<T> result)
        {
            if (result.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, result.Message));
            return Ok(new ApiOkResponse(result.Data));
        }

        [AttributePermission(Action = ActionType.XEM)]   // 10/12: thiếu thuộc tính → SercurityFilter chặn mọi người
        [HttpPost, Route("get-all")]
        public IActionResult GetAll()
        {
            try { return Wrap(_service.GetAll()); }
            catch (Exception ex) { LogError("DashboardTaiChinh/get-all", ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }
    }
}
