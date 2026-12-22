using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.DependencyInjection;
using MODELS.COMMON;
using REPONSITORY.HETHONG.TOCHUC;

namespace BE.Controllers.DUAN;

// 03/12/2026 — Phiếu giao nhận hồ sơ quyết toán: api/hosoduan/hsqt-*. DÙNG CHUNG quyền màn «Hồ sơ dự án» (và phân hệ Dự án qua X-SB-PH):
// xem = XEM, lưu = CAPNHAT — không tạo quyền mới. SQL: DOCUMENTS/HeThong/tochuc_hosoquyettoan_03-12.sql
public partial class HoSoDuAnController
{
    private IActionResult HsqtBat(System.Func<IToChucService, MODELS.BaseResponse<object>> f, string ten)
    {
        try
        {
            var kq = f(HttpContext.RequestServices.GetRequiredService<IToChucService>());
            if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
            return Ok(new ApiOkResponse(kq.Data));
        }
        catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "hosoduan/" + ten + ": " + ex.Message)); }
    }
    [HttpPost, Route("hsqt-ds")][AttributePermission(Action = ActionType.XEM)] public IActionResult HsqtDs(ToChucRequest r) => HsqtBat(s => s.HsqtDanhSach(r ?? new()), "hsqt-ds");
    [HttpPost, Route("hsqt-doc")][AttributePermission(Action = ActionType.XEM)] public IActionResult HsqtDoc(ToChucRequest r) => HsqtBat(s => s.HsqtDoc(r ?? new()), "hsqt-doc");
    [HttpPost, Route("hsqt-nguon")][AttributePermission(Action = ActionType.XEM)] public IActionResult HsqtNguon(ToChucRequest r) => HsqtBat(s => s.HsqtNguon(r ?? new()), "hsqt-nguon");
    [HttpPost, Route("hsqt-luu")][AttributePermission(Action = ActionType.CAPNHAT)] public IActionResult HsqtLuu(ToChucRequest r) => HsqtBat(s => s.HsqtLuu(r ?? new()), "hsqt-luu");
}
