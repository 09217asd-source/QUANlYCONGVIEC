using MODELS;
using MODELS.BASE;
using MODELS.DUAN.QUANLYCONGVIEC.Requests;
using MODELS.DUAN.QUANLYDUAN.Dtos;
using MODELS.DUAN.QUANLYDUAN.Requests;
using MODELS.DUAN.TRANGTHAICONGVIEC.Dtos;
using MODELS.DUAN.TRANGTHAICONGVIEC.Request;
namespace REPONSITORY.DUAN.QUANLYDUAN;
public interface IQUANLYDUANService
{
    #region Chua phan loai
    BaseResponse<GetListPagingResponse> GetList(GetListQuanLyDuAnRequest request);
    BaseResponse<MODELQuanLyDuAn> GetById(GetByIdRequest request);
    BaseResponse<PostQuanLyDuAnRequest> GetByPost(GetDuAnSuaRequest request);
    BaseResponse<MODELQuanLyDuAn> Insert(PostQuanLyDuAnRequest request);
    BaseResponse<MODELQuanLyDuAn> Update(PostQuanLyDuAnRequest request);
    BaseResponse<string> Delete(DeleteRequest request);
    BaseResponse<string> DeleteList(DeleteListRequest request);
    BaseResponse<List<MODELKiemTraXoaDuAn>> KiemTraXoa(DeleteListRequest request);
    BaseResponse<List<MODELCombobox>> GetAllComboBox(GetAllRequest request);
    BaseResponse<List<MODELTongDuAn>> GetTongDuAnTheoTungGiaiDoan();
    BaseResponse<List<MODELCombobox>> GetAllComboBoxNew(GetListQuanLyCongViecRequest request);
    BaseResponse<List<MODELTrangThaiBuoc>> GetAllBuocDuAn(GetByIdRequest request);
    BaseResponse<List<MODELCongViecDuAn>> GetListCongViecDuAnFromBuoc(GetByIdRequest request);
    BaseResponse<List<MODELQuanLyDuAn>> GetListDuAn(GetListQuanLyDuAnRequest request);
    BaseResponse<List<MODELCombobox>> GetAllComboBoxByCurrentUser(GetByIdRequest param);

    #endregion
    BaseResponse<MODELKeHoachDuLieu> KeHoachDuLieu(Guid duAnId);
    BaseResponse<MODELKeHoachKetQua> LuuKeHoach(LuuKeHoachRequest request);
    #region FolderDuAn
    BaseResponse<List<MODELCombobox>> GetListFolderDuAn(GetListQuanLyDuAnRequest request);
    BaseResponse<List<MODELCombobox>> GetListFolderGroup(GetListQuanLyDuAnRequest request);
    BaseResponse<List<MODELCombobox>> GetListFolderCongViec(GetListQuanLyDuAnRequest request);
    BaseResponse<List<MODELCombobox>> GetListFolderFile(GetListQuanLyDuAnRequest request);
    #endregion



    #region Get Buoc Du An
    BaseResponse<List<MODELTrangThaiBuocDuAn>> GetBuoc(GetListQuanLyDuAnRequest request);
    BaseResponse<List<MODELCombobox>> GetChuDauTu(GetListQuanLyDuAnRequest request);
    BaseResponse<List<MODELCombobox>> GetNguoiChuTri(GetListQuanLyDuAnRequest request);
    BaseResponse<GetListPagingResponse> GetListDuAnTheoBuoc(GetListQuanLyDuAnRequest request);
    #endregion

    #region  thong ke gio cong theo vi tri viec lam
    /// <summary>
    ///  thong ke gio cong theo vi tri viec lam -hieuhh
    /// </summary>
    /// <param name="request"></param>
    /// <returns></returns>
    BaseResponse<List<MODELGetGioCongDuAn>> GetListGioCongTheoViTriViecLam(PostGioCongDuAnRequest request);
    BaseResponse<MODELThongKeTrangThai> GetThongKeTrangThaiDuAn(GetListQuanLyDuAnRequest request);
    #endregion

    #region GetTimelineGiaiDoan
    BaseResponse<List<GiaiDoanTimelineDto>> GetTimelineGiaiDoan(GetByIdRequest request);
    #endregion

    #region GetProjectCardDto
    BaseResponse<List<ProjectCardDto>> GetProjectCardDto(GetAllRequest request);
    BaseResponse<ProjectCardCountsDto> GetProjectCardCounts(GetAllRequest request, ICollection<Guid>? phamVi = null);   // 10/12: phamVi = DuAnId trong phạm vi người gọi (null = đếm hết)
    BaseResponse<BoardResponse> GetBoardTimeline(GetByIdRequest request);
    BaseResponse<GetListPagingResponse> GetTimelineGroupNgay(GetListQuanLyDuAnRequest request);
    BaseResponse<GetListPagingResponse> GetTimelineGroupNgayDetail(GetListQuanLyDuAnRequest request);
    BaseResponse<List<MODELTimelineGroupNgayDto>> GetTimelineGroupNgayAllDetail(GetAllRequest request);
    #endregion
    #region GetCongViecStatusOptionsDuAn
    BaseResponse<List<MODELTrangThaiCongViec>> GetCongViecStatusOptionsDuAn(GetAllRequest request);
    BaseResponse<List<MODELTimelineGroupNgayDto>> GetCongViecStatusOptionsDuAnListCongViec(PostTrangThaiCongViecGetListPagingRequest request);
    #endregion

