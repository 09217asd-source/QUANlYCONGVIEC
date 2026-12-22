using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using MODELS.DUAN.LaiLoDuAn;

namespace BE.Controllers.DUAN
{
    /// <summary>
    /// 06/12/2026 — Dự trù kế hoạch chi phí theo người lao động × công việc (sp_DUAN_KHCP_DuTru).
    /// Dùng chung quyền «Quản lý chi phí dự án» (chiphiduancontroller) như khcp-*: XEM đọc / tính / so sánh, CAPNHAT lưu / phục hồi.
    /// </summary>
    public partial class ChiPhiDuAnController
    {
        [HttpPost, Route("khcp-du-tru-ds")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult KhcpDuTruDs(LaiLoDuAnRequest request) => KhcpDuTru("DS", request);

        [HttpPost, Route("khcp-du-tru-tinh")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult KhcpDuTruTinh(LaiLoDuAnRequest request) => KhcpDuTru("TINH", request);

        [HttpPost, Route("khcp-du-tru-tim")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult KhcpDuTruTim(LaiLoDuAnRequest request) => KhcpDuTru("TIM", request);

        [HttpPost, Route("khcp-du-tru-lich-su")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult KhcpDuTruLichSu(LaiLoDuAnRequest request) => KhcpDuTru("LS", request);

        [HttpPost, Route("khcp-du-tru-so-sanh")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult KhcpDuTruSoSanh(LaiLoDuAnRequest request) => KhcpDuTru("SOSANH", request);

        /// <summary>«Bảng tính tiến độ triển khai» = sản lượng chấm công cả dự án theo công việc (đã chi / đã chốt / chưa chi) so với dự trù.</summary>
        [HttpPost, Route("khcp-du-tru-tien-do")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult KhcpDuTruTienDo(LaiLoDuAnRequest request) => KhcpDuTru("TIENDO", request);

        [HttpPost, Route("khcp-du-tru-luu")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult KhcpDuTruLuu(LaiLoDuAnRequest request) => KhcpDuTru("LUU", request);

        [HttpPost, Route("khcp-du-tru-phuc-hoi")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult KhcpDuTruPhucHoi(LaiLoDuAnRequest request) => KhcpDuTru("PHUCHOI", request);

        // 12/12/2026 — route «khcp-ke-hoach-trien-khai-word» chuyển sang ChiPhiDuAnController.KeHoachTrienKhai.cs (mẫu văn bản mới theo «Cập nhật dư an.docx»,
        // chủ dự án chọn «Thay mẫu cũ»; nguồn sp_DUAN_KHTK_VanBan). sp_DUAN_KeHoachTrienKhai giữ nguyên trên DB, không còn route gọi.

        private IActionResult KhcpDuTru(string lenh, LaiLoDuAnRequest request)
        {
            var (muc, chiPhanCong) = QuyenLaiLo();
            return Tra(LaiLo.KhcpDuTru(lenh, request, muc, TaiKhoanHienTai(), chiPhanCong, NguoiHienTai()), "KhcpDuTru" + lenh);
        }
    }
}
