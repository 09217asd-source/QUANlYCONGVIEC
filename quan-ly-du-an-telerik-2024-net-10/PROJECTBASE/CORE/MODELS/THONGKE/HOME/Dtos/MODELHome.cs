using MODELS.DANHMUC.DANGKYLICHCONGTAC_THANHPHAN.Dtos;

namespace MODELS.THONGKE.HOME.Dtos
{
    public class MODELHome : MODELBase
    {
        public List<MODELKPICard> KPICards { get; set; } = new List<MODELKPICard>();
        //public List<MODELNote> Notes { get; set; } = new List<MODELNote>();
        public List<MODELDangKyLichCongTac_ThanhPhan> LichCongTacs { get; set; } = new List<MODELDangKyLichCongTac_ThanhPhan>();
        public MODELChiTietNhanSu ChiTietNhanSu { get; set; } = new MODELChiTietNhanSu();
        public List<MODELThongBao> ThongBaos { get; set; } = new List<MODELThongBao>();
    }
}
