using MODELS;
using MODELS.BASE;
using MODELS.THONGKE.THONGKEVIEC.Dtos;
using MODELS.THONGKE.THONGKEVIEC.Requests;

namespace REPONSITORY.THONGKE.THONGKEVIEC
{
    public interface ITHONGKEVIECService
    {
        BaseResponse<MODELSoGioCongNhanVienSoVoiCongTyGetListPagingResponse> ThongKeSoGioCongNhanVienSoVoiCongTy(POSTSoGioCongNhanVienSoVoiCongTyRequest request);
        BaseResponse<GetListPagingResponse> ThongKeSoGioOTCaNhan(POSTSoGioOTCaNhanRequest request);
        BaseResponse<MODELSoGioCongPhongBanSoVoiCongTyGetListPagingResponse> ThongKeSoGioCongPhongBanSoVoiCongTy(POSTSoGioCongPhongBanSoVoiCongTyRequest request);
        BaseResponse<MODELSoGioCongDuAnSoVoiCongTyGetListPagingResponse> ThongKeSoGioCongDuAnSoVoiCongTy(POSTSoGioCongDuAnSoVoiCongTyRequest request);
        BaseResponse<GetListPagingResponse> ThongKeSoDuAnQuaHanSoVoiCongTy(POSTSoDuAnQuaHanSoVoiCongTyRequest request);
        BaseResponse<GetListPagingResponse> ThongKeSoGioCongQuaHanSoVoiCongTy(POSTSoGioCongQuaHanSoVoiCongTyRequest request);
        BaseResponse<GetListPagingResponse> ThongKeSoGioCongQuaHanSoVoiPhongBan(POSTSoGioCongQuaHanSoVoiPhongBanRequest request);
        BaseResponse<GetListPagingResponse> ThongKeCaNhanQuaHan2ThangLienTiep(POSTCaNhanQuaHan2ThangLienTiepRequest request);
        BaseResponse<GetListPagingResponse> ThongKeNhanVienCoSoGioVuotMucChuan(POSTNhanVienCoSoGioVuotMucChuanRequest request);
    }
}
