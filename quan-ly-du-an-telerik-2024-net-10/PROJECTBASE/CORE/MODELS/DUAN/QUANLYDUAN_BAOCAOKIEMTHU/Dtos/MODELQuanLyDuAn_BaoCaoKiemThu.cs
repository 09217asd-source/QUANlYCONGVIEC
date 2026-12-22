using MODELS.BASE;

namespace MODELS.DUAN.QUANLYDUAN_BAOCAOKIEMTHU.Dtos
{
    public class MODELQuanLyDuAn_BaoCaoKiemThu : MODELPartialView
    {
        public Guid Id { get; set; }

        public Guid DuAnId { get; set; }

        public string? SoHopDong { get; set; }

        public string? MucDichKiemThu { get; set; }

        public string? CongCuKiemThu { get; set; }

        public string? MoiTruongKiemThu { get; set; }

        public string? KetQuaKiemThu { get; set; }

        public string? PhuLuc { get; set; }
    }
}
