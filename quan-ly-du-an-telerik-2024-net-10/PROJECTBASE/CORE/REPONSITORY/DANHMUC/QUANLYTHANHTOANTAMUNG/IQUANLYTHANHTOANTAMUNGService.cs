using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.QUANLYTAMUNG.Requests;
using MODELS.DANHMUC.QUANLYTHANHTOANTAMUNG.Dtos;
using MODELS.DANHMUC.QUANLYTHANHTOANTAMUNG.Requests;

namespace REPONSITORY.DANHMUC.QUANLYTHANHTOANTAMUNG
{
    public interface IQUANLYTHANHTOANTAMUNGService
    {
        BaseResponse<MODELQuanLyThanhToanTamUngGetListPagingResponse> GetList(GetListQuanLyThanhToanTamUngRequest request);
        BaseResponse<MODELQuanLyThanhToanTamUng> GetById(GetByIdRequest request);
        BaseResponse<PostQuanLyThanhToanTamUngRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELQuanLyThanhToanTamUng> Insert(PostQuanLyThanhToanTamUngRequest request);
        BaseResponse<MODELQuanLyThanhToanTamUng> Update(PostQuanLyThanhToanTamUngRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<bool> CheckIsTraVe(POSTQuanLyThanhToanTamUng_KiemTraTraVeRequest request);
        BaseResponse<GetListPagingResponse> GetListTamUngChuaDuocSuDung(GetListQuanLyTamUngRequest request);
        BaseResponse<string> XetDuyet(PostQuanLyThanhToanTamUngRequest request);
        /// <summary>14/12/2026 — duyệt / trả lại nhanh theo Id (không ghi lại nội dung phiếu): bàn duyệt + duyệt hàng loạt.</summary>
        BaseResponse<string> DuyetNhanh(Guid id, bool duyet, string? lyDo);
        BaseResponse<bool> GuiChoNguoiTiepTheo(GetByIdRequest request);
        BaseResponse<List<MODELCombobox>> GetAllComboboxForQuanLyChi(POSTGetAllThanhToanTamUngForComboboxRequest request);
    }
}
