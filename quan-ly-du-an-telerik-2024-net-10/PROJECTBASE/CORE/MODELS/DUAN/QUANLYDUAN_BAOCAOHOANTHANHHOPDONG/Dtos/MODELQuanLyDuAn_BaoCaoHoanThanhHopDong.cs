using MODELS.BASE;

namespace MODELS.DUAN.QUANLYDUAN_BAOCAOHOANTHANHHOPDONG.Dtos
{
    public class MODELQuanLyDuAn_BaoCaoHoanThanhHopDong : MODELPartialView
    {
        public Guid Id { get; set; }

        public Guid DuAnId { get; set; }

        public string? SoHopDong { get; set; }

        public string? VeViec { get; set; }

        public string? CanCuHopDong { get; set; }

        public string? ThoiGian { get; set; }

        public string? NhanSuTrienKhai { get; set; }

        public string? QuaTrinhThucHien { get; set; }

        public string? KetQuaThucHien { get; set; }

        public string? PhuLuc { get; set; }
    }
}
