using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.DUAN.LaiLoDuAn;
using REPONSITORY.DUAN.LaiLoDuAn;

namespace BE.Controllers.DUAN
{
    // 12/12/2026 — cửa sổ Kế hoạch chi phí «gắn công việc cho dòng kế hoạch» (wwwroot/js/sb-kh-congviec.js) xét theo quyền SỬA màn KẾ HOẠCH CHI PHÍ
    // (cùng một nguồn ghi LaiLo.KhcpLienKet như lệnh chiphiduan/khcp-lien-ket của màn Quản lý chi phí dự án — lệnh đó giữ nguyên quyền màn mình).
    // Phạm vi dự án do ChiPhiPhanCap xét theo DuAnId (người không «Xem mọi dự án» chỉ dự án mình chủ trì / quản lý chấm công).
    public partial class KeHoachChiPhiController
    {
        [HttpPost, Route("khcp-lien-ket")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult KhcpLienKetKeHoach(LaiLoDuAnRequest request)
        {
            try
            {
                if (request?.DuAnId == null || request.DuAnId == Guid.Empty) throw new Exception("Thiếu dự án.");
                var lailo = HttpContext.RequestServices.GetRequiredService<ILaiLoDuAnService>();
                var kq = lailo.KhcpLienKet(request, HttpContext.User.Identity?.Name ?? "system");
                if (kq.Error) throw new Exception(kq.Message);
                return Ok(new ApiOkResponse(kq.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / Lỗi KhcpLienKetKeHoach", HttpContext.User.Identity?.Name), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
    }
}
