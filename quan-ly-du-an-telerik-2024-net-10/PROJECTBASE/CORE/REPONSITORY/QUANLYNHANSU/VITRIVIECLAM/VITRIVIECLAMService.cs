using AutoDependencyRegistration.Attributes;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.QUANLYNHANSU.VITRIVIECLAM.Dtos;
using MODELS.QUANLYNHANSU.VITRIVIECLAM.Requests;

namespace REPONSITORY.QUANLYNHANSU.VITRIVIECLAM
{
    [RegisterClassAsTransient]
    public class VITRIVIECLAMService : IVITRIVIECLAMService
    {
        private IUnitOfWork _unitOfWork;
        private IHttpContextAccessor _contextAccessor;

        public VITRIVIECLAMService(IHttpContextAccessor contextAccessor, IUnitOfWork unitOfWork)
        {
            _unitOfWork = unitOfWork;
            _contextAccessor = contextAccessor;
        }

        private static SqlParameter[] BuildScopeParameters(GetViTriViecLamRequest request)
        {
            return new[]
            {
                new SqlParameter("@iDonViId", request.DonViId.HasValue && request.DonViId != Guid.Empty ? request.DonViId.Value : DBNull.Value),
                new SqlParameter("@iPhongBanId", request.PhongBanId.HasValue && request.PhongBanId != Guid.Empty ? request.PhongBanId.Value : DBNull.Value),
                new SqlParameter("@iChucVuId", request.ChucVuId.HasValue && request.ChucVuId != Guid.Empty ? request.ChucVuId.Value : DBNull.Value),
                new SqlParameter("@iChuaGanViTri", request.ChuaGanViTri)
            };
        }

        // Cây cơ cấu phòng ban -> vị trí
        public BaseResponse<List<MODELViTriViecLamTree>> GetTree()
        {
            var response = new BaseResponse<List<MODELViTriViecLamTree>>();
            try
            {
                response.Data = _unitOfWork.GetRepository<MODELViTriViecLamTree>()
                    .ExcuteStoredProcedure("sp_HR_VITRIVIECLAM_GetTree", Array.Empty<SqlParameter>()).ToList();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        // Nhân sự thuộc node
        public BaseResponse<List<MODELViTriViecLamNhanSu>> GetNhanSu(GetViTriViecLamRequest request)
        {
            var response = new BaseResponse<List<MODELViTriViecLamNhanSu>>();
            try
            {
                response.Data = _unitOfWork.GetRepository<MODELViTriViecLamNhanSu>()
                    .ExcuteStoredProcedure("sp_HR_VITRIVIECLAM_GetNhanSu", BuildScopeParameters(request)).ToList();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        // Hợp đồng của nhân sự thuộc node
        public BaseResponse<List<MODELViTriViecLamHopDong>> GetHopDong(GetViTriViecLamRequest request)
        {
            var response = new BaseResponse<List<MODELViTriViecLamHopDong>>();
            try
            {
                response.Data = _unitOfWork.GetRepository<MODELViTriViecLamHopDong>()
                    .ExcuteStoredProcedure("sp_HR_VITRIVIECLAM_GetHopDong", BuildScopeParameters(request)).ToList();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        // Dự án nhân sự thuộc node tham gia
        public BaseResponse<List<MODELViTriViecLamDuAn>> GetDuAn(GetViTriViecLamRequest request)
        {
            var response = new BaseResponse<List<MODELViTriViecLamDuAn>>();
            try
            {
                response.Data = _unitOfWork.GetRepository<MODELViTriViecLamDuAn>()
                    .ExcuteStoredProcedure("sp_HR_VITRIVIECLAM_GetDuAn", BuildScopeParameters(request)).ToList();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        // Phân công nhân sự vào vị trí: cập nhật phòng ban, đơn vị, chức vụ trên hồ sơ nhân sự
        public BaseResponse<int> PhanCong(PostPhanCongViTriViecLamRequest request)
        {
            var response = new BaseResponse<int>();
            try
            {
                var phongBan = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_PHONGBAN>()
                    .Find(x => x.Id == request.PhongBanId && !x.IsDeleted);
                if (phongBan == null)
                    throw new Exception("Không tìm thấy phòng ban");

                var chucVu = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CHUCVU>()
                    .Find(x => x.Id == request.ChucVuId && !x.IsDeleted);
                if (chucVu == null)
                    throw new Exception("Không tìm thấy vị trí việc làm");

                var userName = _contextAccessor.HttpContext?.User?.Identity?.Name;
                var ids = request.NhanSuIds.Distinct().ToList();
                var nhanSus = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU>()
                    .GetAll(x => ids.Contains(x.Id) && !x.IsDeleted).ToList();
                if (nhanSus.Count != ids.Count)
                    throw new Exception("Có nhân sự không tồn tại hoặc đã bị xóa");

                foreach (var ns in nhanSus)
                {
                    ns.PhongBanId = phongBan.Id;
                    ns.DonViId = phongBan.DonViId;
                    ns.ChucVuId = chucVu.Id;
                    ns.NguoiSua = userName;
                    ns.NgaySua = DateTime.Now;
                    _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU>().Update(ns);
                }
                _unitOfWork.Commit();
                response.Data = nhanSus.Count;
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
