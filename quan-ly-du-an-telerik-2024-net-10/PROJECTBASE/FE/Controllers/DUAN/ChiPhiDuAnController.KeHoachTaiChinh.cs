using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers.DUAN
{
    /// <summary>
    /// 12/12/2026 — «Quản lý Tài chính › 02. Kế hoạch tài chính» → Kế hoạch chi phí năm («Mô tả smartbee» 4.2, hình 50–52).
    /// Dữ liệu qua /ChiPhiDuAn/LaiLoApi/tckh-doc | tckh-ghi (BE kiểm quyền xem lương / CEO + Kế toán / CEO duyệt). ?nam=2027
    /// </summary>
    public partial class ChiPhiDuAnController
    {
        public IActionResult KeHoachTaiChinh() => ChanTrangCon("chiphiduan_kehoachtaichinhcontroller") ?? View("~/Views/DuAn/ChiPhiDuAn/KeHoachTaiChinh.cshtml");

        /// <summary>12/12/2026 — Kế hoạch phòng ban năm (hình 53–55). ?nam=2027&amp;phong=&lt;PhongBanId&gt;. Mở từ tab «Theo phòng ban» màn Kế hoạch chi phí năm.</summary>
        public IActionResult KeHoachPhongBan() => ChanTrangCon("chiphiduan_kehoachtaichinhcontroller") ?? View("~/Views/DuAn/ChiPhiDuAn/KeHoachPhongBan.cshtml");

        /// <summary>12/12/2026 — «Quản lý Tài chính › 04. Lợi nhuận – Phân phối» (4.4): sổ năm — lợi nhuận theo tháng / loại dự án, phương án phân phối từng kỳ, chia phòng ban. ?nam=2026</summary>
        public IActionResult LoiNhuanPhanPhoi() => ChanTrangCon("chiphiduan_loinhuanphanphoicontroller") ?? View("~/Views/DuAn/ChiPhiDuAn/LoiNhuanPhanPhoi.cshtml");

        /// <summary>12/12/2026 — «Quản lý Tài chính › 01. Tổng quan › Phân bổ chi phí»: dự án × tháng (nhân công · chi phí chung · trực tiếp · thưởng),
        /// trạng thái tháng, ngoại lệ, link sâu về màn gốc. Quyền Xem theo dòng SYS_MENU riêng (admin bật/tắt ở Phân quyền). ?nam=2026</summary>
        public IActionResult PhanBoChiPhi() => ChanTrangCon("chiphiduan_phanbochiphicontroller") ?? View("~/Views/DuAn/ChiPhiDuAn/PhanBoChiPhi.cshtml");

        /// <summary>12/12/2026 — «Quản lý Tài chính › 05. Báo cáo – Thống kê» (4.5): Tổng hợp · Đối chiếu · Quyết toán dự án · Báo cáo khác. ?nam=2026&amp;tab=doichieu</summary>
        public IActionResult TongHopTaiChinh() => ChanTrangCon("chiphiduan_tonghoptaichinhcontroller") ?? View("~/Views/DuAn/ChiPhiDuAn/TongHopTaiChinh.cshtml");

        /// <summary>12/12/2026 — lối vào menu «Quản lý Tài chính › 03. Thu – Chi › Công nợ» («Mô tả smartbee»: Thu, chi, tạm ứng, thanh toán và công nợ):
        /// màn gốc là sheet «Công nợ» của Tài chính › Điều hành (phải thu · phải trả · tuổi nợ · gửi nhắc) — không làm màn trùng.</summary>
        public IActionResult CongNo() => ChanTrangCon("chiphiduan_congnocontroller") ?? Redirect("/DashBoardTaiChinh/Index?sheet=congno#dieu-hanh");
    }
}
