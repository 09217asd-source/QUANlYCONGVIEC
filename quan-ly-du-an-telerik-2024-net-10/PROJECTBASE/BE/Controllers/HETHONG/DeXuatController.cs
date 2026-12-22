using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using REPONSITORY.HETHONG;

namespace BE.Controllers.HETHONG
{
    // api/dexuat/* (01/12/2026) — đề xuất & phê duyệt nhiều cấp dùng chung. Mọi người dùng đăng nhập đều gửi/duyệt được;
    // quyền xem/duyệt/rút lại kiểm trong service (người đề xuất, người duyệt đúng bước, admin/ceo).
    [Route("api/dexuat")]
    [ApiController]
    public class DeXuatController : BaseController<DeXuatController>
    {
        private readonly IDeXuatService _svc;
        public DeXuatController(IDeXuatService svc) { _svc = svc; }
        private IActionResult Bat(System.Func<MODELS.BaseResponse<object>> f, string ten)
        {
            try { var kq = f(); return kq.Error ? Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message)) : Ok(new ApiOkResponse(kq.Data)); }
            catch (System.Exception ex) { LogError("dexuat/" + ten, ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }
        [HttpPost, Route("danh-sach")][AttributePermission(Action = ActionType.NONE)] public IActionResult DanhSach(DeXuatRequest r) => Bat(() => _svc.DanhSach(r ?? new()), "danh-sach");
        [HttpPost, Route("dem")][AttributePermission(Action = ActionType.NONE)] public IActionResult Dem(DeXuatRequest r) => Bat(() => _svc.Dem(r ?? new()), "dem");
        [HttpPost, Route("chi-tiet")][AttributePermission(Action = ActionType.NONE)] public IActionResult ChiTiet(DeXuatRequest r) => Bat(() => _svc.ChiTiet(r ?? new()), "chi-tiet");
        [HttpPost, Route("luu")][AttributePermission(Action = ActionType.NONE)] public IActionResult Luu(DeXuatRequest r) => Bat(() => _svc.Luu(r ?? new()), "luu");
        [HttpPost, Route("duyet")][AttributePermission(Action = ActionType.NONE)] public IActionResult Duyet(DeXuatRequest r) => Bat(() => _svc.Duyet(r ?? new()), "duyet");
        [HttpPost, Route("rut-lai")][AttributePermission(Action = ActionType.NONE)] public IActionResult RutLai(DeXuatRequest r) => Bat(() => _svc.RutLai(r ?? new()), "rut-lai");
        [HttpPost, Route("xoa")][AttributePermission(Action = ActionType.NONE)] public IActionResult Xoa(DeXuatRequest r) => Bat(() => _svc.Xoa(r ?? new()), "xoa");
    }
}
