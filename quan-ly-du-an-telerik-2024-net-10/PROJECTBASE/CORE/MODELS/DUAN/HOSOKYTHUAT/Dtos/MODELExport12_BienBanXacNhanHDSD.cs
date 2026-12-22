using MODELS.DUAN.QUANLYDUAN.Dtos;
using MODELS.DUAN.QUANLYDUAN_BIENBANXACNHANHDSD_THANHPHANTHAMGIA.Dtos;

namespace MODELS.DUAN.HOSOKYTHUAT.Dtos
{
    public class MODELExport12_BienBanXacNhanHDSD
    {
        public MODELQuanLyDuAn QuanLyDuAn { get; set; } = new MODELQuanLyDuAn();
        public List<MODELBienBanXacNhanHDSD_ThanhPhanThamGia> ThanhPhanThamGias { get; set; } = new List<MODELBienBanXacNhanHDSD_ThanhPhanThamGia>();
    }
}
