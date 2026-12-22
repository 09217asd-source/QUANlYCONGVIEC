using MODELS;
using MODELS.BASE;
using MODELS.DUAN.QUANLYDUAN_KEHOACHVANHANHTHUNGHIEM_QUYETDINHNGHIDINH.Dtos;
using MODELS.DUAN.QUANLYDUAN_KEHOACHVANHANHTHUNGHIEM_QUYETDINHNGHIDINH.Requests;

namespace REPONSITORY.DUAN.QUANLYDUAN_KEHOACHVANHANHTHUNGHIEM_QUYETDINHNGHIDINH
{
    public interface IKEHOACHVANHANHTHUNGHIEM_QUYETDINHNGHIDINHService
    {
        BaseResponse<GetListPagingResponse> GetListPaging(POSTKeHoachVanHanhThuNghiem_QuyetDinhNghiDinhGetListPagingRequest request);
        BaseResponse<MODELKeHoachVanHanhThuNghiem_QuyetDinhNghiDinh> Insert(POSTKeHoachVanHanhThuNghiem_QuyetDinhNghiDinhRequest request);
        BaseResponse<MODELKeHoachVanHanhThuNghiem_QuyetDinhNghiDinh> Update(POSTKeHoachVanHanhThuNghiem_QuyetDinhNghiDinhRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
    }
}
