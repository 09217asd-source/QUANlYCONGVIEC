using DATABASECONNECT.Infrastructure;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DUAN.QUANLYDUAN.Dtos;
using MODELS.THONGKE.DUAN.Dtos;
using MODELS.THONGKE.DUAN.Requests;

namespace REPONSITORY.THONGKE.DUAN
{
    public class THONGKEDUANService : ITHONGKEDUANService
    {
        private readonly IUnitOfWork _unitOfWork;

        public THONGKEDUANService(IUnitOfWork unitOfWork)
        {
            _unitOfWork = unitOfWork;
        }

        public BaseResponse<GetListPagingResponse> ThongKeDuAnGetListPaging(PostThongKeDuAnGetListPagingRequest request)
        {
            BaseResponse<GetListPagingResponse> response = new BaseResponse<GetListPagingResponse   >();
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
                new SqlParameter("@iLoaiDuAn", request.LoaiDuAn.HasValue ? request.LoaiDuAn : DBNull.Value),
                new SqlParameter("@iGiaiDoanId", request.GiaiDoanId.HasValue ? request.GiaiDoanId : DBNull.Value),
                new SqlParameter("@iTuNgay", request.TuNgay.HasValue ? request.TuNgay : DBNull.Value),
                new SqlParameter("@iDenNgay", request.DenNgay.HasValue ? request.DenNgay : DBNull.Value),
                new SqlParameter("@iTextSearch", request.TextSearch),
                new SqlParameter("@iPageIndex", request.PageIndex),
                new SqlParameter("@iRowsPerPage", request.RowPerPage),
                iTotalRow
            };

                var result = _unitOfWork.GetRepository<MODELQuanLyDuAn>().ExcuteStoredProcedure("sp_DUAN_QUANLYDUAN_GetListPaging", parameters).ToList();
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
