using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.DependencyInjection;
using MODELS.COMMON;
using REPONSITORY.DUAN.BAOCAOMAU;

namespace BE.Controllers.DUAN;

// 05/12/2026 — «Tổng hợp chi thưởng đóng góp thêm» theo nhân sự (hình Drive «smartbee CN- THUONG») — khối dưới «Tình trạng theo phòng ban» ở Thống kê công việc.
// Chỉ đọc, DÙNG CHUNG quyền XEM «Quản lý công việc»; SP tự giới hạn (quản trị: mọi người; người khác: người cùng phòng).
// SQL: DOCUMENTS/DuAn/donggop_them_nhansu_05-12.sql
public partial class QuanLyCongViecController
{
    [HttpPost, Route("dong-gop-them")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult DongGopThem(BaoCaoMauRequest r)
    {
        try
        {
            var kq = HttpContext.RequestServices.GetRequiredService<IBaoCaoMauService>().DongGopThem(r ?? new());
            if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
            return Ok(new ApiOkResponse(kq.Data));
        }
        catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "dong-gop-them: " + ex.Message)); }
    }
}
