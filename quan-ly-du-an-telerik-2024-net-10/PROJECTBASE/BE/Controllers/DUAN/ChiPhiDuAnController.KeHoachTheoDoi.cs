using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using MODELS.DUAN.LaiLoDuAn;

namespace BE.Controllers.DUAN
{
    /// <summary>
    /// 05/12/2026 — Quy trình chi phí: theo dõi kế hoạch dự trù ↔ chi phí thực tế thời gian thực (sp_DUAN_KHCP_TheoDoi).
    /// Dùng chung quyền «Quản lý chi phí dự án» (chiphiduancontroller) và mức xem lương như P&amp;L (QuyenLaiLo).
    /// </summary>
    public partial class ChiPhiDuAnController
    {
        [HttpPost, Route("khcp-danh-sach")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult KhcpDanhSach(LaiLoDuAnRequest request)
        {
            var (muc, chiPhanCong) = QuyenLaiLo();
            return Tra(LaiLo.KhcpDanhSach(request, muc, TaiKhoanHienTai(), chiPhanCong), "KhcpDanhSach");
        }

        [HttpPost, Route("khcp-nguon")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult KhcpNguon(LaiLoDuAnRequest request)
        {
            var (muc, chiPhanCong) = QuyenLaiLo();
            return Tra(LaiLo.KhcpNguon(request, muc, TaiKhoanHienTai(), chiPhanCong), "KhcpNguon");
        }

        /// <summary>07/12/2026 — nhóm chi: sản lượng chấm công / lương nội suy (chỉ mức xem lương) / chi khác (sp_DUAN_KHCP_NhomChi)</summary>
        [HttpPost, Route("khcp-nhom-chi-ds")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult KhcpNhomChiDs(LaiLoDuAnRequest request) => KhcpNhomChi("DS", request);

        [HttpPost, Route("khcp-nhom-chi-ds-luong")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult KhcpNhomChiDsLuong(LaiLoDuAnRequest request) => KhcpNhomChi("DS_LUONG", request);

        [HttpPost, Route("khcp-nhom-chi-ct")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult KhcpNhomChiCt(LaiLoDuAnRequest request) => KhcpNhomChi("CT", request);

        [HttpPost, Route("khcp-nhom-chi-ct-luong")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult KhcpNhomChiCtLuong(LaiLoDuAnRequest request) => KhcpNhomChi("CT_LUONG", request);

        private IActionResult KhcpNhomChi(string lenh, LaiLoDuAnRequest request)
        {
            var (muc, chiPhanCong) = QuyenLaiLo();
            return Tra(LaiLo.KhcpNhomChi(lenh, request, muc, TaiKhoanHienTai(), chiPhanCong), "KhcpNhomChi" + lenh);
        }

        [HttpPost, Route("khcp-cong-viec")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult KhcpCongViec(LaiLoDuAnRequest request)
        {
            var (_, chiPhanCong) = QuyenLaiLo();
            return Tra(LaiLo.KhcpCongViec(request, TaiKhoanHienTai(), chiPhanCong), "KhcpCongViec");
        }

        [HttpPost, Route("khcp-goi-y")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult KhcpGoiY(LaiLoDuAnRequest request) => Tra(LaiLo.KhcpGoiY(request), "KhcpGoiY");

        [HttpPost, Route("khcp-lien-ket")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult KhcpLienKet(LaiLoDuAnRequest request) => Tra(LaiLo.KhcpLienKet(request, NguoiHienTai()), "KhcpLienKet");

        [HttpPost, Route("khcp-canh-bao")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult KhcpCanhBao(LaiLoDuAnRequest request)
        {
            var (muc, chiPhanCong) = QuyenLaiLo();
            return Tra(LaiLo.KhcpCanhBao(request, muc, TaiKhoanHienTai(), chiPhanCong), "KhcpCanhBao");
        }
    }
}
