using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.DependencyInjection;
using MODELS.COMMON;
using REPONSITORY.HETHONG.THONGBAOCAPNHAT;

namespace BE.Controllers.NHOMCHUCNANGQUANLYHETHONG
{
    // 12/12/2026 — Luồng duyệt chung (chi phí tự chi / lịch công tác / chứng từ / phiếu nhập): api/cauhinhhethong/dc-*.
    // Mọi tài khoản đăng nhập (không tạo quyền mới); SP sp_HT_DuyetChung chỉ trả phiếu của mình (gửi / được giao duyệt)
    // và chặn duyệt / trả lại khi không phải người duyệt được giao hoặc ceo.
    public partial class CauHinhHeThongController
    {
        private IActionResult DcBat(System.Func<IDuyetChungService, MODELS.BaseResponse<object>> f)
        {
            try
            {
                var kq = f(HttpContext.RequestServices.GetRequiredService<IDuyetChungService>());
                if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
                return Ok(new ApiOkResponse(kq.Data));
            }
            catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }
        [AttributePermission(Action = ActionType.NONE)]
        [HttpPost, Route("dc-ds")] public IActionResult DcDs(DuyetChungRequest r) => DcBat(s => s.DanhSach(r ?? new()));
        [AttributePermission(Action = ActionType.NONE)]
        [HttpPost, Route("dc-xem")] public IActionResult DcXem(DuyetChungRequest r) => DcBat(s => s.Xem(r ?? new()));
        [AttributePermission(Action = ActionType.NONE)]
        [HttpPost, Route("dc-trangthai")] public IActionResult DcTrangThai(DuyetChungRequest r) => DcBat(s => s.TrangThai(r ?? new()));
        [AttributePermission(Action = ActionType.NONE)]
        [HttpPost, Route("dc-duyet")] public IActionResult DcDuyet(DuyetChungRequest r) => DcBat(s => s.XuLy("duyet", r ?? new()));
        [AttributePermission(Action = ActionType.NONE)]
        [HttpPost, Route("dc-tralai")] public IActionResult DcTraLai(DuyetChungRequest r) => DcBat(s => s.XuLy("tralai", r ?? new()));
        [AttributePermission(Action = ActionType.NONE)]
        [HttpPost, Route("dc-guilai")] public IActionResult DcGuiLai(DuyetChungRequest r) => DcBat(s => s.XuLy("guilai", r ?? new()));
    }
}
