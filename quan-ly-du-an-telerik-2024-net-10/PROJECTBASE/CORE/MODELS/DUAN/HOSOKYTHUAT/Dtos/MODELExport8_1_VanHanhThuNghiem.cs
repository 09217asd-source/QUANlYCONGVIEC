using MODELS.DUAN.QUANLYDUAN.Dtos;
using MODELS.DUAN.QUANLYDUAN_KEHOACHVANHANHTHUNGHIEM_QUYETDINHNGHIDINH.Dtos;

namespace MODELS.DUAN.HOSOKYTHUAT.Dtos
{
    public class MODELExport8_1_VanHanhThuNghiem
    {
        public MODELQuanLyDuAn QuanLyDuAn { get; set; } = new MODELQuanLyDuAn();
        public List<MODELKeHoachVanHanhThuNghiem_QuyetDinhNghiDinh> QuyetDinhNghiDinhs { get; set; } = new List<MODELKeHoachVanHanhThuNghiem_QuyetDinhNghiDinh>();
    }
}
