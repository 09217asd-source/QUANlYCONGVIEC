namespace MODELS.QUANLYNHANSU.THONGTINNHANSU.Requests
{
    public class PostPhuCapKySaveRequest
    {
        public Guid? Id { get; set; }
        public Guid NhanSuId { get; set; }
        public int Nam { get; set; }
        public int Thang { get; set; }
        public decimal SoTien { get; set; }
        public string? LoaiPhuCap { get; set; }
        public string? GhiChu { get; set; }
    }

    public class PhuCapKyRowModel
    {
        public Guid NhanSuId { get; set; }
        public Guid? Id { get; set; }
        public string? MaNhanSu { get; set; }
        public string? HoTen { get; set; }
        public string? VTVL { get; set; }
        public decimal SoTien { get; set; }
        public string? LoaiPhuCap { get; set; }
        public string? GhiChu { get; set; }
        public int Nam { get; set; }
        public int Thang { get; set; }
    }
}