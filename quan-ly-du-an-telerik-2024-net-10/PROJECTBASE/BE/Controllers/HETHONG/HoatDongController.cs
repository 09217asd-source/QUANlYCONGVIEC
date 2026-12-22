using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using REPONSITORY.HETHONG;

namespace BE.Controllers.HETHONG
{
    // api/hoatdong/* (01/12/2026) — hoạt động & ghi chú dùng chung (Odoo Activities). Mọi người dùng đăng nhập đều dùng được;
    // quyền sửa/xóa kiểm trong service (người tạo, người được giao, admin/ceo).
    [Route("api/hoatdong")]
    [ApiController]
    public class HoatDongController : BaseController<HoatDongController>
    {
        private readonly IHoatDongService _svc;
        public HoatDongController(IHoatDongService svc) { _svc = svc; }
        private IActionResult Bat(System.Func<MODELS.BaseResponse<object>> f, string ten)
        {
            try { var kq = f(); return kq.Error ? Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message)) : Ok(new ApiOkResponse(kq.Data)); }
            catch (System.Exception ex) { LogError("hoatdong/" + ten, ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }
        [HttpPost, Route("danh-sach")][AttributePermission(Action = ActionType.NONE)] public IActionResult DanhSach(HoatDongRequest r) => Bat(() => _svc.DanhSach(r ?? new()), "danh-sach");
        [HttpPost, Route("cua-toi")][AttributePermission(Action = ActionType.NONE)] public IActionResult CuaToi(HoatDongRequest r) => Bat(() => _svc.CuaToi(r ?? new()), "cua-toi");
        [HttpPost, Route("luu")][AttributePermission(Action = ActionType.NONE)] public IActionResult Luu(HoatDongRequest r) => Bat(() => _svc.Luu(r ?? new()), "luu");
        [HttpPost, Route("xong")][AttributePermission(Action = ActionType.NONE)] public IActionResult Xong(HoatDongRequest r) => Bat(() => _svc.Xong(r ?? new()), "xong");
        [HttpPost, Route("huy")][AttributePermission(Action = ActionType.NONE)] public IActionResult Huy(HoatDongRequest r) => Bat(() => _svc.Huy(r ?? new()), "huy");
        [HttpPost, Route("xoa")][AttributePermission(Action = ActionType.NONE)] public IActionResult Xoa(HoatDongRequest r) => Bat(() => _svc.Xoa(r ?? new()), "xoa");
        [HttpPost, Route("nguoi-dung")][AttributePermission(Action = ActionType.NONE)] public IActionResult NguoiDung(HoatDongRequest r) => Bat(() => _svc.NguoiDung(r ?? new()), "nguoi-dung");
    }
}
