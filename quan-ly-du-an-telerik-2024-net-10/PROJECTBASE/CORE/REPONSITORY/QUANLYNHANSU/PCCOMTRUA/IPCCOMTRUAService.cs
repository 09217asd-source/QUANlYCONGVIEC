using MODELS;
using MODELS.BASE;
using MODELS.QUANLYNHANSU.PCCOMTRUA.Dtos;
using MODELS.QUANLYNHANSU.PCCOMTRUA.Requests;
using System.Collections.Generic;

namespace REPONSITORY.QUANLYNHANSU.PCCOMTRUA
{
    public interface IPCCOMTRUAService
    {
        BaseResponse<GetListPagingResponse> GetList(GetListPhuCapComTruaRequest request);
        BaseResponse<MODELPhuCapComTrua> GetById(GetByIdRequest request);
        BaseResponse<PostPhuCapComTruaRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELPhuCapComTrua> Insert(PostPhuCapComTruaRequest request);
        BaseResponse<MODELPhuCapComTrua> Update(PostPhuCapComTruaRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
    }
}
