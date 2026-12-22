using MODELS;
using MODELS.BASE;
using MODELS.QUANLYNHANSU.PCXANGXE.Dtos;
using MODELS.QUANLYNHANSU.PCXANGXE.Requests;

namespace REPONSITORY.QUANLYNHANSU.PCXANGXE
{
    public interface IPCXANGXEService
    {
        BaseResponse<GetListPagingResponse> GetList(GetListPhuCapXangXeRequest request);
        BaseResponse<MODELPhuCapXangXe> GetById(GetByIdRequest request);
        BaseResponse<PostPhuCapXangXeRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELPhuCapXangXe> Insert(PostPhuCapXangXeRequest request);
        BaseResponse<MODELPhuCapXangXe> Update(PostPhuCapXangXeRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
    }
}
