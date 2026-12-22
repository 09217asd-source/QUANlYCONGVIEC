using MODELS;
using MODELS.BASE;
using MODELS.HETHONG;
using MODELS.HETHONG.TAIKHOAN.Requests;
using MODELS.QUANLYNHANSU.PAYROLL.Dtos;
using MODELS.QUANLYNHANSU.PAYROLL.Requests;
using MODELS.QUANLYNHANSU.THONGTINNHANSU.Dtos;
using MODELS.QUANLYNHANSU.THONGTINNHANSU.Requests;
using MODELS.THONGKE.THONGKESOGIOCONG.Requests;

namespace REPONSITORY.QUANLYNHANSU.THONGTINNHANSU
{
    public interface IThongTinNhanSuService
    {
        #region Basic
        BaseResponse<GetListPagingResponse> GetList(PostThongTinNhanSuGetListPagingRequest request);
        BaseResponse<MODELThongTinNhanSu> GetById(GetByIdRequest request);
        BaseResponse<PostThongTinNhanSuRequest> GetByPost(GetByIdRequest request);
        BaseResponse<MODELThongTinNhanSu> Insert(PostThongTinNhanSuRequest request);
        BaseResponse<MODELThongTinNhanSu> Update(PostThongTinNhanSuRequest request);
        BaseResponse<object> NsDonVi(string lenh, System.Text.Json.JsonElement thamSo, string? nguoi);   // 12/12/2026 đa đơn vị cách B — quan hệ làm việc (ThongTinNhanSuService.DonViLamViec.cs)
        BaseResponse<object> NsLuongDonViPhu(System.Text.Json.JsonElement thamSo, string? nguoi);   // 12/12/2026 đa đơn vị B3b — tính lương đơn vị phụ (sp_HR_LUONG_TinhDonViPhu)
        BaseResponse<string> Delete(DeleteRequest request);
        BaseResponse<string> DeleteList(DeleteListRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request);
        BaseResponse<List<MODELCombobox>> GetAllByPhongBanId(GetByIdRequest request);
        BaseResponse<MODELTaiKhoan> TaoNhanhTaiKhoan(PostTaoNhanhTaiKhoanRequest request);
        BaseResponse<byte[]> DownloadTemplate();
        BaseResponse<object> ImportDataExcel(PostImportNhanSuRequest request);
        #endregion

        #region Luong
        /// <summary>
        /// 
        /// </summary>
        /// <param name="request"></param>
        /// <returns></returns>
        BaseResponse<PayrollMonthModel> Calculate(PayrollCalculateRequest request);

        BaseResponse<GetListPagingResponse> GetListPayroll(PostPayrollGetListPagingRequest request);
        BaseResponse<StoreResultModel> CalculateAll(PayrollCalculateRequest request);
        BaseResponse<PayrollMonthModel> GetPayrollMonthModelById(GetByIdRequest request);
        BaseResponse<StoreResultModel> PayrollApprove(GetByIdRequest request);
        BaseResponse<List<ChiLuongModel>> GetListChiLuong(PostPayrollGetListPagingRequest request);
        BaseResponse<List<string>> ChiLuong(ChiLuongRequest request, bool duocDuyetChi = false);
        BaseResponse<KeToanLuongModel> KeToanLuong(int nam, int thang);
        BaseResponse<TongQuanNhanSuModel> TongQuanNhanSu(bool xemLuong);
        BaseResponse<List<DanhGiaHieuSuatModel>> DanhGiaHieuSuat(int nam, int thang, bool xemBangLuong, Guid? chiNguoiQuanLy = null);
        BaseResponse<string> LapPhieuLuong(LapPhieuLuongRequest request, bool duocDuyetChi = false);
        int SoDongLuongDaKhoa(int nam, int thang);
        BaseResponse<string> TuDongTinhLuong(DateTime bayGio, bool tinhLaiThangDaCo = false);

        /// <summary>
        /// 
        /// </summary>
        /// <param name="request"></param>
        /// <returns></returns>
        BaseResponse<GetListPagingResponse> GetListConfig(PostPayrollGetListPagingRequest request);
        BaseResponse<PayrollConfigModel> GetConfigById(GetByIdRequest request);
        BaseResponse<object> SaveConfig(PostPayrollConfigRequest request);
        BaseResponse<object> DeleteConfig(GetByIdRequest request);
        BaseResponse<List<PayrollConfigFactorModel>> GetFactors(GetByIdRequest request);
        BaseResponse<object> SaveFactor(PayrollConfigFactorModel request);
        BaseResponse<object> DeleteFactor(GetByIdRequest request);

