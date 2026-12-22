using MODELS;
using MODELS.BASE;
using MODELS.QUANLYBANHANG.BANHANG.Dtos;
using MODELS.QUANLYBANHANG.BANHANG.Requests;

namespace REPONSITORY.QUANLYBANHANG.BANHANG
{
    public interface IBANHANGService
    {
        BaseResponse<MODELBanHangGetListPagingResponse> GetList(PostBanHangGetlistpangingRequests request);
        BaseResponse<MODELBanHang> GetById(GetByIdRequest request);
        BaseResponse<PostBanHangRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELBanHang> Insert(PostBanHangRequest request);
        BaseResponse<MODELBanHang> Update(PostBanHangRequest request);
        BaseResponse<string> Delete(DeleteRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request);
    }
}
