using MODELS.DUAN.BBKIEMPHANMEMNOIBOTRUOCKHICAIDAT_DOITUONGKIEMTRA.Dtos;
using MODELS.DUAN.QUANLYDUAN.Dtos;

namespace MODELS.DUAN.HOSOKYTHUAT.Dtos
{
    public class MODELExport7_BBKiemPhanMem
    {
        public MODELQuanLyDuAn QuanLyDuAn { get; set; } = new MODELQuanLyDuAn();
        public List<MODELBBKiemPhanMemNoiBoTruocKhiCaiDat_DoiTuongKiemTra> DoiTuongKiemTra { get; set; } = new List<MODELBBKiemPhanMemNoiBoTruocKhiCaiDat_DoiTuongKiemTra>();
    }
}
