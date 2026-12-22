using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.QUANLYCHUNGTU.Dtos;
using MODELS.DANHMUC.QUANLYCHUNGTU.Requests;

namespace REPONSITORY.DANHMUC.QUANLYCHUNGTU
{
    public interface IQUANLYCHUNGTUService
    {
        BaseResponse<GetListPagingResponse> GetList(GetListQuanLyChungTuRequest request);
        BaseResponse<MODELQuanLyChungTu> GetById(GetByIdRequest request);
        BaseResponse<PostQuanLyChungTuRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELQuanLyChungTu> Insert(PostQuanLyChungTuRequest request);
        BaseResponse<MODELQuanLyChungTu> Update(PostQuanLyChungTuRequest request);
        BaseResponse<string> Delete(DeleteRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<List<MODELCombobox>> Getallforcombobox_Loaichungtu(GetListQuanLyChungTuRequest request);
        BaseResponse<List<MODELCombobox>> Getallforcombobox_ChungTu(GetListQuanLyChungTuRequest request);
    }
}
