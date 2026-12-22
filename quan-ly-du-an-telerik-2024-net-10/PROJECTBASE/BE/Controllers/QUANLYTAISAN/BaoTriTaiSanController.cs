using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using REPONSITORY.QUANLYTAISAN;

namespace BE.Controllers.QUANLYTAISAN
{
    // api/taisan-baotri/* (01/12/2026) — bảo trì tài sản (Odoo Maintenance). FE /ThongTinTaiSan/BaoTriApi/{id} kiểm quyền
    // phân hệ Tài sản (Xem / Thêm-Sửa / Xóa) trước khi chuyển tiếp, giống mẫu api/ketoan-tienich.
    // 10/12/2026: mọi route trước NONE → xét quyền phân hệ Tài sản (thongtintaisan) giống cầu nối FE /ThongTinTaiSan/BaoTriApi (xem / thêm-sửa / xoá).
    [Route("api/taisan-baotri")]
    [ApiController]
    public class BaoTriTaiSanController : BaseController<BaoTriTaiSanController>
    {
        private readonly IBaoTriTaiSanService _svc;
        public BaoTriTaiSanController(IBaoTriTaiSanService svc) { _svc = svc; }
        private IActionResult Bat(System.Func<MODELS.BaseResponse<object>> f, string ten)
        {
            try { var kq = f(); return kq.Error ? Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message)) : Ok(new ApiOkResponse(kq.Data)); }
            catch (System.Exception ex) { LogError("taisan-baotri/" + ten, ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }
        [HttpPost, Route("tong-quan")][AttributePermission(Action = ActionType.XEM, Controller = "thongtintaisan")] public IActionResult TongQuan(BaoTriRequest r) => Bat(() => _svc.TongQuan(r ?? new()), "tong-quan");
        [HttpPost, Route("tai-san")][AttributePermission(Action = ActionType.XEM, Controller = "thongtintaisan")] public IActionResult TaiSan(BaoTriRequest r) => Bat(() => _svc.TaiSan(r ?? new()), "tai-san");
        [HttpPost, Route("ke-hoach")][AttributePermission(Action = ActionType.XEM, Controller = "thongtintaisan")] public IActionResult KeHoach(BaoTriRequest r) => Bat(() => _svc.KeHoachDs(r ?? new()), "ke-hoach");
        [HttpPost, Route("ke-hoach-luu")][AttributePermission(Action = ActionType.CAPNHAT, HoacAction = ActionType.THEMMOI, Controller = "thongtintaisan")] public IActionResult KeHoachLuu(BaoTriRequest r) => Bat(() => _svc.KeHoachLuu(r ?? new()), "ke-hoach-luu");
        [HttpPost, Route("ke-hoach-xoa")][AttributePermission(Action = ActionType.XOA, Controller = "thongtintaisan")] public IActionResult KeHoachXoa(BaoTriRequest r) => Bat(() => _svc.KeHoachXoa(r ?? new()), "ke-hoach-xoa");
        [HttpPost, Route("phieu")][AttributePermission(Action = ActionType.XEM, Controller = "thongtintaisan")] public IActionResult Phieu(BaoTriRequest r) => Bat(() => _svc.PhieuDs(r ?? new()), "phieu");
        [HttpPost, Route("phieu-luu")][AttributePermission(Action = ActionType.CAPNHAT, HoacAction = ActionType.THEMMOI, Controller = "thongtintaisan")] public IActionResult PhieuLuu(BaoTriRequest r) => Bat(() => _svc.PhieuLuu(r ?? new()), "phieu-luu");
        [HttpPost, Route("phieu-chuyen")][AttributePermission(Action = ActionType.CAPNHAT, HoacAction = ActionType.THEMMOI, Controller = "thongtintaisan")] public IActionResult PhieuChuyen(BaoTriRequest r) => Bat(() => _svc.PhieuChuyen(r ?? new()), "phieu-chuyen");
        [HttpPost, Route("phieu-xoa")][AttributePermission(Action = ActionType.XOA, Controller = "thongtintaisan")] public IActionResult PhieuXoa(BaoTriRequest r) => Bat(() => _svc.PhieuXoa(r ?? new()), "phieu-xoa");
        [HttpPost, Route("tao-phieu")][AttributePermission(Action = ActionType.CAPNHAT, HoacAction = ActionType.THEMMOI, Controller = "thongtintaisan")] public IActionResult TaoPhieu(BaoTriRequest r) => Bat(() => _svc.TaoPhieuTuKeHoach(r ?? new()), "tao-phieu");
    }
}
