namespace MODELS.DANHMUC.HANGHOA.Requests
{
    public class POSTHangHoaGetListPagingRequest : GetListPagingRequest
    {
        public Guid? DonViId { get; set; }
        public Guid? LoaiHangHoaId { get; set; }
        public Guid? NhaCungCapId { get; set; }
        public Guid? HangSanXuatId { get; set; }
        public int? NuocSanXuatId { get; set; }
    }
}
