using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using MODELS.DUAN.LaiLoDuAn;

namespace BE.Controllers.DUAN
{
    /// <summary>
    /// 13/12/2026 — QUẢN TRỊ CHI PHÍ · QUỸ GIỜ · LỜI/LỖ — Đợt 1 (sp_DUAN_QuanTriChiPhi).
    /// · quantri-duan-cv: banner «Chưa lập dự trù» trong popup nhập việc (quyền màn Công việc) · quantri-duan: thanh sức khoẻ ở màn dự án.
    /// · Số tiền chỉ khi: quyền xem Chi phí dự án (trong phạm vi dự án) / chủ trì dự án / Sửa «Kế toán · Định mức chi phí dự án». Nhân viên: giờ + %.
    /// · Ngoài phạm vi dự án của người xem → chỉ trạng thái (có / chưa dự trù), không giờ, không tiền.
    /// · quantri-nhac: nhắc chủ trì + Kế toán lập dự trù (SP chặn trùng 1 lần/ngày/dự án), cần trong phạm vi dự án.
    /// · quantri-noibo-*: cờ dự án nội bộ — Kế toán (dòng SYS_MENU định mức chi phí; lưu cần quyền Sửa).
    /// </summary>
    public partial class ChiPhiDuAnController
    {
        [HttpPost, Route("quantri-duan-cv")]
        [AttributePermission(Action = ActionType.XEM, Controller = "quanlycongviec")]
        public IActionResult QuanTriDuAnCv(LaiLoDuAnRequest request) => QuanTri("DUAN", request);

        [HttpPost, Route("quantri-duan")]
        [AttributePermission(Action = ActionType.XEM, Controller = "quanlyduan")]
        public IActionResult QuanTriDuAn(LaiLoDuAnRequest request) => QuanTri("DUAN", request);

        /// <summary>Thanh sức khoẻ trong popup Lập / Sửa kế hoạch chi phí (quyền màn Kế hoạch chi phí).</summary>
        [HttpPost, Route("quantri-duan-kh")]
        [AttributePermission(Action = ActionType.XEM, Controller = "kehoachchiphi")]
        public IActionResult QuanTriDuAnKh(LaiLoDuAnRequest request) => QuanTri("DUAN", request);

        [HttpPost, Route("quantri-nhac")]
        [AttributePermission(Action = ActionType.XEM, Controller = "quanlycongviec")]
        public IActionResult QuanTriNhac(LaiLoDuAnRequest request) => QuanTri("NHAC", request);

        [HttpPost, Route("quantri-noibo-ds")]
        [AttributePermission(Action = ActionType.XEM, Controller = "ketoan_dinhmucchiphi")]
        public IActionResult QuanTriNoiBoDs(LaiLoDuAnRequest request) => QuanTri("NOIBO_DS", request);

        [HttpPost, Route("quantri-noibo-luu")]
        [AttributePermission(Action = ActionType.XEM, Controller = "ketoan_dinhmucchiphi")]
        public IActionResult QuanTriNoiBoLuu(LaiLoDuAnRequest request) => QuanTri("NOIBO_LUU", request);

        /// <summary>Đợt 2 (13/12): bảng đơn giá giờ nội bộ theo cấp bậc (chỉ kế hoạch / dự báo quỹ giờ) + gán chức vụ → cấp.</summary>
        [HttpPost, Route("quantri-capbac-ds")]
        [AttributePermission(Action = ActionType.XEM, Controller = "ketoan_dinhmucchiphi")]
        public IActionResult QuanTriCapBacDs(LaiLoDuAnRequest request) => QuanTri("CAPBAC_DS", request);

        [HttpPost, Route("quantri-capbac-luu")]
        [AttributePermission(Action = ActionType.XEM, Controller = "ketoan_dinhmucchiphi")]
        public IActionResult QuanTriCapBacLuu(LaiLoDuAnRequest request) => QuanTri("CAPBAC_LUU", request);

