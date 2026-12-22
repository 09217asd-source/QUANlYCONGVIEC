using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using REPONSITORY.KETOAN;

namespace BE.Controllers.KETOAN
{
    // api/doisoat/* — Đối soát sao kê ngân hàng → phiếu thu nháp (Phase 17, 30/11/2026)
    [Route("api/doisoat")]
    [ApiController]
    public class DoiSoatController : BaseController<DoiSoatController>
    {
        private readonly IDoiSoatService _svc;
        public DoiSoatController(IDoiSoatService svc) { _svc = svc; }
        private IActionResult Bat(System.Func<MODELS.BaseResponse<object>> f, string ten)
        {
            try
            {
                var kq = f();
                if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
                return Ok(new ApiOkResponse(kq.Data));
            }
            catch (System.Exception ex) { LogError("doisoat/" + ten, ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }

        [HttpPost, Route("goi-y")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GoiY(SaoKeRequest request) => Bat(() => _svc.GoiY(request ?? new SaoKeRequest()), "goi-y");

        [HttpPost, Route("ghi")]
        [AttributePermission(Action = ActionType.CAPNHAT, HoacAction = ActionType.THEMMOI, Controller = "ketoan")]   // 10/12/2026: trước NONE — ai đăng nhập cũng ghi sổ kế toán được; nay xét quyền màn Kế toán
        public IActionResult Ghi(SaoKeRequest request) => Bat(() => _svc.Ghi(request ?? new SaoKeRequest()), "ghi");
    }
}
