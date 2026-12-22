using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using MODELS.DUAN.LaiLoDuAn;

namespace BE.Controllers.DUAN
{
    /// <summary>
    /// 06/12/2026 — Lập kế hoạch kinh phí nhanh: chỉ đọc (dự án mẫu / dòng để chép / công việc đã chấm công).
    /// Dùng chung quyền «Quản lý chi phí dự án» (chiphiduancontroller) như khcp-*.
    /// </summary>
    public partial class ChiPhiDuAnController
    {
        [HttpPost, Route("khcp-lap-nhanh-mau")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult KhcpLapNhanhMau(LaiLoDuAnRequest request) => LapNhanh("MAU", request);

        [HttpPost, Route("khcp-lap-nhanh-dong")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult KhcpLapNhanhDong(LaiLoDuAnRequest request) => LapNhanh("DONG", request);

        [HttpPost, Route("khcp-lap-nhanh-chamcong")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult KhcpLapNhanhChamCong(LaiLoDuAnRequest request) => LapNhanh("CHAMCONG", request);

        // 06/12/2026 — nhân công hưởng lương tham gia dự án (nội suy giờ × đơn giá giờ bảng lương, gộp theo chức vụ); service đòi mức xem lương 2
        [HttpPost, Route("khcp-lap-nhanh-luong")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult KhcpLapNhanhLuong(LaiLoDuAnRequest request) => LapNhanh("LUONG", request);

        private IActionResult LapNhanh(string lenh, LaiLoDuAnRequest request)
        {
            var (muc, chiPhanCong) = QuyenLaiLo();
            return Tra(LaiLo.KhcpLapNhanh(lenh, request, muc, TaiKhoanHienTai(), chiPhanCong), "KhcpLapNhanh" + lenh);
        }
    }
}
