namespace MODELS.QUANLYTAISAN.THONGTINTAISAN.Requests
{
    public class PostThongTinTaiSanGetListPagingRequest : GetListPagingRequest
    {
        public int? TrangThaiId { get; set; }
        public Guid? DonViQuanLyId { get; set; }
        public Guid? PhongBanQuanLyId { get; set; }
        public Guid? ChungLoaiTaiSanId { get; set; }
        public Guid? LoaiTaiSanId { get; set; }
        public Guid? NguoiQuanLyId { get; set; }
        public bool? XacNhanId { get; set; }
    }
}
