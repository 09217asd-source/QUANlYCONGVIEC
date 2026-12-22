using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.DependencyInjection;
using MODELS.COMMON;
using REPONSITORY.DUAN.BAOCAOMAU;

namespace BE.Controllers.DUAN;

// 04/12/2026 — «Tình trạng công việc theo phòng ban» (hình Drive «smartbee NV 1 tong hop», «smartbee ban CN») — khối cuối màn Thống kê công việc.
// Chỉ đọc, DÙNG CHUNG quyền XEM «Quản lý công việc»; SP tự giới hạn (quản trị: mọi phòng; người khác: phòng mình).
// SQL: DOCUMENTS/DuAn/tinhtrang_phongban_04-12.sql
public partial class QuanLyCongViecController
{
    [HttpPost, Route("tinh-trang-pb")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult TinhTrangPhongBan(BaoCaoMauRequest r)
    {
        try
        {
            var kq = HttpContext.RequestServices.GetRequiredService<IBaoCaoMauService>().TinhTrangPhongBan(r ?? new());
            if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
            return Ok(new ApiOkResponse(kq.Data));
        }
        catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "tinh-trang-pb: " + ex.Message)); }
    }
}