    #region GetListLapKeHoach
    BaseResponse<GetListPagingResponse> GetListLapKeHoach(GetListQuanLyDuAnRequest request);
    BaseResponse<List<MODELCombobox>> GetAllNamDuAn();
    BaseResponse<List<MODELCombobox>> GetAllNguoiChuTri();
    #endregion
    #region GetLisUserThamGiaDuAn
    BaseResponse<List<MODELCombobox>> GetLisUserThamGiaDuAn(GetByIdRequest request);




    #endregion


    #region DuAnTrackingPage
    BaseResponse<ProjectInfoVm> GetProjectInfoAsync(GetByIdRequest param);
    BaseResponse<ProjectSummaryVm> GetSummaryAsync(GetByIdRequest param);
    BaseResponse<List<ProjectStageVm>> GetStageKpisAsync(GetByIdRequest param);
    BaseResponse<GetListPagingResponse> GetTaskListAsync(GetListQuanLyDuAnRequest request);
    BaseResponse<List<ProjectTaskDetailVm>> GetTaskDetailsAsync(GetListQuanLyDuAnRequest request);
    BaseResponse<DuAnTrackingDashboardVm> GetDashboardAsync(GetByIdRequest request);
    BaseResponse<ProjectAnalyticsDashboardVm> GetAnalyticsDashboardAsync(GetByIdRequest param);
    #endregion

    #region Dashboard du an
    BaseResponse<CompanyDashboardOverviewVm> GetOverviewAsync(DateTime? tuNgay, DateTime? denNgay);
    BaseResponse<List<CompanyDashboardProjectVm>> GetProjectsAsync(DateTime? tuNgay, DateTime? denNgay, int top = 20);
    BaseResponse<List<CompanyDashboardStageVm>> GetStagesAsync(DateTime? tuNgay, DateTime? denNgay);
    BaseResponse<List<CompanyDashboardMemberVm>> GetMembersAsync(DateTime? tuNgay, DateTime? denNgay, int top = 50);
    BaseResponse<List<CompanyDashboardRiskVm>> GetRisksAsync(int top = 20);
    BaseResponse<List<CompanyDashboardTrendVm>> GetTrendsAsync(DateTime? tuNgay, DateTime? denNgay);

    #endregion

    #region new 
    BaseResponse<bool> InsertAddNew(PostQuanLyDuAnRequest request);
    BaseResponse<MODELQuanLyDuAn> UpdateNhanSuDuAn(PostQuanLyDuAnRequest request);
    BaseResponse<List<ProjectExtraRowModel>> GetExt(ProjectExtraOpenRequest request);
    BaseResponse<bool> SaveExt(ProjectExtraSaveRequest request);
    BaseResponse<bool> DeleteExt(ProjectExtraOpenRequest request);
    BaseResponse<bool> VerifyProjectExtraKey(ProjectExtraVerifyRequest request);
    #endregion

    #region Dashboard
    BaseResponse<List<MODELProjectWorkforceDashboard>> GetDashboardNhanSu(GetProjectWorkforceDashboardRequest request);
    #endregion
    BaseResponse<List<MODELCombobox>> GetAllTrangThaiComboBox(GetAllRequest request);

    BaseResponse<MODELQuyTrinhDuAn> QuyTrinh(Guid duAnId);
    BaseResponse<MODELQuyTrinhDuAn> QuyTrinhMau(LayMauQuyTrinhRequest request);
    BaseResponse<MODELQuyTrinhTongHop> QuyTrinhTongHop();
    BaseResponse<MODELSoDoDuAn> SoDoDuAn(Guid duAnId);
    BaseResponse<List<MODELChuDauTuBanDo>> BanDoChuDauTu();
    BaseResponse<string> LuuToaDoChuDauTu(LuuToaDoChuDauTuRequest request);
    BaseResponse<MODELViTriThongKe> ViTriThongKe(ViTriRequest request, Func<string, bool> xem, Guid? toi);
    BaseResponse<List<MODELViTri>> ViTri(ViTriRequest request, Func<string, bool> xem, Guid? toi);
    BaseResponse<string> ApDungQuyTrinh(ApDungQuyTrinhRequest request);
    BaseResponse<string> LuuQuyTrinh(MODELQuyTrinhDuAn request);
    BaseResponse<string> LuuMauQuyTrinh(LuuMauQuyTrinhRequest request);
}
