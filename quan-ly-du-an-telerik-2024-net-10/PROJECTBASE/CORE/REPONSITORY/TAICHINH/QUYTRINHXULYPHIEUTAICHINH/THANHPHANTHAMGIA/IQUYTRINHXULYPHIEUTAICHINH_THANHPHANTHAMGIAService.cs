using MODELS;
using MODELS.BASE;
using MODELS.TAICHINH.QUYTRINHXULYPHIEUTAICHINH.ThanhPhanThamGia.Dtos;
using MODELS.TAICHINH.QUYTRINHXULYPHIEUTAICHINH.ThanhPhanThamGia.Requests;

namespace REPONSITORY.TAICHINH.QUYTRINHXULYPHIEUTAICHINH.THANHPHANTHAMGIA
{
    public interface IQUYTRINHXULYPHIEUTAICHINH_THANHPHANTHAMGIAService
    {
        BaseResponse<GetListPagingResponse> GetList(POSTQuyTrinhXuLy_ThanhPhanThamGiaGetListPagingRequest request);
        BaseResponse<MODELQuyTrinhXuLy_ThanhPhanThamGia> Insert(POSTQuyTrinhXuLy_ThanhPhanThamGiaRequest request);
        BaseResponse<MODELQuyTrinhXuLy_ThanhPhanThamGia> Update(POSTQuyTrinhXuLy_ThanhPhanThamGiaRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
    }
}
