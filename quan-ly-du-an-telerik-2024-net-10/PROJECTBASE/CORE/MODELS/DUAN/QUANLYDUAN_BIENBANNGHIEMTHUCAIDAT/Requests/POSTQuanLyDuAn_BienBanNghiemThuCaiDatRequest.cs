using MODELS.BASE;

namespace MODELS.DUAN.QUANLYDUAN_BIENBANNGHIEMTHUCAIDAT.Requests
{
    public class POSTQuanLyDuAn_BienBanNghiemThuCaiDatRequest : MODELPartialView
    {
        public Guid Id { get; set; }

        public Guid DuAnId { get; set; }

        public string? DoiTuong { get; set; }

        public DateTime? ThoiGianBatDau { get; set; }

        public DateTime? ThoiGianKetThuc { get; set; }

        public string? Tai { get; set; }

        public string? DiaChi { get; set; }

        public string? TaiLieuLamCanCuNghiemThu { get; set; }

        public string? NghiemThuVeChatLuong { get; set; }

        public string? NghiemThuVeKhoiLuongThucHien { get; set; }

        public string? NghiemThuVeTienDoThucHien { get; set; }

        public string? KetLuan { get; set; }

        public string? PhuLuc { get; set; }
    }
}
