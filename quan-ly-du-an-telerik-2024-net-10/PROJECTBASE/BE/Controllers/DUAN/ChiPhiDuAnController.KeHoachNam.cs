using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using MODELS.DUAN.LaiLoDuAn;

namespace BE.Controllers.DUAN
{
    /// <summary>
    /// 12/12/2026 — Kế hoạch chi phí toàn công ty năm («Mô tả smartbee» 4.2, hình 50–52; sb-tc-kehoach.js) — sp_TC_KeHoachNam.
    /// Xem: mức xem 2 (quyền Xem Bảng lương — có lương từng người). Lập / sửa / trình: CEO + Kế toán (QuanLyDuAnController.CanViewProjectContract).
    /// Duyệt / trả lại / mở khoá: chỉ CEO (SP kiểm fn_HT_LaCeo). Quyền dùng chung màn Chi phí dự án, không thêm quyền mới.
    /// </summary>
    public partial class ChiPhiDuAnController
    {
        [HttpPost, Route("tc-kehoach-nam")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult TcKeHoachNam(LaiLoDuAnRequest request)
        {
            var lenh = (request.Lenh ?? "").Trim().ToUpperInvariant();
            if (!new[] { "", "DOC", "LAY", "LS" }.Contains(lenh))
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Lệnh không hợp lệ."));
            return TcKhn(lenh == "" ? "DOC" : lenh, request);
        }

        // lệnh ghi do SP kiểm: LUU | PHUCHOI | TRINH (CEO / Kế toán) · DUYET | TRALAI | MOKHOA (CEO)
        [HttpPost, Route("tc-kehoach-nam-ghi")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult TcKeHoachNamGhi(LaiLoDuAnRequest request)
        {
            var lenh = (request.Lenh ?? "").Trim().ToUpperInvariant();
            if (!new[] { "LUU", "PHUCHOI", "TRINH", "DUYET", "TRALAI", "MOKHOA" }.Contains(lenh))
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Lệnh không hợp lệ."));
            return TcKhn(lenh, request);
        }

        // 12/12/2026 — Kế hoạch phòng ban năm (hình 53–55; sb-tc-kehoach-phong.js) — sp_TC_KeHoachPhong; request.Id = PhongBanId. Quyền như kế hoạch năm.
        [HttpPost, Route("tc-kehoach-phong")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult TcKeHoachPhong(LaiLoDuAnRequest request)
        {
            var lenh = (request.Lenh ?? "").Trim().ToUpperInvariant();
            if (!new[] { "", "DOC", "LAY", "LS" }.Contains(lenh))
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Lệnh không hợp lệ."));
            return TcKhp(lenh == "" ? "DOC" : lenh, request);
        }

        [HttpPost, Route("tc-kehoach-phong-ghi")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult TcKeHoachPhongGhi(LaiLoDuAnRequest request)
        {
            var lenh = (request.Lenh ?? "").Trim().ToUpperInvariant();
            if (!new[] { "LUU", "PHUCHOI", "TRINH", "DUYET", "TRALAI", "MOKHOA" }.Contains(lenh))
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Lệnh không hợp lệ."));
            return TcKhp(lenh, request);
        }

        private IActionResult TcKhp(string lenh, LaiLoDuAnRequest request)
        {
            var (muc, _) = QuyenLaiLo();
            var sua = QuanLyDuAnController.CanViewProjectContract(HttpContext);
            return Tra(LaiLo.TaiChinhKeHoachPhong(lenh, request, muc, sua, NguoiHienTai()), "TcKeHoachPhong" + lenh);
        }

        private IActionResult TcKhn(string lenh, LaiLoDuAnRequest request)
        {
            var (muc, _) = QuyenLaiLo();
            var sua = QuanLyDuAnController.CanViewProjectContract(HttpContext);
            return Tra(LaiLo.TaiChinhKeHoachNam(lenh, request, muc, sua, NguoiHienTai()), "TcKeHoachNam" + lenh);
        }
    }
}
