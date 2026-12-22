using MODELS;
using MODELS.BASE;
using MODELS.DUAN.QUANLYCONGVIEC_LOI.Dtos;
using MODELS.DUAN.QUANLYCONGVIEC_LOI.Requests;

namespace REPONSITORY.DUAN.QUANLYCONGVIEC_LOI;
public interface IQUANLYCONGVIEC_LOIService
{
    BaseResponse<GetListPagingResponse> GetList(PostQuanLyCongViec_LoiGetListRequest request);
    BaseResponse<GetListPagingResponse> GetListLoiThongKe(PostQuanLyCongViec_LoiGetListRequest request);
    BaseResponse<MODELQuanLyCongViec_Loi> GetById(GetByIdRequest request);
    BaseResponse<PostQuanLyCongViec_LoiRequest> GetByPost(GetByIdRequest request);
    BaseResponse<MODELQuanLyCongViec_Loi> Insert(PostQuanLyCongViec_LoiRequest request);
    BaseResponse<MODELQuanLyCongViec_Loi> Update(PostQuanLyCongViec_LoiRequest request);
    BaseResponse<string> Delete(DeleteRequest request);
    BaseResponse<string> DeleteList(DeleteListRequest request);
    BaseResponse<string> CapNhatViecTestFixLoi(PostQuanLyCongViec_LoiRequest request);
    BaseResponse<GetListPagingResponse> GetListDuyetCongViecLoi(PostQuanLyCongViec_LoiGetListRequest request);
    BaseResponse<string> PheDuyetCongViecTestFixLoi(GetByIdRequest request);
}
