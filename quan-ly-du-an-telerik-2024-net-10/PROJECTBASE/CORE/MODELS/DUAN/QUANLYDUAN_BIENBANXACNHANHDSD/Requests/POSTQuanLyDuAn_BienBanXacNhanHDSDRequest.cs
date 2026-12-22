using MODELS.BASE;

namespace MODELS.DUAN.QUANLYDUAN_BIENBANXACNHANHDSD.Requests
{
    public class POSTQuanLyDuAn_BienBanXacNhanHDSDRequest : MODELPartialView
    {
        public Guid Id { get; set; }

        public Guid DuAnId { get; set; }

        public string? CanCuPhapLy { get; set; }

        public DateTime? ThoiGian { get; set; }

        public string? Tai { get; set; }

        public string? DiaChi { get; set; }

        public string? DoiTuongHangMucDaoTao { get; set; }

        public string? NoiDungHuongDan { get; set; }

        public string? KetLuan { get; set; }
    }
}
