using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.DUAN.LaiLoDuAn;
using REPONSITORY.DUAN.LaiLoDuAn;

namespace BE.Controllers.DUAN
{
    // 12/12/2026 — «Cập nhật / Thêm dự án» tab 3 «Kế hoạch thực hiện» (wwwroot/js/sb-duan-3tab.js; sp_DUAN_KeHoachThucHien,
    // DOCUMENTS/DuAn/duan_capnhat_3tab_12-12.sql). Lưới viết riêng (chủ dự án: «viết lại riêng cho chức năng này»), khi lưu đồng bộ vào
    // kế hoạch chi phí sẵn có → dùng quyền màn KẾ HOẠCH CHI PHÍ: Xem đọc / lịch sử, Sửa lưu / phục hồi. Phạm vi dự án do ChiPhiPhanCap xét theo DuAnId.
    public partial class KeHoachChiPhiController
    {
        [HttpPost, Route("khth-doc")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult KhthDoc(LaiLoDuAnRequest request) => KeHoachThucHien("DOC", request);

        [HttpPost, Route("khth-lich-su")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult KhthLichSu(LaiLoDuAnRequest request) => KeHoachThucHien("LICHSU", request);

        [HttpPost, Route("khth-luu")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult KhthLuu(LaiLoDuAnRequest request) => KeHoachThucHien("LUU", request);

        [HttpPost, Route("khth-phuc-hoi")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult KhthPhucHoi(LaiLoDuAnRequest request) => KeHoachThucHien("PHUCHOI", request);

        private IActionResult KeHoachThucHien(string lenh, LaiLoDuAnRequest request)
        {
            try
            {
                if (request?.DuAnId == null || request.DuAnId == Guid.Empty) throw new Exception("Lưu Thông tin chung của dự án trước.");
                var id = HttpContext.User.Claims.FirstOrDefault(c => c.Type == System.IdentityModel.Tokens.Jwt.JwtRegisteredClaimNames.Name)?.Value;
                Guid? tk = Guid.TryParse(id, out var g) ? g : null;
                // đã qua ChiPhiPhanCap (DuAnId thuộc phạm vi) hoặc được «Xem mọi dự án» → không lọc thêm ở SQL
                bool chiPhanCong = !(HttpContext.Items[ChiPhiPhanCap.KHOA_DA_KIEM] is true) && !ChiPhiPhanCap.MoiDuAnAnToan(HttpContext);
                var lailo = HttpContext.RequestServices.GetRequiredService<ILaiLoDuAnService>();
                var kq = lailo.KeHoachThucHien(lenh, request, tk, chiPhanCong, HttpContext.User.Identity?.Name ?? "system");
                if (kq.Error) throw new Exception(kq.Message);
                return Ok(new ApiOkResponse(kq.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / Lỗi KeHoachThucHien {1}", HttpContext.User.Identity?.Name, lenh), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
    }
}
