using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using MODELS.DUAN.LaiLoDuAn;

namespace BE.Controllers.DUAN
{
    /// <summary>
    /// 11/12/2026 khuya — Tổng quan tài chính (Tài chính › Tổng quan, tab đầu; sb-tc-tongquan.js) — sp_TC_TongQuan.
    /// Xem: mức xem 2 (quyền Xem Bảng lương, như lợi nhuận tab Điều hành). Sửa kế hoạch / quy chế, lập + trình phương án: CEO / Kế toán
    /// (QuanLyDuAnController.CanViewProjectContract — cùng nhóm sửa khoán ngầm). Duyệt / trả lại / chốt / mở khoá: chỉ CEO (SP kiểm fn_HT_LaCeo).
    /// Quyền dùng chung màn Chi phí dự án, không thêm quyền mới.
    /// </summary>
    public partial class ChiPhiDuAnController
    {
        private const string MA_TQ_BGD = "dashboardtaichinh_tongquancontroller";

        /// <summary>13/12/2026 — «Tổng quan phân bổ – phòng mình» (Trưởng phòng): chỉ % đạt kế hoạch + tỷ lệ chia + tiền phòng mình, tính ở máy chủ
        /// (CORE LaiLoDuAnService.TongQuanPhong.cs). Quyền = dòng SYS_MENU riêng chiphiduan_tongquanphongcontroller (admin bật ở /VaiTro).</summary>
        [HttpPost, Route("tc-tong-quan-phong")]
        [AttributePermission(Action = ActionType.XEM, Controller = "chiphiduan_tongquanphong")]
        // tên action KHÔNG bắt đầu «tctongquan» — ChiPhiPhanCap._congTy chặn báo cáo toàn công ty với người thiếu «Xem mọi dự án»; bản này đã cắt số
        public IActionResult TongQuanPhanBoPhong(LaiLoDuAnRequest request) => Tra(LaiLo.TaiChinhTongQuanPhong(request, TaiKhoanHienTai(), NguoiHienTai()), "TcTongQuanPhong");

        [HttpPost, Route("tc-tong-quan")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult TcTongQuan(LaiLoDuAnRequest request) => TcTq("DOC", request);

        [HttpPost, Route("tc-tong-quan-lich-su")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult TcTongQuanLichSu(LaiLoDuAnRequest request) => TcTq("LS", request);

        // lệnh ghi do SP kiểm: LUU_CH | PHUCHOI_CH | LAP | TRINH (CEO / Kế toán) · DUYET | TRALAI | CHOT | MOKHOA (CEO)
        [HttpPost, Route("tc-tong-quan-ghi")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult TcTongQuanGhi(LaiLoDuAnRequest request)
        {
            var lenh = (request.Lenh ?? "").Trim().ToUpperInvariant();
            if (!new[] { "LUU_CH", "PHUCHOI_CH", "LUU_PB", "PHUCHOI_PB", "LAP", "TRINH", "DUYET", "TRALAI", "CHOT", "MOKHOA" }.Contains(lenh))
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Lệnh không hợp lệ."));
            return TcTq(lenh, request);
        }

        private IActionResult TcTq(string lenh, LaiLoDuAnRequest request)
        {
            var (muc, _) = QuyenLaiLo();
            // 13/12/2026 (chủ dự án duyệt «Menu Quản lý Tài chính + Tổng quan phân bổ»): người admin bật dòng SYS_MENU «Dashboard tài chính · Tổng quan»
            // xem được bản Ban Giám đốc. Quy tắc cũ (Xem Bảng lương) giữ cho 4 màn dùng chung nguồn này (Lợi nhuận – Phân phối, Tổng hợp – Quyết toán, Kế hoạch, Chính sách thưởng).
            if (muc < 2 && global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.Co(HttpContext, MA_TQ_BGD)) muc = 2;
            var sua = QuanLyDuAnController.CanViewProjectContract(HttpContext);
            return Tra(LaiLo.TaiChinhTongQuan(lenh, request, muc, sua, NguoiHienTai()), "TcTongQuan" + lenh);
        }
    }
}
