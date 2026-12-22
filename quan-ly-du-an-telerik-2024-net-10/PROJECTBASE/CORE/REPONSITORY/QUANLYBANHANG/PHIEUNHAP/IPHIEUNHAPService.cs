using MODELS;
using MODELS.DANHMUC.HANGHOA.Requests;
using MODELS.QUANLYBANHANG.PHIEUNHAP.Dtos;
using MODELS.QUANLYBANHANG.PHIEUNHAP.Requests;

namespace REPONSITORY.QUANLYBANHANG.PHIEUNHAP
{
    public interface IPHIEUNHAPService
    {

        BaseResponse<MODELPhieuNhap> GetById(GetByIdRequest request);
        BaseResponse<PostPhieuNhapRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELPhieuNhap> Insert(PostPhieuNhapRequest request);
        BaseResponse<MODELPhieuNhap> Update(PostPhieuNhapRequest request);
        BaseResponse<string> Delete(DeleteRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<MODELPhieuNhapGetListPagingResponse> GetList(PostPhieuNhapGetlistpagingRequests request);
        BaseResponse<MODELPhieuNhap> Get_GiaVon(PostHangHoaGetAllRequests request);
    }
}
