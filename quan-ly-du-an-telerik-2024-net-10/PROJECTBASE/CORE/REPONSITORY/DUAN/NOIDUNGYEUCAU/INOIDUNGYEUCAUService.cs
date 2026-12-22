using MODELS;
using MODELS.BASE;
using MODELS.DUAN.NOIDUNGYEUCAU.Dtos;
using MODELS.DUAN.NOIDUNGYEUCAU.Requests;

namespace REPONSITORY.DUAN.NOIDUNGYEUCAU
{
    public interface INOIDUNGYEUCAUService
    {
        BaseResponse<GetListNoiDungYeuCauResponse> GetList(GetListNoiDungYeuCauRequest request);

        BaseResponse<ModelNoiDungYeuCau> GetById(GetByIdRequest request);

        BaseResponse<PostNoiDungYeuCauRequest> GetByPost(GetByIdRequest request);

        BaseResponse<ModelNoiDungYeuCau> Insert(PostNoiDungYeuCauRequest request);

        BaseResponse<ModelNoiDungYeuCau> Update(PostNoiDungYeuCauRequest request);

        BaseResponse<string> DeleteList(DeleteListRequest request);

        BaseResponse<List<MODELCombobox>> GetAllDoUuTienForCombobox();

        BaseResponse<List<MODELCombobox>> GetAllTinhTrangForCombobox();

        BaseResponse<List<MODELCombobox>> GetAllPhanHeForCombobox(GetAllPhanHeForAutoCompleteRequest request);

        BaseResponse<List<MODELCombobox>> GetAllPhongBanForCombobox(GetAllPhanHeForAutoCompleteRequest request);
    }
}
