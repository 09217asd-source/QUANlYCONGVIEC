using MODELS.BASE;

namespace MODELS.DUAN.QUANLYDUAN_BBKIEMPHANMEMNOIBOTRUOCKHICAIDAT.Dtos
{
    public class MODELBBKiemPhanMemNoiBoTruocKhiCaiDat : MODELPartialView
    {
        public Guid Id { get; set; }

        public Guid DuAnId { get; set; }

        public Guid? DonViGiamSat_DonViId { get; set; }

        public string? DonViGiamSat_DonVi { get; set; }

        public int? DonViGiamSat_CachGoi { get; set; }

        public string? DonViGiamSat_HoVaTen { get; set; }

        public Guid? DonViGiamSat_ChucVuId { get; set; }

        public string? DonViGiamSat_ChucVu { get; set; }

        public Guid? DonViNhaThau_DonViId { get; set; }

        public string? DonViNhaThau_DonVi { get; set; }

        public int? DonViNhaThau_CachGoi { get; set; }

        public string? DonViNhaThau_HoVaTen { get; set; }

        public Guid? DonViNhaThau_ChucVuId { get; set; }

        public string? DonViNhaThau_ChucVu { get; set; }

        public DateTime? ThoiGianBatDau { get; set; }

        public DateTime? ThoiGianKetThuc { get; set; }

        public string? Tai { get; set; }

        public string? DiaChi { get; set; }

        public string? NoiDung { get; set; }

        public string? YKienKienNghi { get; set; }

    }
}
