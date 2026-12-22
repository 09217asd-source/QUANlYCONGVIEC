using MODELS;
using MODELS.BASE;
using MODELS.THONGKE.THONGKESOGIOCONGTHEODUAN.Dtos;
using MODELS.THONGKE.THONGKESOGIOCONGTHEODUAN.Requests;

namespace REPONSITORY.THONGKE.THONGKESOGIOCONGTHEODUAN
{
    public interface ITHONGKESOGIOCONGTHEODUANService
    {
        BaseResponse<GetListPagingResponse> THONGKESOGIOCONGTHEODuAn(GetListThongKeSoGioCongTheoDuAnRequest request);
        BaseResponse<List<MODELSoGioCongNhanVienSoVoiDuAn>> SoGioCongNhanVienSoVoiDuAn(POSTSoGioCongNhanVienSoVoiDuAnRequest request);
        BaseResponse<List<MODELTheoDoiGioCongHopDong>> TheoDoiGioCongHopDong();
        BaseResponse<List<MODELTheoDoiGioCongHopDong_Viec>> TheoDoiGioCongHopDong_Viec(GetListThongKeSoGioCongTheoDuAnRequest request);
    }
}