        /// <summary>
        /// Cap nhat he so luong
        /// </summary>
        /// <param name="request"></param>
        /// <returns></returns>
        BaseResponse<bool> KhoiTao(KhoiTaoBacLuongRequest request);
        BaseResponse<bool> NangBacDinhKy(NangBacLuongRequest request);
        BaseResponse<bool> CapNhat(CapNhatBacHeSoLuongRequest request);
        BaseResponse<bool> NangBacDinhKyAll(NangBacLuongAllRequest request);
        #endregion


        #region qua trinh luong
        BaseResponse<List<QuaTrinhLuongModel>> GetQuaTrinhLuongByNhanSuId(GetByIdRequest request);
        BaseResponse<PostQuaTrinhLuongRequest> GetLuongById(GetByIdRequest request);
        BaseResponse<PostQuaTrinhLuongRequest> GetQTLuongById(GetByIdRequest request);
        BaseResponse<QuaTrinhLuongDefaultModel> GetDefault(GetByIdRequest request);
        BaseResponse<StoreResultModel> SaveHeSoLuong(PostQuaTrinhLuongRequest request);
        BaseResponse<StoreResultModel> UpdateHeSoLuong(PostQuaTrinhLuongRequest request);
        BaseResponse<StoreResultModel> DeleteHeSoLuong(GetByIdRequest request);

        BaseResponse<PostBacLuongRequest> BacLuongById(GetByIdRequest request);
        BaseResponse<StoreResultModel> SaveBacLuong(PostBacLuongRequest request);
        BaseResponse<StoreResultModel> DeleteBacLuong(GetByIdRequest request);
        BaseResponse<GetListPagingResponse> GetListBacLuong(PostBacLuongGetListPagingRequest request);

        BaseResponse<GetListPagingResponse> GetListNgachLuong(PostNgachLuongGetListPagingRequest request);
        BaseResponse<PostNgachLuongRequest> NgachLuongById(GetByIdRequest request);
        BaseResponse<StoreResultModel> SaveNgachLuong(PostNgachLuongRequest request);
        BaseResponse<StoreResultModel> DeleteNgachLuong(GetByIdRequest request);
        BaseResponse<BacLuongDefaultModel> GetDefaultBacLuongByChucVu(GetByIdRequest request);
        BaseResponse<List<MODELCombobox>> GetListNgachLuongCombobox(PostBacLuongRequest request);
        BaseResponse<List<MODELCombobox>> GetListBacLuongByNgachAndChucVu(PostBacLuongRequest request);


        #endregion

        #region Payroll Allowance
        BaseResponse<GetListPagingResponse> GetListAllowance(PostPayrollAllowanceGetListPagingRequest request);
        BaseResponse<PostPayrollAllowanceRequest> GetAllowanceById(GetByIdRequest request);
        BaseResponse<PostPayrollAllowanceRequest> GetAllowanceByPost(GetByIdRequest request);
        BaseResponse<StoreResultModel> SaveAllowance(PostPayrollAllowanceRequest request);
        BaseResponse<StoreResultModel> DeleteAllowance(GetByIdRequest request);
        BaseResponse<string> DeleteAllowanceList(DeleteListRequest request);
        BaseResponse<List<PayrollAllowanceRateModel>> GetAllowanceRates(GetByIdRequest request);
        BaseResponse<StoreResultModel> SaveAllowanceRate(PostPayrollAllowanceRequest request);
        BaseResponse<StoreResultModel> DeleteAllowanceRate(GetByIdRequest request);
        BaseResponse<List<MODELCombobox>> GetAllowanceCombobox();
        #endregion

        #region Com
        BaseResponse<GetListPagingResponse> GetListPCComTrua(PostComTruaGetListPagingRequest request);
        BaseResponse<StoreResultModel> SavePCComTrua(PostPCComTruaRequest request);
        BaseResponse<PostPCComTruaRequest> GetPCComTruaById(GetByIdRequest request);
        BaseResponse<StoreResultModel> DeletePCComTrua(GetByIdRequest request);
        #endregion

        #region Doc Hai
        BaseResponse<GetListPagingResponse> GetListPCDocHai(PostDocHaiGetListPagingRequest request);
        BaseResponse<PostPCDocHaiRequest> GetPCDocHaiById(GetByIdRequest request);
        BaseResponse<StoreResultModel> SavePCDocHai(PostPCDocHaiRequest request);
        BaseResponse<StoreResultModel> DeletePCDocHai(GetByIdRequest request);
        BaseResponse<List<MODELCombobox>> GetPhuCapCombobox();
        #endregion

