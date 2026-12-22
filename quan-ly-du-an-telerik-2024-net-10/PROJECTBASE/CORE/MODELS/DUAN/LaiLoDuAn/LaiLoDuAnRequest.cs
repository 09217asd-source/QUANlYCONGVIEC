using System;

namespace MODELS.DUAN.LaiLoDuAn
{
    /// <summary>
    /// Tham số chung cho các API P&amp;L dự án · nguồn lực · nhắc hóa đơn · chi phí Server/License.
    /// Mức xem (lương, lãi/lỗ) KHÔNG nhận từ client — BE tự suy ra từ phân quyền.
    /// </summary>
    public class LaiLoDuAnRequest
    {
        // Kỳ
        public DateTime? TuNgay { get; set; }
        public DateTime? DenNgay { get; set; }
        public int? Nam { get; set; }
        public int? Thang { get; set; }
        public int? Khoa { get; set; }
        public Guid? DuAnId { get; set; }
        public string? PhamVi { get; set; }   // 11/12 khuya «Xem theo» Điều hành tài chính: TOI · PHONG · null = như cũ (chỉ thu hẹp, không mở rộng quyền)
        public string? Ky { get; set; }       // 11/12 khuya Tổng quan tài chính: THANG · QUY · NAM (số tháng / quý ở Thang)
        public string? Lenh { get; set; }     // 11/12 khuya Tổng quan tài chính: lệnh ghi (LUU_CH, LAP, TRINH, DUYET…)

        // Nguồn lực
        public string? KyNang { get; set; }

        // Nhắc / xác nhận hóa đơn
        public int? SoNgay { get; set; }
        public Guid? DotThanhToanId { get; set; }
        public Guid? HopDongId { get; set; }
        public string? SoHoaDon { get; set; }
        public DateTime? NgayXuat { get; set; }

        // Chi phí định kỳ (Server/License)
        public Guid? Id { get; set; }
        public int? LoaiChiPhi { get; set; }
        public string? TenChiPhi { get; set; }
        public string? NhaCungCap { get; set; }
        public string? MaTienTe { get; set; }
        public double? SoTienNguyenTe { get; set; }
        public double? TyGia { get; set; }
        public int? ChuKyThang { get; set; }   // hiệu lực dùng TuNgay / DenNgay ở trên
        public string? GhiChu { get; set; }

        // Tỷ giá
        public DateTime? NgayApDung { get; set; }

        // Lịch xuất hóa đơn của hợp đồng
        public int? ChuKyThueBaoThang { get; set; }
        public double? GiaTriMoiKy { get; set; }
        public DateTime? NgayXuatHDKeTiep { get; set; }

        // 03/12/2026 — Điều hành tài chính dự án (sheet + nhắc việc)
        public string? DanhSach { get; set; }   // JSON: danh sách ô sửa / nhắc việc cần gửi
        public string? LyDo { get; set; }
        public Guid? LsId { get; set; }         // dòng nhật ký cần phục hồi
        public Guid? TaiKhoanXemId { get; set; } // 03/12: tài chính cá nhân của người khác (chỉ khi có quyền xem lương)
        public double? SoThangConLai { get; set; } // 06/12: Lập nhanh «Nhân công hưởng lương» — số tháng dự kiến còn lại (null = theo hợp đồng)

        // 08/12/2026 — Điều phối & phân bổ chi thưởng theo điểm đóng góp
        public bool? Ghi { get; set; }          // phân bổ: =true thì ghi header + dòng (điểm đóng góp, số tiền); =false/null chỉ tính thử
        public int? Muc { get; set; }           // công khai: 0 ẩn · 1 cho người quản lý · 2 công khai đến nhân viên
        public string? TaiKhoanIds { get; set; } // công khai: danh sách TaiKhoanId cách nhau dấu phẩy (trống = cả bảng)
    }
}
