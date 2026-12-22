using MODELS.DUAN.GIOCONG;
using MODELS;
using MODELS.BASE;
using MODELS.DUAN.PHANHOI.Requests;
using MODELS.DUAN.QUANLICONGVIEC_CHITIET.Dtos;
using MODELS.DUAN.QUANLICONGVIEC_CHITIET.Requests;
using MODELS.DUAN.QUANLYCONGVIEC.Dtos;
using MODELS.DUAN.QUANLYCONGVIEC.Requests;
using MODELS.DUAN.QUANLYCONGVIEC_LOI.Dtos;
using MODELS.DUAN.QUANLYCONGVIEC_LOI.Requests;
using MODELS.DUAN.QUANLYDUAN.Requests;
using MODELS.THONGKE.THONGKESOGIOCONG.Dtos;
using MODELS.THONGKE.THONGKESOGIOCONG.Requests;

namespace REPONSITORY.DUAN.QUANLYCONGVIEC;

public interface IQUANLYCONGVIECService
{
    BaseResponse<GetListPagingResponse> GetList(GetListQuanLyCongViecRequest request);



    BaseResponse<MODELQuanLyCongViec> GetById(GetByIdRequest request);
    BaseResponse<PostQuanLyCongViecRequest> GetByPost(GetByIdRequest request);
    BaseResponse<MODELQuanLyCongViec> Insert(PostQuanLyCongViecRequest request);
    void GhiViTriTruyCap(string ip, decimal lat, decimal lon, double? doChinhXac = null);
    (decimal Lat, decimal Lon)? ViTriTheoIp(string ip);
    BaseResponse<MODELQuanLyCongViec> InsertKeHoach(PostQuanLyCongViecRequest request);//new ke hoach
    BaseResponse<MODELQuanLyCongViec> Update(PostQuanLyCongViecRequest request);
    BaseResponse<MODELQuanLyCongViec> UpdateKeHoach(PostQuanLyCongViecRequest request);//new ke hoach
    BaseResponse<string> Delete(DeleteRequest request);
    BaseResponse<string> XacNhanNhanh(GetByIdRequest request); //new hieuhh 2/3/2026
    BaseResponse<string> DeleteList(DeleteListRequest request);
    BaseResponse<List<MODELCombobox>> GetAllComboBox(PostQuanLyCongViecGetAllRequest request);
    BaseResponse<List<MODELCombobox>> GetAllComboBoxWithDuAn(PostQuanLyCongViecGetAllRequest request);
    BaseResponse<List<MODELCombobox>> GetComboBoxTrangThai(GetAllRequest request);
    BaseResponse<List<MODELCombobox>> GetComboBoxTrangThaiForUserName(GetAllRequest request);
    BaseResponse<List<MODELTongSoCongViec>> GetTongSoCongViec(PostTongSoCongViecRequest request);
    BaseResponse<MODELTongSoGioCong> GetTongSoGioCongTrongCongViec(PostTongSoCongViecRequest request);
    BaseResponse<List<MODELCombobox>> GetAllForComboboxChiTietCongViec(GetByIdRequest request);

    #region Thong ke Ket qua

    BaseResponse<List<MODELQuanLyCongViec>> Tong();
    #endregion

    BaseResponse<List<MODELCombobox>> GetComboBoxTrangThaiNew(GetListQuanLyCongViecRequest request);

    BaseResponse<GetListPagingResponse> GetListPhanViec(GetListQuanLyCongViecRequest request);
    BaseResponse<MODELDemTabPhanViec> DemTabPhanViec(GetListQuanLyCongViecRequest request);
    BaseResponse<List<MODELPhanViecCon>> GetListPhanViecCon(GetByIdRequest request);
    BaseResponse<List<MODELCombobox>> GetListChuDauTu(GetListQuanLyDuAnRequest request);
    BaseResponse<GetListPagingResponse> GetListPhanViecFromChuDauTu(GetListQuanLyCongViecRequest request);

    #region Dashboard
    BaseResponse<List<MODELCombobox>> GetComboBoxTrangThaiFromDate(GetListQuanLyCongViecRequest request);
    BaseResponse<EmployeeDashboardSummaryDto> GetEmployeeSummary(GetThongKeSoGioCongRequest param);
    BaseResponse<List<PriorityTaskDto>> GetEmployeePriorityTasks(GetThongKeSoGioCongRequest param);
    BaseResponse<List<TrendPointDto>> GetEmployeeTrend(GetThongKeSoGioCongRequest param);
    BaseResponse<List<RankingRowDto>> GetTeamRanking(GetThongKeSoGioCongRequest param);

