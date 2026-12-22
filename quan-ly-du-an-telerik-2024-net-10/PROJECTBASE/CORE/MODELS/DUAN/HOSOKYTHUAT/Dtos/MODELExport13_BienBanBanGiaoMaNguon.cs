using MODELS.DUAN.QUANLYDUAN.Dtos;
using MODELS.DUAN.QUANLYDUAN_BIENBANBANGIAOMANGUON_THANHPHANTHAMGIA.Dtos;

namespace MODELS.DUAN.HOSOKYTHUAT.Dtos
{
    public class MODELExport13_BienBanBanGiaoMaNguon
    {
        public MODELQuanLyDuAn QuanLyDuAn { get; set; } = new MODELQuanLyDuAn();
        public List<MODELBienBanBanGiaoMaNguon_ThanhPhanThamGia> ThanhPhanThamGias { get; set; } = new List<MODELBienBanBanGiaoMaNguon_ThanhPhanThamGia>();
    }
}
