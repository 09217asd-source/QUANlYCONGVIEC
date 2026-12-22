namespace MODELS.QUANLYNHANSU.NGHIPHEP.Requests
{
    public class PostNghiPhepUpdateTrangThaiDuyetForAllRequest : POSTNghiPhepGetListPagingRequest
    {
        public int TrangThaiDuyetUpdateId { get; set; }
        public string GhiChuDuyet { get; set; } = string.Empty;
    }
}