    BaseResponse<ManagerSummaryDto> GetManagerSummary(GetThongKeSoGioCongRequest param);
    BaseResponse<List<ProjectHealthRowDto>> GetProjectHealth(GetThongKeSoGioCongRequest param);
    BaseResponse<List<WorkloadRowDto>> GetWorkload(GetThongKeSoGioCongRequest param);
    BaseResponse<List<AlertDto>> GetManagerAlerts(GetThongKeSoGioCongRequest param);
    BaseResponse<GetThongKeSoGioCongRequest> GetThongKeSoGioCongRequestDefault(GetByIdRequest param);
    BaseResponse<GetListPagingResponse> GetDanhSachCapDuoiDashboard(GetListPagingRequest request);
    BaseResponse<GetListPagingResponse> GetListChiTiet(GetListQuanLyCongViecRequest request);
    BaseResponse<MODELMessage> GetThongTinCongViecSauCung(GetByIdRequest request);
    #endregion

    BaseResponse<GetListPagingResponse> GetListPhanViecDuAn(GetListQuanLyCongViecRequest request);
    BaseResponse<GetListPagingResponse> GetListBaoCao(GetListQuanLyCongViecRequest request);
    BaseResponse<GetListPagingResponse> GetListBaoCaoChiTiet(GetListQuanLyCongViecRequest request);
    BaseResponse<MODELMessage> GetThongTinFromDoiTuong(GetListQuanLyCongViecRequest request);
    BaseResponse<PostQuanLyCongViecRequest> GetByPostFromKeHoach(PostQuanLyCongViecRequest request);
    BaseResponse<GetListPagingResponse> GetListCongViecLapKeHoach(GetListQuanLyCongViecRequest request);
    BaseResponse<GetListPagingResponse> GetListBuocThucHien(GetListQuanLyCongViecRequest request);


    #region Import file


    // ✅ API batch mới
    BaseResponse<ImportBatchResult> ImportKeHoachBatch(PostQuanLyCongViecImportBatchRequest req);
    #endregion

    #region new hieuhh
    BaseResponse<PostQuanLyCongViecRequest> GetInfoCongViec(GetByIdRequest request); ///hieuhh 04-03-2026
    BaseResponse<GetListPagingResponse> GetListDuyetCongViecCon(GetListQuanLyCongViecRequest request); ///hieuhh 04-03-2026
    BaseResponse<MODELQuanLyCongViec> UpdateDanhSachCongViecCon(PostQuanLyCongViecRequest request);
    BaseResponse<string> PostCongViecConNew(PostQuanLiCongViec_ChiTietRequest request);
    BaseResponse<string> PheDuyetCongViecCon(GetByIdRequest request);
    BaseResponse<string> XoaCongViecCon(GetByIdRequest request);
    BaseResponse<string> CapNhatCongViecCon(PostQuanLiCongViec_ChiTietRequest request);
    /// <summary>02/12/2026: tự lưu MỘT trường của một/nhiều việc con (kiểm quyền ở máy chủ)</summary>
    BaseResponse<List<CapNhatTruongViecConKetQua>> CapNhatTruongViecCon(CapNhatTruongViecConRequest request);
    BaseResponse<MODELThongKeXuLy> ThongKeXuLyCongViec(GetListQuanLyCongViecRequest request);
    BaseResponse<GetListPagingResponse> GetListEditCongViecCon(GetListQuanLyCongViecRequest request);
    #endregion

    #region Cay luan chuyen/cay thoi gian
    BaseResponse<LuanChuyenCongViecVm> GetLuanChuyenCongViec(GetByIdRequest param);
    BaseResponse<List<TreeLuanChuyenNodeDto>> GetTreeLuanChuyen(GetByIdRequest param);
    BaseResponse<List<TreeLuanChuyenDuAnItem>> GetChiTietHoatDongDuAn(GetByIdRequest param);
    #endregion

    #region quan ly nhac viec Reminder

    BaseResponse<List<ReminderItemVm>> GetTopbarAsync(GetAllRequest param);
    BaseResponse<bool> TogglePinAsync(PostQuanLyCongViecGetAllRequest param);
    BaseResponse<bool> MarkReadAsync(PostQuanLyCongViecGetAllRequest param);
    BaseResponse<bool> SnoozeAsync(PostQuanLyCongViecGetAllRequest param);
    BaseResponse<ReminderAdvancedDashboardVm> GetAdvancedDashboardAsync(GetAllRequest param);
    BaseResponse<List<ReminderItemVm>> GetLoginReminderAsync(GetAllRequest param);
    #endregion

    #region Kanban giao viec update new QuanLyCongViecPro
    BaseResponse<KanbanBoardVm> GetKanbanBoardAsync(PostKanban param);
    BaseResponse<bool> MoveStatusMain(PostKanban param);
    BaseResponse<bool> MoveStatusDetail(PostKanban param);
    BaseResponse<PostQuanLyCongViecRequest> GetCongViecForEditAsync(GetByIdRequest param);
    BaseResponse<LuanChuyenTreeVm> GetLuanChuyenTreeAsync(Guid congViecId);
    BaseResponse<List<MODELQuanLiCongViecChiTiet>> GetChiTietAsync(Guid congViecId);
    BaseResponse<List<MODELQuanLyCongViec_Loi>> GetLoiAsync(Guid chiTietCongViecId);
    BaseResponse<List<MODELQuanLyCongViec_Loi>> GetPhanHoiAsync(Guid chiTietCongViecId);
    BaseResponse<string> SaveCongViecAsync(PostQuanLyCongViecRequest request);
    BaseResponse<bool> SaveChuyenNguoiTest(PostChuyenNguoiTestRequest request);
    BaseResponse<bool> SaveChiTietAsync(PostQuanLiCongViec_ChiTietRequest request);

