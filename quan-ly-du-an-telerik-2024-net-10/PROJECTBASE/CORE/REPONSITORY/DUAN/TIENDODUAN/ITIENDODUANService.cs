using MODELS;
using MODELS.BASE;
using MODELS.DUAN.TIENDODUAN.Requests;

namespace REPONSITORY.DUAN.TIENDODUAN
{
    public interface ITIENDODUANService
    {
        BaseResponse<GetListPagingResponse> GetList(POSTTienDoDuAnGetListPagingRequest request);
    }
}
