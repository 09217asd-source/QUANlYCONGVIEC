using System.ComponentModel.DataAnnotations;

namespace MODELS.QUANLYNHANSU.PAYROLL.Requests
{
    public class PostPayrollConfigRequest
    {
        public Guid? Id { get; set; }

        [Range(2000, 3000, ErrorMessage = "Năm không hợp lệ.")]
        public int Nam { get; set; }

        [Range(1, 12, ErrorMessage = "Tháng phải từ 1 đến 12.")]
        public int Thang { get; set; }

        public decimal? LuongCoSo { get; set; }
        public decimal? LuongToiThieuVung { get; set; }
        public decimal? SoNgayCongChuan { get; set; }

        public decimal? TyLeBhxhNld { get; set; }
        public decimal? TyLeBhytNld { get; set; }
        public decimal? TyLeBhtnNld { get; set; }

        public decimal? TyLeBhxhDv { get; set; }
        public decimal? TyLeBhytDv { get; set; }
        public decimal? TyLeBhtnDv { get; set; }
        public decimal? TyLeKpcdDv { get; set; }

        public decimal? HeSoOtNgayThuong { get; set; }
        public decimal? HeSoOtNgayNghi { get; set; }
        public decimal? HeSoOtNgayLe { get; set; }

        public decimal? GiamTruBanThan { get; set; }
        public decimal? GiamTruNguoiPhuThuoc { get; set; }

        public decimal? TyLeThuViec { get; set; }
        public decimal? ChuyenCanMacDinh { get; set; }

        public bool IsKhoa { get; set; }
        public bool? ChiXangXe { get; set; }
        public string? GhiChu { get; set; }
    }


    public class PayrollFilterRequest : BaseRequest
    {
        public int? Nam { get; set; }
        public int? Thang { get; set; }
        public Guid? PhongBanId { get; set; }
        public string? Keyword { get; set; }
        public int Page { get; set; } = 1;
        public int PageSize { get; set; } = 20;
    }

    public class KhoiTaoBacLuongRequest
    {
        [Required]
        public Guid NhanSuId { get; set; }

        [Required]
        public DateTime TuNgay { get; set; }
    }

    public class NangBacLuongRequest
    {
        [Required]
        public Guid NhanSuId { get; set; }

        [Required]
        public DateTime TuNgayMoi { get; set; }
    }

    public class CapNhatBacHeSoLuongRequest
    {
        [Required]
        public Guid NhanSuId { get; set; }

        [Required]
        public DateTime TuNgay { get; set; }

        [Required]
        public int BacLuong { get; set; }

        [Required]
        public decimal HeSoLuong { get; set; }

        public string? LyDo { get; set; }
    }

    public class NangBacLuongAllRequest
    {
        [Required]
        public DateTime TuNgayMoi { get; set; }
    }

    /// <summary>Thao tác trên nhiều dòng lương: CHOT, BOCHOT, CHI, BOCHI.</summary>
    public class ChiLuongRequest
    {
        [Range(2000, 3000, ErrorMessage = "Năm không hợp lệ.")]
        public int Nam { get; set; }

        [Range(1, 12, ErrorMessage = "Tháng phải từ 1 đến 12.")]
        public int Thang { get; set; }

        [Required(ErrorMessage = "Chưa chọn thao tác.")]
        public string ThaoTac { get; set; } = string.Empty;

        /// <summary>1: chuyển khoản, 2: tiền mặt.</summary>
        public int HinhThuc { get; set; } = 1;

        public DateTime? NgayChi { get; set; }

        [MaxLength(200, ErrorMessage = "Ghi chú tối đa 200 ký tự.")]
        public string? GhiChu { get; set; }

        /// <summary>Khi CHI: lập luôn phiếu chi kèm định khoản.</summary>
        public bool LapPhieuChi { get; set; }

        /// <summary>Khi CHI: số tiền gồm KPI dự án và tăng ca đã duyệt.</summary>
        public bool GopKpiTangCa { get; set; }

        /// <summary>Khi CHI: tổng tiền người dùng đang thấy, lệch với máy chủ thì không chi.</summary>
        public decimal? TongTien { get; set; }

        public List<ChiLuongDongRequest> ChiTiet { get; set; } = new();
    }

    /// <summary>Lập phiếu chi từ bảng lương: LUONG (người đã chi chưa có phiếu), BH, CTV.</summary>
    public class LapPhieuLuongRequest
    {
        [Range(2000, 3000, ErrorMessage = "Năm không hợp lệ.")]
        public int Nam { get; set; }

        [Range(1, 12, ErrorMessage = "Tháng phải từ 1 đến 12.")]
        public int Thang { get; set; }

        [Required(ErrorMessage = "Chưa chọn loại phiếu.")]
        public string Loai { get; set; } = string.Empty;

        public int HinhThuc { get; set; } = 1;

        public DateTime? NgayChi { get; set; }
    }

    public class ChiLuongDongRequest
    {
        public Guid Id { get; set; }

        [Range(0, 1000000000, ErrorMessage = "Tiền thưởng không hợp lệ.")]
        public decimal Thuong { get; set; }

        [Range(0, 1000000000, ErrorMessage = "Tiền khấu trừ không hợp lệ.")]
        public decimal KhauTru { get; set; }
    }

    /// <summary>Lời vinh danh gửi tới mọi người đang mở SmartBee.</summary>
    public class VinhDanhRequest
    {
        [Required(ErrorMessage = "Chưa có nội dung vinh danh.")]
        [MaxLength(500, ErrorMessage = "Nội dung tối đa 500 ký tự.")]
        public string NoiDung { get; set; } = string.Empty;
    }
}
