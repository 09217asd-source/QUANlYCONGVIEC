using MODELS.BASE;

namespace MODELS.DUAN.QUANLYDUAN_BIENBANNGHIEMTHU.Requests
{
    public class POSTQuanLyDuAn_BienBanNghiemThuRequest : MODELPartialView
    {
        public Guid Id { get; set; }

        public Guid DuAnId { get; set; }

        public DateTime? ThoiGianKiemThu_BatDau { get; set; }

        public DateTime? ThoiGianKiemThu_KetThuc { get; set; }

        public DateTime? ThoiGianNghiemThu_BatDau { get; set; }

        public DateTime? ThoiGianNghiemThu_KetThuc { get; set; }

        public string? ThoiGianNghiemThu_Tai { get; set; }

        public string? ThoiGianNghiemThu_DiaChi { get; set; }

        public string? TaiLieuLamCanCuNghiemThu { get; set; }

        public string? ChatLuongNghiemThu { get; set; }

        public string? ChucNangDuaVaoVanHanh { get; set; }

        public string? NghiemThuVeTienDo { get; set; }

        public string? NoiDungVanHanh { get; set; }

        public string? KetLuan { get; set; }

        public string? PhuLuc { get; set; }
    }
}
