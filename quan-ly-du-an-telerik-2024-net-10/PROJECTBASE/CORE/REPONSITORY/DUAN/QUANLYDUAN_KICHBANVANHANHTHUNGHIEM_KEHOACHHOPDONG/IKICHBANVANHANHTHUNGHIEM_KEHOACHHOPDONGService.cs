using MODELS;
using MODELS.BASE;
using MODELS.DUAN.QUANLYDUAN_KICHBANVANHANHTHUNGHIEM_KEHOACHHOPDONG.Dtos;
using MODELS.DUAN.QUANLYDUAN_KICHBANVANHANHTHUNGHIEM_KEHOACHHOPDONG.Requests;

namespace REPONSITORY.DUAN.QUANLYDUAN_KICHBANVANHANHTHUNGHIEM_KEHOACHHOPDONG
{
    public interface IKICHBANVANHANHTHUNGHIEM_KEHOACHHOPDONGService
    {
        BaseResponse<GetListPagingResponse> GetListPaging(POSTKichBanVanHanhThuNghiem_KeHoachHopDongGetListPagingRequest request);
        BaseResponse<MODELKichBanVanHanhThuNghiem_KeHoachHopDong> Insert(POSTKichBanVanHanhThuNghiem_KeHoachHopDongRequest request);
        BaseResponse<MODELKichBanVanHanhThuNghiem_KeHoachHopDong> Update(POSTKichBanVanHanhThuNghiem_KeHoachHopDongRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
    }
}
