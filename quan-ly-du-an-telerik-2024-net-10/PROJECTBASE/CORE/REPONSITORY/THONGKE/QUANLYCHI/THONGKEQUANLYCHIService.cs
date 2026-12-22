using AutoDependencyRegistration.Attributes;
using DATABASECONNECT.Infrastructure;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.THONGKE.QUANLYCHI.Dtos;
using MODELS.THONGKE.QUANLYCHI.Requests;

namespace REPONSITORY.THONGKE.QUANLYCHI
{
    [RegisterClassAsTransient]
    public class THONGKEQUANLYCHIService : ITHONGKEQUANLYCHIService
    {
        private IUnitOfWork _unitOfWork;

        public THONGKEQUANLYCHIService(
            IUnitOfWork unitOfWork
        )
        {
            _unitOfWork = unitOfWork;
        }

        public BaseResponse<List<MODELThongKeQuanLyChi>> GetDataExport(POSTThongKeQuanLyChiGetListPagingRequest request)
        {
            var response = new BaseResponse<List<MODELThongKeQuanLyChi>>();
            try
            {
                var parameters = new[]
                {
                    new SqlParameter("@iTuNgay",
                        request.TuNgay.HasValue ? request.TuNgay : DBNull.Value),
                    new SqlParameter("@iDenNgay",
                        request.DenNgay.HasValue ? request.DenNgay : DBNull.Value),

                    new SqlParameter("@iDuAnId",
                        request.DuAnId.HasValue ? request.DuAnId : DBNull.Value),
                    new SqlParameter("@iNguoiChiId",
                        request.NguoiChiId.HasValue ? request.NguoiChiId : DBNull.Value),
                    new SqlParameter("@iLoaiPhieuThuId",
                        request.LoaiPhieuThuId.HasValue ? request.LoaiPhieuThuId : DBNull.Value)
                };

                response.Data = _unitOfWork.GetRepository<MODELThongKeQuanLyChi>()
                    .ExcuteStoredProcedure("sp_THONGKE_QUANLYCHI_GetDataExport", parameters)
                    .ToList();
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
