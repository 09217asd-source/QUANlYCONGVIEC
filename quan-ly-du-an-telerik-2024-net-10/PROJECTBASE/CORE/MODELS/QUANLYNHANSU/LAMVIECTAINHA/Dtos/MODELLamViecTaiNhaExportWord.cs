namespace MODELS.QUANLYNHANSU.LAMVIECTAINHA.Dtos
{
    public class MODELLamViecTaiNhaExportWord
    {
        public string HoTen { get; set; } = null!;
        public DateTime NgaySinh { get; set; }
        public string ChucVu { get; set; } = null!;
        public string PhongBan { get; set; } = null!;
        public string SoDienThoai { get; set; } = null!;
        public DateTime ThoiGian { get; set; }
        public string ThoiGianString
        {
            get
            {
                return $"ngày {ThoiGian:dd} tháng {ThoiGian:MM} năm {ThoiGian:yyyy}";
            }
        }
        public string LyDo { get; set; } = null!;
        public string QuanLy_HoTen { get; set; } = null!;
        public string QuanLy_ChucVu { get; set; } = null!;
        public string QuanLy_PhongBan { get; set; } = null!;
        public string QuanLy_PhongBanString
        {
            get
            {
                if (QuanLy_PhongBan.ToLower() == "ban giám đốc") return "";
                else return $"-   Trưởng {QuanLy_PhongBan}";
            }
        }
        public string KinhDe
        {
            get
            {
                if (QuanLy_PhongBan.ToLower() == "ban giám đốc") return "Ban Giám đốc và Trưởng phòng Hành chính – Nhân sự";
                else return $"Ban Giám đốc, Trưởng phòng Hành chính – Nhân sự và Trưởng {QuanLy_PhongBan}";
            }
        }
    }
}
