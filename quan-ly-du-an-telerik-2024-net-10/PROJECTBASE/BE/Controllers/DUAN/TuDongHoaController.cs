using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using REPONSITORY.DUAN;

namespace BE.Controllers.DUAN
{
    // api/tudong/* (01/12/2026) — luật tự động hoá công việc. Sửa luật / chạy ngay: admin/ceo (kiểm trong service).
    [Route("api/tudong")]
    [ApiController]
    public class TuDongHoaController : BaseController<TuDongHoaController>
    {
        private readonly ITuDongHoaService _svc;
        public TuDongHoaController(ITuDongHoaService svc) { _svc = svc; }
        private IActionResult Bat(System.Func<MODELS.BaseResponse<object>> f, string ten)
        {
            try { var kq = f(); return kq.Error ? Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message)) : Ok(new ApiOkResponse(kq.Data)); }
            catch (System.Exception ex) { LogError("tudong/" + ten, ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }
        [HttpPost, Route("danh-sach")][AttributePermission(Action = ActionType.NONE)] public IActionResult DanhSach(TuDongRequest r) => Bat(() => _svc.DanhSach(r ?? new()), "danh-sach");
        [HttpPost, Route("luu")][AttributePermission(Action = ActionType.NONE)] public IActionResult Luu(TuDongRequest r) => Bat(() => _svc.Luu(r ?? new()), "luu");
        [HttpPost, Route("nhat-ky")][AttributePermission(Action = ActionType.NONE)] public IActionResult NhatKy(TuDongRequest r) => Bat(() => _svc.NhatKy(r ?? new()), "nhat-ky");
        [HttpPost, Route("chay-ngay")][AttributePermission(Action = ActionType.NONE)] public IActionResult ChayNgay(TuDongRequest r) => Bat(() => _svc.ChayNgay(r ?? new()), "chay-ngay");
    }
}
