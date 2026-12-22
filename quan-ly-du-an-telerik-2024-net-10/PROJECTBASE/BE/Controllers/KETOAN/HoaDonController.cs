using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using REPONSITORY.KETOAN;

namespace BE.Controllers.KETOAN
{
    // api/hoadon/* — Hóa đơn điện tử (KT_HOADON). Đường dẫn trùng URL_API.HD_* phía FE (30/11/2026: trước chỉ mock demo có).
    [Route("api/hoadon")]
    [ApiController]
    public class HoaDonController : BaseController<HoaDonController>
    {
        private readonly IHoaDonService _svc;
        public HoaDonController(IHoaDonService svc) { _svc = svc; }
        private IActionResult Bat<TD>(System.Func<MODELS.BaseResponse<TD>> f, string ten)
        {
            try
            {
                var kq = f();
                if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
                return Ok(new ApiOkResponse(kq.Data));
            }
            catch (System.Exception ex) { LogError("hoadon/" + ten, ex); return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }

        [HttpPost, Route("list")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult List(HdListRequest request) => Bat(() => _svc.List(request ?? new HdListRequest()), "list");

        [HttpPost, Route("khach-hang")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult KhachHang() => Bat(() => _svc.KhachHang(), "khach-hang");

        [HttpPost, Route("save")]
        [AttributePermission(Action = ActionType.CAPNHAT, HoacAction = ActionType.THEMMOI, Controller = "ketoan")]   // 10/12/2026: trước NONE — ai đăng nhập cũng ghi sổ kế toán được; nay xét quyền màn Kế toán
        public IActionResult Save([FromBody] System.Text.Json.JsonElement payload) => Bat(() => _svc.Save(payload), "save");

        [HttpPost, Route("delete")]
        [AttributePermission(Action = ActionType.XOA, Controller = "ketoan")]   // 10/12/2026: trước NONE — ai đăng nhập cũng ghi sổ kế toán được; nay xét quyền màn Kế toán
        public IActionResult Delete(KtIdRequest request) => Bat(() => _svc.Delete(request?.Id ?? System.Guid.Empty), "delete");

        [HttpPost, Route("thue-ke")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult ThueKe(HdListRequest request) => Bat(() => _svc.ThueKe(request ?? new HdListRequest()), "thue-ke");

        // Xuất HĐ từ đợt thanh toán hợp đồng → hóa đơn bán ra nháp (nối ChungTuGocType = DOTTHANHTOAN)
        [HttpPost, Route("xuat-tu-dot")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult XuatTuDot(HdXuatTuDotRequest request) => Bat(() => _svc.XuatTuDot(request), "xuat-tu-dot");

        // Xuất HĐ kỳ thuê bao (hợp đồng định kỳ) → hóa đơn nháp + dời ngày xuất kế tiếp
        [HttpPost, Route("xuat-thue-bao")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult XuatThueBao(HdXuatThueBaoRequest request) => Bat(() => _svc.XuatThueBao(request), "xuat-thue-bao");
    }
}
