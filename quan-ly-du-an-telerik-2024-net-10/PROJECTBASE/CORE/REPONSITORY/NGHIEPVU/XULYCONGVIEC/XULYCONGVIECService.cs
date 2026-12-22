using AutoDependencyRegistration.Attributes;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.DANHMUC.QUANLYDENGHITHANHTOAN.Dtos;
using MODELS.DANHMUC.QUANLYTAMUNG.Dtos;
using MODELS.DANHMUC.QUANLYTHANHTOANTAMUNG.Dtos;
using MODELS.NGHIEPVU.XULYCONGVIEC.Requests;

namespace REPONSITORY.NGHIEPVU.XULYCONGVIEC
{
    [RegisterClassAsTransient]
    public class XULYCONGVIECService : IXULYCONGVIECService
    {
        private IUnitOfWork _unitOfWork;
        private IHttpContextAccessor _contextAccessor;

        public XULYCONGVIECService(
            IHttpContextAccessor contextAccessor,
            IUnitOfWork unitOfWork
        )
        {
            _unitOfWork = unitOfWork;
            _contextAccessor = contextAccessor;
        }

        public BaseResponse<MODELQuanLyTamUngGetListPagingResponse> GetListTamUng(POSTGetListTamUngRequest request)
        {
            BaseResponse<MODELQuanLyTamUngGetListPagingResponse> response = new BaseResponse<MODELQuanLyTamUngGetListPagingResponse>();
            try
            {
                var userId = _contextAccessor.HttpContext.User.Claims.FirstOrDefault(x => x.Type == "name").Value;

                SqlParameter iTotalRow = new SqlParameter()
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = System.Data.SqlDbType.BigInt,
                    Direction = System.Data.ParameterDirection.Output
                };

                SqlParameter iTongTienTamUng = new SqlParameter()
                {
                    ParameterName = "@oTongTienTamUng",
                    SqlDbType = System.Data.SqlDbType.VarChar,
                    Size = 256,
                    Direction = System.Data.ParameterDirection.Output
                };

                var parameters = new[]
                {
                    new SqlParameter("@iTrongTuan", request.TrongTuan.HasValue ? request.TrongTuan : DateTime.Now),
                    new SqlParameter("@iUserId", userId),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow,
                    iTongTienTamUng
                };

                var result = _unitOfWork.GetRepository<MODELQuanLyTamUng>()
                    .ExcuteStoredProcedure("sp_NGHIEPVU_XULYCONGVIEC_GetListTamUng", parameters)
                    .ToList();

                var responseData = new MODELQuanLyTamUngGetListPagingResponse();
                responseData.PageIndex = request.PageIndex;
                responseData.Data = result;
                responseData.TotalRow = Convert.ToInt32(iTotalRow.Value);
                responseData.TongTienTamUng = iTongTienTamUng.Value.ToString();

                response.Data = responseData;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<MODELQuanLyThanhToanTamUngGetListPagingResponse> GetListThanhToanTamUng(POSTGetListTamUngRequest request)
        {
            BaseResponse<MODELQuanLyThanhToanTamUngGetListPagingResponse> response = new BaseResponse<MODELQuanLyThanhToanTamUngGetListPagingResponse>();
            try
            {
                var userId = _contextAccessor.HttpContext.User.Claims.FirstOrDefault(x => x.Type == "name").Value;

                SqlParameter iTotalRow = new SqlParameter()
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = System.Data.SqlDbType.BigInt,
                    Direction = System.Data.ParameterDirection.Output
                };

                SqlParameter iTongTienThanhToan = new SqlParameter()
                {
                    ParameterName = "@oTongTienThanhToan",
                    SqlDbType = System.Data.SqlDbType.VarChar,
                    Size = 256,
                    Direction = System.Data.ParameterDirection.Output
                };

                var parameters = new[]
                {
                    new SqlParameter("@iTrongTuan", request.TrongTuan.HasValue ? request.TrongTuan : DateTime.Now),
                    new SqlParameter("@iUserId", userId),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow,
                    iTongTienThanhToan
                };

                var result = _unitOfWork.GetRepository<MODELQuanLyThanhToanTamUng>()
                    .ExcuteStoredProcedure("sp_NGHIEPVU_XULYCONGVIEC_GetListThanhToanTamUng", parameters)
                    .ToList();

                var responseData = new MODELQuanLyThanhToanTamUngGetListPagingResponse();
                responseData.PageIndex = request.PageIndex;
                responseData.Data = result;
                responseData.TotalRow = Convert.ToInt32(iTotalRow.Value);
                responseData.TongTienThanhToan = iTongTienThanhToan.Value.ToString();

                response.Data = responseData;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<MODELQuanLyDeNghiThanhToanGetListPagingResponse> GetListDeNghiThanhToanTamUng(POSTGetListTamUngRequest request)
        {
            BaseResponse<MODELQuanLyDeNghiThanhToanGetListPagingResponse> response = new BaseResponse<MODELQuanLyDeNghiThanhToanGetListPagingResponse>();
            try
            {
                var userId = _contextAccessor.HttpContext.User.Claims.FirstOrDefault(x => x.Type == "name").Value;

                SqlParameter iTotalRow = new SqlParameter()
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = System.Data.SqlDbType.BigInt,
                    Direction = System.Data.ParameterDirection.Output
                };

                SqlParameter iTongTienThanhToan = new SqlParameter()
                {
                    ParameterName = "@oTongTienThanhToan",
                    SqlDbType = System.Data.SqlDbType.VarChar,
                    Size = 256,
                    Direction = System.Data.ParameterDirection.Output
                };

                var parameters = new[]
                {
                    new SqlParameter("@iTrongTuan", request.TrongTuan.HasValue ? request.TrongTuan : DateTime.Now),
                    new SqlParameter("@iUserId", userId),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow,
                    iTongTienThanhToan
                };

                var result = _unitOfWork.GetRepository<MODELQuanLyDeNghiThanhToan>()
                    .ExcuteStoredProcedure("sp_NGHIEPVU_XULYCONGVIEC_GetListDeNghiThanhToanTamUng", parameters)
                    .ToList();

                var responseData = new MODELQuanLyDeNghiThanhToanGetListPagingResponse();
                responseData.PageIndex = request.PageIndex;
                responseData.Data = result;
                responseData.TotalRow = Convert.ToInt32(iTotalRow.Value);
                responseData.TongTienThanhToan = iTongTienThanhToan.Value.ToString();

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
