namespace MODELS.QUANLYNHANSU.NGHIPHEP.Requests
{
    public class PostNghiPhepUpdateTrangThaiDuyetForListRequest
    {
        public List<Guid> Ids { get; set; } = new List<Guid>();
        public int TrangThaiDuyetId { get; set; }
        public string GhiChuDuyet { get; set; } = string.Empty;
    }
}
