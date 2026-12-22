using MODELS;
using MODELS.BASE;
using MODELS.TAICHINH.QUYTRINHXULYPHIEUTAICHINH.Dtos;
using MODELS.TAICHINH.QUYTRINHXULYPHIEUTAICHINH.Requests;

namespace REPONSITORY.TAICHINH.QUYTRINHXULYPHIEUTAICHINH
{
    public interface IQUYTRINHXULYPHIEUTAICHINHService
    {
        BaseResponse<GetListPagingResponse> GetList(POSTQuyTrinhXuLyPhieuTaiChinhGetListPagingRequest request);
        BaseResponse<MODELQuyTrinhXuLyPhieuTaiChinh> GetById(GetByIdRequest request);
        BaseResponse<POSTQuyTrinhXuLyPhieuTaiChinhRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELQuyTrinhXuLyPhieuTaiChinh> Insert(POSTQuyTrinhXuLyPhieuTaiChinhRequest request);
        BaseResponse<MODELQuyTrinhXuLyPhieuTaiChinh> Update(POSTQuyTrinhXuLyPhieuTaiChinhRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);

        //=== COMBOBOX ===//
        BaseResponse<List<MODELCombobox>> GetAllForComboboxLoaiPhieuTaiChinh(GetAllRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForComboboxVaiTro(GetAllRequest request);

    }
}
