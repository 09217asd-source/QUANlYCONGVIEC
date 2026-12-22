using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.THONGKE.THONGKECONGVIECOT.Dtos;
using MODELS.THONGKE.THONGKECONGVIECOT.Requests;

namespace REPONSITORY.THONGKE.THONGKECONGVIECOT
{
    public class ThongKeCongViecOTService : IThongKeCongViecOTService
    {
        private IUnitOfWork _unitOfWork;
        private IHttpContextAccessor _contextAccessor;

        public ThongKeCongViecOTService(IHttpContextAccessor contextAccessor, IUnitOfWork unitOfWork, IMapper mapper)
        {
            _unitOfWork = unitOfWork;
            _contextAccessor = contextAccessor;
        }

        public BaseResponse<GetListPagingResponse> GetList(GetListCongViecOTRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();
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
                    new SqlParameter("@iDonViId",   (object?)request.DonViId  ?? DBNull.Value),
                    new SqlParameter("@iPhongBanId",(object?)request.PhongBanId ?? DBNull.Value),
                    new SqlParameter("@iNhanSuId",  (object?)request.NhanSuId ?? DBNull.Value),
                    new SqlParameter("@iDuAnId",    (object?)request.DuAnId   ?? DBNull.Value),
                    new SqlParameter("@iTuNgay",    (object?)request.TuNgay   ?? DBNull.Value),
                    new SqlParameter("@iDenNgay",   (object?)request.DenNgay  ?? DBNull.Value),
                    new SqlParameter("@iTextSearch", request.TextSearch),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELThongKeCongViecOT>()
                    .ExcuteStoredProcedure("sp_ThongKe_DanhSachOT_ChiTiet", parameters)
                    .ToList();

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
