using MODELS.QUANLYBANHANG.BANHANG.Requests;

namespace MODELS.QUANLYBANHANG.BANHANG.Dtos
{
    public class MODELBanHang : MODELBase
    {
        public Guid Id { get; set; }

        public DateTime? NgayBan { get; set; }

        public string NguoiBan { get; set; } = null!;
        public string TongTien { get; set; }
        public string LoiNhuan { get; set; }
        public string HangHoa { get; set; }
        public string? TongTienBangChu { get; set; }
        public string? TongLoiNhuanBanChu { get; set; }

        public List<PostBanHang_ChiTietRequest> ListChiTiet { get; set; } = new List<PostBanHang_ChiTietRequest>();

    }
}
