using MODELS;
using MODELS.DANHMUC.QUANLYDENGHITHANHTOAN.Dtos;
using MODELS.DANHMUC.QUANLYTAMUNG.Dtos;
using MODELS.DANHMUC.QUANLYTHANHTOANTAMUNG.Dtos;
using MODELS.NGHIEPVU.XULYCONGVIEC.Requests;

namespace REPONSITORY.NGHIEPVU.XULYCONGVIEC
{
    public interface IXULYCONGVIECService
    {
        BaseResponse<MODELQuanLyTamUngGetListPagingResponse> GetListTamUng(POSTGetListTamUngRequest request);
        BaseResponse<MODELQuanLyThanhToanTamUngGetListPagingResponse> GetListThanhToanTamUng(POSTGetListTamUngRequest request);
        BaseResponse<MODELQuanLyDeNghiThanhToanGetListPagingResponse> GetListDeNghiThanhToanTamUng(POSTGetListTamUngRequest request);
    }
}
