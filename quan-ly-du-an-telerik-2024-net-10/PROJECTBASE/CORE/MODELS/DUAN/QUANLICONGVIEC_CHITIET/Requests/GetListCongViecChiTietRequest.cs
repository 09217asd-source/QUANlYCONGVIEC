namespace MODELS.DUAN.QUANLICONGVIEC_CHITIET.Requests
{
    public class GetListCongViecChiTietRequest : GetListPagingRequest
    {
        public Guid? TaiKhoanId { get; set; }

        public bool IsHoanThanh { get; set; } = false;
    }
}
