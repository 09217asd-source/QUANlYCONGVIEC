using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.QUANLYNHANSU.KHENTHUONGKYLUAT.Dtos;
using MODELS.QUANLYNHANSU.KHENTHUONGKYLUAT.Requests;
using System;
using System.Collections.Generic;
using System.Linq;

namespace REPONSITORY.QUANLYNHANSU.KHENTHUONGKYLUAT
{
    [RegisterClassAsTransient]
    public class KHENTHUONGKYLUATService : IKHENTHUONGKYLUATService
    {
        private readonly IUnitOfWork _unitOfWork;
        private readonly IMapper _mapper;
        private readonly IHttpContextAccessor _contextAccessor;

        public KHENTHUONGKYLUATService(
            IHttpContextAccessor contextAccessor,
            IUnitOfWork unitOfWork,
            IMapper mapper
        )
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
        }

        // GET LIST PAGING
        public BaseResponse<GetListPagingResponse> GetList(GetListKhenThuongKyLuatRequest request)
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
                    new SqlParameter("@iLoaiQuyetDinhId", request.LoaiQuyetDinhId.HasValue ? (object)request.LoaiQuyetDinhId.Value : DBNull.Value),
                    new SqlParameter("@iTuNgay", request.TuNgay.HasValue ? (object)request.TuNgay.Value : DBNull.Value),
                    new SqlParameter("@iDenNgay", request.DenNgay.HasValue ? (object)request.DenNgay.Value : DBNull.Value),
                    new SqlParameter("@iTextSearch", (object?)request.TextSearch ?? DBNull.Value),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELKhenThuongKyLuat>()
                    .ExcuteStoredProcedure("sp_NHANSU_QUANLYKHENTHUONG_GetListPaging", parameters)
                    .ToList();

                GetListPagingResponse responseData = new GetListPagingResponse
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

