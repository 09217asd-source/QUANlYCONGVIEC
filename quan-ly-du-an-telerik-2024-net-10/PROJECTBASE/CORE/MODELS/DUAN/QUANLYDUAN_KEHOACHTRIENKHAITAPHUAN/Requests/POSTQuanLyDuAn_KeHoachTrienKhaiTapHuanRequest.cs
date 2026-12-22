using MODELS.BASE;

namespace MODELS.DUAN.QUANLYDUAN_KEHOACHTRIENKHAITAPHUAN.Requests
{
    public class POSTQuanLyDuAn_KeHoachTrienKhaiTapHuanRequest : MODELPartialView
    {
        public Guid Id { get; set; }

        public Guid DuAnId { get; set; }

        public string? SoHopDong { get; set; }

        public string? CanCuHopDong { get; set; }

        public string? NoiDungTapHuan { get; set; }

        public DateTime? ThoiGianBatDau { get; set; }

        public DateTime? ThoiGianKetThuc { get; set; }

        public string? HinhThucTapHuan { get; set; }

        public string? DiaDiemTapHuan { get; set; }

        public string? DiaChi { get; set; }

        public string? DeXuat { get; set; }

        public string? PhuLuc { get; set; }
    }
}