        /// <summary>Đợt 2: tỷ trọng nhân công trực tiếp R_NC theo loại dự án (tầng 1) / hạng mục dự án (tầng 2).</summary>
        [HttpPost, Route("quantri-rnc-ds")]
        [AttributePermission(Action = ActionType.XEM, Controller = "ketoan_dinhmucchiphi")]
        public IActionResult QuanTriRncDs(LaiLoDuAnRequest request) => QuanTri("RNC_DS", request);

        [HttpPost, Route("quantri-rnc-luu")]
        [AttributePermission(Action = ActionType.XEM, Controller = "ketoan_dinhmucchiphi")]
        public IActionResult QuanTriRncLuu(LaiLoDuAnRequest request) => QuanTri("RNC_LUU", request);

        /// <summary>Đợt 3 (13/12): cảnh báo mềm trước khi lưu giờ (KIEM_GIO) + lý do vượt do nhân viên chọn (LYDO_LUU) — không chặn lưu giờ.</summary>
        [HttpPost, Route("quantri-kiemgio")]
        [AttributePermission(Action = ActionType.XEM, Controller = "quanlycongviec")]
        public IActionResult QuanTriKiemGio(LaiLoDuAnRequest request) => QuanTri("KIEM_GIO", request);

        [HttpPost, Route("quantri-lydo-luu")]
        [AttributePermission(Action = ActionType.XEM, Controller = "quanlycongviec")]
        public IActionResult QuanTriLyDoLuu(LaiLoDuAnRequest request) => QuanTri("LYDO_LUU", request);

        /// <summary>Đợt 3: dòng giờ ghi sau khi vượt quỹ + giải trình (SP chỉ cho chủ trì / Kế toán ghi) + ghi đè tiến độ (chủ trì / Kế toán).</summary>
        [HttpPost, Route("quantri-giaitrinh-ds")]
        [AttributePermission(Action = ActionType.XEM, Controller = "quanlycongviec")]
        public IActionResult QuanTriGiaiTrinhDs(LaiLoDuAnRequest request) => QuanTri("GIAITRINH_DS", request);

        [HttpPost, Route("quantri-giaitrinh-luu")]
        [AttributePermission(Action = ActionType.XEM, Controller = "quanlycongviec")]
        public IActionResult QuanTriGiaiTrinhLuu(LaiLoDuAnRequest request) => QuanTri("GIAITRINH_LUU", request);

        [HttpPost, Route("quantri-tiendo-luu")]
        [AttributePermission(Action = ActionType.XEM, Controller = "quanlycongviec")]
        public IActionResult QuanTriTienDoLuu(LaiLoDuAnRequest request) => QuanTri("TIENDO_LUU", request);

        /// <summary>Đợt 3: Kế toán — báo cáo nguyên nhân vượt giờ theo mã × dự án.</summary>
        [HttpPost, Route("quantri-lydo-baocao")]
        [AttributePermission(Action = ActionType.XEM, Controller = "ketoan_dinhmucchiphi")]
        public IActionResult QuanTriLyDoBaoCao(LaiLoDuAnRequest request) => QuanTri("LYDO_BAOCAO", request);
        // 13/12 Đợt 3b: lời / lỗ theo dự án → hạng mục → nguyên nhân vượt giờ (Kế toán)
        [HttpPost, Route("quantri-loilo-baocao")]
        [AttributePermission(Action = ActionType.XEM, Controller = "ketoan_dinhmucchiphi")]
        public IActionResult QuanTriLoiLoBaoCao(LaiLoDuAnRequest request) => QuanTri("LOILO_BAOCAO", request);

