using MODELS.DUAN.QUANLYDUAN.Dtos;
using MODELS.DUAN.QUANLYDUAN_VATUTHIETBIPHANMEM_DOITUONGKIEMTRA.Dtos;

namespace MODELS.DUAN.HOSOKYTHUAT.Dtos
{
    public class MODELExport4_VatTuThietBiPhanMem
    {
        public MODELQuanLyDuAn QuanLyDuAn { get; set; } = new MODELQuanLyDuAn();
        public List<MODELVatTuThietBiPhanMem_DoiTuongKiemTra> DoiTuongKiemTra { get; set; } = new List<MODELVatTuThietBiPhanMem_DoiTuongKiemTra>();
    }
}
