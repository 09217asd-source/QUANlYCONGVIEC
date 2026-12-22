namespace MODELS.QUANLYNHANSU.LAMVIECTAINHA.Requests
{
    public class PostLamViecTaiNhaUpdateTrangThaiDuyetForAllRequest : POSTLamViecTaiNhaGetListPagingRequest
    {
        public int TrangThaiDuyetUpdateId { get; set; }
        public string GhiChuDuyet { get; set; } = string.Empty;
    }
}
