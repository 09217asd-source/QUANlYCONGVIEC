using MODELS.DUAN.QUANLYDUAN.Dtos;
using MODELS.DUAN.QUANLYDUAN_BAOCAOKIEMTHU_PHAMVIKIEMTHU.Dtos;

namespace MODELS.DUAN.HOSOKYTHUAT.Dtos
{
    public class MODELExport8_3_BaoCaoKiemThu
    {
        public MODELQuanLyDuAn QuanLyDuAn { get; set; } = new MODELQuanLyDuAn();
        public List<MODELBaoCaoKiemThu_PhamViKiemThu> PhamViKiemThu { get; set; } = new List<MODELBaoCaoKiemThu_PhamViKiemThu>();
    }
}
