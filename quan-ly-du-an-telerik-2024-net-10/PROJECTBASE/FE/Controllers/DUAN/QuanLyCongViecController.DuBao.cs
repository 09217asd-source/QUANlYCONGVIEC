using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers.DUAN
{
    // 15/12/2026 — «Dự báo khối lượng & rủi ro» (DOCUMENTS/CongViec/ThietKe_DuBao_CongViec_AI_15-12.md):
    //  /QuanLyCongViec/DuBao — dự báo giờ làm 1–4 tuần tới, tải theo người, điểm rủi ro trễ hạn từng việc, gợi ý phân bổ, biểu đồ.
    //  Dữ liệu: /ChamCongNhanVien/ChamNhanhApi/dbcv-* → dbo.sp_QCV_DuBao (SP tự kiểm quyền + phạm vi người xem).
    //  Quyền: dòng SYS_MENU riêng quanlycongviec_dubaocontroller (admin bật / tắt ở Phân quyền).
    public partial class QuanLyCongViecController
    {
        public IActionResult DuBao()
        {
            var chan = ChanTrangCon("quanlycongviec_dubaocontroller"); if (chan != null) return chan;
            return View("~/Views/DuAn/QuanLyCongViec/DuBao.cshtml");
        }
    }
}
