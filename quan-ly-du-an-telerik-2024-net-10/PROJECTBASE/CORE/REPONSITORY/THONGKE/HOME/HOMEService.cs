using AutoDependencyRegistration.Attributes;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.DANGKYLICHCONGTAC_THANHPHAN.Dtos;
using MODELS.DANHMUC.DANGKYLICHCONGTAC_THANHPHAN.Requests;
using MODELS.TAICHINH.Dtos;
using MODELS.TAICHINH.Requests;
using MODELS.THONGKE.HOME.Dtos;
using MODELS.THONGKE.HOME.Requests;
using Newtonsoft.Json;

namespace REPONSITORY.THONGKE.HOME
{
    [RegisterClassAsTransient]
    public class HOMEService : IHOMEService
    {
        private readonly IUnitOfWork _unitOfWork;
        private readonly IHttpContextAccessor _contextAccessor;

        public HOMEService(IUnitOfWork unitOfWork, IHttpContextAccessor contextAccessor)
        {
            _unitOfWork = unitOfWork;
            _contextAccessor = contextAccessor;
        }

        public BaseResponse<List<MODELKPICard>> GetKPI(GetListPagingRequest request)
        {
            BaseResponse<List<MODELKPICard>> response = new BaseResponse<List<MODELKPICard>>();
            try
            {
                var parameters = new[]
                {
                    new SqlParameter("@iTuNgay", request.TuNgay.HasValue ? request.TuNgay : DBNull.Value),
                    new SqlParameter("@iDenNgay", request.DenNgay.HasValue ? request.DenNgay : DBNull.Value),
                };

                var result = _unitOfWork.GetRepository<MODELKPICard>().ExcuteStoredProcedure("sp_THONGKE_HOME_GETKPI", parameters).ToList();
                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<GetListPagingResponse> GetLichCongTac(PostDangKyLichCongTac_ThanhPhanGetListPagingRequest request)
        {
            BaseResponse<GetListPagingResponse> response = new BaseResponse<GetListPagingResponse>();

            try
            {
                SqlParameter iTotalRow = new SqlParameter()
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = System.Data.SqlDbType.BigInt,
                    Direction = System.Data.ParameterDirection.Output
                };

                var parameters = new[]
                   {
                    new SqlParameter("@iTextSearch", request.TextSearch),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),

                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELDangKyLichCongTac_ThanhPhan>().ExcuteStoredProcedure("sp_HOME_GetListLichCongTac", parameters).ToList();
                GetListPagingResponse resposeData = new GetListPagingResponse();
                resposeData.PageIndex = request.PageIndex;
                resposeData.Data = result;
                resposeData.TotalRow = Convert.ToInt32(iTotalRow.Value);
                response.Data = resposeData;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<MODELChiTietNhanSu> GetChiTietNhanSu()
        {
            BaseResponse<MODELChiTietNhanSu> response = new BaseResponse<MODELChiTietNhanSu>();

            try
            {
                var result = _unitOfWork.GetRepository<MODELChiTietNhanSu>().ExcuteStoredProcedure("sp_THONGKE_HOME_GetChiTietNhanSu").FirstOrDefault();
                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<List<MODELThongBao>> GetThongBao()
        {
            BaseResponse<List<MODELThongBao>> response = new BaseResponse<List<MODELThongBao>>();
            try
            {
                var currentUserId = _contextAccessor.HttpContext.User.Claims.FirstOrDefault(x => x.Type == "name").Value;
                var parameters = new[]
                {
                    new SqlParameter("@iUserId",currentUserId),
                };

                var result = _unitOfWork.GetRepository<MODELThongBao>().ExcuteStoredProcedure("sp_HOME_GetThongBao", parameters).ToList();
                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<List<MODELBugChart>> GetBugChart(POSTBugChartRequest request)
        {
            BaseResponse<List<MODELBugChart>> response = new BaseResponse<List<MODELBugChart>>();
            try
            {
                var parameters = new[]
                {
                    new SqlParameter("@iYear", request.Year),
                };
                var result = _unitOfWork.GetRepository<MODELBugChart>().ExcuteStoredProcedure("sp_THONGKE_HOME_GetBugChartData", parameters)
                    .Select(x =>
                    {
                        x.Data = x.DataJSON != null ? JsonConvert.DeserializeObject<List<int>>(x.DataJSON) : Enumerable.Repeat(0, 12).ToList();
                        return x;
                    })
                    .ToList();
                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<GetListPagingResponse> GetListTrangThaiNhanVien(GetListPagingRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();
            try
            {
                // Nếu như 1 trong 2 dữ liệu Null thì sẽ lấy mặc định thời gian hiện tại
                if (!request.TuNgay.HasValue || !request.DenNgay.HasValue)
                {
                    var now = DateTime.Now;

                    // Tìm offset về thứ 2
                    int diffToMonday = (now.DayOfWeek == DayOfWeek.Sunday)
                        ? -6
                        : DayOfWeek.Monday - now.DayOfWeek;

                    request.TuNgay = now.AddDays(diffToMonday);
                    request.DenNgay = request.TuNgay.Value.AddDays(5);
                }

                SqlParameter iTotalRow = new SqlParameter()
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = System.Data.SqlDbType.BigInt,
                    Direction = System.Data.ParameterDirection.Output
                };

                var parameters = new[]
                {
                    new SqlParameter("@iTuNgay", request.TuNgay),
                    new SqlParameter("@iDenNgay", request.DenNgay),
                    new SqlParameter("@iTextSearch", request.TextSearch),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELTrangThaiNhanVien>().ExcuteStoredProcedure("sp_THONGKE_HOME_GetTrangThaiNhanVien", parameters).ToList();
                GetListPagingResponse resposeData = new GetListPagingResponse();
                resposeData.PageIndex = request.PageIndex;
                resposeData.Data = result;
                resposeData.TotalRow = Convert.ToInt32(iTotalRow.Value);

                response.Data = resposeData;

            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }



        #region Dashboard Tai chính
        /// <summary>
        /// GetKpiTongQuanAsync
        /// </summary>
        /// <param name="request"></param>
        /// <returns></returns>
        public BaseResponse<List<DashboardKpiDto>> GetKpiTongQuanAsync(DashboardFilterRequest request)
        {
            var response = new BaseResponse<List<DashboardKpiDto>>();
            try
            {

                var parameters = new[]
                {
                    new SqlParameter("@TuNgay", request.TuNgay),
                    new SqlParameter("@DenNgay", request.DenNgay),
                    new SqlParameter("@DuAnId", request.DuAnId),
                    new SqlParameter("@GiaiDoanDuAnId", request.GiaiDoanDuAnId),
                    new SqlParameter("@NguoiDuyetId", request.NguoiDuyetId),
                    new SqlParameter("@NguoiXacNhanId", request.NguoiXacNhanId),
                    new SqlParameter("@TrangThaiDuyet", request.TrangThaiDuyet),
                    new SqlParameter("@LoaiPhieuChiId", request.LoaiPhieuChiId),

                };

                var result = _unitOfWork.GetRepository<DashboardKpiDto>()
                    .ExcuteStoredProcedure("sp_DASHBOARD_KPI_TONGQUAN", parameters)
                    .ToList();
                response.Data = result;

            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        /// <summary>
        /// GetThuChiTheoThangAsync
        /// </summary>
        /// <param name="request"></param>
        /// <returns></returns>
        public BaseResponse<List<ThuChiTheoThangDto>> GetThuChiTheoThangAsync(DashboardFilterRequest request)
        {
            var response = new BaseResponse<List<ThuChiTheoThangDto>>();
            try
            {

                var parameters = new[]
                {
                    new SqlParameter("@TuNgay", request.TuNgay),
                    new SqlParameter("@DenNgay", request.DenNgay),
                    new SqlParameter("@DuAnId", request.DuAnId),
                    new SqlParameter("@GiaiDoanDuAnId", request.GiaiDoanDuAnId),
                    new SqlParameter("@NguoiDuyetId", request.NguoiDuyetId),
                    new SqlParameter("@NguoiXacNhanId", request.NguoiXacNhanId),
                    new SqlParameter("@TrangThaiDuyet", request.TrangThaiDuyet),
                    new SqlParameter("@LoaiPhieuChiId", request.LoaiPhieuChiId)

                };

                var result = _unitOfWork.GetRepository<ThuChiTheoThangDto>()
                    .ExcuteStoredProcedure("sp_DASHBOARD_CHART_THUCHI_THEOTHANG", parameters)
                    .ToList();
                response.Data = result;

            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        /// <summary>
        /// GetCoCauChiPhiAsync
        /// </summary>
        /// <param name="request"></param>
        /// <returns></returns>
        public BaseResponse<List<CoCauChiPhiDto>> GetCoCauChiPhiAsync(DashboardFilterRequest request)
        {
            var response = new BaseResponse<List<CoCauChiPhiDto>>();
            try
            {

                var parameters = new[]
                {
                    new SqlParameter("@TuNgay", request.TuNgay),
                    new SqlParameter("@DenNgay", request.DenNgay),
                    new SqlParameter("@DuAnId", request.DuAnId),
                    new SqlParameter("@GiaiDoanDuAnId", request.GiaiDoanDuAnId),
                    new SqlParameter("@NguoiDuyetId", request.NguoiDuyetId),
                    new SqlParameter("@NguoiXacNhanId", request.NguoiXacNhanId),
                    new SqlParameter("@TrangThaiDuyet", request.TrangThaiDuyet),
                    new SqlParameter("@LoaiPhieuChiId", request.LoaiPhieuChiId)
                };

                var result = _unitOfWork.GetRepository<CoCauChiPhiDto>()
                    .ExcuteStoredProcedure("sp_DASHBOARD_CHART_COCAU_CHIPHI", parameters)
                    .ToList();
                response.Data = result;

            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        /// <summary>
        /// GetPhuongThucThanhToanAsync
        /// </summary>
        /// <param name="request"></param>
        /// <returns></returns>
        public BaseResponse<List<PhuongThucThanhToanDto>> GetPhuongThucThanhToanAsync(DashboardFilterRequest request)
        {
            var response = new BaseResponse<List<PhuongThucThanhToanDto>>();
            try
            {

                var parameters = new[]
                {
                    new SqlParameter("@TuNgay", request.TuNgay),
                    new SqlParameter("@DenNgay", request.DenNgay),
                    new SqlParameter("@DuAnId", request.DuAnId),
                    new SqlParameter("@GiaiDoanDuAnId", request.GiaiDoanDuAnId),
                    new SqlParameter("@NguoiDuyetId", request.NguoiDuyetId),
                    new SqlParameter("@NguoiXacNhanId", request.NguoiXacNhanId),
                    new SqlParameter("@TrangThaiDuyet", request.TrangThaiDuyet),
                    new SqlParameter("@LoaiPhieuChiId", request.LoaiPhieuChiId)
                };

                var result = _unitOfWork.GetRepository<PhuongThucThanhToanDto>()
                    .ExcuteStoredProcedure("sp_DASHBOARD_CHART_PHUONGTHUC_THANHTOAN", parameters)
                    .ToList();
                response.Data = result;

            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<List<PortfolioDuAnDto>> GetPortfolioDuAnAsync(DashboardFilterRequest request)
        {
            var response = new BaseResponse<List<PortfolioDuAnDto>>();
            try
            {

                var parameters = new[]
                {
                    new SqlParameter("@TuNgay", request.TuNgay),
                    new SqlParameter("@DenNgay", request.DenNgay),
                    new SqlParameter("@DuAnId", request.DuAnId),
                    new SqlParameter("@GiaiDoanDuAnId", request.GiaiDoanDuAnId),

                };

                var result = _unitOfWork.GetRepository<PortfolioDuAnDto>()
                    .ExcuteStoredProcedure("sp_DASHBOARD_GRID_PORTFOLIO_DUAN", parameters)
                    .ToList();
                response.Data = result;

            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }


        /// <summary>
        /// GetPhieuChoDuyetAsync
        /// </summary>
        /// <param name="request"></param>
        /// <returns></returns>
        public BaseResponse<List<PhieuChoDuyetDto>> GetPhieuChoDuyetAsync(DashboardFilterRequest request)
        {
            var response = new BaseResponse<List<PhieuChoDuyetDto>>();
            try
            {

                var parameters = new[]
                {
                    new SqlParameter("@TuNgay", request.TuNgay),
                    new SqlParameter("@DenNgay", request.DenNgay),
                    new SqlParameter("@DuAnId", request.DuAnId),
                    new SqlParameter("@GiaiDoanDuAnId", request.GiaiDoanDuAnId),
                    new SqlParameter("@NguoiDuyetId", request.NguoiDuyetId),
                    new SqlParameter("@NguoiXacNhanId", request.NguoiXacNhanId),

                    new SqlParameter("@LoaiPhieuChiId", request.LoaiPhieuChiId),
                     new SqlParameter("@Top", request.Top <= 0 ? 20 : request.Top)
                };

                var result = _unitOfWork.GetRepository<PhieuChoDuyetDto>()
                    .ExcuteStoredProcedure("sp_DASHBOARD_GRID_PHIEU_CHODUYET", parameters)
                    .ToList();
                response.Data = result;

            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        /// <summary>
        /// GetNhanSuTaiChinhAsync
        /// </summary>
        /// <param name="request"></param>
        /// <returns></returns>
        public BaseResponse<List<NhanSuTaiChinhDto>> GetNhanSuTaiChinhAsync(DashboardFilterRequest request)
        {
            var response = new BaseResponse<List<NhanSuTaiChinhDto>>();
            try
            {

                var parameters = new[]
                {
                    new SqlParameter("@TuNgay", request.TuNgay),
                    new SqlParameter("@DenNgay", request.DenNgay),
                     new SqlParameter("@Top", request.Top <= 0 ? 20 : request.Top)
                };

                var result = _unitOfWork.GetRepository<NhanSuTaiChinhDto>()
                    .ExcuteStoredProcedure("sp_DASHBOARD_GRID_NHANSU_TAICHINH", parameters)
                    .ToList();
                response.Data = result;

            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        /// <summary>
        /// GetCanhBaoAsync
        /// </summary>
        /// <param name="request"></param>
        /// <returns></returns>
        public BaseResponse<List<CanhBaoDto>> GetCanhBaoAsync(DashboardFilterRequest request)
        {
            var response = new BaseResponse<List<CanhBaoDto>>();
            try
            {

                var parameters = new[]
                {
                    new SqlParameter("@TuNgay", request.TuNgay),
                    new SqlParameter("@DenNgay", request.DenNgay),
                    new SqlParameter("@DuAnId", request.DuAnId),
                    new SqlParameter("@GiaiDoanDuAnId", request.GiaiDoanDuAnId),

                };

                var result = _unitOfWork.GetRepository<CanhBaoDto>()
                    .ExcuteStoredProcedure("sp_DASHBOARD_GRID_CANHBAO", parameters)
                    .ToList();
                response.Data = result;

            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }


        /// <summary>
        /// GetDuAnLookupAsync
        /// </summary>
        /// <returns></returns>
        public BaseResponse<List<LookupItemDto>> GetDuAnLookupAsync()
        {
            var response = new BaseResponse<List<LookupItemDto>>();
            try
            {


                var result = _unitOfWork.GetRepository<LookupItemDto>()
                    .ExcuteStoredProcedure("sp_DASHBOARD_LOOKUP_DUAN")
                    .ToList().Select(x => new LookupItemDto
                    {
                        Id = x.Id,
                        Text = (string?)x.Text ?? ""
                    }).ToList();
                response.Data = result;

            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        /// <summary>
        /// GetGiaiDoanLookupAsync
        /// </summary>
        /// <returns></returns>
        public BaseResponse<List<LookupItemDto>> GetGiaiDoanLookupAsync()
        {
            var response = new BaseResponse<List<LookupItemDto>>();
            try
            {


                var result = _unitOfWork.GetRepository<LookupItemDto>()
                    .ExcuteStoredProcedure("sp_DASHBOARD_LOOKUP_GIAIDOAN")
                    .ToList().Select(x => new LookupItemDto
                    {
                        Id = x.Id,
                        Text = (string?)x.Text ?? ""
                    }).ToList();
                response.Data = result;

            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        /// <summary>
        /// GetTaiKhoanLookupAsync
        /// </summary>
        /// <returns></returns>
        public BaseResponse<List<LookupItemDto>> GetTaiKhoanLookupAsync()
        {
            var response = new BaseResponse<List<LookupItemDto>>();
            try
            {


                var result = _unitOfWork.GetRepository<LookupItemDto>()
                    .ExcuteStoredProcedure("sp_DASHBOARD_LOOKUP_TAIKHOAN")
                    .ToList().Select(x => new LookupItemDto
                    {
                        Id = x.Id,
                        Text = (string?)x.Text ?? ""
                    }).ToList();
                response.Data = result;

            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        #endregion

        public BaseResponse<GetListPagingResponse> GetLichSoGioCongNhanVienTuyChinh(GetListGioCongNhanVienTuyChinhRequest request)
        {
            BaseResponse<GetListPagingResponse> response = new BaseResponse<GetListPagingResponse>();

            try
            {
                SqlParameter iTotalRow = new SqlParameter()
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = System.Data.SqlDbType.BigInt,
                    Direction = System.Data.ParameterDirection.Output
                };

                var parameters = new[]
                {
                    new SqlParameter("@iTuNgay", request.TuNgay),
                    new SqlParameter("@iDenNgay", request.DenNgay),
                    new SqlParameter("@iDonViId", request.DonViId),
                    new SqlParameter("@iPhongBanId", request.PhongBanId),
                    new SqlParameter("@iHasTruongPhong", request.HasTruongPhong),

                    new SqlParameter("@iTextSearch", request.TextSearch),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),

                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELSoGioCongNhanVienTuyChinh>().ExcuteStoredProcedure("sp_ThongKe_SoGioCongNhanVien_TuyChinh", parameters).ToList();
                GetListPagingResponse resposeData = new GetListPagingResponse();
                resposeData.PageIndex = request.PageIndex;
                resposeData.Data = result;
                resposeData.TotalRow = Convert.ToInt32(iTotalRow.Value);
                response.Data = resposeData;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
    }
}
