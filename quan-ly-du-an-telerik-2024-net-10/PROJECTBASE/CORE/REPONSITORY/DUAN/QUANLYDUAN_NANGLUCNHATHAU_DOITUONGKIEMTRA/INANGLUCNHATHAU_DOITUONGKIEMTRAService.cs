using MODELS;
using MODELS.BASE;
using MODELS.DUAN.QUANLYDUAN_NANGLUCNHATHAU_DOITUONGKIEMTRA.Dtos;
using MODELS.DUAN.QUANLYDUAN_NANGLUCNHATHAU_DOITUONGKIEMTRA.Requests;

namespace REPONSITORY.DUAN.QUANLYDUAN_NANGLUCNHATHAU_DOITUONGKIEMTRA
{
    public interface INANGLUCNHATHAU_DOITUONGKIEMTRAService
    {
        BaseResponse<GetListPagingResponse> GetListPaging(POSTNangLucNhaThau_DoiTuongKiemTraGetListPagingRequest request);
        BaseResponse<MODELNangLucNhaThau_DoiTuongKiemTra> Insert(POSTNangLucNhaThau_DoiTuongKiemTraRequest request);
        BaseResponse<MODELNangLucNhaThau_DoiTuongKiemTra> Update(POSTNangLucNhaThau_DoiTuongKiemTraRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
    }
}
