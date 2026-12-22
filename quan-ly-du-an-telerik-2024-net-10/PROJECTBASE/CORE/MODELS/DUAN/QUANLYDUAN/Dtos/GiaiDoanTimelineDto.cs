
namespace MODELS.DUAN.QUANLYDUAN.Dtos
{

    public class GiaiDoanTimelineDto
    {
        public Guid GiaiDoanId { get; set; }
        public string TenGiaiDoan { get; set; } = "";
        public DateTime? MocSomNhat { get; set; }
        public DateTime? MocTreNhat { get; set; }
        public int TongCongViec { get; set; }
        public int SoCongViecCoChiTiet { get; set; }
    }
}
