using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.QUANLYTAMUNG.Dtos;
using MODELS.DANHMUC.QUANLYTAMUNG.Requests;

namespace REPONSITORY.DANHMUC.QUANLYTAMUNG
{
    public interface IQUANLYTAMUNGService
    {
        BaseResponse<MODELQuanLyTamUngGetListPagingResponse> GetList(GetListQuanLyTamUngRequest request);
        BaseResponse<MODELQuanLyTamUng> GetById(GetByIdRequest request);
        BaseResponse<PostQuanLyTamUngRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELQuanLyTamUng> Insert(PostQuanLyTamUngRequest request);
        BaseResponse<MODELQuanLyTamUng> Update(PostQuanLyTamUngRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<string> XetDuyet(PostQuanLyTamUngRequest request);
        /// <summary>14/12/2026 — duyệt / trả lại nhanh theo Id (không ghi lại nội dung phiếu): bàn duyệt + duyệt hàng loạt.</summary>
        BaseResponse<string> DuyetNhanh(Guid id, bool duyet, string? lyDo);
        BaseResponse<bool> CheckIsTraVe(POSTQuanLyTamUng_KiemTraTraVeRequest request);
        BaseResponse<bool> GuiChoNguoiTiepTheo(GetByIdRequest request);
        BaseResponse<List<MODELCombobox>> GetAllComboboxForQuanLyChi(POSTGetAllTamUngForComboboxRequest request);
        BaseResponse<MODELQuanLyTamUngGetListPagingResponse> GetList_ChuaHoanUng(GetListQuanLyTamUngRequest request);
    }
}
