using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using REPONSITORY.QUANLYNHANSU.PHEPTON;

namespace BE.Controllers.QUANLYNHANSU
{
    // api/phepton/* — Phép tồn luỹ kế: tồn đầu kỳ + mức năm - đã nghỉ - đang xử lý = còn lại; kết chuyển năm (30/11/2026).
    [Route("api/phepton")]
    [ApiController]
    public class PhepTonController : BaseController<PhepTonController>
    {
        private readonly IPhepTonService _svc;
        public PhepTonController(IPhepTonService svc) { _svc = svc; }

        private IActionResult Bat(System.Func<MODELS.BaseResponse<object>> f, string ten)
        {
            try
            {
                var kq = f();
                if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
                return Ok(new ApiOkResponse(kq.Data));
            }
            catch (System.Exception ex) { LogError("phepton/" + ten, ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }

        [HttpPost, Route("danh-sach")][AttributePermission(Action = ActionType.XEM)] public IActionResult DanhSach(PhepTonRequest r) => Bat(() => _svc.DanhSach(r ?? new()), "danh-sach");
        [HttpPost, Route("loai-phep")][AttributePermission(Action = ActionType.XEM)] public IActionResult LoaiPhep(PhepTonRequest r) => Bat(() => _svc.LoaiPhep(r ?? new()), "loai-phep");
        [HttpPost, Route("luu")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult Luu(PhepTonRequest r) => Bat(() => _svc.Luu(r ?? new()), "luu");
        [HttpPost, Route("ket-chuyen")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult KetChuyen(PhepTonRequest r) => Bat(() => _svc.KetChuyen(r ?? new()), "ket-chuyen");
    }
}
