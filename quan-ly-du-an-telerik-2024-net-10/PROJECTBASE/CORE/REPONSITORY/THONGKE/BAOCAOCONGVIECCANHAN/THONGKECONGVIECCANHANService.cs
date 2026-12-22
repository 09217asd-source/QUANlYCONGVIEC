using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DUAN.QUANLYCONGVIEC.Requests;
using MODELS.THONGKE.QUANLICONGVIEC.Dtos;
using MODELS.THONGKE.QUANLICONGVIEC.Requests;
using MODELS.THONGKE.THONGKESOGIOCONG.Dtos;
using REPONSITORY.HETHONG.TAIKHOAN;

namespace REPONSITORY.THONGKE.BAOCAOCONGVIECCANHAN
{
    public class THONGKECONGVIECCANHANService : ITHONGKECONGVIECCANHANService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        IHttpContextAccessor _contextAccessor;
        private readonly ITAIKHOANService _taiKhoanService;

        public THONGKECONGVIECCANHANService(
            IHttpContextAccessor contextAccessor,
            IUnitOfWork unitOfWork,
            IMapper mapper,
            ITAIKHOANService taiKhoanService
        )
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
            _taiKhoanService = taiKhoanService;
        }

        public Guid GetCurrentNhanSuId()
        {
            var userIdClaim = _contextAccessor?.HttpContext?.User?.Claims
                .FirstOrDefault(c => c.Type == "name")?.Value;
            if (!Guid.TryParse(userIdClaim, out var userId) || userId == Guid.Empty)
            {
                throw new Exception("Không xác định được tài khoản đăng nhập.");
            }

            var taiKhoanResponse = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.Id == userId);
            if (taiKhoanResponse == null)
            {
                throw new Exception("Không tìm thấy thông tin tài khoản.");
            }

            if (string.IsNullOrEmpty(taiKhoanResponse.MaNV) || string.IsNullOrWhiteSpace(taiKhoanResponse.MaNV))
            {
                throw new Exception("Tài khoản chưa được liên kết với hồ sơ nhân sự.");
            }

            var nhanSu = _unitOfWork.GetRepository<THONGTINNHANSU>()
                .GetAll(x => x.MaNhanSu == taiKhoanResponse.MaNV && !x.IsDeleted)
                .FirstOrDefault();

            if (nhanSu is null)
            {
                throw new Exception("Tài khoản chưa được liên kết với hồ sơ nhân sự.");
            }

            return nhanSu.Id;
        }
        public BaseResponse<MODELThongKeCongViecCaNhan> ThongKeBaoCaoCongViecCaNhan(PostThongKeBaoCaoCongViecCaNhangGetListRequest request)
        {
            var response = new BaseResponse<MODELThongKeCongViecCaNhan>();

            var parameters = new[]
            {
                    new SqlParameter("@iTaiKhoanDangNhap", request.TaiKhoanDangNhapId),
                    new SqlParameter("@iUserName", request.UserName),
                    new SqlParameter("@iTuNgay", request.TuNgay.HasValue ? request.TuNgay : DBNull.Value),
                    new SqlParameter("@iDenNgay", request.DenNgay.HasValue ? request.DenNgay : DBNull.Value),
                    new SqlParameter("@iIsHoanThanh", request.IsHoanThanh)
            };

            var result = _unitOfWork.GetRepository<MODELThongKeCongViecCaNhan>().ExcuteStoredProcedure("sp_ThongKe_BaoCaoCongViecCaNhan", parameters).FirstOrDefault();
            response.Data = result;
            return response;
        }


        public BaseResponse<MODELThongKeSoGioCong> ThongKeBaoCaoCongViecCaNhanNew(PostThongKeCongViecCaNhanRequest request)
        {
            var response = new BaseResponse<MODELThongKeSoGioCong>();

            var userId = _contextAccessor.HttpContext.User.Claims.FirstOrDefault(x => x.Type == "name").Value;

            var userName =
    request?.UserName
    ?? _contextAccessor?.HttpContext?.User?.Identity?.Name;

            if (string.IsNullOrWhiteSpace(userName))
            {

                userName = "admin";
            }

            var parameters = new[]
            {
                    new SqlParameter("@iTaiKhoanDangNhap", request.TaiKhoanDangNhapId),

                    new SqlParameter("@iTuNgay", request.TuNgay.HasValue ? request.TuNgay : DBNull.Value),
                    new SqlParameter("@iDenNgay", request.DenNgay.HasValue ? request.DenNgay : DBNull.Value),
            };

            var result = _unitOfWork.GetRepository<MODELThongKeSoGioCong>().ExcuteStoredProcedure("sp_ThongKe_BaoCaoCongViecCaNhanNew", parameters).FirstOrDefault();
            response.Data = result;
            return response;
        }

        public BaseResponse<GetListPagingResponse> ThongKeBaoCaoCongViecCapDuoi(GetListPagingRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();
            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;


                var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.Id == request.TaiKhoanDangNhapId);
                if (me != null)
                {
                    userName = me.UserName;
                }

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
                     new SqlParameter("@iUserName", userName),
                    new SqlParameter("@iTuNgay", request.TuNgay.HasValue ? request.TuNgay : DBNull.Value),
                    new SqlParameter("@iDenNgay", request.DenNgay.HasValue ? request.DenNgay : DBNull.Value),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELThongKeSoGioCong>().ExcuteStoredProcedure("sp_ThongKe_BaoCaoCongViecCapDuoi", parameters).ToList();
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

        public BaseResponse<MODELThongKeXuLy> ThongKeXuLy(GetListQuanLyCongViecRequest request)
        {
            var response = new BaseResponse<MODELThongKeXuLy>();
            try
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
                var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.Id == request.TaiKhoanDangNhapId);
                if (me != null)
                {
                    userName = me.UserName;
                }
                var parameters = new[]
                {
                  new SqlParameter("@iUserName", userName)

            };

                var result = _unitOfWork.GetRepository<MODELThongKeXuLy>().ExcuteStoredProcedure("sp_ThongKe_Xu_Ly", parameters).FirstOrDefault();
                response.Data = result;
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
