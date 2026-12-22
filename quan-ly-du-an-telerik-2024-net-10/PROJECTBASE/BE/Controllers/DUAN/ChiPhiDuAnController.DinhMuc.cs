using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using MODELS.DUAN.LaiLoDuAn;

namespace BE.Controllers.DUAN
{
    /// <summary>
    /// 12/12/2026 — ĐỊNH MỨC CHI PHÍ 2 TẦNG + DỰ TRÙ TRIỂN KHAI (mở rộng khoán ngầm, sp_DUAN_DINHMUC).
    /// Sửa bộ chuẩn / % · thuế · loại đặc thù theo HĐ: quyền Sửa chức năng SYS_MENU «Kế toán · Định mức chi phí dự án» (admin phân công).
    /// Người lập kế hoạch (Xem / Sửa chi phí dự án, trong phạm vi dự án): xem % chỉ đọc, gắn loại hạng mục, phân nhóm công việc vào loại của dự án (lưu theo dự án); dự trù công việc ≤ chi phí theo định mức (chặn ở sp_DUAN_KHCP_DuTru).
    /// </summary>
    public partial class ChiPhiDuAnController
    {
        private const string MA_DINHMUC = "ketoan_dinhmucchiphicontroller", MA_CONGVIEC = "congvieccontroller";

        [HttpPost, Route("dinhmuc-mau")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult DinhMucMau(LaiLoDuAnRequest request) => DinhMuc("MAU", request);

        /// <summary>Màn Kế toán «Định mức chi phí dự án»: xét quyền theo dòng SYS_MENU riêng (không cần quyền Chi phí dự án).</summary>
        [HttpPost, Route("dinhmuc-mau-kt")]
        [AttributePermission(Action = ActionType.XEM, Controller = "ketoan_dinhmucchiphi")]
        public IActionResult DinhMucMauKt(LaiLoDuAnRequest request) => DinhMuc("MAU", request);

        /// <summary>Màn «Công việc dự án &amp; quy đổi»: xem nhóm công việc (hạng mục) theo quyền màn Công việc.</summary>
        [HttpPost, Route("dinhmuc-mau-cv")]
        [AttributePermission(Action = ActionType.XEM, Controller = "congviec")]
        public IActionResult DinhMucMauCv(LaiLoDuAnRequest request) => DinhMuc("MAU", request);

        [HttpPost, Route("dinhmuc-mau-luu")]
        [AttributePermission(Action = ActionType.XEM, Controller = "ketoan_dinhmucchiphi")]
        public IActionResult DinhMucMauLuu(LaiLoDuAnRequest request) => DinhMuc("MAU_LUU", request);

        [HttpPost, Route("dinhmuc-hd")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult DinhMucHd(LaiLoDuAnRequest request) => DinhMuc("HD", request);

        [HttpPost, Route("dinhmuc-hd-luu")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult DinhMucHdLuu(LaiLoDuAnRequest request) => DinhMuc("HD_LUU", request);

        [HttpPost, Route("dinhmuc-hm-loai")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult DinhMucHmLoai(LaiLoDuAnRequest request) => DinhMuc("HM_LOAI", request);

        /// <summary>Tầng 1: gán / bỏ công việc vào nhóm chuẩn (hạng mục) — ở danh mục Công việc dự án &amp; quy đổi.</summary>
        [HttpPost, Route("dinhmuc-cv-loai-luu")]
        [AttributePermission(Action = ActionType.XEM, Controller = "congviec")]
        public IActionResult DinhMucCvLoaiLuu(LaiLoDuAnRequest request) => DinhMuc("CV_LOAI_LUU", request);

        /// <summary>Phân nhóm công việc vào loại dự án của dự án này (lưu theo từng dự án).</summary>
        [HttpPost, Route("dinhmuc-hd-cv")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult DinhMucHdCv(LaiLoDuAnRequest request) => DinhMuc("HD_CV", request);

        private IActionResult DinhMuc(string lenh, LaiLoDuAnRequest request)
        {
            var sua = global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.CoSua(HttpContext, MA_DINHMUC);
            // nhóm công việc chuẩn còn sửa được bằng quyền Sửa màn «Công việc dự án & quy đổi» (đặc tả: hạng mục = nhóm công việc ở CongViecController)
            if (lenh == "CV_LOAI_LUU" && !sua) sua = global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.CoSua(HttpContext, MA_CONGVIEC);
            var (muc, _) = QuyenLaiLo();
            if (!lenh.StartsWith("MAU") && !sua && !QuanLyDuAnController.TrongPhamViDuAn(HttpContext, request.DuAnId))
                muc = 0;   // ngoài phạm vi dự án của người xem → SP báo «Cần quyền xem chi phí dự án»
            if ((lenh.StartsWith("MAU") || lenh == "CV_LOAI_LUU") && muc < 1 && (global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.Co(HttpContext, MA_DINHMUC) || global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.Co(HttpContext, MA_CONGVIEC))) muc = 1;   // xem bộ chuẩn
            return Tra(LaiLo.DinhMuc(lenh, request, sua, muc, NguoiHienTai()), "DinhMuc" + lenh);
        }
    }
}
