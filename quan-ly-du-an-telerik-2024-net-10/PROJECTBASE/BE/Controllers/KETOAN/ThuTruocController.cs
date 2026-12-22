using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using REPONSITORY.KETOAN;

namespace BE.Controllers.KETOAN
{
    // api/thutruoc/* — Thu trước trọn gói / tạm ứng hợp đồng, cấn trừ dần vào đợt thanh toán (Phase 16, 30/11/2026).
    [Route("api/thutruoc")]
    [ApiController]
    public class ThuTruocController : BaseController<ThuTruocController>
    {
        private readonly IThuTruocService _svc;
        public ThuTruocController(IThuTruocService svc) { _svc = svc; }
        private IActionResult Bat(System.Func<MODELS.BaseResponse<object>> f, string ten)
        {
            try
            {
                var kq = f();
                if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
                return Ok(new ApiOkResponse(kq.Data));
            }
            catch (System.Exception ex) { LogError("thutruoc/" + ten, ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }

        [HttpPost, Route("du-lieu")]
        [AttributePermission(Action = ActionType.XEM, Controller = "quanlyduan")]   // 10/12/2026: trước NONE; dùng chung quyền màn Quản lý dự án như api/DauThauHopDong (FE gọi từ Đấu thầu)
        public IActionResult DuLieu(ThuTruocRequest request) => Bat(() => _svc.DuLieu(request?.HopDongId ?? System.Guid.Empty), "du-lieu");

        [HttpPost, Route("gan-phieu-thu")]
        [AttributePermission(Action = ActionType.CAPNHAT, Controller = "quanlyduan")]   // 10/12/2026: trước NONE; dùng chung quyền màn Quản lý dự án như api/DauThauHopDong (FE gọi từ Đấu thầu)
        public IActionResult GanPhieuThu(ThuTruocRequest request) => Bat(() => _svc.GanPhieuThu(request ?? new ThuTruocRequest()), "gan-phieu-thu");

        [HttpPost, Route("can-tru")]
        [AttributePermission(Action = ActionType.CAPNHAT, Controller = "quanlyduan")]   // 10/12/2026: trước NONE; dùng chung quyền màn Quản lý dự án như api/DauThauHopDong (FE gọi từ Đấu thầu)
        public IActionResult CanTru(ThuTruocRequest request) => Bat(() => _svc.CanTru(request ?? new ThuTruocRequest()), "can-tru");

        [HttpPost, Route("xoa")]
        [AttributePermission(Action = ActionType.CAPNHAT, Controller = "quanlyduan")]   // 10/12/2026: trước NONE; dùng chung quyền màn Quản lý dự án như api/DauThauHopDong (FE gọi từ Đấu thầu)
        public IActionResult Xoa(ThuTruocRequest request) => Bat(() => _svc.Xoa(request?.Id ?? System.Guid.Empty), "xoa");

        // VietQR (tạo mã tại FE, không gọi dịch vụ ngoài): danh sách tài khoản nhận tiền của công ty
        [HttpPost, Route("taikhoan-nhan")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult TaiKhoanNhan() => Bat(() => _svc.TaiKhoanNhan(), "taikhoan-nhan");
    }
}
