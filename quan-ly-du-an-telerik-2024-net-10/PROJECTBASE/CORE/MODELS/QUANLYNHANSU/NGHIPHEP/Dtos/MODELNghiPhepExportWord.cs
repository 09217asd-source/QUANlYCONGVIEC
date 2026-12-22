namespace MODELS.QUANLYNHANSU.NGHIPHEP.Dtos
{
    public class MODELNghiPhepExportWord
    {
        public string HoTen { get; set; } = null!;
        public DateTime NgaySinh { get; set; }
        public string ChucVu { get; set; } = null!;
        public string PhongBan { get; set; } = null!;
        public string SoDienThoai { get; set; } = null!;
        public DateTime TuNgay { get; set; }
        public DateTime DenNgay { get; set; }
        public string LyDo { get; set; } = null!;
        public string QuanLy_HoTen { get; set; } = null!;
        public string ThoiGian
        {
            get
            {
                if (TuNgay.Date == DenNgay.Date)
                {
                    return "ngày " + TuNgay.ToString("dd/MM/yyyy");
                }
                else
                {
                    return $"từ ngày {TuNgay:dd/MM/yyyy} đến ngày {DenNgay:dd/MM/yyyy}";
                }
            }
        }
    }
}
