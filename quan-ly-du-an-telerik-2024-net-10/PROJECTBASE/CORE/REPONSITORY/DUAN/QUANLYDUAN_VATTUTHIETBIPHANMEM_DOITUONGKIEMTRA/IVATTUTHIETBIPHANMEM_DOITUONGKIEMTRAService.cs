using MODELS;
using MODELS.BASE;
using MODELS.DUAN.QUANLYDUAN_VATUTHIETBIPHANMEM_DOITUONGKIEMTRA.Dtos;
using MODELS.DUAN.QUANLYDUAN_VATUTHIETBIPHANMEM_DOITUONGKIEMTRA.Requests;

namespace REPONSITORY.DUAN.QUANLYDUAN_VATTUTHIETBIPHANMEM_DOITUONGKIEMTRA
{
    public interface IVATTUTHIETBIPHANMEM_DOITUONGKIEMTRAService
    {
        BaseResponse<GetListPagingResponse> GetListPaging(POSTVatTuThietBiPhanMem_DoiTuongKiemTraGetListPagingRequest request);
        BaseResponse<MODELVatTuThietBiPhanMem_DoiTuongKiemTra> Insert(POSTVatTuThietBiPhanMem_DoiTuongKiemTraRequest request);
        BaseResponse<MODELVatTuThietBiPhanMem_DoiTuongKiemTra> Update(POSTVatTuThietBiPhanMem_DoiTuongKiemTraRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
    }
}
