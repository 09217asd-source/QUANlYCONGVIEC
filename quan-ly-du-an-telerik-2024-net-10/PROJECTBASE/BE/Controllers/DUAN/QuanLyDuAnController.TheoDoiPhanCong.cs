using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.DependencyInjection;
using MODELS.COMMON;
using REPONSITORY.DUAN.BAOCAOMAU;

namespace BE.Controllers.DUAN;

// 04/12/2026 — «Theo dõi phân công» (hình Drive #180): mỗi dự án một dòng — CĐT, tình trạng, start/stop, R&D, coder chính, giờ công theo tháng.
// Chế độ xem thứ hai của màn «Điều phối nguồn lực». Chỉ đọc, DÙNG CHUNG quyền XEM «Quản lý dự án»; SP tự giới hạn phạm vi
// (quản trị thấy tất cả, người khác chỉ dự án mình chủ trì / tham gia / có việc). SQL: DOCUMENTS/DuAn/theodoi_phancong_04-12.sql
public partial class QuanLyDuAnController
{
    [HttpPost, Route("theo-doi-pc")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult TheoDoiPhanCong(BaoCaoMauRequest r)
    {
        try
        {
            var kq = HttpContext.RequestServices.GetRequiredService<IBaoCaoMauService>().TheoDoiPhanCong(r ?? new());
            if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
            return Ok(new ApiOkResponse(kq.Data));
        }
        catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "theo-doi-pc: " + ex.Message)); }
    }

    // Popup «Chi tiết công việc» của 1 dự án (hình Drive NV 2 chi tiet): nhóm việc → việc, nhân sự chính/hỗ trợ, khối lượng %, tình trạng.
    // SP kiểm: quản trị hoặc người chủ trì / được phân công / có việc trong dự án.
    [HttpPost, Route("nhom-viec")]
    [AttributePermission(Action = ActionType.XEM)]
    public IActionResult ChiTietNhomViecDuAn(BaoCaoMauRequest r)
    {
        try
        {
            var kq = HttpContext.RequestServices.GetRequiredService<IBaoCaoMauService>().ChiTietNhomViec(r ?? new());
            if (kq.Error) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, kq.Message));
            return Ok(new ApiOkResponse(kq.Data));
        }
        catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "nhom-viec: " + ex.Message)); }
    }
}
