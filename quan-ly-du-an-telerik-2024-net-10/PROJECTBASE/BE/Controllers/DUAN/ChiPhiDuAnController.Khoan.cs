using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using MODELS.DUAN.LaiLoDuAn;

namespace BE.Controllers.DUAN
{
    /// <summary>
    /// 11/12/2026 — KHOÁN NGẦM dự án («Mô tả smartbee» DA-3; sp_DUAN_KHOAN, DOCUMENTS/DuAn/duan_khoan_ngam_11-12.sql).
    /// Ngân sách khoán = giá trị HĐ × (1 − dự phòng thuế) × tỷ lệ khoán theo loại dự án (Chỉnh lý 35 · Số hoá 20 · Phần mềm 17 · Tư vấn 15; thuế 17).
    /// Xem / sửa số: người được xem giá trị hợp đồng (QuanLyDuAnController.CanViewProjectContract = CEO / toàn quyền QLDA / Kế toán) — chủ dự án 11/12 «ceo + Kế toán».
    /// Người lập kế hoạch (quyền Xem chi phí dự án) chỉ nhận MỨC cảnh báo (trong / sắp chạm / vượt), không thấy giá trị HĐ, tỷ lệ, số tiền.
    /// </summary>
    public partial class ChiPhiDuAnController
    {
        [HttpPost, Route("khcp-khoan-du-an")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult KhcpKhoanDuAn(LaiLoDuAnRequest request) => Khoan("DUAN", request);

        [HttpPost, Route("khcp-khoan-luu")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult KhcpKhoanLuu(LaiLoDuAnRequest request) => Khoan("LUU", request);

        [HttpPost, Route("khcp-khoan-phuc-hoi")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult KhcpKhoanPhucHoi(LaiLoDuAnRequest request) => Khoan("PHUCHOI", request);

        [HttpPost, Route("khcp-khoan-cau-hinh")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult KhcpKhoanCauHinh(LaiLoDuAnRequest request) => Khoan("CAUHINH", request);

        [HttpPost, Route("khcp-khoan-cau-hinh-luu")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult KhcpKhoanCauHinhLuu(LaiLoDuAnRequest request) => Khoan("CAUHINH_LUU", request);

        [HttpPost, Route("khcp-khoan-canh-bao")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult KhcpKhoanCanhBao(LaiLoDuAnRequest request) => Khoan("CANHBAO", request);

        private IActionResult Khoan(string lenh, LaiLoDuAnRequest request)
        {
            var xemKhoan = QuanLyDuAnController.CanViewProjectContract(HttpContext);
            var (muc, _) = QuyenLaiLo();
            return Tra(LaiLo.Khoan(lenh, request, xemKhoan, muc, NguoiHienTai()), "Khoan" + lenh);
        }
    }
}
