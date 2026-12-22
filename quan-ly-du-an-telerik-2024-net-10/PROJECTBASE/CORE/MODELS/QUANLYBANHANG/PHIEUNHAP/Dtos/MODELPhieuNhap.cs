using MODELS.QUANLYBANHANG.PHIEUNHAP.Requests;

namespace MODELS.QUANLYBANHANG.PHIEUNHAP.Dtos
{
    public class MODELPhieuNhap
    {
        public Guid Id { get; set; }

        public DateTime? NgayNhap { get; set; }

        public string? NguoiNhap { get; set; } = null!;
        public string? TenHangHoa { get; set; }
        public string? TongTien { get; set; }
        //Dùng cho phiếu bán hàng
        public double GiaVon { get; set; }
        public string? PhieuNhapId { get; set; }
        public int? SoLuongTon { get; set; }
        public string? DonViTinh { get; set; }
        public string? ChuoiGia { get; set; }
        public bool IsActived { get; set; } = true;
        public string? ChiTietSoLuong { get; set; }
        public List<PostPhieuNhap_ChiTietRequest> ListChiTiet { get; set; } = new List<PostPhieuNhap_ChiTietRequest>();
    }
}
