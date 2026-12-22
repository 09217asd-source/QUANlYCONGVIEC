using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using MODELS.DUAN.LaiLoDuAn;

namespace BE.Controllers.DUAN
{
    /// <summary>
    /// 06/12/2026 — Thống kê tạm ứng công tác của dự án trong màn Chi phí (tạm ứng / chi thêm / thu hồi / chi phí thuần).
    /// Dùng chung quyền «Quản lý chi phí dự án» như khcp-*.
    /// </summary>
    public partial class ChiPhiDuAnController
    {
        [HttpPost, Route("khcp-tam-ung")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult KhcpTamUng(LaiLoDuAnRequest request)
        {
            var (muc, chiPhanCong) = QuyenLaiLo();
            return Tra(LaiLo.KhcpTamUng(request, muc, TaiKhoanHienTai(), chiPhanCong), "KhcpTamUng");
        }
    }
}
