using MODELS;
using MODELS.BASE;
using MODELS.THONGKE.THONGKESOGIOCONG.Dtos;
using MODELS.THONGKE.THONGKESOGIOCONG.Requests;

namespace REPONSITORY.THONGKE.THONGKEGIOCONG
{
    public interface ITHONGKESOGIOCONGService
    {
        BaseResponse<GetListPagingResponse> ThongKeSoGioCongNhanVien(GetListThongKeSoGioCongRequest request);
        BaseResponse<List<ThongKeGioCongThang>> GetThongKeGioCongPhongBan(GetThongKeGioCongPhongBanRequest request);
        BaseResponse<List<MODELThongKeLoaiTru>> LoaiTru(ThongKeLoaiTruRequest request);
        BaseResponse<MODELHeaderCaNhan> GetHeaderCaNhan();
        BaseResponse<MODELCanhBaoDuyet> GetCanhBaoDuyet();

    }
}
