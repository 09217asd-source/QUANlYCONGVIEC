using MODELS.BASE;

namespace MODELS.DUAN.QUANLYDUAN_BIENBANBANGIAOMANGUON.Requests
{
    public class POSTQuanLyDuAn_BienBanBanGiaoMaNguonRequest : MODELPartialView
    {
        public Guid Id { get; set; }

        public Guid DuAnId { get; set; }

        public DateTime? ThoiGian { get; set; }

        public string? DiaDiem { get; set; }

        public string? DiaChi { get; set; }

        public string? CongViec { get; set; }

        public string? DanhSachSanPhamBanGiao { get; set; }
    }
}
