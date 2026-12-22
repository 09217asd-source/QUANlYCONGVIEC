using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using MODELS.DUAN.LaiLoDuAn;

namespace BE.Controllers.DUAN
{
    /// <summary>
    /// 11/12/2026 — Khoản treo theo dự án (cảnh báo chéo Tạm ứng – Thanh toán ↔ Kế hoạch chi phí / Chi phí dự án / Ghi nhận chi phí).
    /// Dùng chung quyền «Quản lý chi phí dự án» như khcp-*; không có quyền thì FE tự ẩn chip.
    /// </summary>
    public partial class ChiPhiDuAnController
    {
        [HttpPost, Route("khoan-treo-ds")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult KhoanTreoDs(LaiLoDuAnRequest request)
        {
            var (muc, chiPhanCong) = QuyenLaiLo();
            return Tra(LaiLo.KhoanTreo(request, muc, TaiKhoanHienTai(), chiPhanCong, false), "KhoanTreoDs");
        }

        [HttpPost, Route("khoan-treo-du-an")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult KhoanTreoDuAn(LaiLoDuAnRequest request)
        {
            var (muc, chiPhanCong) = QuyenLaiLo();
            return Tra(LaiLo.KhoanTreo(request, muc, TaiKhoanHienTai(), chiPhanCong, true), "KhoanTreoDuAn");
        }
    }
}
