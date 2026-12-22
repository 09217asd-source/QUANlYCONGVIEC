using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.GIAIDOANDUAN.Dtos;
using MODELS.DUAN.PHANCONGDUAN.Request;
using MODELS.DUAN.QUANLYDUAN.Dtos;
using MODELS.DUAN.QUANLYDUAN.Requests;
using MODELS.DUAN.QUANLYDUAN_BAOCAOHOANTHANHHOPDONG.Requests;
using MODELS.DUAN.QUANLYDUAN_BAOCAOKIEMTHU.Requests;
using MODELS.DUAN.QUANLYDUAN_BBKIEMPHANMEMNOIBOTRUOCKHICAIDAT.Requests;
using MODELS.DUAN.QUANLYDUAN_BIENBANBANGIAOMANGUON.Requests;
using MODELS.DUAN.QUANLYDUAN_BIENBANNGHIEMTHU.Requests;
using MODELS.DUAN.QUANLYDUAN_BIENBANNGHIEMTHUCAIDAT.Requests;
using MODELS.DUAN.QUANLYDUAN_BIENBANXACNHANHDSD.Requests;
using MODELS.DUAN.QUANLYDUAN_CVDENGHITRIENKHAIKIEMTHU.Requests;
using MODELS.DUAN.QUANLYDUAN_KEHOACHTRIENKHAITAPHUAN.Requests;
using MODELS.DUAN.QUANLYDUAN_KEHOACHVANHANHTHUNGHIEM.Requests;
using MODELS.DUAN.QUANLYDUAN_KEHOACHXAYDUNG.Dtos;
using MODELS.DUAN.QUANLYDUAN_KICHBANVANHANHTHUNGHIEM.Requests;
using MODELS.DUAN.QUANLYDUAN_VATTUTHIETBIPHANMEM.Requests;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using static Microsoft.EntityFrameworkCore.DbLoggerCategory;

namespace REPONSITORY.DUAN.PHANCONGDUAN
{
    [RegisterClassAsTransient]
    public class PHANCONGDUANService : IPHANCONGDUANService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;

        public PHANCONGDUANService(IUnitOfWork unitOfWork, IMapper mapper, IHttpContextAccessor contextAccessor)
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
        }

        //GET LIST
        public BaseResponse<GetListPagingResponse> GetList(GetListPhanCongDuAnRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();
            try
            {
                var currentUserIdClaim = _contextAccessor.HttpContext?.User?.Claims?.FirstOrDefault(x => x.Type == "name")?.Value;
                Guid? currentUserId = !string.IsNullOrEmpty(currentUserIdClaim) && Guid.TryParse(currentUserIdClaim, out var parsedId)
                    ? parsedId
                    : request.TaiKhoanDangNhapId;

                SqlParameter iTotalRow = new()
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = System.Data.SqlDbType.BigInt,
                    Direction = System.Data.ParameterDirection.Output
                };
                var parameters = new[]
                {
                    //new SqlParameter("@iLoaiDuAnId", request.LoaiDuAnId),
                    new SqlParameter("@iGiaiDoanId", request.GiaiDoanId.HasValue ? request.GiaiDoanId : DBNull.Value),
                    new SqlParameter("@iChuDauTuId", request.ChuDauTuId),
                    new SqlParameter("@iNguoiChuTriId", request.NguoiChuTriId),
                    new SqlParameter("@iTinhThanhId", request.TinhThanhId),
                    new SqlParameter("@iTuNgay", request.TuNgay.HasValue ? request.TuNgay : DBNull.Value),
                    new SqlParameter("@iDenNgay", request.DenNgay.HasValue ? request.DenNgay : DBNull.Value),
                    new SqlParameter("@iTextSearch", request.TextSearch),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@TrangThaiId", request.TrangThaiId.HasValue ? request.TrangThaiId : 0),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    new SqlParameter("@iUserId", currentUserId.HasValue ? currentUserId.Value : DBNull.Value),
                    new SqlParameter("@iLoaiDuAnId", request.LoaiDuAnId),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELQuanLyDuAn>().ExcuteStoredProcedure("sp_DUAN_PHANCONGDUAN_GetListPaging", parameters).ToList();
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

        //GET BY POST (INSERT/UPDATE)
        public BaseResponse<PostQuanLyDuAnRequest> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<PostQuanLyDuAnRequest>();
            try
            {
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>().Find(x => x.Id == request.Id);
                if (data is null)
                {
                    throw new Exception("Dự án không tìm thấy");
                }

                var result = _mapper.Map<PostQuanLyDuAnRequest>(data);
                result.IsEdit = true;

                // Lấy danh sách phân công nhân sự
                var existPhanCongNhanSu = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_PHANCONGNHANSU>()
                    .GetAll(x => x.DuAnId == result.Id && !x.IsDeleted).ToList();
                if (existPhanCongNhanSu.Any())
                {
                    result.PhanCongNhanSu = existPhanCongNhanSu.Select(x => x.NhanSuId).ToList();
                    var idNS = result.PhanCongNhanSu;
                    result.PhanCongNhanSuCombobox = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => idNS.Contains(x.Id)).ToList()
                        .Select(x => new MODELCombobox { Text = x.UserName + " - " + string.Concat(x.HoLot, ' ', x.Ten), Value = x.Id.ToString() }).ToList();
                }

                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        //UPDATE
        public BaseResponse<MODELQuanLyDuAn> Update(PostPhanCongDuAnRequest request)
        {
            var response = new BaseResponse<MODELQuanLyDuAn>();
            try
            {
                // Cập nhật phân công nhân sự nếu có
                var existingAssignments = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_PHANCONGNHANSU>()
                        .GetAll(x => x.DuAnId == request.DuAnId && !x.IsDeleted).ToList();
                var notExistAssignments = request.PhanCongNhanSu?.Where(x => !existingAssignments.Any(y => y.NhanSuId == x)).ToList();
                var deletedAssignments = existingAssignments.Where(x => !request.PhanCongNhanSu.Contains(x.NhanSuId)).ToList();

                if (deletedAssignments.Any())
                {
                    foreach (var item in deletedAssignments)
                    {
                        var phanCong = _mapper.Map<ENTITIES.DBContent.DUAN_QUANLYDUAN_PHANCONGNHANSU>(item);
                        phanCong.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                        phanCong.NgayXoa = DateTime.Now;
                        phanCong.IsDeleted = true;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_PHANCONGNHANSU>().Update(phanCong);
                    }
                }

                if (notExistAssignments.Any())
                {
                    foreach (var item in notExistAssignments)
                    {
                        var phanCong = new ENTITIES.DBContent.DUAN_QUANLYDUAN_PHANCONGNHANSU();
                        phanCong.Id = Guid.NewGuid();
                        phanCong.DuAnId = request.DuAnId;
                        phanCong.NhanSuId = item;
                        phanCong.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                        phanCong.NgayTao = DateTime.Now;
                        phanCong.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                        phanCong.NgaySua = DateTime.Now;
                        _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN_PHANCONGNHANSU>().Add(phanCong);
                    }
                }

                _unitOfWork.Commit();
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
