namespace MODELS.QUANLYNHANSU.LAMVIECTAINHA.Requests
{
    public class POSTLamViecTaiNhaGetListPagingRequest : GetListPagingRequest
    {
        public int? TrangThaiDuyetId { get; set; }
        public Guid? UserId { get; set; }
        public bool XuLyCongViec { get; set; } = false;
    }
}
