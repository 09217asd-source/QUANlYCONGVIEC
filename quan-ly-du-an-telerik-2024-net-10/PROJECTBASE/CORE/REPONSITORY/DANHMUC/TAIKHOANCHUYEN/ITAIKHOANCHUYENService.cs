using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.TAIKHOANCHUYEN.Dtos;
using MODELS.DANHMUC.TAIKHOANCHUYEN.Requests;

namespace REPONSITORY.DANHMUC.TAIKHOANCHUYEN
{
    public interface ITAIKHOANCHUYENService
    {
        BaseResponse<GetListPagingResponse> GetList(GetListPagingRequest request);
        BaseResponse<MODELTAIKHOANCHUYEN> GetById(GetByIdRequest request);
        BaseResponse<PostTAIKHOANCHUYENRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELTAIKHOANCHUYEN> Insert(PostTAIKHOANCHUYENRequest request);
        BaseResponse<MODELTAIKHOANCHUYEN> Update(PostTAIKHOANCHUYENRequest request);
        BaseResponse<string> Delete(DeleteRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<List<MODELTAIKHOANCHUYENCombobox>> GetAllForCombobox(GetAllRequest request);
    }
}
