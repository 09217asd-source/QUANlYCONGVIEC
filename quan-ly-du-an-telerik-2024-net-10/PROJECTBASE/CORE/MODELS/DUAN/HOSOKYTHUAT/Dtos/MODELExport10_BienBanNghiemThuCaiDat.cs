using MODELS.DUAN.QUANLYDUAN.Dtos;
using MODELS.DUAN.QUANLYDUAN_BIENBANNGHIEMTHUCAIDAT_THANHPHANTHAMGIA.Dtos;

namespace MODELS.DUAN.HOSOKYTHUAT.Dtos
{
    public class MODELExport10_BienBanNghiemThuCaiDat
    {
        public MODELQuanLyDuAn QuanLyDuAn { get; set; } = new MODELQuanLyDuAn();
        public List<MODELBienBanNghiemThuCaiDat_ThanhPhanThamGia> ThanhPhanThamGias { get; set; } = new List<MODELBienBanNghiemThuCaiDat_ThanhPhanThamGia>();
    }
}
