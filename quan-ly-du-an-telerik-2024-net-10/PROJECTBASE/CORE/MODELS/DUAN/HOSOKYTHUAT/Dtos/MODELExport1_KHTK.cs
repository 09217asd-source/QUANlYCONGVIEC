using MODELS.DANHMUC.GIAIDOANDUAN.Dtos;
using MODELS.DUAN.QUANLYCONGVIEC.Dtos;
using MODELS.DUAN.QUANLYDUAN.Dtos;

namespace MODELS.DUAN.HOSOKYTHUAT.Dtos
{
    public class MODELExport1_KHTK
    {
        public MODELQuanLyDuAn QuanLyDuAn { get; set; } = new MODELQuanLyDuAn();
        public List<MODELGiaiDoanDuAn> GiaiDoanDuAns { get; set; } = new List<MODELGiaiDoanDuAn>();
        public string NguoiThucHiens { get; set; } = "";
    }
}
