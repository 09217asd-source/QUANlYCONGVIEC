using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using REPONSITORY.HETHONG;

namespace BE.Controllers.HETHONG
{
    // api/phonghop/* (01/12/2026) — đặt phòng họp / thiết bị dùng chung. Quyền kiểm trong service (quản trị danh mục: admin/ceo; sửa/huỷ: người đặt hoặc quản trị).
    [Route("api/phonghop")]
    [ApiController]
    public class PhongHopController : BaseController<PhongHopController>
    {
        private readonly IPhongHopService _svc;
        public PhongHopController(IPhongHopService svc) { _svc = svc; }
        private IActionResult Bat(System.Func<MODELS.BaseResponse<object>> f, string ten)
        {
            try { var kq = f(); return kq.Error ? Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message)) : Ok(new ApiOkResponse(kq.Data)); }
            catch (System.Exception ex) { LogError("phonghop/" + ten, ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }
        [HttpPost, Route("phong")][AttributePermission(Action = ActionType.NONE)] public IActionResult Phong(PhongHopRequest r) => Bat(() => _svc.Phong(r ?? new()), "phong");
        [HttpPost, Route("phong-luu")][AttributePermission(Action = ActionType.NONE)] public IActionResult PhongLuu(PhongHopRequest r) => Bat(() => _svc.PhongLuu(r ?? new()), "phong-luu");
        [HttpPost, Route("lich")][AttributePermission(Action = ActionType.NONE)] public IActionResult Lich(PhongHopRequest r) => Bat(() => _svc.Lich(r ?? new()), "lich");
        [HttpPost, Route("dat")][AttributePermission(Action = ActionType.NONE)] public IActionResult Dat(PhongHopRequest r) => Bat(() => _svc.Dat(r ?? new()), "dat");
        [HttpPost, Route("huy")][AttributePermission(Action = ActionType.NONE)] public IActionResult Huy(PhongHopRequest r) => Bat(() => _svc.Huy(r ?? new()), "huy");
    }
}
