using MODELS.DUAN.QUANLYDUAN.Dtos;
using MODELS.DUAN.QUANLYDUAN_KICHBANVANHANHTHUNGHIEM_KEHOACHHOPDONG.Dtos;

namespace MODELS.DUAN.HOSOKYTHUAT.Dtos
{
    public class MODELExport8_2_KichBanVanHanhThuNghiem
    {
        public MODELQuanLyDuAn QuanLyDuAn { get; set; } = new MODELQuanLyDuAn();
        public List<MODELKichBanVanHanhThuNghiem_KeHoachHopDong> KeHoachHopDongs { get; set; } = new List<MODELKichBanVanHanhThuNghiem_KeHoachHopDong>();
    }
}
