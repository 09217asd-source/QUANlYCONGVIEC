namespace MODELS.QUANLYBANHANG.XUATNHAPTONKHO.Dtos
{
    public class MODELXuatNhapTonKhoGetList
    {
        public Guid HangHoaId { get; set; }
        public string? MaHangHoa { get; set; }
        public string? TenHangHoa { get; set; }
        public string? DonViTinh { get; set; }
        public int? SL { get; set; }
        public double? DG { get; set; }
        public DateTime NgayXuLy { get; set; }
        public int LoaiId { get; set; }
    }
}
