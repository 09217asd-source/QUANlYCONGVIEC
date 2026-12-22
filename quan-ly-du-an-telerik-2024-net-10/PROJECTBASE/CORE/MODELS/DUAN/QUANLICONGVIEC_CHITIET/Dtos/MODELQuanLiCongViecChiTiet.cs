using MODELS.BASE;

namespace MODELS.DUAN.QUANLICONGVIEC_CHITIET.Dtos
{
    public class MODELQuanLiCongViecChiTiet
    {
        public Guid Id { get; set; }
        public string? TenCongViecCon { get; set; }
        public double? SoGioCong { get; set; }
        public DateTime? NgayHoanThanh { get; set; }
        public int? TrangThaiId { get; set; }
        public MODELCombobox? ClientTrangThaiCongViec { get; set; } = new MODELCombobox();
        public Guid? CongViecId { get; set; }
        public bool IsOT { get; set; }
        public double? Weight { get; set; }

        public int? ReturnCount { get; set; }

        public int? Priority { get; set; }

        public bool? BlockedFlag { get; set; }


        public string? LyDoOT { get; set; }
        public string? TrangThaiCV { get; set; }
        public string NgayHoanThanhStr { get; set; }

        public DateTime? NgayTao { get; set; }

        public string? NguoiTao { get; set; }

        public DateTime? NgaySua { get; set; }

        public string? NguoiSua { get; set; }

        public DateTime? NgayXoa { get; set; }

        public string? NguoiXoa { get; set; }

        public bool? IsActived { get; set; }

        public bool? IsDeleted { get; set; }
        public int? STT { get; set; } = 0;
        public string? UserName { get; set; }
        public string? Avatar { get; set; }

        public decimal? LAT { get; set; }
        public decimal? LON { get; set; }
    }



}
