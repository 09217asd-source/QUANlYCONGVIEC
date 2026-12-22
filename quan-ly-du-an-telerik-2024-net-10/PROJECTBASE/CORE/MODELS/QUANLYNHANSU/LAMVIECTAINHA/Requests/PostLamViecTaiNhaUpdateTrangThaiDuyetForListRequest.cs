namespace MODELS.QUANLYNHANSU.LAMVIECTAINHA.Requests
{
    public class PostLamViecTaiNhaUpdateTrangThaiDuyetForListRequest
    {
        public List<Guid> Ids { get; set; } = new List<Guid>();
        public int TrangThaiDuyetId { get; set; }
        public string GhiChuDuyet { get; set; } = string.Empty;
    }
}
