using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.PHONGBAN.Dtos;
using MODELS.DANHMUC.PHONGBAN.Requests;
using MODELS.DANHMUC.PHUONGXA.Requests;
using MODELS.DUAN.QUANLYCONGVIEC.Requests;
using MODELS.HETHONG.TAIKHOAN.Requests;

namespace REPONSITORY.DANHMUC.PHONGBAN
{
    public interface IPHONGBANService
    {
        BaseResponse<GetListPagingResponse> GetList(GetListPhongBanRequest request);
        BaseResponse<MODELPhongBan> GetById(GetByIdRequest request);
        BaseResponse<PostPhongBanRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELPhongBan> Insert(PostPhongBanRequest request);
        BaseResponse<MODELPhongBan> Update(PostPhongBanRequest request);
        BaseResponse<string> Delete(DeleteRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForCombobox_GroupDonVi(GetAllPhongBanRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForComboboxWithDonVi(GetAllPhongBanRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForComboboxWithCaNhan(GetByIdRequest request);
        BaseResponse<List<MODELCombobox>> GetListPhongBanFromDateCV(GetListQuanLyCongViecRequest request);
        BaseResponse<List<MODELCombobox>> GetListPhongBan(GetListQuanLyCongViecRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForCombobox_QuanLy(GetAllPhongBanQuanLyRequest request);
        // 03/12/2026 — ràng buộc / phục hồi / lịch sử
        BaseResponse<object> RangBuoc(GetByIdRequest r);
        BaseResponse<object> PhucHoi(GetByIdRequest r);
        BaseResponse<object> LichSu(Guid? id, Guid? donViId);
        BaseResponse<object> PhucHoiLS(long lsId);
    }
}
