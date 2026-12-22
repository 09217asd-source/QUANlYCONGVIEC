using MODELS;
using MODELS.BASE;
using MODELS.QUANLYTAISAN.TAISANCANXULY.Dtos;
using MODELS.QUANLYTAISAN.TAISANCANXULY.Requests;

namespace REPONSITORY.QUANLYTAISAN.TAISANCANXULY
{
    public interface ITAISANCANXULYService
    {
        BaseResponse<GetListPagingResponse> GetList(POSTTaiSanCanXuLyGetListPagingRequest request);
        BaseResponse<MODELTaiSanCanXuLy> GetById(GetByIdRequest request);
        BaseResponse<POSTTaiSanCanXuLyRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELTaiSanCanXuLy> Insert(POSTTaiSanCanXuLyRequest request);
        BaseResponse<MODELTaiSanCanXuLy> Update(POSTTaiSanCanXuLyRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<List<MODELCombobox>> GetAllLoaiXuLyForCombobox();
    }
}
