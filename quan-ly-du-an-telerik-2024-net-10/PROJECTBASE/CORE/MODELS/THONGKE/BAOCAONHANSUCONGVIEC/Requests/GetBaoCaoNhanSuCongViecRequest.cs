namespace MODELS.THONGKE.BAOCAONHANSUCONGVIEC.Requests
{
    public class GetBaoCaoNhanSuCongViecRequest
    {
        public Guid? DonViId { get; set; }

        public Guid? PhongBanId { get; set; }

        public Guid? DuAnId { get; set; }

        public DateTime? TuNgay { get; set; }

        public DateTime? DenNgay { get; set; }
    }
}
