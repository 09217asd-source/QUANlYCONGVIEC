using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.QUANLYNHANSU.PCXANGXE.Dtos;
using MODELS.QUANLYNHANSU.PCXANGXE.Requests;
using System;
using System.Collections.Generic;
using System.Data;
using System.Linq;

namespace REPONSITORY.QUANLYNHANSU.PCXANGXE
{
    [RegisterClassAsTransient]
    public class PCXANGXEService : IPCXANGXEService
    {
        private readonly IUnitOfWork _unitOfWork;
        private readonly IMapper _mapper;
        private readonly IHttpContextAccessor _contextAccessor;

        public PCXANGXEService(
            IHttpContextAccessor contextAccessor,
            IUnitOfWork unitOfWork,
            IMapper mapper)
        {
            _contextAccessor = contextAccessor;
            _unitOfWork = unitOfWork;
            _mapper = mapper;
        }

        // GET LIST PAGING
        public BaseResponse<GetListPagingResponse> GetList(GetListPhuCapXangXeRequest request)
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

                var result = _unitOfWork.GetRepository<MODELPhuCapXangXe>()
                    .ExcuteStoredProcedure("sp_NHANSU_PHUCAP_XANGXE_GetListPaging", parameters)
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
        public BaseResponse<MODELPhuCapXangXe> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELPhuCapXangXe>();
            try
            {
                var data = _unitOfWork.GetRepository<NHANSU_PHUCAP_XANGXE>()
                    .Find(x => x.Id == request.Id && !x.IsDeleted);

                if (data == null)
                {
                    throw new Exception("Không tìm thấy thông tin cấu hình phụ cấp xăng xe");
                }

                var model = _mapper.Map<MODELPhuCapXangXe>(data);

                var chiTiets = _unitOfWork.GetRepository<NHANSU_PHUCAP_XANGXE_CHITIET>()
                    .GetAll(x => x.PhuCapId == request.Id && !x.IsDeleted)
                    .OrderByDescending(x => x.PhuCap)
                    .ToList();

                var chucDanhDict = LayMapTenChucDanh();
                var detailModels = new List<MODELPhuCapXangXeChiTiet>();

                foreach (var ct in chiTiets)
                {
                    var item = _mapper.Map<MODELPhuCapXangXeChiTiet>(ct);
                    item.ChucDanhIds = TachDanhSachChucDanhId(ct.ChucDanhId);
                    item.TenChucDanh = LayTenChucDanhHienThi(item.ChucDanhIds, chucDanhDict);
                    detailModels.Add(item);
                }

                model.ChiTiets = detailModels;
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
        public BaseResponse<PostPhuCapXangXeRequest> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<PostPhuCapXangXeRequest>();
            try
            {
                var result = new PostPhuCapXangXeRequest();
                var data = request.Id != Guid.Empty
                    ? _unitOfWork.GetRepository<NHANSU_PHUCAP_XANGXE>().Find(x => x.Id == request.Id && !x.IsDeleted)
                    : null;

                if (data == null)
                {
                    result.Id = Guid.NewGuid();
                    result.NgayApDung = DateTime.Today;
                    result.IsActived = true;
                    result.IsEdit = false;
                    result.ChiTiets = new List<PostPhuCapXangXeChiTietRequest>();
                }
                else
                {
                    result = _mapper.Map<PostPhuCapXangXeRequest>(data);
                    result.IsEdit = true;

                    var chiTiets = _unitOfWork.GetRepository<NHANSU_PHUCAP_XANGXE_CHITIET>()
                        .GetAll(x => x.PhuCapId == data.Id && !x.IsDeleted)
                        .OrderByDescending(x => x.PhuCap)
                        .ToList();

                    var chucDanhDict = LayMapTenChucDanh();
                    var detailRequests = new List<PostPhuCapXangXeChiTietRequest>();

                    foreach (var ct in chiTiets)
                    {
                        var req = _mapper.Map<PostPhuCapXangXeChiTietRequest>(ct);
                        req.ChucDanhIds = TachDanhSachChucDanhId(ct.ChucDanhId);
                        req.TenChucDanh = LayTenChucDanhHienThi(req.ChucDanhIds, chucDanhDict);
                        detailRequests.Add(req);
                    }

                    result.ChiTiets = detailRequests;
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
        public BaseResponse<MODELPhuCapXangXe> Insert(PostPhuCapXangXeRequest request)
        {
            var response = new BaseResponse<MODELPhuCapXangXe>();
            try
            {
                var checkExit = _unitOfWork.GetRepository<NHANSU_PHUCAP_XANGXE>().GetAll(x => x.NgayApDung == request.NgayApDung && !x.IsDeleted);
                if (checkExit.Any())
                {
                    throw new Exception("Ngày áp dụng đã tồn tại trong hệ thống");
                }

                KiemTraTrungChucDanh(request.ChiTiets);

                var add = _mapper.Map<NHANSU_PHUCAP_XANGXE>(request);
                add.Id = request.Id != Guid.Empty ? request.Id : Guid.NewGuid();
                add.MoTa = request.MoTa ?? string.Empty;
                add.NgayTao = DateTime.Now;
                add.NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name ?? string.Empty;
                add.NgaySua = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? string.Empty;
                add.IsDeleted = false;
                add.IsActived = request.IsActived;

                _unitOfWork.GetRepository<NHANSU_PHUCAP_XANGXE>().Add(add);

                if (request.ChiTiets != null && request.ChiTiets.Any())
                {
                    foreach (var ct in request.ChiTiets.Where(x => !x.IsDeleted))
                    {
                        var chucDanhIdChuoi = ChuanHoaChuoiChucDanh(ct);
                        var addCt = new NHANSU_PHUCAP_XANGXE_CHITIET
                        {
                            Id = ct.Id != Guid.Empty ? ct.Id : Guid.NewGuid(),
                            PhuCapId = add.Id,
                            ChucDanhId = chucDanhIdChuoi,
                            PhuCap = ct.PhuCap,
                            NgayTao = DateTime.Now,
                            NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name ?? string.Empty,
                            NgaySua = DateTime.Now,
                            NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? string.Empty,
                            IsDeleted = false
                        };
                        _unitOfWork.GetRepository<NHANSU_PHUCAP_XANGXE_CHITIET>().Add(addCt);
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
        public BaseResponse<MODELPhuCapXangXe> Update(PostPhuCapXangXeRequest request)
        {
            var response = new BaseResponse<MODELPhuCapXangXe>();
            try
            {
                var checkExit = _unitOfWork.GetRepository<NHANSU_PHUCAP_XANGXE>().GetAll(x => x.NgayApDung == request.NgayApDung && x.Id != request.Id && !x.IsDeleted);
                if (checkExit.Any())
                {
                    throw new Exception("Ngày áp dụng đã tồn tại trong hệ thống");
                }

                KiemTraTrungChucDanh(request.ChiTiets);

                var update = _unitOfWork.GetRepository<NHANSU_PHUCAP_XANGXE>()
                    .Find(x => x.Id == request.Id && !x.IsDeleted);

                if (update == null)
                {
                    throw new Exception("Không tìm thấy dữ liệu cấu hình phụ cấp xăng xe");
                }

                update.NgayApDung = request.NgayApDung;
                update.MoTa = request.MoTa ?? string.Empty;
                update.IsActived = request.IsActived;
                update.NgaySua = DateTime.Now;
                update.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? string.Empty;

                _unitOfWork.GetRepository<NHANSU_PHUCAP_XANGXE>().Update(update);

                // SYNC CHI TIET
                var existingDetails = _unitOfWork.GetRepository<NHANSU_PHUCAP_XANGXE_CHITIET>()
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
                        _unitOfWork.GetRepository<NHANSU_PHUCAP_XANGXE_CHITIET>().Update(exItem);
                    }

                    // Insert or update sent items
                    foreach (var ct in request.ChiTiets)
                    {
                        var chucDanhIdChuoi = ChuanHoaChuoiChucDanh(ct);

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
                                    existingCt.ChucDanhId = chucDanhIdChuoi;
                                    existingCt.PhuCap = ct.PhuCap;
                                    existingCt.NgaySua = DateTime.Now;
                                    existingCt.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? string.Empty;
                                }
                                _unitOfWork.GetRepository<NHANSU_PHUCAP_XANGXE_CHITIET>().Update(existingCt);
                                continue;
                            }
                        }

                        // Add new
                        if (!ct.IsDeleted)
                        {
                            var addCt = new NHANSU_PHUCAP_XANGXE_CHITIET
                            {
                                Id = ct.Id != Guid.Empty ? ct.Id : Guid.NewGuid(),
                                PhuCapId = update.Id,
                                ChucDanhId = chucDanhIdChuoi,
                                PhuCap = ct.PhuCap,
                                NgayTao = DateTime.Now,
                                NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name ?? string.Empty,
                                NgaySua = DateTime.Now,
                                NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? string.Empty,
                                IsDeleted = false
                            };
                            _unitOfWork.GetRepository<NHANSU_PHUCAP_XANGXE_CHITIET>().Add(addCt);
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
                    var item = _unitOfWork.GetRepository<NHANSU_PHUCAP_XANGXE>().Find(x => x.Id == id && !x.IsDeleted);
                    if (item != null)
                    {
                        item.IsDeleted = true;
                        item.NgayXoa = DateTime.Now;
                        item.NguoiXoa = _contextAccessor.HttpContext?.User?.Identity?.Name;
                        _unitOfWork.GetRepository<NHANSU_PHUCAP_XANGXE>().Update(item);

                        var chiTiets = _unitOfWork.GetRepository<NHANSU_PHUCAP_XANGXE_CHITIET>()
                            .GetAll(x => x.PhuCapId == id && !x.IsDeleted)
                            .ToList();

                        foreach (var ct in chiTiets)
                        {
                            ct.IsDeleted = true;
                            ct.NgayXoa = DateTime.Now;
                            ct.NguoiXoa = _contextAccessor.HttpContext?.User?.Identity?.Name;
                            _unitOfWork.GetRepository<NHANSU_PHUCAP_XANGXE_CHITIET>().Update(ct);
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

        // HELPER FUNCTIONS
        private static string ChuanHoaChuoiChucDanh(PostPhuCapXangXeChiTietRequest ct)
        {
            if (ct.ChucDanhIds != null && ct.ChucDanhIds.Any())
            {
                return string.Join(",", ct.ChucDanhIds.Where(x => !string.IsNullOrWhiteSpace(x)).Select(x => x.Trim()));
            }
            return ct.ChucDanhId?.Trim() ?? string.Empty;
        }

        private static List<string> TachDanhSachChucDanhId(string? chucDanhId)
        {
            if (string.IsNullOrWhiteSpace(chucDanhId))
            {
                return new List<string>();
            }
            return chucDanhId.Split(',', StringSplitOptions.RemoveEmptyEntries)
                .Select(x => x.Trim())
                .ToList();
        }

        private Dictionary<string, string> LayMapTenChucDanh()
        {
            try
            {
                return _unitOfWork.GetRepository<DM_CHUCDANH>()
                    .GetAll(x => !x.IsDeleted)
                    .ToDictionary(x => x.Id.ToString().ToLower(), x => x.TenGoi);
            }
            catch
            {
                return new Dictionary<string, string>();
            }
        }

        private static string LayTenChucDanhHienThi(List<string> chucDanhIds, Dictionary<string, string> chucDanhDict)
        {
            if (chucDanhIds == null || !chucDanhIds.Any())
            {
                return string.Empty;
            }
            var names = chucDanhIds
                .Select(id => chucDanhDict.TryGetValue(id.ToLower(), out var name) ? name : id)
                .ToList();
            return string.Join(", ", names);
        }

        private void KiemTraTrungChucDanh(List<PostPhuCapXangXeChiTietRequest>? chiTiets)
        {
            if (chiTiets == null || !chiTiets.Any()) return;

            var activeItems = chiTiets.Where(x => !x.IsDeleted).ToList();
            var allChucDanhIds = new List<string>();

            foreach (var item in activeItems)
            {
                var ids = (item.ChucDanhIds != null && item.ChucDanhIds.Any())
                    ? item.ChucDanhIds
                    : TachDanhSachChucDanhId(item.ChucDanhId);

                allChucDanhIds.AddRange(ids.Where(x => !string.IsNullOrWhiteSpace(x)).Select(x => x.Trim().ToLower()));
            }

            var duplicateIds = allChucDanhIds
                .GroupBy(x => x)
                .Where(g => g.Count() > 1)
                .Select(g => g.Key)
                .ToList();

            if (duplicateIds.Any())
            {
                var chucDanhDict = LayMapTenChucDanh();
                var duplicateNames = duplicateIds
                    .Select(id => chucDanhDict.TryGetValue(id, out var name) ? name : id)
                    .ToList();

                throw new Exception($"Chức danh [{string.Join(", ", duplicateNames)}] bị trùng lặp trong danh sách chi tiết");
            }
        }
    }
}
