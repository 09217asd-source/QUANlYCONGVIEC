using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.LOAICHIPHI.Dtos;
using MODELS.DANHMUC.LOAICHIPHI.Requests;

namespace REPONSITORY.DANHMUC.LOAICHIPHI
{
    public interface ILOAICHIPHIService
    {
        BaseResponse<GetListPagingResponse> GetList(GetListPagingRequest request);
        BaseResponse<MODELLoaiChiPhi> GetById(GetByIdRequest request);
        BaseResponse<POSTLoaiChiPhiRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELLoaiChiPhi> Insert(POSTLoaiChiPhiRequest request);
        BaseResponse<MODELLoaiChiPhi> Update(POSTLoaiChiPhiRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForCombobox();
    }
}
