using MODELS;
using MODELS.BASE;
using MODELS.DUAN.QUANLYDUAN_BIENBANBANGIAOMANGUON_THANHPHANTHAMGIA.Dtos;
using MODELS.DUAN.QUANLYDUAN_BIENBANBANGIAOMANGUON_THANHPHANTHAMGIA.Requests;

namespace REPONSITORY.DUAN.QUANLYDUAN_BIENBANBANGIAOMANGUON_THANHPHANTHAMGIA
{
    public interface IBIENBANBANGIAOMANGUON_THANHPHANTHAMGIAService
    {
        BaseResponse<GetListPagingResponse> GetListPaging(POSTBienBanBanGiaoMaNguon_ThanhPhanThamGiaGetListPagingRequest request);
        BaseResponse<MODELBienBanBanGiaoMaNguon_ThanhPhanThamGia> Insert(POSTBienBanBanGiaoMaNguon_ThanhPhanThamGiaRequest request);
        BaseResponse<MODELBienBanBanGiaoMaNguon_ThanhPhanThamGia> Update(POSTBienBanBanGiaoMaNguon_ThanhPhanThamGiaRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
    }
}
