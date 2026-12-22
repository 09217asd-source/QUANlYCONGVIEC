using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.LOAICONGVIEC.Dtos;
using MODELS.DANHMUC.LOAICONGVIEC.Requests;

namespace REPONSITORY.DANHMUC.LOAICONGVIEC
{
    public interface ILOAICONGVIECService
    {
        BaseResponse<GetListPagingResponse> GetList(GetListPagingRequest request);
        BaseResponse<MODELLoaiCongViec> GetById(GetByIdRequest request);
        BaseResponse<PostLoaiCongViecRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELLoaiCongViec> Insert(PostLoaiCongViecRequest request);
        BaseResponse<MODELLoaiCongViec> Update(PostLoaiCongViecRequest request);
        BaseResponse<string> Delete(DeleteRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request);
    }
}
