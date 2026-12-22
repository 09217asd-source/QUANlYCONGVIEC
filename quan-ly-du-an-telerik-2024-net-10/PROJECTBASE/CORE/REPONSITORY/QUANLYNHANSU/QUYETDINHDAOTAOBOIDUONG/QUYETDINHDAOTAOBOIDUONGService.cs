using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.QUANLYNHANSU.QUYETDINHDAOTAOBOIDUONG.Dtos;
using MODELS.QUANLYNHANSU.QUYETDINHDAOTAOBOIDUONG.Requests;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Linq;

namespace REPONSITORY.QUANLYNHANSU.QUYETDINHDAOTAOBOIDUONG
{
    [RegisterClassAsTransient]
    public class QUYETDINHDAOTAOBOIDUONGService : IQUYETDINHDAOTAOBOIDUONGService
    {
        private readonly IUnitOfWork _unitOfWork;
        private readonly IMapper _mapper;
        private readonly IHttpContextAccessor _contextAccessor;

        public QUYETDINHDAOTAOBOIDUONGService(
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
        public BaseResponse<GetListPagingResponse> GetList(GetListQuyetDinhDaoTaoBoiDuongRequest request)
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
                    new SqlParameter("@iIsDangVien", request.IsDangVien.HasValue ? (object)request.IsDangVien.Value : DBNull.Value),
                    new SqlParameter("@iLoaiKhoaHocId", request.LoaiKhoaHocId.HasValue ? (object)request.LoaiKhoaHocId.Value : DBNull.Value),
                    new SqlParameter("@iTuNgay", request.TuNgay.HasValue ? (object)request.TuNgay.Value : DBNull.Value),
                    new SqlParameter("@iDenNgay", request.DenNgay.HasValue ? (object)request.DenNgay.Value : DBNull.Value),
                    new SqlParameter("@iTextSearch", (object)(request.TextSearch ?? string.Empty)),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELQuyetDinhDaoTaoBoiDuong>().ExcuteStoredProcedure("sp_NV_QUYETDINHDAOTAOBOIDUONG_GetListPaging", parameters).ToList();
                GetListPagingResponse responseData = new GetListPagingResponse();
                responseData.PageIndex = request.PageIndex;
                responseData.Data = result;
                responseData.TotalRow = Convert.ToInt32(iTotalRow.Value);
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
        public BaseResponse<MODELQuyetDinhDaoTaoBoiDuong> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELQuyetDinhDaoTaoBoiDuong>();
            try
            {
                var data = _unitOfWork.GetRepository<NV_QUYETDINHDAOTAOBOIDUONG>().Find(x => x.Id == request.Id && !x.IsDeleted);
                if (data == null)
                    throw new Exception("Không tìm thấy thông tin");

                var result = _mapper.Map<MODELQuyetDinhDaoTaoBoiDuong>(data);
                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        // GET BY POST (FOR INSERT / UPDATE POPUP)
        public BaseResponse<POSTQuyetDinhDaoTaoBoiDuongRequest> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<POSTQuyetDinhDaoTaoBoiDuongRequest>();
            try
            {
                var result = new POSTQuyetDinhDaoTaoBoiDuongRequest();
                var data = _unitOfWork.GetRepository<NV_QUYETDINHDAOTAOBOIDUONG>().Find(x => x.Id == request.Id && !x.IsDeleted);
                if (data == null)
                {
                    result.Id = Guid.NewGuid();
                    result.IsEdit = false;
                }
                else
                {
                    result = _mapper.Map<POSTQuyetDinhDaoTaoBoiDuongRequest>(data);
                    result.IsEdit = true;
                    var listNhanSu = _unitOfWork.GetRepository<QUYETDINHDAOTAOBOIDUONG_NHANSU>()
                        .GetAll(x => x.QuyetDinhId == data.Id && !x.IsDeleted)
                        .Select(x => x.NhanSuId).ToList();
                    result.listNhanSuId = listNhanSu;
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
        public BaseResponse<MODELQuyetDinhDaoTaoBoiDuong> Insert(POSTQuyetDinhDaoTaoBoiDuongRequest request)
        {
            var response = new BaseResponse<MODELQuyetDinhDaoTaoBoiDuong>();
            try
            {
                var checkExist = _unitOfWork.GetRepository<NV_QUYETDINHDAOTAOBOIDUONG>()
                    .Find(x => !x.IsDeleted && x.SoQuyetDinh == request.SoQuyetDinh);
                if (checkExist != null)
                {
                    throw new Exception("Số quyết định đã tồn tại trong hệ thống");
                }
                if (request.listNhanSuId == null || !request.listNhanSuId.Any())
                {
                    throw new Exception("Vui lòng chọn nhân sự quyết định đào tạo bồi dưỡng");
                }
                if (request.TuNgay.HasValue && request.DenNgay.HasValue && request.TuNgay > request.DenNgay)
                {
                    throw new Exception("Từ ngày không được lớn hơn đến ngày");
                }

                var userName = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                var add = _mapper.Map<NV_QUYETDINHDAOTAOBOIDUONG>(request);
                add.Id = request.Id == Guid.Empty ? Guid.NewGuid() : request.Id;
                add.NguoiTao = userName;
                add.NgayTao = DateTime.Now;
                add.NguoiSua = userName;
                add.NgaySua = DateTime.Now;
                add.IsActived = true;
                add.IsDeleted = false;
                _unitOfWork.GetRepository<NV_QUYETDINHDAOTAOBOIDUONG>().Add(add);

                // Thêm danh sách nhân sự tham gia
                foreach (var nsId in request.listNhanSuId)
                {
                    var daoTaoBoiDuongNhanSu = new QUYETDINHDAOTAOBOIDUONG_NHANSU
                    {
                        Id = Guid.NewGuid(),
                        QuyetDinhId = add.Id,
                        NhanSuId = nsId,
                        NgayTao = DateTime.Now,
                        NguoiTao = userName,
                        NgaySua = DateTime.Now,
                        NguoiSua = userName,
                        IsDeleted = false
                    };
                    _unitOfWork.GetRepository<QUYETDINHDAOTAOBOIDUONG_NHANSU>().Add(daoTaoBoiDuongNhanSu);
                }

                _unitOfWork.Commit();
                response.Data = _mapper.Map<MODELQuyetDinhDaoTaoBoiDuong>(add);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        // UPDATE
        public BaseResponse<MODELQuyetDinhDaoTaoBoiDuong> Update(POSTQuyetDinhDaoTaoBoiDuongRequest request)
        {
            var response = new BaseResponse<MODELQuyetDinhDaoTaoBoiDuong>();
            try
            {
                var checkExist = _unitOfWork.GetRepository<NV_QUYETDINHDAOTAOBOIDUONG>()
                    .Find(x => !x.IsDeleted && x.SoQuyetDinh == request.SoQuyetDinh && x.Id != request.Id);
                if (checkExist != null)
                {
                    throw new Exception("Số quyết định đã tồn tại trong hệ thống");
                }

                var update = _unitOfWork.GetRepository<NV_QUYETDINHDAOTAOBOIDUONG>().Find(x => x.Id == request.Id && !x.IsDeleted);
                if (update == null)
                {
                    throw new Exception("Không tìm thấy dữ liệu");
                }
                if (request.listNhanSuId == null || !request.listNhanSuId.Any())
                {
                    throw new Exception("Vui lòng chọn nhân sự đào tạo bồi dưỡng");
                }
                if (request.TuNgay.HasValue && request.DenNgay.HasValue && request.TuNgay > request.DenNgay)
                {
                    throw new Exception("Từ ngày không được lớn hơn đến ngày");
                }

                var userName = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                _mapper.Map(request, update);
                update.NguoiSua = userName;
                update.NgaySua = DateTime.Now;
                _unitOfWork.GetRepository<NV_QUYETDINHDAOTAOBOIDUONG>().Update(update);

                // Cập nhật danh sách nhân sự
                var listCurrent = _unitOfWork.GetRepository<QUYETDINHDAOTAOBOIDUONG_NHANSU>()
                    .GetAll(x => x.QuyetDinhId == update.Id && !x.IsDeleted).ToList();

                var listCanXoa = listCurrent.Where(x => !request.listNhanSuId.Contains(x.NhanSuId)).ToList();
                foreach (var item in listCanXoa)
                {
                    item.IsDeleted = true;
                    item.NgayXoa = DateTime.Now;
                    item.NguoiXoa = userName;
                    _unitOfWork.GetRepository<QUYETDINHDAOTAOBOIDUONG_NHANSU>().Update(item);
                }

                var daCoIds = listCurrent.Select(x => x.NhanSuId).ToHashSet();
                var canThem = request.listNhanSuId.Where(x => !daCoIds.Contains(x)).ToList();
                foreach (var nhanSuId in canThem)
                {
                    var newEntity = new QUYETDINHDAOTAOBOIDUONG_NHANSU
                    {
                        Id = Guid.NewGuid(),
                        QuyetDinhId = update.Id,
                        NhanSuId = nhanSuId,
                        NgayTao = DateTime.Now,
                        NguoiTao = userName,
                        NgaySua = DateTime.Now,
                        NguoiSua = userName,
                        IsDeleted = false
                    };
                    _unitOfWork.GetRepository<QUYETDINHDAOTAOBOIDUONG_NHANSU>().Add(newEntity);
                }

                _unitOfWork.Commit();
                response.Data = _mapper.Map<MODELQuyetDinhDaoTaoBoiDuong>(update);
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
                var userName = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                foreach (var id in request.Ids)
                {
                    var data = _unitOfWork.GetRepository<NV_QUYETDINHDAOTAOBOIDUONG>().Find(x => x.Id == id && !x.IsDeleted);
                    if (data != null)
                    {
                        data.IsDeleted = true;
                        data.NgayXoa = DateTime.Now;
                        data.NguoiXoa = userName;
                        _unitOfWork.GetRepository<NV_QUYETDINHDAOTAOBOIDUONG>().Update(data);

                        var listNhanSu = _unitOfWork.GetRepository<QUYETDINHDAOTAOBOIDUONG_NHANSU>()
                            .GetAll(x => x.QuyetDinhId == id && !x.IsDeleted).ToList();
                        foreach (var ns in listNhanSu)
                        {
                            ns.IsDeleted = true;
                            ns.NgayXoa = DateTime.Now;
                            ns.NguoiXoa = userName;
                            _unitOfWork.GetRepository<QUYETDINHDAOTAOBOIDUONG_NHANSU>().Update(ns);
                        }
                    }
                }
                _unitOfWork.Commit();
                response.Data = "Xóa thành công";
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        // GET LIST LOP DAO TAO (FOR AUTOCOMPLETE)
        public BaseResponse<List<MODELCombobox>> GetListLopDaoTao(GetAllRequest request)
        {
            var response = new BaseResponse<List<MODELCombobox>>();
            try
            {
                var result = _unitOfWork.GetRepository<NV_QUYETDINHDAOTAOBOIDUONG>()
                    .GetAll(x => !x.IsDeleted && !string.IsNullOrEmpty(x.LopDaoTao))
                    .Select(x => x.LopDaoTao!)
                    .Distinct()
                    .Select(x => new MODELCombobox
                    {
                        Text = x,
                        Value = x
                    })
                    .OrderBy(x => x.Text)
                    .ToList();
                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        // GET LIST NHAN SU CHO POPUP QUYET DINH
        public BaseResponse<GetListPagingResponse> GetListNhanSuForDaoTao(GetListNhanSuForDaoTaoRequest request)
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
                    new SqlParameter("@iQuyetDinhDaoTaoBoiDuongId", request.QuyetDinhDaoTaoBoiDuongId.HasValue ? (object)request.QuyetDinhDaoTaoBoiDuongId.Value : DBNull.Value),
                    new SqlParameter("@iDonViId", request.DonViId.HasValue ? (object)request.DonViId.Value : DBNull.Value),
                    new SqlParameter("@iChucDanhId", request.ChucDanhId.HasValue ? (object)request.ChucDanhId.Value : DBNull.Value),
                    new SqlParameter("@iPhongBanId", request.PhongBanId.HasValue ? (object)request.PhongBanId.Value : DBNull.Value),
                    new SqlParameter("@iThoiVu", request.IsThoiVu.HasValue ? (object)request.IsThoiVu.Value : DBNull.Value),
                    new SqlParameter("@iDangVien", request.IsDangVien.HasValue ? (object)request.IsDangVien.Value : DBNull.Value),
                    new SqlParameter("@iTextSearch", (object)(request.TextSearch ?? string.Empty)),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELNhanSuForDaoTao>().ExcuteStoredProcedure("sp_NHANSU_FOR_QUYETDINH_DAOTAOBOIDUONG_GetListPaging", parameters).ToList();
                GetListPagingResponse responseData = new GetListPagingResponse();
                responseData.PageIndex = request.PageIndex;
                responseData.Data = result;
                responseData.TotalRow = Convert.ToInt32(iTotalRow.Value);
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
