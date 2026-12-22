using MODELS;
using MODELS.BASE;
using MODELS.THONGKE.THONGKECONGVIECOT.Requests;

namespace REPONSITORY.THONGKE.THONGKECONGVIECOT
{
    public interface IThongKeCongViecOTService
    {
        BaseResponse<GetListPagingResponse> GetList(GetListCongViecOTRequest request);
    }
}
