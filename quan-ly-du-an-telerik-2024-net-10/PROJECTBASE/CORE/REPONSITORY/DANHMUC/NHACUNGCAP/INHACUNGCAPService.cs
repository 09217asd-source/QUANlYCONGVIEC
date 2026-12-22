using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.NHACUNGCAP.Dtos;
using MODELS.DANHMUC.NHACUNGCAP.Request;

namespace REPONSITORY.DANHMUC.NHACUNGCAP
{
    public interface INHACUNGCAPService
    {
        BaseResponse<GetListPagingResponse> GetList(PostNhaCungCapGetlistpagingRequest request);
        BaseResponse<MODELNhaCungCap> GetById(GetByIdRequest request);
        BaseResponse<PostNhaCungCapRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELNhaCungCap> Insert(PostNhaCungCapRequest request);
        BaseResponse<MODELNhaCungCap> Update(PostNhaCungCapRequest request);
        BaseResponse<string> Delete(DeleteRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForCombobox();
    }
}
