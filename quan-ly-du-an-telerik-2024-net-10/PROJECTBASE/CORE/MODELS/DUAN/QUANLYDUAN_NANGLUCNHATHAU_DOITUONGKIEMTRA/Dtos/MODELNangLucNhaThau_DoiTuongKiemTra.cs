namespace MODELS.DUAN.QUANLYDUAN_NANGLUCNHATHAU_DOITUONGKIEMTRA.Dtos
{
    public class MODELNangLucNhaThau_DoiTuongKiemTra : MODELBase
    {
        public Guid Id { get; set; }

        public Guid DuAnId { get; set; }

        public string DoiTuongKiemTra { get; set; } = null!;
    }
}
