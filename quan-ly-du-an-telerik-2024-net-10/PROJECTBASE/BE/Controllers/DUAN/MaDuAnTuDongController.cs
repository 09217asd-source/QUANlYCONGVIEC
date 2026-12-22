using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using REPONSITORY.DUAN;

namespace BE.Controllers.DUAN
{
    // api/quanlyduan-ma/tu-dong (01/12/2026) — mã dự án kế tiếp «DA{năm}-{4 số}». Chỉ đọc.
    [Route("api/quanlyduan-ma")]
    [ApiController]
    public class MaDuAnTuDongController : BaseController<MaDuAnTuDongController>
    {
        private readonly IMaDuAnTuDongService _svc;
        public MaDuAnTuDongController(IMaDuAnTuDongService svc) { _svc = svc; }
        [HttpPost, Route("tu-dong")][AttributePermission(Action = ActionType.NONE)]
        public IActionResult TuDong()
        {
            var kq = _svc.Sinh();
            return kq.Error ? Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message)) : Ok(new ApiOkResponse(kq.Data));
        }
    }
}
