using MODELS;
using MODELS.BASE;
using MODELS.DUAN.QUANLYDUAN_DIEUKIENTRIENKHAI.Dtos;
using MODELS.DUAN.QUANLYDUAN_DIEUKIENTRIENKHAI.Requests;

namespace REPONSITORY.DUAN.QUANLYDUAN_DIEUKIENTRIENKHAI
{
    public interface IQUANLYDUAN_DIEUKIENTRIENKHAIService
    {
        BaseResponse<GetListPagingResponse> GetListPaging(POSTDieuKienTrienKhaiGetListPagingRequest request);
        BaseResponse<MODELDieuKienTrienKhai> Insert(POSTDieuKienTrienKhaiRequest request);
        BaseResponse<MODELDieuKienTrienKhai> Update(POSTDieuKienTrienKhaiRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
    }
}
