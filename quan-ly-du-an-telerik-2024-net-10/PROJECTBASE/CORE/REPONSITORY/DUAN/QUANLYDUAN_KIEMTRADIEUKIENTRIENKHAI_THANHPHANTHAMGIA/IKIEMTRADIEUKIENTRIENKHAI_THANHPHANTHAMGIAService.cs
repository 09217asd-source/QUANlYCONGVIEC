using MODELS;
using MODELS.BASE;
using MODELS.DUAN.QUANLYDUAN_KIEMTRADIEUKIENTRIENKHAI_THANHPHANTHAMGIA.Dtos;
using MODELS.DUAN.QUANLYDUAN_KIEMTRADIEUKIENTRIENKHAI_THANHPHANTHAMGIA.Requests;

namespace REPONSITORY.DUAN.QUANLYDUAN_KIEMTRADIEUKIENTRIENKHAI_THANHPHANTHAMGIA
{
    public interface IKIEMTRADIEUKIENTRIENKHAI_THANHPHANTHAMGIAService
    {
        BaseResponse<GetListPagingResponse> GetListPaging(POSTThanhPhanThamGiaGetListPagingRequest request);
        BaseResponse<MODELThanhPhanThamGia> GetById(GetByIdRequest request);
        BaseResponse<MODELThanhPhanThamGia> GetByPost(GetByIdRequest request);
        BaseResponse<MODELThanhPhanThamGia> Insert(POSTThanhPhanThamGiaRequest request);
        BaseResponse<MODELThanhPhanThamGia> Update(POSTThanhPhanThamGiaRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
    }
}
