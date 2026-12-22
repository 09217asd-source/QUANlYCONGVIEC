using MODELS.DUAN.QUANLYDUAN.Dtos;
using MODELS.DUAN.QUANLYDUAN_BIENBANNGHIEMTHU_THANHPHANTHAMGIA.Dtos;

namespace MODELS.DUAN.HOSOKYTHUAT.Dtos
{
    public class MODELExport9_BienBanNghiemThu
    {
        public MODELQuanLyDuAn QuanLyDuAn { get; set; } = new MODELQuanLyDuAn();
        public List<MODELBienBanNghiemThu_ThanhPhanThamGia> ThanhPhanThamGias { get; set; } = new List<MODELBienBanNghiemThu_ThanhPhanThamGia>();
    }
}