        // GET BY ID
        public BaseResponse<MODELKhenThuongKyLuat> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELKhenThuongKyLuat>();
            try
            {
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_QUANLYKHENTHUONGKYLUAT>().Find(x => x.Id == request.Id && !x.IsDeleted);
                if (data == null)
                    throw new Exception("Không tìm thấy thông tin quyết định");

                response.Data = _mapper.Map<MODELKhenThuongKyLuat>(data);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        // GET BY POST (FOR INSERT/UPDATE)
        public BaseResponse<PostKhenThuongKyLuatRequest> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<PostKhenThuongKyLuatRequest>();
            try
            {
                var result = new PostKhenThuongKyLuatRequest();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_QUANLYKHENTHUONGKYLUAT>().Find(x => x.Id == request.Id && !x.IsDeleted);
                if (data == null)
                {
                    result.Id = Guid.NewGuid();
                    result.IsEdit = false;
                    result.NgayQuyetDinh = DateTime.Now;
                    result.LoaiQuyetDinhId = 0; // Default Khen thưởng
                }
                else
                {
                    result = _mapper.Map<PostKhenThuongKyLuatRequest>(data);
                    result.IsEdit = true;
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

        // INSERT
        public BaseResponse<MODELKhenThuongKyLuat> Insert(PostKhenThuongKyLuatRequest request)
        {
            var response = new BaseResponse<MODELKhenThuongKyLuat>();
            try
            {
                var checkExist = _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_QUANLYKHENTHUONGKYLUAT>()
                    .Find(x => !x.IsDeleted && x.SoQuyetDinh == request.SoQuyetDinh);
                if (checkExist != null)
                {
                    throw new Exception("Số quyết định này đã tồn tại trong hệ thống!");
                }

                if (string.IsNullOrWhiteSpace(request.NhanSuId))
                {
                    throw new Exception("Vui lòng chọn ít nhất một nhân sự!");
                }

                if (request.LoaiQuyetDinhId == 0)
                {
                    if (string.IsNullOrWhiteSpace(request.LyDoKhenThuong))
                        throw new Exception("Lý do khen thưởng không được để trống!");
                }
                else
                {
                    if (string.IsNullOrWhiteSpace(request.HanhViViPham))
                        throw new Exception("Hành vi vi phạm không được để trống!");
                }

                var add = _mapper.Map<ENTITIES.DBContent.NHANSU_QUANLYKHENTHUONGKYLUAT>(request);
                add.Id = request.Id != Guid.Empty ? request.Id : Guid.NewGuid();
                add.NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                add.NgayTao = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                add.NgaySua = DateTime.Now;
                add.IsActived = true;
                add.IsDeleted = false;

                _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_QUANLYKHENTHUONGKYLUAT>().Add(add);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELKhenThuongKyLuat>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        // UPDATE
        public BaseResponse<MODELKhenThuongKyLuat> Update(PostKhenThuongKyLuatRequest request)
        {
            var response = new BaseResponse<MODELKhenThuongKyLuat>();
            try
            {
                var checkExist = _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_QUANLYKHENTHUONGKYLUAT>()
                    .Find(x => !x.IsDeleted && x.SoQuyetDinh == request.SoQuyetDinh && x.Id != request.Id);
                if (checkExist != null)
                {
                    throw new Exception("Số quyết định này đã tồn tại trong hệ thống!");
                }

                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_QUANLYKHENTHUONGKYLUAT>().Find(x => x.Id == request.Id && !x.IsDeleted);
                if (update == null)
                {
                    throw new Exception("Không tìm thấy thông tin quyết định");
                }

                if (string.IsNullOrWhiteSpace(request.NhanSuId))
                {
                    throw new Exception("Vui lòng chọn ít nhất một nhân sự!");
                }

                if (request.LoaiQuyetDinhId == 0)
                {
                    if (string.IsNullOrWhiteSpace(request.LyDoKhenThuong))
                        throw new Exception("Lý do khen thưởng không được để trống!");
                }
                else
                {
                    if (string.IsNullOrWhiteSpace(request.HanhViViPham))
                        throw new Exception("Hành vi vi phạm không được để trống!");
                }

                _mapper.Map(request, update);
                update.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                update.NgaySua = DateTime.Now;

                _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_QUANLYKHENTHUONGKYLUAT>().Update(update);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELKhenThuongKyLuat>(update);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        // DELETE LIST
        public BaseResponse<string> DeleteList(DeleteListRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                foreach (var id in request.Ids)
                {
                    var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_QUANLYKHENTHUONGKYLUAT>().Find(x => x.Id == id && !x.IsDeleted);
                    if (delete != null)
                    {
                        delete.IsDeleted = true;
                        delete.NguoiXoa = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                        delete.NgayXoa = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.NHANSU_QUANLYKHENTHUONGKYLUAT>().Update(delete);
                    }
                }
                _unitOfWork.Commit();
                response.Data = string.Join(',', request.Ids);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        // GET BY NHAN SU ID (FOR TAB VIEW)
        public BaseResponse<List<MODELKhenThuongKyLuat>> GetListByNhanSuId(GetByIdRequest request)
        {
            var response = new BaseResponse<List<MODELKhenThuongKyLuat>>();
            try
            {
                var parameter = new[]
                {
                    new SqlParameter("@iNhanSuId", request.Id)
                };

                var data = _unitOfWork.GetRepository<MODELKhenThuongKyLuat>()
                    .ExcuteStoredProcedure("sp_NHANSU_KHENTHUONGKYLUAT_TABVIEW", parameter)
                    .ToList();

                response.Data = data;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        // GET LIST NHAN SU CHO POPUP KHEN THUONG KY LUAT
        public BaseResponse<GetListPagingResponse> GetListNhanSuForKhenThuongKyLuat(GetListNhanSuForKhenThuongKyLuatRequest request)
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
                    new SqlParameter("@iQuyetDinhKhenThuongId", request.QuyetDinhKhenThuongId.HasValue ? (object)request.QuyetDinhKhenThuongId.Value : DBNull.Value),
                    new SqlParameter("@iDonViId", request.DonViId.HasValue ? (object)request.DonViId.Value : DBNull.Value),
                    new SqlParameter("@iChucDanhId", request.ChucDanhId.HasValue ? (object)request.ChucDanhId.Value : DBNull.Value),
                    new SqlParameter("@iPhongBanId", request.PhongBanId.HasValue ? (object)request.PhongBanId.Value : DBNull.Value),
                    new SqlParameter("@iTextSearch", (object)(request.TextSearch ?? string.Empty)),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELNhanSuForKhenThuongKyLuat>()
                    .ExcuteStoredProcedure("sp_NHANSU_FOR_KHENTHUONG_KYLUAT_GetListPaging", parameters)
                    .ToList();

                GetListPagingResponse responseData = new GetListPagingResponse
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
