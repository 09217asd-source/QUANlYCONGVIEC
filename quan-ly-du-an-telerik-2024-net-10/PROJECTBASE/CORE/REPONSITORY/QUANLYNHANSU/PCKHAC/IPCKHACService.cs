using MODELS;
using MODELS.BASE;
using MODELS.QUANLYNHANSU.PCKHAC.Dtos;
using MODELS.QUANLYNHANSU.PCKHAC.Requests;

namespace REPONSITORY.QUANLYNHANSU.PCKHAC
{
    public interface IPCKHACService
    {
        BaseResponse<GetListPagingResponse> GetList(GetListPhuCapKhacRequest request);
        BaseResponse<MODELPhuCapKhac> GetById(GetByIdRequest request);
        BaseResponse<PostPhuCapKhacRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELPhuCapKhac> Insert(PostPhuCapKhacRequest request);
        BaseResponse<MODELPhuCapKhac> Update(PostPhuCapKhacRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
    }
}
