using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.PHANLOAITHUCHI.Dtos;
using MODELS.DANHMUC.PHANLOAITHUCHI.Requests;

namespace REPONSITORY.DANHMUC.PHANLOAITHUCHI
{
    public interface IPHANLOAITHUCHIService
    {
        BaseResponse<GetListPagingResponse> GetList(GetListPagingRequest request);
        BaseResponse<MODELPHANLOAITHUCHI> GetById(GetByIdRequest request);
        BaseResponse<PostPHANLOAITHUCHIRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELPHANLOAITHUCHI> Insert(PostPHANLOAITHUCHIRequest request);
        BaseResponse<MODELPHANLOAITHUCHI> Update(PostPHANLOAITHUCHIRequest request);
        BaseResponse<string> Delete(DeleteRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<List<MODELPHANLOAITHUCHICombobox>> GetAllForCombobox(GetAllRequest request);
    }
}
