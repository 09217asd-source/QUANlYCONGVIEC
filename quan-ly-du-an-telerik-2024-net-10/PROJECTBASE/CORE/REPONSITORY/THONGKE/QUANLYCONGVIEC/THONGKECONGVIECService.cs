using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DUAN.QUANLYCONGVIEC.Requests;
using MODELS.THONGKE.QUANLICONGVIEC.Dtos;
using System.Globalization;
using System.Text;

namespace REPONSITORY.THONGKE.QUANLYCONGVIEC
{
    public class THONGKECONGVIECService : ITHONGKECONGVIECService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        IHttpContextAccessor _contextAccessor;

        public THONGKECONGVIECService(
            IHttpContextAccessor contextAccessor,
            IUnitOfWork unitOfWork,
            IMapper mapper
        )
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
        }
        public BaseResponse<GetListPagingResponse> ThongKeCongViec(GetListQuanLyCongViecRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();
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
                    new SqlParameter("@iGiaiDoanId",
                        request.GiaiDoanId.HasValue ? request.GiaiDoanId : DBNull.Value),
                    new SqlParameter("@iTrangThaiId", request.TrangThaiId),
                    new SqlParameter("@iCongViecTrongGiaiDoanId",
                        request.CongViecTrongGiaiDoanId.HasValue ? request.CongViecTrongGiaiDoanId : DBNull.Value),
                    new SqlParameter("@iNguoiThucHienId",
                        request.NguoiThucHienId.HasValue ? request.NguoiThucHienId : DBNull.Value),
                    new SqlParameter("@iNguoiKiemTraId",
                        request.NguoiKiemTraId.HasValue ? request.NguoiKiemTraId : DBNull.Value),
                    new SqlParameter("@iAssignTo",
                        request.AssignTo.HasValue ? request.AssignTo : DBNull.Value),
                    new SqlParameter("@iTextSearch", request.TextSearch)
                };

                var result = _unitOfWork.GetRepository<MODELThongKeCongViec>()
                    .ExcuteStoredProcedure("sp_THONGKE_BAOCAOCONGVIEC", parameters)
                    .ToList();

                GetListPagingResponse resposeData = new GetListPagingResponse();
                resposeData.PageIndex = request.PageIndex;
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

        public static string RemoveDiacritics(string text)
        {
            if (string.IsNullOrWhiteSpace(text)) return text;

            var normalized = text.Normalize(NormalizationForm.FormD);
            var sb = new StringBuilder();

            foreach (var c in normalized)
            {
                var unicodeCategory = CharUnicodeInfo.GetUnicodeCategory(c);
                if (unicodeCategory != UnicodeCategory.NonSpacingMark)
                {
                    sb.Append(c);
                }
            }

            return sb.ToString().Normalize(NormalizationForm.FormC);
        }
    }
}
