using MODELS;
using MODELS.BASE;
using MODELS.DUAN.QUANLYDUAN_BIENBANXACNHANHDSD_THANHPHANTHAMGIA.Dtos;
using MODELS.DUAN.QUANLYDUAN_BIENBANXACNHANHDSD_THANHPHANTHAMGIA.Requests;

namespace REPONSITORY.DUAN.QUANLYDUAN_BIENBANXACNHANHDSD_THANHPHANTHAMGIA
{
    public interface IBIENBANXACNHANHDSD_THANHPHANTHAMGIAService
    {
        BaseResponse<GetListPagingResponse> GetListPaging(POSTBienBanXacNhanHDSD_ThanhPhanThamGiaGetListPagingRequest request);
        BaseResponse<MODELBienBanXacNhanHDSD_ThanhPhanThamGia> Insert(POSTBienBanXacNhanHDSD_ThanhPhanThamGiaRequest request);
        BaseResponse<MODELBienBanXacNhanHDSD_ThanhPhanThamGia> Update(POSTBienBanXacNhanHDSD_ThanhPhanThamGiaRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
    }
}
