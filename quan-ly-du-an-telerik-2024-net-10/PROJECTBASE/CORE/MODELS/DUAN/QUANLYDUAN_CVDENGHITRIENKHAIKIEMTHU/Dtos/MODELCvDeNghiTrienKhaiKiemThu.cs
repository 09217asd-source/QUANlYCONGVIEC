using MODELS.BASE;

namespace MODELS.DUAN.QUANLYDUAN_CVDENGHITRIENKHAIKIEMTHU.Dtos
{
    public class MODELCvDeNghiTrienKhaiKiemThu : MODELPartialView
    {
        public Guid Id { get; set; }

        public Guid DuAnId { get; set; }

        public string? SoHopDong { get; set; }

        public string? LoiChao { get; set; }

        public string? TinhHinhThucHien { get; set; }

        public string? DeXuatKienNghi { get; set; }

        public string? PhuLuc { get; set; }
    }
}
