using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using REPONSITORY.HETHONG;

namespace BE.Controllers.HETHONG
{
    // api/cuochop/* (01/12/2026) — biên bản cuộc họp. Quyền sửa kiểm trong service (người tạo / chủ trì / thư ký / admin, ceo).
    [Route("api/cuochop")]
    [ApiController]
    public class CuocHopController : BaseController<CuocHopController>
    {
        private readonly ICuocHopService _svc;
        public CuocHopController(ICuocHopService svc) { _svc = svc; }
        private IActionResult Bat(System.Func<MODELS.BaseResponse<object>> f, string ten)
        {
            try { var kq = f(); return kq.Error ? Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message)) : Ok(new ApiOkResponse(kq.Data)); }
            catch (System.Exception ex) { LogError("cuochop/" + ten, ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }
        [HttpPost, Route("danh-sach")][AttributePermission(Action = ActionType.NONE)] public IActionResult DanhSach(CuocHopRequest r) => Bat(() => _svc.DanhSach(r ?? new()), "danh-sach");
        [HttpPost, Route("chi-tiet")][AttributePermission(Action = ActionType.NONE)] public IActionResult ChiTiet(CuocHopRequest r) => Bat(() => _svc.ChiTiet(r ?? new()), "chi-tiet");
        [HttpPost, Route("luu")][AttributePermission(Action = ActionType.NONE)] public IActionResult Luu(CuocHopRequest r) => Bat(() => _svc.Luu(r ?? new()), "luu");
        [HttpPost, Route("xoa")][AttributePermission(Action = ActionType.NONE)] public IActionResult Xoa(CuocHopRequest r) => Bat(() => _svc.Xoa(r ?? new()), "xoa");
        [HttpPost, Route("viec-luu")][AttributePermission(Action = ActionType.NONE)] public IActionResult ViecLuu(CuocHopRequest r) => Bat(() => _svc.ViecLuu(r ?? new()), "viec-luu");
        [HttpPost, Route("viec-xoa")][AttributePermission(Action = ActionType.NONE)] public IActionResult ViecXoa(CuocHopRequest r) => Bat(() => _svc.ViecXoa(r ?? new()), "viec-xoa");
        [HttpPost, Route("tao-cong-viec")][AttributePermission(Action = ActionType.NONE)] public IActionResult TaoCongViec(CuocHopRequest r) => Bat(() => _svc.TaoCongViec(r ?? new()), "tao-cong-viec");
        [HttpPost, Route("dat-phong")][AttributePermission(Action = ActionType.NONE)] public IActionResult DatPhong(CuocHopRequest r) => Bat(() => _svc.DatPhong(r ?? new()), "dat-phong");
    }
}
