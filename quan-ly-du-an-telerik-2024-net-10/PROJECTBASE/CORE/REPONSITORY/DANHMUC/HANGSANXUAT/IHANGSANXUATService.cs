using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.HANGSANXUAT.Dtos;
using MODELS.DANHMUC.HANGSANXUAT.Requests;
namespace REPONSITORY.DANHMUC.HANGSANXUAT
{
    public interface IHANGSANXUATService
    {
        BaseResponse<GetListPagingResponse> GetList(GetListPagingRequest request);
        BaseResponse<MODELHangSanXuat> GetById(GetByIdRequest request);
        BaseResponse<PostHangSanXuatRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELHangSanXuat> Insert(PostHangSanXuatRequest request);
        BaseResponse<MODELHangSanXuat> Update(PostHangSanXuatRequest request);
        BaseResponse<string> Delete(DeleteRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request);
    }
}
