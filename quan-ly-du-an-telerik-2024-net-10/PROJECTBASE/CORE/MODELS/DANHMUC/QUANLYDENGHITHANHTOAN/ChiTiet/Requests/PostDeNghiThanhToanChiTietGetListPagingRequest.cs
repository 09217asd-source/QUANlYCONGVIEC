namespace MODELS.DANHMUC.QUANLYDENGHITHANHTOAN.ChiTiet.Requests
{
    public class PostDeNghiThanhToanChiTietGetListPagingRequest : GetListPagingRequest
    {
        public Guid? QuanLyTamUngId { get; set; }
    }
}
