using MODELS;
using MODELS.BASE;
using MODELS.DUAN.QUANLYDUAN_BIENBANNGHIEMTHUCAIDAT_THANHPHANTHAMGIA.Dtos;
using MODELS.DUAN.QUANLYDUAN_BIENBANNGHIEMTHUCAIDAT_THANHPHANTHAMGIA.Requests;

namespace REPONSITORY.DUAN.QUANLYDUAN_BIENBANNGHIEMTHUCAIDAT_THANHPHANTHAMGIA
{
    public interface IBIENBANNGHIEMTHUCAIDAT_THANHPHANTHAMGIAService
    {
        BaseResponse<GetListPagingResponse> GetListPaging(POSTBienBanNghiemThuCaiDat_ThanhPhanThamGiaGetListPagingRequest request);
        BaseResponse<MODELBienBanNghiemThuCaiDat_ThanhPhanThamGia> Insert(POSTBienBanNghiemThuCaiDat_ThanhPhanThamGiaRequest request);
        BaseResponse<MODELBienBanNghiemThuCaiDat_ThanhPhanThamGia> Update(POSTBienBanNghiemThuCaiDat_ThanhPhanThamGiaRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
    }
}
