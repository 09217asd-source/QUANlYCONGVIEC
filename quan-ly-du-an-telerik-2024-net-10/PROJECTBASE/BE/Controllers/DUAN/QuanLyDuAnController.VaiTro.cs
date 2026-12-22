using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.DependencyInjection;
using MODELS.COMMON;
using REPONSITORY.DUAN.BAOCAOMAU;

namespace BE.Controllers.DUAN;

// 05/12/2026 — popup Thêm/Sửa dự án: Tester / Code phối hợp / Test phối hợp (hình Drive «smartbee DA MỚI»).
// DÙNG CHUNG quyền XEM «Quản lý dự án» (popup Thêm cần THEMMOI, Sửa cần CAPNHAT — nên không gắn 1 quyền ghi cố định);
// SP sp_DUAN_VaiTro tự kiểm khi ghi: quản trị / người chủ trì / người tạo dự án. SQL: DOCUMENTS/DuAn/duan_vaitro_tester_phoihop_05-12.sql
public partial class QuanLyDuAnController
{
    [HttpPost, Route("vaitro")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult VaiTroDuAnDoc(BaoCaoMauRequest r) => VaiTroDuAnGoi(r, false);

    [HttpPost, Route("vaitro-ghi")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult VaiTroDuAnGhi(BaoCaoMauRequest r) => VaiTroDuAnGoi(r, true);

    private IActionResult VaiTroDuAnGoi(BaoCaoMauRequest r, bool ghi)
    {
        try
        {
            var kq = HttpContext.RequestServices.GetRequiredService<IBaoCaoMauService>().VaiTroDuAn(r ?? new(), ghi);
            if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
            return Ok(new ApiOkResponse(kq.Data));
        }
        catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "vaitro: " + ex.Message)); }
    }

    // 09/12 — Danh mục Vai trò dự án (nhánh con Vị trí việc làm). ?tt=DOC|LUU|XOA; LUU/XOA tự kiểm quản trị trong SP.
    [HttpPost, Route("vaitro-danhmuc")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult VaiTroDanhMuc(BaoCaoMauRequest r)
    {
        var tt = Request.Query["tt"].ToString();
        try
        {
            var kq = HttpContext.RequestServices.GetRequiredService<IBaoCaoMauService>().VaiTroDanhMuc(r ?? new(), string.IsNullOrWhiteSpace(tt) ? "DOC" : tt);
            if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
            return Ok(new ApiOkResponse(kq.Data));
        }
        catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "vaitro-danhmuc: " + ex.Message)); }
    }
}
