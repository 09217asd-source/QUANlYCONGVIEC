using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.THONGKE.THONGKELOINHUANBANHANG.Dtos;
using MODELS.THONGKE.THONGKELOINHUANBANHANG.Requests;

namespace REPONSITORY.THONGKE.THONGKELOINHUANBANHANG
{
    [RegisterClassAsTransient]
    public class THONGKELOINHUANBANHANGService : ITHONGKELOINHUANBANHANGService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;
        private IWebHostEnvironment _webHostEnvironment;
        public THONGKELOINHUANBANHANGService(IUnitOfWork unitOfWork, IMapper mapper, IHttpContextAccessor contextAccessor, IWebHostEnvironment webHostEnvironment)
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
            _webHostEnvironment = webHostEnvironment;
        }

        public BaseResponse<ThongKeLoiNhuanGetlistpagingRespone> ExportData(PostThongKeLoiNhuanBanHangGetlistpagingRequests request, out string LoiNhuanChu)
        {
            LoiNhuanChu = "";
            BaseResponse<ThongKeLoiNhuanGetlistpagingRespone> response = new BaseResponse<ThongKeLoiNhuanGetlistpagingRespone>();
            try
            {
                SqlParameter iLoiNhuanChu = new()
                {
                    ParameterName = "@iLoiNhuanChu",
                    SqlDbType = System.Data.SqlDbType.NVarChar,
                    Direction = System.Data.ParameterDirection.Output,
                    Size = 500
                };

                var parameters = new[]
                {
                new SqlParameter("@iTuNgay", request.TuNgay.HasValue ? request.TuNgay : DBNull.Value),
                new SqlParameter("@iDenNgay", request.DenNgay.HasValue ? request.DenNgay : DBNull.Value),
                iLoiNhuanChu
            };

                var result = _unitOfWork.GetRepository<MODELThongKeLoiNhuanBanHang>().ExcuteStoredProcedure("sp_QLBH_PHIEUNHAP_THONGKELOINHUAN", parameters).ToList();
                ThongKeLoiNhuanGetlistpagingRespone resposeData = new ThongKeLoiNhuanGetlistpagingRespone();
                LoiNhuanChu = Convert.ToString(iLoiNhuanChu.Value);
                resposeData.Data = result;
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