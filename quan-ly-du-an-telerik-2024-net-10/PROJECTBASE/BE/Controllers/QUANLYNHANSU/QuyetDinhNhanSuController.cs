using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using REPONSITORY.QUANLYNHANSU.QUYETDINHNHANSU;

namespace BE.Controllers.QUANLYNHANSU
{
    // api/quyetdinhnhansu/* — Quyết định nhân sự: bổ nhiệm / điều chuyển / nghỉ việc (kèm bàn giao), tự áp hiệu lực + ghi lịch sử (30/11/2026).
    [Route("api/quyetdinhnhansu")]
    [ApiController]
    public class QuyetDinhNhanSuController : BaseController<QuyetDinhNhanSuController>
    {
        private readonly IQuyetDinhNhanSuService _svc;
        public QuyetDinhNhanSuController(IQuyetDinhNhanSuService svc) { _svc = svc; }

        private IActionResult Bat(System.Func<MODELS.BaseResponse<object>> f, string ten)
        {
            try
            {
                var kq = f();
                if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
                return Ok(new ApiOkResponse(kq.Data));
            }
            catch (System.Exception ex) { LogError("quyetdinhnhansu/" + ten, ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }

        [HttpPost, Route("danh-sach")][AttributePermission(Action = ActionType.XEM)] public IActionResult DanhSach(QuyetDinhNhanSuRequest r) => Bat(() => _svc.DanhSach(r ?? new()), "danh-sach");
        [HttpPost, Route("chi-tiet")][AttributePermission(Action = ActionType.XEM)] public IActionResult ChiTiet(QuyetDinhNhanSuRequest r) => Bat(() => _svc.ChiTiet(r ?? new()), "chi-tiet");
        [HttpPost, Route("luu")][AttributePermission(Action = ActionType.THEMMOI)] public IActionResult Luu(QuyetDinhNhanSuRequest r) => Bat(() => _svc.Luu(r ?? new()), "luu");
        [HttpPost, Route("xoa")][AttributePermission(Action = ActionType.XOA)] public IActionResult Xoa(QuyetDinhNhanSuRequest r) => Bat(() => _svc.Xoa(r ?? new()), "xoa");

        [HttpPost, Route("dinh-kem-list")][AttributePermission(Action = ActionType.XEM)] public IActionResult DinhKemList(QuyetDinhNhanSuRequest r) => Bat(() => _svc.DinhKemDanhSach(r ?? new()), "dinh-kem-list");
        [HttpPost, Route("dinh-kem-luu")][AttributePermission(Action = ActionType.THEMMOI)][RequestSizeLimit(25_000_000)] public IActionResult DinhKemLuu(QuyetDinhNhanSuRequest r) => Bat(() => _svc.DinhKemLuu(r ?? new()), "dinh-kem-luu");
        [HttpPost, Route("dinh-kem-tai")][AttributePermission(Action = ActionType.XEM)] public IActionResult DinhKemTai(QuyetDinhNhanSuRequest r) => Bat(() => _svc.DinhKemTai(r ?? new()), "dinh-kem-tai");
        [HttpPost, Route("dinh-kem-xoa")][AttributePermission(Action = ActionType.XOA)] public IActionResult DinhKemXoa(QuyetDinhNhanSuRequest r) => Bat(() => _svc.DinhKemXoa(r ?? new()), "dinh-kem-xoa");
        // [06/12/2026] tệp đã xoá + phục hồi
        [HttpPost, Route("dinh-kem-daxoa")][AttributePermission(Action = ActionType.XEM)] public IActionResult DinhKemDaXoa(QuyetDinhNhanSuRequest r) => Bat(() => _svc.DinhKemDaXoa(r ?? new()), "dinh-kem-daxoa");
        [HttpPost, Route("dinh-kem-phuchoi")][AttributePermission(Action = ActionType.THEMMOI)] public IActionResult DinhKemPhucHoi(QuyetDinhNhanSuRequest r) => Bat(() => _svc.DinhKemPhucHoi(r ?? new()), "dinh-kem-phuchoi");
    }
}