        #region Bao hiem
        BaseResponse<GetListPagingResponse> GetListInsuranceConfig(PostInsuranceConfigGetListPagingRequest request);
        BaseResponse<PostInsuranceConfigRequest> GetInsuranceConfigById(GetByIdRequest request);
        BaseResponse<StoreResultModel> SaveInsuranceConfig(PostInsuranceConfigRequest request);
        BaseResponse<StoreResultModel> DeleteInsuranceConfig(GetByIdRequest request);
        #endregion



        #region HR_QUATRINH_BACLUONG
        BaseResponse<GetListPagingResponse> GetListSalaryGradeHistory(PostSalaryGradeHistoryGetListPagingRequest request);

        BaseResponse<SalaryGradeHistoryModel> GetSalaryGradeHistoryById(GetByIdRequest request);

        BaseResponse<StoreResultModel> SaveSalaryGradeHistory(SalaryGradeHistoryModel request);

        BaseResponse<StoreResultModel> DeleteSalaryGradeHistory(GetByIdRequest request);

        BaseResponse<List<SalaryGradeHistoryModel>> GetSalaryGradeTimeline(GetByIdRequest request);



        BaseResponse<SalaryGradeDashboardSummaryModel> GetSalaryGradeDashboardSummary();
        BaseResponse<GetListPagingResponse> GetSalaryGradeAISuggestions(PostPayrollGetListPagingRequest request);
        BaseResponse<StoreResultModel> ApproveSalaryGrade(ApproveSalaryGradeRequest request);

        #endregion

        #region Muc luong co so
        BaseResponse<GetListPagingResponse> GetListMucLuongCoSo(PostMucLuongCoSoGetListPagingRequest request);
        BaseResponse<MucLuongCoSoModel> GetMucLuongCoSoById(GetByIdRequest request);
        BaseResponse<StoreResultModel> SaveMucLuongCoSo(PostMucLuongCoSoRequest request);
        BaseResponse<StoreResultModel> DeleteMucLuongCoSo(GetByIdRequest request);
        #endregion

        #region Ngay lam viec
        BaseResponse<GetListPagingResponse> GetListThangCong(PostThangCongGetListPagingRequest request);
        BaseResponse<List<ThangCongDetailModel>> GetDetailThangCong(PostThangCongDetailRequest request);
        BaseResponse<StoreResultModel> GenerateThangCong(PostGenerateThangCongRequest request);
        BaseResponse<StoreResultModel> LockThangCong(PostLockThangCongRequest request);
        BaseResponse<List<MODELCombobox>> GetChinhSachNgayCongCombobox();
        BaseResponse<GetListPagingResponse> GetListNgayNghiLe(PostNgayNghiLeGetListPagingRequest request);
        BaseResponse<StoreResultModel> SaveNgayNghiLe(PostNgayNghiLeRequest request);
        BaseResponse<StoreResultModel> DeleteNgayNghiLe(GetByIdRequest request);
        BaseResponse<NgayNghiLeModel> GetNgayNghiLeById(GetByIdRequest request);



        BaseResponse<GetListPagingResponse> GetListNhanSuNgayLamViec(PostNhanSuNgayLamViecGetListRequest request);
        BaseResponse<NhanSuNgayLamViecThangModel> GetNhanSuNgayLamViecById(GetByIdRequest request);
        BaseResponse<StoreResultModel> GenerateNhanSuNgayLamViec(PostGenerateNhanSuNgayLamViecRequest request);
        BaseResponse<StoreResultModel> UpdateNhanSuNgayLamViec(PostUpdateNhanSuNgayLamViecRequest request);
        BaseResponse<StoreResultModel> ChotCongNhanSuNgayLamViec(GetByIdRequest request);
        BaseResponse<StoreResultModel> ChotLuongNhanSuNgayLamViec(GetByIdRequest request);
        BaseResponse<StoreResultModel> MoKhoaNhanSuNgayLamViec(PostMoKhoaNhanSuNgayLamViecRequest request);


        #endregion

        #region Luong khoan
        BaseResponse<GetListPagingResponse> GetListLuongKhoan(PostLuongKhoanGetListPagingRequest request);
        BaseResponse<StoreResultModel> TinhLuongKhoanThang(PostTinhLuongKhoanThangRequest request);
        BaseResponse<GetListPagingResponse> GetListKhoanNgayNghiTangThem(PostKhoanNgayNghiTangThemGetListRequest request);
        BaseResponse<LuongKhoanModel> GetKhoanNgayNghiTangThemById(GetByIdRequest request);
        BaseResponse<StoreResultModel> SaveKhoanNgayNghiTangThem(PostKhoanNgayNghiTangThemRequest request);
        BaseResponse<StoreResultModel> SaveLuongKhoan(PostLuongKhoanSaveRequest request);
        BaseResponse<StoreResultModel> DeleteKhoanNgayNghiTangThem(GetByIdRequest request);
        BaseResponse<List<MODELCombobox>> GetAllForComboboxLuongKhoan(GetAllRequest request);

