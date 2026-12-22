using MODELS.DUAN.QUANLICONGVIEC_CHITIET.Dtos;
using MODELS.DUAN.QUANLYCONGVIEC_LOI.Dtos;

namespace MODELS.THONGKE.QUANLICONGVIEC.Dtos
{
    public class MODELThongKeCongViecCaNhan
    {
        public double SoGioThucHien { get; set; }
        public double SoGioTest { get; set; }
        public double SoGioFix { get; set; }
        public double TongSoGioCong { get; set; }
        public double SoGioTieuChuan { get; set; }
        public double SoGioThieu { get; set; }
        public double TongSoGioTinhOT { get; set; }
        public List<MODELQuanLiCongViecChiTiet> ListCongViecChiTiet { get; set; }
        public List<MODELQuanLyCongViec_Loi> ListCongViecLoi { get; set; }
    }
    public class MODELThongKeKetQuaCongViecCaNhan
    {

        public int? TongSoCongViec { get; set; } = 0;
        public int? TongSoCongViecHoanThanh { get; set; } = 0;
        public int? TongSoCongViecChuaHoanThanh { get; set; } = 0;
        public decimal? TongSoGioCongHoanThanh { get; set; } = 0;
        public decimal? TongSoGioCongChuaHoanThanh { get; set; } = 0;

        public decimal? SoGioThucHien { get; set; } = 0;

        public decimal? SoGioFix { get; set; } = 0;

        public decimal? SoGioTest { get; set; } = 0;
        public decimal? TongSoGioCong { get; set; } = 0;
        public decimal? SoGioTieuChuan { get; set; } = 0;
        public decimal? SoGioThieu { get; set; } = 0;
        public decimal? TongSoGioTinhOT { get; set; } = 0;


        public int? DuAnDangThamGia { get; set; } = 0;


        public decimal? PercentHoanThanh { get; set; } = 0;

        public decimal? PercentChuaHoanThanh { get; set; } = 0;

        public decimal? ProgressHoanThanh { get; set; } = 0;

        public decimal? ProgressChuaHoanThanh { get; set; } = 0;


    }
}