        // 13/12 Đợt 7: cơ cấu tài chính dự án đủ 5 khoản — mở từ thanh sức khoẻ (mức tiền theo QuanTri: PM / tài chính đầy đủ; SP chặn người chỉ có giờ);
        // lưu: thuê ngoài / vật tư = chủ trì hoặc Kế toán, xúc tiến / vận hành = Kế toán có «Dự án · Tài chính đầy đủ» (SP kiểm)
        [HttpPost, Route("quantri-cocau-doc")]
        [AttributePermission(Action = ActionType.XEM, Controller = "quanlycongviec")]
        public IActionResult QuanTriCoCauDoc(LaiLoDuAnRequest request) => QuanTri("COCAU_DOC", request);
        [HttpPost, Route("quantri-cocau-luu")]
        [AttributePermission(Action = ActionType.XEM, Controller = "quanlycongviec")]
        public IActionResult QuanTriCoCauLuu(LaiLoDuAnRequest request) => QuanTri("COCAU_LUU", request);
        // % chuẩn xúc tiến / vận hành (tầng 1) — màn Định mức chi phí
        [HttpPost, Route("quantri-cocau-chuan-doc")]
        [AttributePermission(Action = ActionType.XEM, Controller = "ketoan_dinhmucchiphi")]
        public IActionResult QuanTriCoCauChuanDoc(LaiLoDuAnRequest request) => QuanTri("COCAU_CHUAN_DOC", request);
        [HttpPost, Route("quantri-cocau-chuan-luu")]
        [AttributePermission(Action = ActionType.XEM, Controller = "ketoan_dinhmucchiphi")]
        public IActionResult QuanTriCoCauChuanLuu(LaiLoDuAnRequest request) => QuanTri("COCAU_CHUAN_LUU", request);
        // 13/12 Đợt 8: phân loại chi phí thực tế của dự án (thuê ngoài / vật tư / xúc tiến / vận hành) + chứng từ chi xúc tiến —
        // xem: «Dự án · Tài chính đầy đủ»; lưu: thêm Sửa «Kế toán · Định mức chi phí dự án» (SP kiểm)
        [HttpPost, Route("quantri-phanloai-ds")]
        [AttributePermission(Action = ActionType.XEM, Controller = "quanlycongviec")]
        public IActionResult QuanTriPhanLoaiDs(LaiLoDuAnRequest request) => QuanTri("PHANLOAI_DS", request);
        [HttpPost, Route("quantri-phanloai-luu")]
        [AttributePermission(Action = ActionType.XEM, Controller = "quanlycongviec")]
        public IActionResult QuanTriPhanLoaiLuu(LaiLoDuAnRequest request) => QuanTri("PHANLOAI_LUU", request);
        // 13/12 Đợt 8b: Kế toán phân loại hàng loạt mọi dự án (màn Định mức chi phí); lưu dùng quantri-phanloai-luu không kèm dự án
        [HttpPost, Route("quantri-phanloai-tatca")]
        [AttributePermission(Action = ActionType.XEM, Controller = "ketoan_dinhmucchiphi")]
        public IActionResult QuanTriPhanLoaiTatCa(LaiLoDuAnRequest request) => QuanTri("PHANLOAI_TATCA", request);

        // 14/12 Workforce Đợt F: «Dự án có cờ» (đỏ → vàng → chưa dự trù) — Kế toán / tài chính đầy đủ thấy mọi dự án, người khác chỉ dự án mình chủ trì (SP lọc)
        [HttpPost, Route("quantri-co-ds")]
        [AttributePermission(Action = ActionType.XEM, Controller = "kehoachchiphi")]
        public IActionResult QuanTriCoDs(LaiLoDuAnRequest request) => QuanTri("CO_DS", request);

        // 13/12 Đợt 5: gói việc khoán giờ của một công việc — xem: quyền màn Công việc; đặt / bỏ: quyền Sửa chức năng «Dự án · Gói việc khoán giờ» (admin phân ở /VaiTro)
        private const string MA_GOIKHOAN = "duan_goikhoangiocontroller";
        [HttpPost, Route("quantri-goikhoan-doc")]
        [AttributePermission(Action = ActionType.XEM, Controller = "quanlycongviec")]
        public IActionResult QuanTriGoiKhoanDoc(LaiLoDuAnRequest request) => GoiKhoan("GOIKHOAN_DOC", request);
        [HttpPost, Route("quantri-goikhoan-luu")]
        [AttributePermission(Action = ActionType.XEM, Controller = "quanlycongviec")]
        public IActionResult QuanTriGoiKhoanLuu(LaiLoDuAnRequest request) => GoiKhoan("GOIKHOAN_LUU", request);
        private IActionResult GoiKhoan(string lenh, LaiLoDuAnRequest request)
        {
            var suaGoi = global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.CoSua(HttpContext, MA_GOIKHOAN);
            var xemKT = global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.Co(HttpContext, MA_DINHMUC);
            // tiền của gói: Kế toán hoặc người có quyền đặt gói (cùng nhóm Kế toán / Lương / Quản lý dự án); người khác chỉ giờ
            // Đợt 6: giá trị hạng mục (V) chỉ mức 2 «Dự án · Tài chính đầy đủ»
            var muc = CoTaiChinhDayDu() ? 2 : (xemKT || suaGoi ? 1 : 0);
            return Tra(LaiLo.QuanTriChiPhi(lenh, request, muc, false, NguoiHienTai(), suaGoi), "QuanTri" + lenh);
        }

