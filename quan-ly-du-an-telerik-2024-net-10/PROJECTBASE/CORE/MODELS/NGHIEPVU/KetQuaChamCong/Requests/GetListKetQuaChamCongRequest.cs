namespace MODELS.NGHIEPVU.KetQuaChamCong.Requests
{
    public class GetListKetQuaChamCongRequest : GetListPagingRequest
    {
        public Guid? DonViId { get; set; }
        public Guid? PhongBanId { get; set; }
        public Guid? DonViVanTaiId { get; set; }
        public int Thang { get; set; }
        public int Nam { get; set; } = DateTime.Now.Year;
    }
}