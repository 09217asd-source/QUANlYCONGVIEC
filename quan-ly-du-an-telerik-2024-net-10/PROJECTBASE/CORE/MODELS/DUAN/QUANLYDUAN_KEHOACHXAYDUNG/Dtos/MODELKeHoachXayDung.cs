namespace MODELS.DUAN.QUANLYDUAN_KEHOACHXAYDUNG.Dtos
{
    public class MODELKeHoachXayDung : MODELBase
    {
        public Guid Id { get; set; }

        public Guid DuAnId { get; set; }

        public Guid GiaiDoanId { get; set; }

        public string STT { get; set; } = null!;

        public string TenCongViec { get; set; } = null!;
    }
}
