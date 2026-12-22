using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using MODELS.DUAN.LaiLoDuAn;

namespace BE.Controllers.DUAN
{
    /// <summary>
    /// 13/12/2026 — Kế hoạch tài chính Đợt A (DOCUMENTS/TaiChinh/DeXuat_KeHoachTaiChinh_7Hinh_13-12.md): tổng hợp doanh thu – biến phí – định phí phân bổ
    /// theo dự án cho màn Kế hoạch chi phí năm (tab «Kế hoạch chung» khối Doanh thu – Lợi nhuận + tab «Biến phí theo dự án»).
    /// SP chỉ đọc dbo.sp_TC_KeHoachNam_TongHop (DOCUMENTS/TaiChinh/tc_kehoach_nam_tonghop_13-12.sql). Quyền như Kế hoạch chi phí năm: mức xem lợi nhuận ≥ 2.
    /// </summary>
    public partial class ChiPhiDuAnController
    {
        [HttpPost, Route("tc-kehoach-nam-th")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult TcKeHoachNamTongHop(LaiLoDuAnRequest request)
        {
            var (muc, _) = QuyenLaiLo();
            if (muc < 2) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Cần quyền xem lương (Bảng lương) để xem kế hoạch tài chính."));
            var nguoi = SpJsonCong.NguoiDung(this);
            if (nguoi.Length == 0) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Vui lòng đăng nhập."));
            var nam = request?.Nam is int n && n > 0 ? n : DateTime.Now.Year;
            var js = System.Text.Json.JsonSerializer.SerializeToElement(new { Nam = nam });
            return SpJsonCong.Goi(this, "sp_TC_KeHoachNam_TongHop", "th", js, nguoi);
        }
    }
}
