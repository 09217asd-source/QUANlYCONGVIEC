namespace MODELS.DUAN.LICHSUCONGVIEC.Dtos
{
    public class MODELLichSuCongViec : MODELBase
    {
        public Guid Id { get; set; }
        public string? CongViec { get; set; }
        public string? NguoiThucHien { get; set; }
        public string? TrangThai { get; set; }
        public DateTime? NgayBatDau { get; set; }
        public string? NguoiKiemTra { get; set; }
        public Guid? NguoiDangThucHien { get; set; }
        public string? TenNguoiDangThucHien { get; set; }


    }
}
