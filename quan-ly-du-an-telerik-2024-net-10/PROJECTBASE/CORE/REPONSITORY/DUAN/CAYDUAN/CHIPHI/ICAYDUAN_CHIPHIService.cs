using MODELS;
using MODELS.DUAN.CAYDUAN.CHIPHI.Dtos;
using MODELS.DUAN.CAYDUAN.CHIPHI.Requests;

namespace REPONSITORY.DUAN.CAYDUAN.CHIPHI
{
    public interface ICAYDUAN_CHIPHIService
    {
        BaseResponse<MODELCayDuAn_ChiPhiGetListPagingReponse> GetList(POSTCayDuAn_ChiPhiGetListPagingRequest request);
        BaseResponse<MODELCayDuAn_ChiPhi> GetById(GetByIdRequest request);
        BaseResponse<POSTCayDuAn_ChiPhiRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELCayDuAn_ChiPhi> Insert(POSTCayDuAn_ChiPhiRequest request);
        BaseResponse<MODELCayDuAn_ChiPhi> Update(POSTCayDuAn_ChiPhiRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
    }
}
