namespace MODELS.NGHIEPVU.KetQuaChamCong.Requests
{
    public class GetAllKetQuaChamCongRequest : GetAllRequest
    {
        public Guid? DonViId { get; set; }
        public Guid? DonViVanTaiId { get; set; }
        public Guid? NhanVienId { get; set; }
    }
}