        /// <summary>Đợt 6 (13/12/2026): chức năng SYS_MENU «Dự án · Tài chính đầy đủ (cơ cấu & lợi nhuận ròng)» — giá trị HĐ, thuế, đơn giá giờ vốn,
        /// lợi nhuận ròng, báo cáo Kế toán. Cấp sẵn CEO / Ban Giám đốc / Kế toán / hienltt; admin chỉnh ở /VaiTro.</summary>
        public const string MA_TAICHINH_DAYDU = "duan_taichinhdayducontroller";
        private bool CoTaiChinhDayDu() => global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.Co(HttpContext, MA_TAICHINH_DAYDU);

        private static readonly string[] LENH_THEO_DUAN = { "DUAN", "NHAC", "KIEM_GIO", "LYDO_LUU", "GIAITRINH_DS", "GIAITRINH_LUU", "TIENDO_LUU", "COCAU_DOC", "COCAU_LUU", "PHANLOAI_DS", "PHANLOAI_LUU" };

        private IActionResult QuanTri(string lenh, LaiLoDuAnRequest request)
        {
            var suaKT = global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.CoSua(HttpContext, MA_DINHMUC);
            var xemKT = suaKT || global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.Co(HttpContext, MA_DINHMUC);
            // Đợt 6 — 3 mức: 2 tài chính đầy đủ · 1 PM (ngân sách triển khai, quỹ giờ, lợi nhuận triển khai) · 0 giờ + %. SP lọc từng ô theo mức.
            var dayDu = CoTaiChinhDayDu();
            int muc = 0;
            if ((lenh == "KIEM_GIO" || lenh == "LYDO_LUU") && (request.DuAnId == null || request.DuAnId == System.Guid.Empty))
                muc = dayDu ? 2 : (xemKT ? 1 : 0);   // chỉ biết công việc (SP tự tìm dự án): giờ + %, tiền chỉ Kế toán
            else if (System.Array.IndexOf(LENH_THEO_DUAN, lenh) >= 0)
            {
                var trong = QuanLyDuAnController.TrongPhamViDuAn(HttpContext, request.DuAnId);
                if (!trong && !xemKT && !dayDu)
                {
                    if (lenh == "NHAC" || lenh == "GIAITRINH_DS" || lenh == "GIAITRINH_LUU" || lenh == "TIENDO_LUU" || lenh == "COCAU_DOC" || lenh == "COCAU_LUU" || lenh == "PHANLOAI_DS" || lenh == "PHANLOAI_LUU") return Tra(LaiLo.QuanTriChiPhi("__", request, -1, false, NguoiHienTai()), "QuanTriNhac");   // SP báo «Lệnh không hợp lệ»
                    muc = -1;
                }
                else
                {
                    var (mucLaiLo, _) = QuyenLaiLo();
                    var chuTri = false;
                    try { chuTri = ChuTriQuyen.LaChuTri(HttpContext, request.DuAnId, ActionType.XEM); } catch { }
                    // PM = người chủ trì + người có quyền Quản lý dự án được phân công vào dự án (chủ dự án 13/12)
                    var qlda = trong && global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.Co(HttpContext, "quanlyduancontroller");
                    muc = dayDu ? 2 : ((mucLaiLo >= 1 && trong) || chuTri || qlda || xemKT ? 1 : 0);
                }
            }
            else muc = dayDu ? 2 : (xemKT ? 1 : 0);
            return Tra(LaiLo.QuanTriChiPhi(lenh, request, muc, suaKT, NguoiHienTai()), "QuanTri" + lenh);
        }
    }
}
