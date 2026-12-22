using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.DANGKYLICHCONGTAC_THANHPHAN.Requests;
using MODELS.TAICHINH.Dtos;
using MODELS.TAICHINH.Requests;
using MODELS.THONGKE.HOME.Dtos;
using MODELS.THONGKE.HOME.Requests;

namespace REPONSITORY.THONGKE.HOME
{
    public interface IHOMEService
    {
        BaseResponse<List<MODELKPICard>> GetKPI(GetListPagingRequest request);
        BaseResponse<GetListPagingResponse> GetLichCongTac(PostDangKyLichCongTac_ThanhPhanGetListPagingRequest request);
        BaseResponse<MODELChiTietNhanSu> GetChiTietNhanSu();
        BaseResponse<List<MODELThongBao>> GetThongBao();
        BaseResponse<List<MODELBugChart>> GetBugChart(POSTBugChartRequest request);
        BaseResponse<GetListPagingResponse> GetListTrangThaiNhanVien(GetListPagingRequest request);
        BaseResponse<GetListPagingResponse> GetLichSoGioCongNhanVienTuyChinh(GetListGioCongNhanVienTuyChinhRequest request);


        #region Dashboard Tai chính
        BaseResponse<List<DashboardKpiDto>> GetKpiTongQuanAsync(DashboardFilterRequest request);
        BaseResponse<List<ThuChiTheoThangDto>> GetThuChiTheoThangAsync(DashboardFilterRequest request);
        BaseResponse<List<CoCauChiPhiDto>> GetCoCauChiPhiAsync(DashboardFilterRequest request);
        BaseResponse<List<PhuongThucThanhToanDto>> GetPhuongThucThanhToanAsync(DashboardFilterRequest request);
        BaseResponse<List<PortfolioDuAnDto>> GetPortfolioDuAnAsync(DashboardFilterRequest request);
        BaseResponse<List<PhieuChoDuyetDto>> GetPhieuChoDuyetAsync(DashboardFilterRequest request);
        BaseResponse<List<NhanSuTaiChinhDto>> GetNhanSuTaiChinhAsync(DashboardFilterRequest request);
        BaseResponse<List<CanhBaoDto>> GetCanhBaoAsync(DashboardFilterRequest request);
        BaseResponse<List<LookupItemDto>> GetDuAnLookupAsync();
        BaseResponse<List<LookupItemDto>> GetGiaiDoanLookupAsync();
        BaseResponse<List<LookupItemDto>> GetTaiKhoanLookupAsync();
        #endregion
    }
}
