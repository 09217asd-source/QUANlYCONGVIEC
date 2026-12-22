using MODELS;
using MODELS.BASE;
using MODELS.DUAN.QUANLYCONGVIEC.Requests;
using MODELS.HETHONG;
using MODELS.HETHONG.TAIKHOAN.Dtos;
using MODELS.HETHONG.TAIKHOAN.Requests;
namespace REPONSITORY.HETHONG.TAIKHOAN
{
    public partial interface ITAIKHOANService
    {
        BaseResponse<MODELTaiKhoan> Login(LoginRequest request);
        BaseResponse<GetListPagingResponse> GetListPaging(GetListPagingTaiKhoanRequest request);
        BaseResponse<MODELTaiKhoan> GetById(GetByIdRequest request);
        BaseResponse<PostTaiKhoanRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELTaiKhoan> GetByUserName(GetByUserNameRequest request);
        BaseResponse<MODELTaiKhoan> Insert(PostTaiKhoanRequest request);
        BaseResponse<MODELTaiKhoan> Update(PostTaiKhoanRequest request);
        BaseResponse<bool> UpdateUserInfo(PostTaiKhoanInfoRequest request);
        BaseResponse<MODELTaiKhoan> ChangePassword(PostChangePasswordRequest request);
        BaseResponse<string> Delete(DeleteRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<List<MODELMenu>> GetListMenu(GetListMenuRequest request);
        BaseResponse<List<MODELPhanQuyen>> GetPhanQuyen(GetPhanQuyenRequest request);
        BaseResponse<GetListPagingResponse> GetListNhatKy(GetListNhatKyRequest request);
        BaseResponse<GetListPagingResponse> GetListNhatKyTruyCap(GetListNhatKyRequest request);
        BaseResponse<GetListPagingResponse> GetListNhatKyThaoTac(GetListNhatKyRequest request);
        BaseResponse<MODELThongKeNhatKy> GetThongKeNhatKy(GetListNhatKyRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForComboboxWithCaNhan(GetByIdRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForComboboxCongViec(GetListQuanLyCongViecRequest request);
        BaseResponse<List<MODELCombobox>> GetComboBoxNguoiQuanLy(GetAllRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForComboboxDonVi(GetListPagingTaiKhoanRequest request);
        BaseResponse<List<MODELCombobox>> GetComboBoxNguoiThucHien(GetAllRequest request);
        BaseResponse<List<BirthdayItemDto>> GetComboBoxSinhNhat();
        BaseResponse<List<MODELCombobox>> GetAllForComboboxTrangThai(GetListPagingTaiKhoanRequest request);
        BaseResponse<bool> UpdateUserChuKy(PostTaiKhoanInfoRequest request);
        BaseResponse<List<MODELCombobox>> GetAllByPhongBanId(GetByIdRequest request);
        BaseResponse<List<MODELCombobox>> GetComBoBoxHoTen(GetAllRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForComboboxNguoiChuTri();
        BaseResponse<MODELCombobox> GetPhongBanId(GetByIdRequest request);
        BaseResponse<List<MODELCombobox>> GetList_Combobox_FromDate(GetListQuanLyCongViecRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForComboboxChuDauTu();
        BaseResponse<List<MODELCombobox>> GetListTaiKhoanFromDateCV(GetListQuanLyCongViecRequest request);
        BaseResponse<MODELTaiKhoan> GetInfoUser(GetByUserNameRequest request);
        BaseResponse<List<MODELCombobox>> GetListTaiKhoan(GetListQuanLyCongViecRequest request);
        BaseResponse<bool> IsTruongPhong();
        BaseResponse<GetListPagingResponse> GetListPagingQuanLy(GetListPagingTaiKhoanRequest request);


        #region get danh sach from du an
        BaseResponse<List<MODELCombobox>> GetTaiKhoanNguoiThucHienFromDuAn(GetByIdRequest request);
        BaseResponse<List<MODELCombobox>> GetTaiKhoanNguoiKiemTraFromDuAn(GetByIdRequest request);
        BaseResponse<List<MODELCombobox>> GetTaiKhoanAssignToFromDuAn(GetByIdRequest request);
        #endregion

        #region Get TaiKhoan TaoMoi
        BaseResponse<List<MODELCombobox>> GetTaiKhoanNguoiThucHienTaoMoiFromDuAn(GetByIdRequest request);
        BaseResponse<List<MODELCombobox>> GetTaiKhoanNguoiKiemTraTaoMoiFromDuAn(GetByIdRequest request);
        #endregion


        #region Uy quyen quan ly
        BaseResponse<List<MODELCombobox>> GetListComboboxInsertUQ(GetByIdRequest request);
        BaseResponse<bool> CapNhatUyQuyenQuanLy(PostQuanLyRequest request);
        BaseResponse<bool> DeleteUyQuyenQuanLy(PostQuanLyRequest request);
        BaseResponse<GetListPagingResponse> DanhSachTaiKhoanUyQuyenQuanLy(GetListPagingTaiKhoanRequest request);
        BaseResponse<ModelQuanLy> GetLanhDaoByUserName();
        #endregion

        #region GetTaiKhoanNguoiKiemTraFromChiTietCongViec
        BaseResponse<List<MODELCombobox>> GetTaiKhoanNguoiKiemTraFromChiTietCongViec(GetByIdRequest request);
        #endregion


        #region Nguoi dung online
        BaseResponse<int> OnlineHeartbeat(Guid userId, DateTime? dangNhapLuc, HeartbeatRequest request);
        BaseResponse<bool> OnlineRoiDi(Guid userId);
        BaseResponse<MODELThongKeOnline> GetThongKeOnline();
        #endregion

        #region ĐA ĐƠN VỊ
        BaseResponse<List<MODELTaiKhoanDonVi>> GetDonViTaiKhoan(Guid taiKhoanId);
        BaseResponse<List<MODELTaiKhoanDonVi>> ChuyenDonVi(Guid taiKhoanId, Guid donViId);
        BaseResponse<List<MODELTaiKhoanDonVi>> LuuDonViTaiKhoan(PostTaiKhoanDonViRequest request, Guid nguoiGoiId);
        #endregion
    }
}
