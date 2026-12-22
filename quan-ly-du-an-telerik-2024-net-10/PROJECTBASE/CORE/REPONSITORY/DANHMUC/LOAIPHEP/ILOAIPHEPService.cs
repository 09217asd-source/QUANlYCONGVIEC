using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.LOAIPHEP.Dtos;
using MODELS.DANHMUC.LOAIPHEP.Requests;

namespace REPONSITORY.DANHMUC.LOAIPHEP
{
    public interface ILOAIPHEPService
    {
        BaseResponse<GetListPagingResponse> GetList(GetListPagingRequest request);
        BaseResponse<MODELLoaiPhep> GetById(GetByIdRequest request);
        BaseResponse<POSTLoaiPhepRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELLoaiPhep> Insert(POSTLoaiPhepRequest request);
        BaseResponse<MODELLoaiPhep> Update(POSTLoaiPhepRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request);
    }
}
