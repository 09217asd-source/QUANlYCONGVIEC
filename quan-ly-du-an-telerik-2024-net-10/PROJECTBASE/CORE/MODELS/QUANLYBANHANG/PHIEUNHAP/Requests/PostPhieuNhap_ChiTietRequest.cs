using MODELS.BASE;
using System.ComponentModel.DataAnnotations;

namespace MODELS.QUANLYBANHANG.PHIEUNHAP.Requests
{
    public class PostPhieuNhap_ChiTietRequest
    {
        public Guid Id { get; set; }

        public Guid? PhieuNhapId { get; set; } = Guid.Empty;

        public Guid HangHoaId { get; set; }
        [UIHint("ClientHangHoa_Nhap")]
        [Required(AllowEmptyStrings = false, ErrorMessage = "Tên hàng hóa là bắt buộc")]
        public MODELCombobox? ClientHangHoa_Nhap { get; set; } = new MODELCombobox();
        public decimal? ClientSoLuongHangHoa { get; set; }
        public string? HangHoa_MaTenGoi { get; set; }
        public int SoLuong { get; set; }
        public int SoLuongTon { get; set; } = 0;
        public string? ChiTietPhieuXuat { get; set; }

        public double DonGiaTinh { get; set; }

        public double ThanhTien { get; set; }


        // HÀNG HÓA CHI TIẾT
        public string? HangHoa_Ma { get; set; }
        public string? HangHoa_CauHinh { get; set; }

        // NHÀ CUNG CẤP
        public string? NCC_MA { get; set; }
        public string? NCC_TEN { get; set; }
        public string? NCC_MST { get; set; }
        public string? NCC_SDT { get; set; }
    }
}
