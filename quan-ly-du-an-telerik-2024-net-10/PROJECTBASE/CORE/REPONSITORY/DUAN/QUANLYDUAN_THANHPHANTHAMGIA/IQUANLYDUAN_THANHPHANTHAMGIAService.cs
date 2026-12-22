using MODELS;
using MODELS.BASE;
using MODELS.DUAN.QUANLYDUAN_THANHPHANTHAMGIA.Dtos;
using MODELS.DUAN.QUANLYDUAN_THANHPHANTHAMGIA.Requests;

namespace REPONSITORY.DUAN.QUANLYDUAN_THANHPHANTHAMGIA
{
    public interface IQUANLYDUAN_THANHPHANTHAMGIAService
    {
        BaseResponse<GetListPagingResponse> GetListPaging(POSTQuanLyDuAn_ThanhPhanThamGiaGetListPagingRequest request);
        BaseResponse<MODELQuanlyDuAn_ThanhPhanThamGia> Insert(POSTQuanLyDuan_ThanhPhanThamGiaRequest request);
        BaseResponse<MODELQuanlyDuAn_ThanhPhanThamGia> Update(POSTQuanLyDuan_ThanhPhanThamGiaRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<List<MODELQuanlyDuAn_ThanhPhanThamGia>> GetAllByDuAnId(GetByIdRequest request);

        // Đại diện đơn vị
        BaseResponse<List<MODELCombobox>> GetAllDaiDienDonViForCombobox();
    }
}
