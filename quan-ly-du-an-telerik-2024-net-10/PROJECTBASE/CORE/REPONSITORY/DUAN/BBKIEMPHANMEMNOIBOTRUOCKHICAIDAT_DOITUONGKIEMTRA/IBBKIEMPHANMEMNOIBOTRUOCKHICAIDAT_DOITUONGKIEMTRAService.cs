using MODELS;
using MODELS.BASE;
using MODELS.DUAN.BBKIEMPHANMEMNOIBOTRUOCKHICAIDAT_DOITUONGKIEMTRA.Dtos;
using MODELS.DUAN.BBKIEMPHANMEMNOIBOTRUOCKHICAIDAT_DOITUONGKIEMTRA.Requests;

namespace REPONSITORY.DUAN.BBKIEMPHANMEMNOIBOTRUOCKHICAIDAT_DOITUONGKIEMTRA
{
    public interface IBBKIEMPHANMEMNOIBOTRUOCKHICAIDAT_DOITUONGKIEMTRAService
    {
        BaseResponse<GetListPagingResponse> GetListPaging(POSTBBKiemPhanMemNoiBoTruocKhiCaiDat_DoiTuongKiemTraGetListPagingRequest request);
        BaseResponse<MODELBBKiemPhanMemNoiBoTruocKhiCaiDat_DoiTuongKiemTra> Insert(POSTBBKiemPhanMemNoiBoTruocKhiCaiDat_DoiTuongKiemTraRequest request);
        BaseResponse<MODELBBKiemPhanMemNoiBoTruocKhiCaiDat_DoiTuongKiemTra> Update(POSTBBKiemPhanMemNoiBoTruocKhiCaiDat_DoiTuongKiemTraRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
    }
}
