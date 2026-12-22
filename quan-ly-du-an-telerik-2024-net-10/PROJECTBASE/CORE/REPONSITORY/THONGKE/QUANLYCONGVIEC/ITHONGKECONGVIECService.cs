using MODELS;
using MODELS.BASE;
using MODELS.DUAN.QUANLYCONGVIEC.Requests;

namespace REPONSITORY.THONGKE.QUANLYCONGVIEC
{
    public interface ITHONGKECONGVIECService
    {
        BaseResponse<GetListPagingResponse> ThongKeCongViec(GetListQuanLyCongViecRequest request);
    }
}
