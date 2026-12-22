using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.QUANLYNHANSU.PCCOMTRUA.Dtos;
using MODELS.QUANLYNHANSU.PCCOMTRUA.Requests;
using System;
using System.Collections.Generic;
using System.Data;
using System.Linq;

namespace REPONSITORY.QUANLYNHANSU.PCCOMTRUA
{
    [RegisterClassAsTransient]
    public class PCCOMTRUAService : IPCCOMTRUAService
    {
        private readonly IUnitOfWork _unitOfWork;
        private readonly IMapper _mapper;
        private readonly IHttpContextAccessor _contextAccessor;

        public PCCOMTRUAService(
            IHttpContextAccessor contextAccessor,
            IUnitOfWork unitOfWork,
            IMapper mapper)
        {
            _contextAccessor = contextAccessor;
            _unitOfWork = unitOfWork;
            _mapper = mapper;
        }

        // GET LIST PAGING
        public BaseResponse<GetListPagingResponse> GetList(GetListPhuCapComTruaRequest request)
        {
            var response = new BaseResponse<GetListPagingResponse>();
            try
            {
                SqlParameter oTotalRow = new SqlParameter
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = SqlDbType.BigInt,
                    Direction = ParameterDirection.Output
                };

                var parameters = new[]
                {
                    new SqlParameter("@iTextSearch", (object?)request.TextSearch ?? DBNull.Value),
                    new SqlParameter("@iTuNgay", request.TuNgay.HasValue ? (object)request.TuNgay.Value : DBNull.Value),
                    new SqlParameter("@iDenNgay", request.DenNgay.HasValue ? (object)request.DenNgay.Value : DBNull.Value),
                    new SqlParameter("@iIsActived", request.IsActived.HasValue ? (object)request.IsActived.Value : DBNull.Value),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    oTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELPhuCapComTrua>()
                    .ExcuteStoredProcedure("sp_NHANSU_PHUCAP_COMTRUA_GetListPaging", parameters)
                    .ToList();

                response.Data = new GetListPagingResponse
                {
                    PageIndex = request.PageIndex,
                    Data = result,
                    TotalRow = Convert.ToInt32(oTotalRow.Value)
                };
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        // GET BY ID
        public BaseResponse<MODELPhuCapComTrua> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELPhuCapComTrua>();
            try
            {
                var data = _unitOfWork.GetRepository<NHANSU_PHUCAP_COMTRUA>()
                    .Find(x => x.Id == request.Id && !x.IsDeleted);

                if (data == null)
                {
                    throw new Exception("Không tìm thấy thông tin cấu hình phụ cấp cơm trưa");
                }

                var model = _mapper.Map<MODELPhuCapComTrua>(data);

                var chiTiets = _unitOfWork.GetRepository<NHANSU_PHUCAP_COMTRUA_CHITIET>()
                    .GetAll(x => x.PhuCapId == request.Id && !x.IsDeleted)
                    .OrderBy(x => x.Nam)
                    .ToList();

                model.ChiTiets = _mapper.Map<List<MODELPhuCapComTruaChiTiet>>(chiTiets);
                response.Data = model;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        // GET BY POST (FOR INSERT/UPDATE FORM)
        public BaseResponse<PostPhuCapComTruaRequest> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<PostPhuCapComTruaRequest>();
            try
            {
                var result = new PostPhuCapComTruaRequest();
                var data = request.Id != Guid.Empty
                    ? _unitOfWork.GetRepository<NHANSU_PHUCAP_COMTRUA>().Find(x => x.Id == request.Id && !x.IsDeleted)
                    : null;

                if (data == null)
                {
                    result.Id = Guid.NewGuid();
                    result.NgayApDung = DateTime.Today;
                    result.IsActived = true;
                    result.IsEdit = false;
                    result.ChiTiets = new List<PostPhuCapComTruaChiTietRequest>();
                }
                else
                {
                    result = _mapper.Map<PostPhuCapComTruaRequest>(data);
                    result.IsEdit = true;

                    var chiTiets = _unitOfWork.GetRepository<NHANSU_PHUCAP_COMTRUA_CHITIET>()
                        .GetAll(x => x.PhuCapId == data.Id && !x.IsDeleted)
                        .OrderBy(x => x.Nam)
                        .ToList();

                    result.ChiTiets = _mapper.Map<List<PostPhuCapComTruaChiTietRequest>>(chiTiets);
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
        public BaseResponse<MODELPhuCapComTrua> Insert(PostPhuCapComTruaRequest request)
        {
            var response = new BaseResponse<MODELPhuCapComTrua>();
            try
            {
                var checkExit = _unitOfWork.GetRepository<NHANSU_PHUCAP_COMTRUA>().GetAll(x => x.NgayApDung == request.NgayApDung && !x.IsDeleted);
                if (checkExit.Any())
                {
                    throw new Exception("Ngày áp dụng đã tồn tại trong hệ thống");
                }

                KiemTraTrungThamNien(request.ChiTiets);

                var add = _mapper.Map<NHANSU_PHUCAP_COMTRUA>(request);
                add.Id = request.Id != Guid.Empty ? request.Id : Guid.NewGuid();
                add.MoTa = request.MoTa ?? string.Empty;
                add.NgayTao = DateTime.Now;
                add.NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name;
                add.NgaySua = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name;
                add.IsDeleted = false;
                add.IsActived = request.IsActived;

                _unitOfWork.GetRepository<NHANSU_PHUCAP_COMTRUA>().Add(add);

                if (request.ChiTiets != null && request.ChiTiets.Any())
                {
                    foreach (var ct in request.ChiTiets)
                    {
                        var addCt = new NHANSU_PHUCAP_COMTRUA_CHITIET
                        {
                            Id = ct.Id != Guid.Empty ? ct.Id : Guid.NewGuid(),
                            PhuCapId = add.Id,
                            Nam = ct.Nam,
                            PhuCap = ct.PhuCap,
                            NgayTao = DateTime.Now,
                            NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name,
                            NgaySua = DateTime.Now,
                            NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name,
                            IsDeleted = false
                        };
                        _unitOfWork.GetRepository<NHANSU_PHUCAP_COMTRUA_CHITIET>().Add(addCt);
                    }
                }

                _unitOfWork.Commit();

                return GetById(new GetByIdRequest { Id = add.Id });
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        // UPDATE
        public BaseResponse<MODELPhuCapComTrua> Update(PostPhuCapComTruaRequest request)
        {
            var response = new BaseResponse<MODELPhuCapComTrua>();
            try
            {
                var checkExit = _unitOfWork.GetRepository<NHANSU_PHUCAP_COMTRUA>().GetAll(x => x.NgayApDung == request.NgayApDung && x.Id != request.Id && !x.IsDeleted);
                if (checkExit.Any())
                {
                    throw new Exception("Ngày áp dụng đã tồn tại trong hệ thống");
                }

                KiemTraTrungThamNien(request.ChiTiets);

                var update = _unitOfWork.GetRepository<NHANSU_PHUCAP_COMTRUA>()
                    .Find(x => x.Id == request.Id && !x.IsDeleted);

                if (update == null)
                {
                    throw new Exception("Không tìm thấy dữ liệu cấu hình phụ cấp cơm trưa");
                }

                update.NgayApDung = request.NgayApDung;
                update.MoTa = request.MoTa ?? string.Empty;
                update.IsActived = request.IsActived;
                update.NgaySua = DateTime.Now;
                update.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name;

                _unitOfWork.GetRepository<NHANSU_PHUCAP_COMTRUA>().Update(update);

                // SYNC CHI TIET
                var existingDetails = _unitOfWork.GetRepository<NHANSU_PHUCAP_COMTRUA_CHITIET>()
                    .GetAll(x => x.PhuCapId == update.Id && !x.IsDeleted)
                    .ToList();

                if (request.ChiTiets != null)
                {
                    var sentIds = request.ChiTiets.Where(x => x.Id != Guid.Empty).Select(x => x.Id).ToList();

                    // Soft delete items not in sent list
                    foreach (var exItem in existingDetails.Where(x => !sentIds.Contains(x.Id)))
                    {
                        exItem.IsDeleted = true;
                        exItem.NgayXoa = DateTime.Now;
                        exItem.NguoiXoa = _contextAccessor.HttpContext?.User?.Identity?.Name;
                        _unitOfWork.GetRepository<NHANSU_PHUCAP_COMTRUA_CHITIET>().Update(exItem);
                    }

                    // Insert or update sent items
                    foreach (var ct in request.ChiTiets)
                    {
                        if (ct.Id != Guid.Empty)
                        {
                            var existingCt = existingDetails.FirstOrDefault(x => x.Id == ct.Id);
                            if (existingCt != null)
                            {
                                if (ct.IsDeleted)
                                {
                                    existingCt.IsDeleted = true;
                                    existingCt.NgayXoa = DateTime.Now;
                                    existingCt.NguoiXoa = _contextAccessor.HttpContext?.User?.Identity?.Name;
                                }
                                else
                                {
                                    existingCt.Nam = ct.Nam;
                                    existingCt.PhuCap = ct.PhuCap;
                                    existingCt.NgaySua = DateTime.Now;
                                    existingCt.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name;
                                }
                                _unitOfWork.GetRepository<NHANSU_PHUCAP_COMTRUA_CHITIET>().Update(existingCt);
                                continue;
                            }
                        }

                        // Add new
                        if (!ct.IsDeleted)
                        {
                            var addCt = new NHANSU_PHUCAP_COMTRUA_CHITIET
                            {
                                Id = ct.Id != Guid.Empty ? ct.Id : Guid.NewGuid(),
                                PhuCapId = update.Id,
                                Nam = ct.Nam,
                                PhuCap = ct.PhuCap,
                                NgayTao = DateTime.Now,
                                NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name,
                                NgaySua = DateTime.Now,
                                NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name,
                                IsDeleted = false
                            };
                            _unitOfWork.GetRepository<NHANSU_PHUCAP_COMTRUA_CHITIET>().Add(addCt);
                        }
                    }
                }

                _unitOfWork.Commit();

                return GetById(new GetByIdRequest { Id = update.Id });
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
                    var item = _unitOfWork.GetRepository<NHANSU_PHUCAP_COMTRUA>().Find(x => x.Id == id && !x.IsDeleted);
                    if (item != null)
                    {
                        item.IsDeleted = true;
                        item.NgayXoa = DateTime.Now;
                        item.NguoiXoa = _contextAccessor.HttpContext?.User?.Identity?.Name;
                        _unitOfWork.GetRepository<NHANSU_PHUCAP_COMTRUA>().Update(item);

                        var chiTiets = _unitOfWork.GetRepository<NHANSU_PHUCAP_COMTRUA_CHITIET>()
                            .GetAll(x => x.PhuCapId == id && !x.IsDeleted)
                            .ToList();

                        foreach (var ct in chiTiets)
                        {
                            ct.IsDeleted = true;
                            ct.NgayXoa = DateTime.Now;
                            ct.NguoiXoa = _contextAccessor.HttpContext?.User?.Identity?.Name;
                            _unitOfWork.GetRepository<NHANSU_PHUCAP_COMTRUA_CHITIET>().Update(ct);
                        }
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

        private static void KiemTraTrungThamNien(List<PostPhuCapComTruaChiTietRequest>? chiTiets)
        {
            if (chiTiets == null || !chiTiets.Any()) return;

            var activeItems = chiTiets.Where(x => !x.IsDeleted).ToList();
            var duplicateNams = activeItems
                .GroupBy(x => x.Nam)
                .Where(g => g.Count() > 1)
                .Select(g => g.Key)
                .ToList();

            if (duplicateNams.Any())
            {
                throw new Exception($"Thâm niên {string.Join(", ", duplicateNams)} năm bị trùng lặp trong danh sách chi tiết");
            }
        }
    }
}
