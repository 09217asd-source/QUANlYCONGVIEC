namespace MODELS.TAICHINH.QUYTRINHXULYPHIEUTAICHINH.Dtos
{
    public class MODELQuyTrinhXuLyPhieuTaiChinh : MODELBase
    {
        public Guid Id { get; set; }

        public int LoaiPhieuTaiChinhId { get; set; }

        public string? LoaiPhieuTaiChinh { get; set; }
        public string? SoNguoiThamGia { get; set; }
    }
}