    BaseResponse<bool> SaveKetQuaTest(PostQuanLyCongViec_LoiRequest request);
    BaseResponse<bool> DuyetViecChiTietAsync(GetByIdRequest request);
    BaseResponse<bool> XoaViecChiTietAsync(GetByIdRequest request);
    BaseResponse<bool> XoaViecChinhAsync(GetByIdRequest request);
    BaseResponse<bool> KetThucCongViecAsync(GetByIdRequest request);
    BaseResponse<bool> BatDauCongViec(BatDauCongViecRequest request);
    BaseResponse<bool> GiaoViec(GiaoViecRequest request);
    BaseResponse<Guid> SaveLoiAsync(PostQuanLyCongViec_LoiRequest request);
    BaseResponse<bool> SaveBaoCaoTestLoi(PostQuanLyCongViec_LoiRequest request);
    BaseResponse<bool> PassTest(PassTestRequest request);
    BaseResponse<bool> GuiTest(PostChuyenNguoiTestRequest request);
    BaseResponse<bool> TraLoiTest(GetByIdRequest request);
    BaseResponse<Guid> SavePhanHoiAsync(PostPhanHoiRequest request);
    BaseResponse<bool> MoveTaskStatusAsync(Guid congViecId, int trangThaiId, Guid? assignTo);
    BaseResponse<bool> ApproveTaskAsync(Guid congViecId, bool approved, bool isCEO, bool isTruongPhong);

    BaseResponse<string> MoLaiCongViec(PostMoLaiCongViec param);
    BaseResponse<string> HoanThanhViecChinh(GetByIdRequest param);

    BaseResponse<string> CapNhatFix(PostCapNhatFixRequest request);
    BaseResponse<string> GuiLaiTest(GetByIdRequest request);
    BaseResponse<string> MoveStatus(PostMoveStatus param);
    BaseResponse<string> MoveStatusLoi(MoveStatusLoiRequest request);
    BaseResponse<FixInfoDto> GetFixInfo(GetByIdRequest request);
    #endregion


    #region Kanban v2
    BaseResponse<List<KanbanBoardItemDto>> GetBoardAsync(KanbanBoardFilterRequest request);
    BaseResponse<List<KanbanUserDto>> GetUsersAsync(Guid? duAnId);
    BaseResponse<KanbanTaskDetailDto> GetTaskDetailAsync(Guid? id);
    BaseResponse<bool> CreateChiTietTaskAsync(CreateChiTietTaskRequest request);

    BaseResponse<bool> UpdateStatusAsync(UpdateTaskStatusRequest request);
    BaseResponse<CurrentUserContext> GetCurrentUserCongViec();

    #endregion

    BaseResponse<PhanViecDashboardDto> GetDashboardPhanViec(GetPhanViecDashboardRequest request);
    BaseResponse<MODELProjectHoverPreview> GetProjectHoverPreview(GetProjectHoverPreviewRequest request);
    BaseResponse<List<MODELQuanLyCongViecTimeline>> GetLichSuTongHop(
    GetLichSuTongHopRequest request);
    BaseResponse<GetListPagingResponse> GetListDuAnThamGia(GetDuAnThamGiaRequest request);
    BaseResponse<DuAnChiTietDashboardDto> GetChiTietDuAnThamGia(GetByIdRequest request);

    BaseResponse<List<MODELNhacViecDuKien>> GetNhacViecDuKien(GetNhacViecDuKienRequest request);
    BaseResponse<bool> DanhDauNhacViecDaXem(GetByIdRequest param);
    BaseResponse<GetListPagingResponse> GetTepCongViecDuAn(GetTepCongViecDuAnRequest request);
    BaseResponse<TepDuAnTreeResponse> GetTepCongViecDuAnTree(GetTepCongViecDuAnRequest request);
    BaseResponse<CongViecCaNhanViewModel> GetCongViecCaNhanViewModel();
    BaseResponse<PersonalDashboardData> GetCongViecCaNhanDashboard(
        PersonalDashboardRequest request);
    BaseResponse<GetListPagingResponse> GetListNhanSuChamCong(GetListNhanSuChamCongRequest request);

    BaseResponse<List<MODELGioCongDong>> GioCongGetList(GioCongGetListRequest request);
    BaseResponse<MODELGioCongDuyetKetQua> GioCongDuyet(GioCongDuyetRequest request);
}