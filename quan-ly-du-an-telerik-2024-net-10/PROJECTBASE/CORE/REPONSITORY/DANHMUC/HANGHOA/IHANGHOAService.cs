using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.HANGHOA.Dtos;
using MODELS.DANHMUC.HANGHOA.Requests;

namespace REPONSITORY.DANHMUC
{
    public interface IHANGHOAService
    {
        BaseResponse<GetListPagingResponse> GetList(POSTHangHoaGetListPagingRequest request);
        BaseResponse<MODELHangHoa> GetById(GetByIdRequest request);
        BaseResponse<PostHangHoaRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELHangHoa> Insert(PostHangHoaRequest request);
        BaseResponse<MODELHangHoa> Update(PostHangHoaRequest request);
        BaseResponse<string> Delete(DeleteRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForCombobox(PostHangHoaGetAllRequests request);
    }
}
