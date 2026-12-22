using MODELS.DUAN.QUANLYDUAN.Dtos;
using MODELS.DUAN.QUANLYDUAN_DIEUKIENTRIENKHAI.Dtos;

namespace MODELS.DUAN.HOSOKYTHUAT.Dtos
{
    public class MODELExport2_DieuKienTrienKhai
    {
        public MODELQuanLyDuAn QuanLyDuAn { get; set; } = new MODELQuanLyDuAn();
        public List<MODELDieuKienTrienKhai> DieuKienTrienKhais { get; set; } = new List<MODELDieuKienTrienKhai>();
    }
}
