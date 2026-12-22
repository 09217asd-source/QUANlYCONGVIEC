using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.LOAIHOPDONG.Dtos;
using MODELS.DANHMUC.LOAIHOPDONG.Requests;

namespace REPONSITORY.DANHMUC.LOAIHOPDONG
{
    public interface ILOAIHOPDONGService
    {
        BaseResponse<GetListPagingResponse> GetList(GetListPagingRequest request);
        BaseResponse<MODELLoaiHopDong> GetById(GetByIdRequest request);
        BaseResponse<PostLoaiHopDongRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELLoaiHopDong> Insert(PostLoaiHopDongRequest request);
        BaseResponse<MODELLoaiHopDong> Update(PostLoaiHopDongRequest request);
        BaseResponse<string> Delete(DeleteRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request);
    }
}
