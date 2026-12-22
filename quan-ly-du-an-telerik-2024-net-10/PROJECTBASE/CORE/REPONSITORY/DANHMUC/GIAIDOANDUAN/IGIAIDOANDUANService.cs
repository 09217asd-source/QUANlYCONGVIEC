using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.GIAIDOANDUAN.Dtos;
using MODELS.DANHMUC.GIAIDOANDUAN.Requests;
using MODELS.DUAN.QUANLYCONGVIEC.Requests;

namespace REPONSITORY.DANHMUC.GIAIDOANDUAN
{
    public interface IGIAIDOANDUANService
    {
        BaseResponse<GetListPagingResponse> GetList(GetListPagingRequest request);
        BaseResponse<MODELGiaiDoanDuAn> GetById(GetByIdRequest request);
        BaseResponse<PostGiaiDoanDuAnRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELGiaiDoanDuAn> Insert(PostGiaiDoanDuAnRequest request);
        BaseResponse<MODELGiaiDoanDuAn> Update(PostGiaiDoanDuAnRequest request);
        BaseResponse<string> Delete(DeleteRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetListQuanLyCongViecRequest request);
        BaseResponse<List<MODELGiaiDoanDuAn>> GetAllModelForCombobox(GetListQuanLyCongViecRequest request);
        BaseResponse<List<MODELCombobox>> GetAllComboBoxNew(GetListQuanLyCongViecRequest request);
        BaseResponse<List<MODELCombobox>> GetAllGiaiDoan();
        BaseResponse<List<MODELCombobox>> GetAllGiaiDoanNew();
    }
}
