using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DUAN.QUANLYCONGVIEC_LOI.Dtos;
using MODELS.DUAN.QUANLYCONGVIEC_LOI.Requests;

namespace REPONSITORY.DUAN.QUANLYCONGVIEC_LOI.QUANLICONGVIEC_LOI_TEST
{
    [RegisterClassAsTransient]
    public class QUANLYCONGVIEC_LOI_TESTService : IQUANLYCONGVIEC_LOI_TESTService
    {
        private readonly IUnitOfWork _unitOfWork;
        private readonly IMapper _mapper;
        private readonly IHttpContextAccessor _contextAccessor;
        private readonly IWebHostEnvironment _webHostEnvironment;
        public QUANLYCONGVIEC_LOI_TESTService(IUnitOfWork unitOfWork, IMapper mapper, IHttpContextAccessor contextAccessor, IWebHostEnvironment webHostEnvironment)
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
            _webHostEnvironment = webHostEnvironment;
        }
        // danh sách list test lỗi để thống kê 
        public BaseResponse<GetListPagingResponse> GetListTestLoiThongKe(GetListTestLoiThongKeRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();
            try
            {
                SqlParameter iTotalRow = new()
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = System.Data.SqlDbType.BigInt,
                    Direction = System.Data.ParameterDirection.Output
                };

                var parameters = new[]
                {
                    new SqlParameter("@iCongViecId", request.CongViecId),
                    new SqlParameter("@iTuNgay", request.TuNgay.HasValue ? request.TuNgay : DBNull.Value),
                    new SqlParameter("@iDenNgay", request.DenNgay.HasValue ? request.DenNgay : DBNull.Value),
                    new SqlParameter("@iUserName", request.UserName),
                    new SqlParameter("@iTaiKhoanId", request.TaiKhoanId),
                    new SqlParameter("@iTextSearch", request.TextSearch),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                iTotalRow
            };

                var result = _unitOfWork.GetRepository<MODELQuanLyCongViecTestLoi>().ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_LOI_test_thongke_GetListPaging", parameters).ToList();
                var responseData = new GetListPagingResponse
                {
                    PageIndex = request.PageIndex,
                    Data = result,
                    TotalRow = Convert.ToInt32(iTotalRow.Value)
                };
                response.Data = responseData;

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
