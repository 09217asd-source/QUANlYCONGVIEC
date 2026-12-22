using MODELS;
using MODELS.BASE;
using MODELS.DUAN.QUANLYDUAN_BIENBANNGHIEMTHU_THANHPHANTHAMGIA.Dtos;
using MODELS.DUAN.QUANLYDUAN_BIENBANNGHIEMTHU_THANHPHANTHAMGIA.Requests;

namespace REPONSITORY.DUAN.QUANLYDUAN_BIENBANNGHIEMTHU_THANHPHANTHAMGIA
{
    public interface IBIENBANNGHIEMTHU_THANHPHANTHAMGIAService
    {
        BaseResponse<GetListPagingResponse> GetListPaging(POSTBienBanNghiemThu_ThanhPhanThamGiaGetListPagingRequest request);
        BaseResponse<MODELBienBanNghiemThu_ThanhPhanThamGia> Insert(POSTBienBanNghiemThu_ThanhPhanThamGiaRequest request);
        BaseResponse<MODELBienBanNghiemThu_ThanhPhanThamGia> Update(POSTBienBanNghiemThu_ThanhPhanThamGiaRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
    }
}
