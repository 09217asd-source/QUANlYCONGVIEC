using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.LOAIHOPDONGLAODONG.Dtos;
using MODELS.DANHMUC.LOAIHOPDONGLAODONG.Requests;

namespace REPONSITORY.DANHMUC.LOAIHOPDONGLAODONG
{
    public interface ILOAIHOPDONGLAODONGService
    {
        BaseResponse<GetListPagingResponse> GetList(GetListPagingRequest request);
        BaseResponse<MODELLoaiHopDongLaoDong> GetById(GetByIdRequest request);
        BaseResponse<PostLoaiHopDongLaoDongRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELLoaiHopDongLaoDong> Insert(PostLoaiHopDongLaoDongRequest request);
        BaseResponse<MODELLoaiHopDongLaoDong> Update(PostLoaiHopDongLaoDongRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request);
    }
}
