namespace MODELS.QUANLYNHANSU.NGHIPHEP.Requests
{
    public class POSTNghiPhepGetListPagingRequest : GetListPagingRequest
    {
        public Guid? LoaiPhepId { get; set; }
        public int? TrangThaiDuyetId { get; set; }
        public bool XuLyCongViec { get; set; } = false;
    }
}
