using MODELS;
using MODELS.BASE;
using MODELS.THONGKE.DUAN.Dtos;
using MODELS.THONGKE.DUAN.Requests;

namespace REPONSITORY.THONGKE.DUAN
{
    public interface ITHONGKEDUANService
    {
        BaseResponse<GetListPagingResponse> ThongKeDuAnGetListPaging(PostThongKeDuAnGetListPagingRequest request);
    }
}
