using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.QUANLYDENGHITHANHTOAN.ChiTiet.Dtos;
using MODELS.DANHMUC.QUANLYDENGHITHANHTOAN.ChiTiet.Requests;

namespace REPONSITORY.DANHMUC.QUANLYDENGHITHANHTOAN.CHITIET
{
    public interface IQUANLYDENGHITHANHTOAN_CHITIETService
    {
        BaseResponse<GetListPagingResponse> GetList(PostDeNghiThanhToanChiTietGetListPagingRequest request);
        BaseResponse<MODELDeNghiThanhToanChiTiet> Insert(PostDeNghiThanhToanChiTietRequest request);
        BaseResponse<MODELDeNghiThanhToanChiTiet> Update(PostDeNghiThanhToanChiTietRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
    }
}
