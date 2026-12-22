using MODELS.DUAN.QUANLYDUAN.Dtos;
using MODELS.DUAN.QUANLYDUAN_NANGLUCNHATHAU_DOITUONGKIEMTRA.Dtos;

namespace MODELS.DUAN.HOSOKYTHUAT.Dtos
{
    public class MODELExport3_NangLucNhaThau
    {
        public MODELQuanLyDuAn QuanLyDuAn { get; set; } = new MODELQuanLyDuAn();
        public List<MODELNangLucNhaThau_DoiTuongKiemTra> DoiTuongKiemTra { get; set; } = new List<MODELNangLucNhaThau_DoiTuongKiemTra>();
    }
}
