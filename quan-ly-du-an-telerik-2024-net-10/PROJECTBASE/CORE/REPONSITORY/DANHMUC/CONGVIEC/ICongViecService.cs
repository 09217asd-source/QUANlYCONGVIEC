using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.CONGVIEC.Dtos;
using MODELS.DANHMUC.CONGVIEC.Requests;

namespace REPONSITORY.DANHMUC.CONGVIEC
{
    public interface ICongViecService
    {
        BaseResponse<GetListPagingResponse> GetList(GetListPagingRequest request);
        BaseResponse<MODELCongViec> GetById(GetByIdRequest request);
        BaseResponse<PostCongViecRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELCongViec> Insert(PostCongViecRequest request);
        BaseResponse<MODELCongViec> Update(PostCongViecRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request);
    }
}
