using System;

namespace MODELS.DUAN.DanhGiaHieuQua
{
    /// <summary>
    /// Tham số chung cho tab "Điểm hiệu quả" của công việc và màn "Hiệu quả của tôi" (sb-dg.js).
    /// Người thao tác và quyền quản trị KHÔNG nhận từ client — BE lấy từ phiên đăng nhập.
    /// </summary>
    public class DanhGiaHieuQuaRequest
    {
        public Guid? CongViecId { get; set; }

        // Màn cá nhân
        public Guid? XemTaiKhoanId { get; set; }
        public DateTime? TuNgay { get; set; }
        public DateTime? DenNgay { get; set; }

        // Lưu thao tác: DEXUAT_KKHO · CHOT_KKHO · BAOVUONG · DIEUCHINH · XACNHAN_TQ · PHUCKHAO_GUI · PHUCKHAO_RUT · PHUCKHAO_XULY
        public string? HanhDong { get; set; }
        public decimal? GiaTri { get; set; }
        public decimal? KKho { get; set; }
        public decimal? DieuChinh { get; set; }
        public string? NoiDung { get; set; }
        public Guid? PhucKhaoId { get; set; }
    }
}
