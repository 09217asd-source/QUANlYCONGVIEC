using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.QUANLYTHANHTOANTAMUNG.ChiTiet.Dtos;
using MODELS.DANHMUC.QUANLYTHANHTOANTAMUNG.ChiTiet.Requests;

namespace REPONSITORY.DANHMUC.QUANLYTHANHTOANTAMUNG.CHITIET
{
    public interface IQUANLYTHANHTOANTAMUNG_CHITIETService
    {
        BaseResponse<GetListPagingResponse> GetList(PostThanhToanTamUngChiTietGetListPagingRequest request);
        BaseResponse<MODELThanhToanTamUngChiTiet> Insert(PostThanhToanTamUngChiTietRequest request);
        BaseResponse<MODELThanhToanTamUngChiTiet> Update(PostThanhToanTamUngChiTietRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<bool> SaoChepChiTietTuTamUng(SaoChepChiTietTuTamUngRequest request);
    }
}
