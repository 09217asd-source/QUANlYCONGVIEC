using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using REPONSITORY.HETHONG;

namespace BE.Controllers.HETHONG
{
    // api/kho-tailieu/* (01/12/2026) — kho tài liệu chung. Quyền xem/xoá kiểm trong service theo phạm vi thư mục (công ty / phòng ban / riêng).
    [Route("api/kho-tailieu")]
    [ApiController]
    public class KhoTaiLieuController : BaseController<KhoTaiLieuController>
    {
        private readonly IKhoTaiLieuService _svc;
        public KhoTaiLieuController(IKhoTaiLieuService svc) { _svc = svc; }
        private IActionResult Bat(System.Func<MODELS.BaseResponse<object>> f, string ten)
        {
            try { var kq = f(); return kq.Error ? Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message)) : Ok(new ApiOkResponse(kq.Data)); }
            catch (System.Exception ex) { LogError("kho-tailieu/" + ten, ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }
        [HttpPost, Route("cay")][AttributePermission(Action = ActionType.NONE)] public IActionResult Cay(KhoTaiLieuRequest r) => Bat(() => _svc.Cay(r ?? new()), "cay");
        [HttpPost, Route("tep")][AttributePermission(Action = ActionType.NONE)] public IActionResult Tep(KhoTaiLieuRequest r) => Bat(() => _svc.Tep(r ?? new()), "tep");
        [HttpPost, Route("thu-muc-luu")][AttributePermission(Action = ActionType.NONE)] public IActionResult ThuMucLuu(KhoTaiLieuRequest r) => Bat(() => _svc.ThuMucLuu(r ?? new()), "thu-muc-luu");
        [HttpPost, Route("thu-muc-xoa")][AttributePermission(Action = ActionType.NONE)] public IActionResult ThuMucXoa(KhoTaiLieuRequest r) => Bat(() => _svc.ThuMucXoa(r ?? new()), "thu-muc-xoa");
        [HttpPost, Route("tai-len")][AttributePermission(Action = ActionType.NONE)][RequestSizeLimit(60_000_000)] public IActionResult TaiLen(KhoTaiLieuRequest r) => Bat(() => _svc.TaiLen(r ?? new()), "tai-len");
        [HttpPost, Route("tai-ve")][AttributePermission(Action = ActionType.NONE)] public IActionResult TaiVe(KhoTaiLieuRequest r) => Bat(() => _svc.TaiVe(r ?? new()), "tai-ve");
        [HttpPost, Route("phien-ban")][AttributePermission(Action = ActionType.NONE)] public IActionResult PhienBan(KhoTaiLieuRequest r) => Bat(() => _svc.PhienBan(r ?? new()), "phien-ban");
        [HttpPost, Route("tep-xoa")][AttributePermission(Action = ActionType.NONE)] public IActionResult TepXoa(KhoTaiLieuRequest r) => Bat(() => _svc.TepXoa(r ?? new()), "tep-xoa");
    }
}
