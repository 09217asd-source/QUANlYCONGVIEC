namespace MODELS.DANHMUC.QUANLYTHANHTOANTAMUNG.ChiTiet.Requests
{
    public class PostThanhToanTamUngChiTietGetListPagingRequest : GetListPagingRequest
    {
        public Guid? ThanhToanTamUngId { get; set; }
    }
}
