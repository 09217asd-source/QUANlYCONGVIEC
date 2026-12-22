using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using REPONSITORY.QUANLYNHANSU.CHILUONG;

namespace BE.Controllers.QUANLYNHANSU
{
    // api/chiluong/* — Chi lương tháng: nhập file chuyển khoản → danh sách người được trả lương (30/11/2026). Quyền kiểm trong service.
    [Route("api/chiluong")]
    [ApiController]
    public class ChiLuongController : BaseController<ChiLuongController>
    {
        private readonly IChiLuongService _svc;
        public ChiLuongController(IChiLuongService svc) { _svc = svc; }
        private IActionResult Bat(System.Func<MODELS.BaseResponse<object>> f, string ten)
        {
            try
            {
                var kq = f();
                if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
                return Ok(new ApiOkResponse(kq.Data));
            }
            catch (System.Exception ex) { LogError("chiluong/" + ten, ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }
        // Quyền chi lương (ceo HOẶC vai trò quản trị) kiểm ở service ChiLuongService.Quyen() — mọi action gọi Quyen() đầu tiên.
        [HttpPost, Route("danh-sach")][AttributePermission(Action = ActionType.NONE)] public IActionResult DanhSach(ChiLuongLoRequest r) => Bat(() => _svc.DanhSach(r ?? new()), "danh-sach");
        [HttpPost, Route("nhan-su")][AttributePermission(Action = ActionType.NONE)] public IActionResult NhanSu(ChiLuongLoRequest r) => Bat(() => _svc.NhanSu(r ?? new()), "nhan-su");
        [HttpPost, Route("nhap")][AttributePermission(Action = ActionType.NONE)][RequestSizeLimit(8_000_000)] public IActionResult Nhap(ChiLuongLoRequest r) => Bat(() => _svc.Nhap(r ?? new()), "nhap");
        [HttpPost, Route("gan")][AttributePermission(Action = ActionType.NONE)] public IActionResult Gan(ChiLuongLoRequest r) => Bat(() => _svc.Gan(r ?? new()), "gan");
        [HttpPost, Route("xoa-lo")][AttributePermission(Action = ActionType.NONE)] public IActionResult XoaLo(ChiLuongLoRequest r) => Bat(() => _svc.XoaLo(r ?? new()), "xoa-lo");
        [HttpPost, Route("khoa")][AttributePermission(Action = ActionType.NONE)] public IActionResult Khoa(ChiLuongLoRequest r) => Bat(() => _svc.Khoa(r ?? new()), "khoa");
        [HttpPost, Route("canh-bao")][AttributePermission(Action = ActionType.NONE)] public IActionResult CanhBao(ChiLuongLoRequest r) => Bat(() => _svc.CanhBao(r ?? new()), "canh-bao");
        [HttpPost, Route("ap-dung")][AttributePermission(Action = ActionType.NONE)] public IActionResult ApDung(ChiLuongLoRequest r) => Bat(() => _svc.ApDung(r ?? new()), "ap-dung");
    }
}
