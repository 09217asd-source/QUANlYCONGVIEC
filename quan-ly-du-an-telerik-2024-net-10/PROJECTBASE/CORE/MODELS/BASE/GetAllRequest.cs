namespace MODELS
{
    public class GetAllRequest
    {
        public Guid? NguoiThucHienId { get; set; }
        public Guid? NguoiKiemTraId { get; set; }

        public Guid? ChungLoaiTaiSanId { get; set; }
        public string? StatusCode { get; set; }
        public int? TrangThaiDuAnId { get; set; }
        public string? TextSearch { get; set; }
    }
}
