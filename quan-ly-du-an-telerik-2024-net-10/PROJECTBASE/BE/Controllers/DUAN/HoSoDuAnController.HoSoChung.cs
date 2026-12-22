using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.DependencyInjection;
using MODELS.COMMON;
using REPONSITORY.DUAN.BAOCAOMAU;

namespace BE.Controllers.DUAN;

// 04/12/2026 — «Hồ sơ chung» 5 tab (hình Drive nhóm 5): mẫu chung · dự án · đang quyết toán · đã quyết toán · lưu trữ.
// Chỉ đọc, DÙNG CHUNG quyền XEM màn «Hồ sơ dự án» — không tạo quyền mới. SQL: DOCUMENTS/DuAn/hoso_chung_5tab_04-12.sql
public partial class HoSoDuAnController
{
    [HttpPost, Route("hsc-ds")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult HoSoChungDs(BaoCaoMauRequest r)
    {
        try
        {
            var kq = HttpContext.RequestServices.GetRequiredService<IBaoCaoMauService>().HoSoChung(r);
            if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
            return Ok(new ApiOkResponse(kq.Data));
        }
        catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "hosoduan/hsc-ds: " + ex.Message)); }
    }

    // 11/12/2026 — hạn sử dụng hồ sơ (Mô tả smartbee 2.4): đọc = XEM, ghi (lưu hàng loạt / phục hồi) = CAPNHAT «Hồ sơ dự án». SQL DOCUMENTS/DuAn/hoso_hansudung_11-12.sql
    [HttpPost, Route("hsc-han-doc")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult HoSoHanDoc(BaoCaoMauRequest r) => HoSoHanGoi(r, false);
    [HttpPost, Route("hsc-han-ghi")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult HoSoHanGhi(BaoCaoMauRequest r) => HoSoHanGoi(r, true);
    private IActionResult HoSoHanGoi(BaoCaoMauRequest r, bool ghi)
    {
        try
        {
            var kq = HttpContext.RequestServices.GetRequiredService<IBaoCaoMauService>().HoSoHan(r ?? new BaoCaoMauRequest(), ghi);
            if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
            return Ok(new ApiOkResponse(kq.Data));
        }
        catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "hosoduan/hsc-han: " + ex.Message)); }
    }

    // Kho lưu trữ (hình «kho w/x»): xem = XEM, ghi (kho, phông, giao nộp, huỷ, mượn/trả) = CAPNHAT «Hồ sơ dự án». SQL DOCUMENTS/DuAn/kho_luutru_04-12.sql
    [HttpPost, Route("lt-doc")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult LuuTruDoc(BaoCaoMauRequest r) => LuuTruGoi(r, false);
    [HttpPost, Route("lt-ghi")]
    [AttributePermission(Action = ActionType.CAPNHAT)]
    public IActionResult LuuTruGhi(BaoCaoMauRequest r) => LuuTruGoi(r, true);
    private IActionResult LuuTruGoi(BaoCaoMauRequest r, bool ghi)
    {
        try
        {
            var kq = HttpContext.RequestServices.GetRequiredService<IBaoCaoMauService>().LuuTru(r ?? new BaoCaoMauRequest(), ghi);
            if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
            return Ok(new ApiOkResponse(kq.Data));
        }
        catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "hosoduan/lt: " + ex.Message)); }
    }
}
