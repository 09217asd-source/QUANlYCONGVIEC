using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using MODELS.DUAN.LaiLoDuAn;

namespace BE.Controllers.DUAN
{
    /// <summary>
    /// 06/12/2026 — Kế hoạch thu dự án ↔ thực thu ↔ hồ sơ thanh toán (sp_DUAN_KHCP_Thu).
    /// Dùng chung quyền «Quản lý chi phí dự án» (chiphiduancontroller): XEM đọc, CAPNHAT ghi; mức xem tiền + chỉ dự án được phân công như khcp-*.
    /// </summary>
    public partial class ChiPhiDuAnController
    {
        [HttpPost, Route("khcp-thu-ds")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult KhcpThuDs(LaiLoDuAnRequest request) => KhcpThu("DS", request);

        [HttpPost, Route("khcp-thu-du-an")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult KhcpThuDuAn(LaiLoDuAnRequest request) => KhcpThu("DUAN", request);

        [HttpPost, Route("khcp-thu-lich-su")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult KhcpThuLichSu(LaiLoDuAnRequest request) => KhcpThu("LS", request);

        [HttpPost, Route("khcp-thu-luu")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult KhcpThuLuu(LaiLoDuAnRequest request) => KhcpThu("LUU", request);

        [HttpPost, Route("khcp-thu-xoa")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult KhcpThuXoa(LaiLoDuAnRequest request) => KhcpThu("XOA", request);

        [HttpPost, Route("khcp-thu-ho-so")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult KhcpThuHoSo(LaiLoDuAnRequest request) => KhcpThu("HOSO", request);

        [HttpPost, Route("khcp-thu-gan-phieu")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult KhcpThuGanPhieu(LaiLoDuAnRequest request) => KhcpThu("GANPHIEU", request);

        [HttpPost, Route("khcp-thu-phuc-hoi")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult KhcpThuPhucHoi(LaiLoDuAnRequest request) => KhcpThu("PHUCHOI", request);

        private IActionResult KhcpThu(string lenh, LaiLoDuAnRequest request)
        {
            var (muc, chiPhanCong) = QuyenLaiLo();
            return Tra(LaiLo.KhcpThu(lenh, request, muc, TaiKhoanHienTai(), chiPhanCong, NguoiHienTai()), "KhcpThu" + lenh);
        }
    }
}
