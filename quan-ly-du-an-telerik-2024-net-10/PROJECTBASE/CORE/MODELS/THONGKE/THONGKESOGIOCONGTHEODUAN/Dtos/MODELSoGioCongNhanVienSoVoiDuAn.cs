namespace MODELS.THONGKE.THONGKESOGIOCONGTHEODUAN.Dtos
{
    public class MODELSoGioCongNhanVienSoVoiDuAn
    {
        public int STT { get; set; }

        public string? TaiKhoan_HoTen { get; set; }

        public string? PhongBan_TenGoi { get; set; }

        public string? DuAn_TenDuAn { get; set; }

        public double? TongSoGioDuAn { get; set; }

        public double? TongSoGioDuAnTheoPhong { get; set; }

        public double? TongSoGioCaNhan { get; set; }

        public double? TyLe { get; set; }

        public string? TyLeString { get => $"{TyLe:F2}%"; }
    }
}
