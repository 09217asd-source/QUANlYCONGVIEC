using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.CONGVIECTRONGGIAIDOAN.Dtos;
using MODELS.DANHMUC.CONGVIECTRONGGIAIDOAN.Requests;

namespace REPONSITORY.DANHMUC.CONGVIECTRONGGIAIDOAN;

public interface ICONGVIECTRONGIAIDOANService
{
    BaseResponse<GetListPagingResponse> GetList(PostCongViecTrongGiaiDoanGetListRequest request);
    BaseResponse<MODELCongViecTrongGiaiDoan> GetById(GetByIdRequest request);
    BaseResponse<PostCongViecTrongGiaiDoanRequest> GetByPost(GetByIdRequest request);
    BaseResponse<PostCongViecTrongGiaiDoanRequest> GetByPostFromGiaiDoan(PostCongViecTrongGiaiDoanRequest request);
    BaseResponse<MODELCongViecTrongGiaiDoan> Insert(PostCongViecTrongGiaiDoanRequest request);
    BaseResponse<MODELCongViecTrongGiaiDoan> Update(PostCongViecTrongGiaiDoanRequest request);
    BaseResponse<string> Delete(DeleteRequest request);
    BaseResponse<string> DeleteList(DeleteListRequest request);
    BaseResponse<List<MODELCombobox>> GetAllCombobox(GetAllRequest request);
    BaseResponse<List<MODELCombobox>> GetAllComboboxByGiaiDoanId(PostCongViecTrongGiaiDoanGetAllRequest request);
    BaseResponse<List<MODELCombobox>> GetCongViecGiaiDoan(PostCongViecTrongGiaiDoanGetAllRequest request);

}