using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers.DUAN
{
    /// <summary>
    /// 13/12/2026 — «Quản lý Tài chính › 04. Lợi nhuận – Phân phối › Tổng quan phân bổ – phòng mình» (hình 3 Trưởng phòng / leader).
    /// Quyền Xem theo dòng SYS_MENU riêng chiphiduan_tongquanphongcontroller (admin bật ở /VaiTro). Số: /ChiPhiDuAn/LaiLoApi/tctq-phong
    /// → BE tc-tong-quan-phong (chỉ % đạt kế hoạch, tỷ lệ chia các phòng, tiền phòng mình). ?nam=2026&amp;ky=QUY&amp;so=4
    /// </summary>
    public partial class ChiPhiDuAnController
    {
        public IActionResult TongQuanPhong() => ChanTrangCon("chiphiduan_tongquanphongcontroller") ?? View("~/Views/DuAn/ChiPhiDuAn/TongQuanPhong.cshtml");
    }
}
