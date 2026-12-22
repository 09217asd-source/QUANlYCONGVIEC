using MODELS;
using MODELS.BASE;
using MODELS.DUAN.QUANLYCONGVIEC.Requests;
using MODELS.THONGKE.QUANLICONGVIEC.Dtos;
using MODELS.THONGKE.QUANLICONGVIEC.Requests;
using MODELS.THONGKE.THONGKESOGIOCONG.Dtos;

namespace REPONSITORY.THONGKE.BAOCAOCONGVIECCANHAN
{
    public interface ITHONGKECONGVIECCANHANService
    {
        BaseResponse<MODELThongKeCongViecCaNhan> ThongKeBaoCaoCongViecCaNhan(PostThongKeBaoCaoCongViecCaNhangGetListRequest request);
        BaseResponse<MODELThongKeSoGioCong> ThongKeBaoCaoCongViecCaNhanNew(PostThongKeCongViecCaNhanRequest request);
        BaseResponse<GetListPagingResponse> ThongKeBaoCaoCongViecCapDuoi(GetListPagingRequest request);
        BaseResponse<MODELThongKeXuLy> ThongKeXuLy(GetListQuanLyCongViecRequest request);
        Guid GetCurrentNhanSuId();
    }
}
