using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.QUANLYDENGHITHANHTOAN.Dtos;
using MODELS.DANHMUC.QUANLYDENGHITHANHTOAN.Requests;

namespace REPONSITORY.DANHMUC.QUANLYDENGHITHANHTOAN
{
    public interface IQUANLYDENGHITHANHTOANService
    {
        BaseResponse<MODELQuanLyDeNghiThanhToanGetListPagingResponse> GetList(GetListQuanLyDeNghiThanhToanRequest request);
        BaseResponse<MODELQuanLyDeNghiThanhToan> GetById(GetByIdRequest request);
        BaseResponse<PostQuanLyDeNghiThanhToanRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELQuanLyDeNghiThanhToan> Insert(PostQuanLyDeNghiThanhToanRequest request);
        BaseResponse<MODELQuanLyDeNghiThanhToan> Update(PostQuanLyDeNghiThanhToanRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<bool> CheckIsTraVe(POSTQuanLyDeNghiThanhToan_KiemTraTraVeRequest request);
        BaseResponse<string> XetDuyet(PostQuanLyDeNghiThanhToanRequest request);
        /// <summary>14/12/2026 — duyệt / trả lại nhanh theo Id (không ghi lại nội dung phiếu): bàn duyệt + duyệt hàng loạt.</summary>
        BaseResponse<string> DuyetNhanh(Guid id, bool duyet, string? lyDo);
        BaseResponse<bool> GuiChoNguoiTiepTheo(GetByIdRequest request);
        BaseResponse<List<MODELCombobox>> GetAllComboboxForQuanLyChi(POSTGetAllDeNghiThanhToanForComboboxRequest request);
    }
}