        #endregion
        #region Tong hop luong
        BaseResponse<List<PayrollMonthlyTrackingModel>> GetPayrollMonthlyTracking(PostPayrollTrackingRequest request);

        #endregion
        #region bao hiem
        BaseResponse<GetListPagingResponse> GetBaoHiemTrichNop(PostPayrollGetListPagingRequest request);
        #endregion

        #region Tam ung
        BaseResponse<GetListPagingResponse> GetListChiTamUng(PostChiTamUngGetListRequest request);
        BaseResponse<StoreResultModel> GenerateChiTamUng(PostChiTamUngGetListRequest request);
        BaseResponse<StoreResultModel> SaveChiTamUng(PostChiTamUngSaveRequest request);
        BaseResponse<StoreResultModel> DeleteChiTamUng(GetByIdRequest request);
        BaseResponse<ChiTamUngNhanSuModel> GetChiTamUngById(GetByIdRequest request);
        #endregion

        #region Thong ke gio cong
        BaseResponse<GetListPagingResponse> ThongKeSoGioCongNhanVien(GetListThongKeSoGioCongRequest request);
        #endregion

        #region TangCaThang
        BaseResponse<GetListPagingResponse> GetListTangCa(PostTangCaGetListPagingRequest request);
        BaseResponse<StoreResultModel> CalculateTangCa(PostTangCaGetListPagingRequest request);
        BaseResponse<StoreResultModel> ApproveTangCa(GetByIdRequest request);
        BaseResponse<StoreResultModel> DeleteTangCa(GetByIdRequest request);

        #endregion


        #region Luong co ban
        BaseResponse<GetListPagingResponse> GetListCauHinhLuongNhanSu(PostCauHinhLuongNhanSuGetListRequest request);
        BaseResponse<StoreResultModel> UpdateCauHinhLuongNhanSu(PostCauHinhLuongNhanSuUpdateRequest request);
        #endregion

        #region Dashboard ca nhan
        BaseResponse<PersonalDashboardModel> GetPersonalDashboard(PostLuongCaNhanGetListPagingRequest param);
        BaseResponse<List<PersonalDashboardChartModel>> GetPersonalDashboardChart(PostLuongCaNhanGetListPagingRequest param);

        #endregion

        #region Thang bang luong
        BaseResponse<SalaryScaleSheetVm> GetSalaryScaleSheet(PostSalaryScaleRequest request);
        BaseResponse<StoreResultModel> SaveSalaryScaleVTVL(SalaryScaleVtvlModel request);
        BaseResponse<StoreResultModel> DeleteSalaryScaleVTVL(GetByIdRequest param);
        BaseResponse<SalaryScaleVtvlModel> GetSalaryScaleVTVLById(GetByIdRequest param);
        #endregion

        #region Qua trinh tang luong
        BaseResponse<List<QuaTrinhTangLuongReportModel>> GetReportQTTL(PostPayrollGetListPagingRequest request);
        BaseResponse<QuaTrinhBacLuongModel> GetByIdQTTL(GetByIdRequest param);
        BaseResponse<StoreResultModel> SaveQTTL(PostQuaTrinhBacLuongSaveRequest request);
        BaseResponse<StoreResultModel> DeleteQTTL(GetByIdRequest param);
        BaseResponse<NhanSuLuongInfoModel> GetNhanSuLuongInfo(GetByIdRequest param);
        #endregion

        #region Cư trú, nhân thân & liên hệ
        BaseResponse<List<MODELCombobox>> GetDataTinhTrangHonNhanForCombobox(GetAllRequest request);
        #endregion

        #region Tổ chức, vị trí công việc & hợp đồng
        BaseResponse<List<MODELCombobox>> GetDataChucDanhForCombobox(GetAllRequest request);
        #endregion

        #region TRÌNH ĐỘ HỌC VẤN & CHUYÊN MÔN
        BaseResponse<List<MODELCombobox>> GetDataQuanLyNhaNuocForCombobox(GetAllRequest request);

        BaseResponse<List<MODELCombobox>> GetDataTrinhDoChuyenMonForCombobox(GetAllRequest request);
        #endregion
    }
}
