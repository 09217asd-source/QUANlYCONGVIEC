using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.QUANLYNHANSU.PCKHAC.Dtos;
using MODELS.QUANLYNHANSU.PCKHAC.Requests;
using System;
using System.Collections.Generic;
using System.Data;
using System.Linq;

namespace REPONSITORY.QUANLYNHANSU.PCKHAC
{
    [RegisterClassAsTransient]
    public class PCKHACService : IPCKHACService
    {
        private readonly IUnitOfWork _unitOfWork;
        private readonly IMapper _mapper;
        private readonly IHttpContextAccessor _contextAccessor;

        public PCKHACService(
            IHttpContextAccessor contextAccessor,
            IUnitOfWork unitOfWork,
            IMapper mapper)
        {
            _contextAccessor = contextAccessor;
            _unitOfWork = unitOfWork;
            _mapper = mapper;
        }

        // GET LIST PAGING
        public BaseResponse<GetListPagingResponse> GetList(GetListPhuCapKhacRequest request)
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
                    new SqlParameter("@iLoaiPhuCapId", request.LoaiPhuCapId.HasValue ? (object)request.LoaiPhuCapId.Value : DBNull.Value),
                    new SqlParameter("@iIsDinhKy", request.IsDinhKy.HasValue ? (object)request.IsDinhKy.Value : DBNull.Value),
                    new SqlParameter("@iTuNgay", request.TuNgay.HasValue ? (object)request.TuNgay.Value : DBNull.Value),
                    new SqlParameter("@iDenNgay", request.DenNgay.HasValue ? (object)request.DenNgay.Value : DBNull.Value),
                    new SqlParameter("@iIsActived", request.IsActived.HasValue ? (object)request.IsActived.Value : DBNull.Value),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    oTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELPhuCapKhac>()
                    .ExcuteStoredProcedure("sp_NHANSU_PHUCAP_KHAC_GetListPaging", parameters)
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
        public BaseResponse<MODELPhuCapKhac> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELPhuCapKhac>();
            try
            {
                var data = _unitOfWork.GetRepository<NHANSU_PHUCAP_KHAC>()
                    .Find(x => x.Id == request.Id && !x.IsDeleted);

                if (data == null)
                {
                    throw new Exception("Không tìm thấy thông tin phụ cấp khác");
                }

                var model = _mapper.Map<MODELPhuCapKhac>(data);
                model.ChiTiets = LayDanhSachChiTiet(data.Id);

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
        public BaseResponse<PostPhuCapKhacRequest> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<PostPhuCapKhacRequest>();
            try
            {
                var result = new PostPhuCapKhacRequest();
                var data = request.Id != Guid.Empty
                    ? _unitOfWork.GetRepository<NHANSU_PHUCAP_KHAC>().Find(x => x.Id == request.Id && !x.IsDeleted)
                    : null;

                if (data == null)
                {
                    result.Id = Guid.NewGuid();
                    result.LoaiPhuCapId = Guid.Empty;
                    result.NoiDung = string.Empty;
                    result.IsDinhKy = 0;
                    result.NgayThucHien = DateTime.Today;
                    result.IsActived = true;
                    result.IsEdit = false;
                    result.ChiTiets = new List<PostPhuCapKhacChiTietRequest>();
                }
                else
                {
                    result = _mapper.Map<PostPhuCapKhacRequest>(data);
                    result.IsEdit = true;

                    var chiTiets = LayDanhSachChiTiet(data.Id);
                    result.ChiTiets = _mapper.Map<List<PostPhuCapKhacChiTietRequest>>(chiTiets);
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
        public BaseResponse<MODELPhuCapKhac> Insert(PostPhuCapKhacRequest request)
        {
            var response = new BaseResponse<MODELPhuCapKhac>();
            try
            {
                if (string.IsNullOrWhiteSpace(request.NoiDung))
                {
                    throw new Exception("Nội dung phụ cấp không được để trống");
                }

                if (request.IsDinhKy == 1)
                {
                    if (!request.TuNgay.HasValue)
                    {
                        throw new Exception("Vui lòng chọn thời gian bắt đầu (Từ ngày/tháng)");
                    }
                    if (request.DenNgay.HasValue && request.DenNgay.Value < request.TuNgay.Value)
                    {
                        throw new Exception("Thời gian kết thúc phải lớn hơn hoặc bằng thời gian bắt đầu");
                    }
                    request.NgayThucHien = null;
                }
                else
                {
                    if (!request.NgayThucHien.HasValue)
                    {
                        throw new Exception("Vui lòng chọn ngày thực hiện / chi trả");
                    }
                    request.TuNgay = null;
                    request.DenNgay = null;
                }

                var userName = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                var add = _mapper.Map<NHANSU_PHUCAP_KHAC>(request);
                add.Id = request.Id != Guid.Empty ? request.Id : Guid.NewGuid();
                add.NgayTao = DateTime.Now;
                add.NguoiTao = userName;
                add.NgaySua = DateTime.Now;
                add.NguoiSua = userName;
                add.IsDeleted = false;
                add.IsActived = request.IsActived;

                // Tính toán chi tiết & tổng thành tiền
                double tongThanhTien = 0;
                if (request.ChiTiets != null && request.ChiTiets.Any())
                {
                    foreach (var ct in request.ChiTiets.Where(x => !x.IsDeleted))
                    {
                        if (ct.NhanSuId == Guid.Empty && ct.ClientNhanSu != null && Guid.TryParse(ct.ClientNhanSu.Value, out var parsedId))
                        {
                            ct.NhanSuId = parsedId;
                        }

                        if (ct.NhanSuId == Guid.Empty) continue;

                        TinhToanTienChiTiet(ct);
                        tongThanhTien += ct.ThanhTienSauThue;

                        var addCt = _mapper.Map<NHANSU_PHUCAP_KHAC_CHITIET>(ct);
                        addCt.Id = ct.Id != Guid.Empty ? ct.Id : Guid.NewGuid();
                        addCt.PhuCapKhacId = add.Id;
                        addCt.GhiChu = !string.IsNullOrWhiteSpace(ct.ChiTietGhiChu) ? ct.ChiTietGhiChu : ct.GhiChu;
                        addCt.NgayTao = DateTime.Now;
                        addCt.NguoiTao = userName;
                        addCt.NgaySua = DateTime.Now;
                        addCt.NguoiSua = userName;
                        addCt.IsDeleted = false;

                        _unitOfWork.GetRepository<NHANSU_PHUCAP_KHAC_CHITIET>().Add(addCt);
                    }
                }

                add.ThanhTien = tongThanhTien;
                _unitOfWork.GetRepository<NHANSU_PHUCAP_KHAC>().Add(add);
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
        public BaseResponse<MODELPhuCapKhac> Update(PostPhuCapKhacRequest request)
        {
            var response = new BaseResponse<MODELPhuCapKhac>();
            try
            {
                if (string.IsNullOrWhiteSpace(request.NoiDung))
                {
                    throw new Exception("Nội dung phụ cấp không được để trống");
                }

                var update = _unitOfWork.GetRepository<NHANSU_PHUCAP_KHAC>()
                    .Find(x => x.Id == request.Id && !x.IsDeleted);

                if (update == null)
                {
                    throw new Exception("Không tìm thấy dữ liệu phụ cấp khác");
                }

                if (request.IsDinhKy == 1)
                {
                    if (!request.TuNgay.HasValue)
                    {
                        throw new Exception("Vui lòng chọn thời gian bắt đầu (Từ ngày/tháng)");
                    }
                    if (request.DenNgay.HasValue && request.DenNgay.Value < request.TuNgay.Value)
                    {
                        throw new Exception("Thời gian kết thúc phải lớn hơn hoặc bằng thời gian bắt đầu");
                    }
                    request.NgayThucHien = null;
                }
                else
                {
                    if (!request.NgayThucHien.HasValue)
                    {
                        throw new Exception("Vui lòng chọn ngày thực hiện / chi trả");
                    }
                    request.TuNgay = null;
                    request.DenNgay = null;
                }

                var userName = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                update.LoaiPhuCapId = request.LoaiPhuCapId;
                update.NoiDung = request.NoiDung;
                update.IsDinhKy = request.IsDinhKy;
                update.NgayThucHien = request.NgayThucHien;
                update.TuNgay = request.TuNgay;
                update.DenNgay = request.DenNgay;
                update.GhiChu = request.GhiChu;
                update.IsActived = request.IsActived;
                update.NgaySua = DateTime.Now;
                update.NguoiSua = userName;

                // SYNC CHI TIET
                var existingDetails = _unitOfWork.GetRepository<NHANSU_PHUCAP_KHAC_CHITIET>()
                    .GetAll(x => x.PhuCapKhacId == update.Id && !x.IsDeleted)
                    .ToList();

                double tongThanhTien = 0;
                if (request.ChiTiets != null)
                {
                    foreach (var ct in request.ChiTiets)
                    {
                        if (ct.NhanSuId == Guid.Empty && ct.ClientNhanSu != null && Guid.TryParse(ct.ClientNhanSu.Value, out var parsedId))
                        {
                            ct.NhanSuId = parsedId;
                        }
                    }

                    var sentItems = request.ChiTiets.Where(x => !x.IsDeleted && x.NhanSuId != Guid.Empty).ToList();
                    var sentIds = sentItems.Where(x => x.Id != Guid.Empty).Select(x => x.Id).ToList();

                    // Soft delete items not in sent list
                    foreach (var exItem in existingDetails.Where(x => !sentIds.Contains(x.Id)))
                    {
                        exItem.IsDeleted = true;
                        exItem.NgayXoa = DateTime.Now;
                        exItem.NguoiXoa = userName;
                        _unitOfWork.GetRepository<NHANSU_PHUCAP_KHAC_CHITIET>().Update(exItem);
                    }

                    // Update existing or add new
                    foreach (var ct in sentItems)
                    {
                        TinhToanTienChiTiet(ct);
                        tongThanhTien += ct.ThanhTienSauThue;

                        var existingItem = ct.Id != Guid.Empty
                            ? existingDetails.FirstOrDefault(x => x.Id == ct.Id)
                            : null;

                        if (existingItem != null)
                        {
                            existingItem.NhanSuId = ct.NhanSuId;
                            existingItem.SoTien = ct.SoTien;
                            existingItem.IsThue = ct.IsThue;
                            existingItem.PhanTramThue = ct.PhanTramThue;
                            existingItem.TienThue = ct.TienThue;
                            existingItem.ThanhTienSauThue = ct.ThanhTienSauThue;
                            existingItem.GhiChu = !string.IsNullOrWhiteSpace(ct.ChiTietGhiChu) ? ct.ChiTietGhiChu : ct.GhiChu;
                            existingItem.NgaySua = DateTime.Now;
                            existingItem.NguoiSua = userName;

                            _unitOfWork.GetRepository<NHANSU_PHUCAP_KHAC_CHITIET>().Update(existingItem);
                        }
                        else
                        {
                            var addCt = _mapper.Map<NHANSU_PHUCAP_KHAC_CHITIET>(ct);
                            addCt.Id = Guid.NewGuid();
                            addCt.PhuCapKhacId = update.Id;
                            addCt.GhiChu = !string.IsNullOrWhiteSpace(ct.ChiTietGhiChu) ? ct.ChiTietGhiChu : ct.GhiChu;
                            addCt.NgayTao = DateTime.Now;
                            addCt.NguoiTao = userName;
                            addCt.NgaySua = DateTime.Now;
                            addCt.NguoiSua = userName;
                            addCt.IsDeleted = false;

                            _unitOfWork.GetRepository<NHANSU_PHUCAP_KHAC_CHITIET>().Add(addCt);
                        }
                    }
                }
                else
                {
                    foreach (var exItem in existingDetails)
                    {
                        exItem.IsDeleted = true;
                        exItem.NgayXoa = DateTime.Now;
                        exItem.NguoiXoa = userName;
                        _unitOfWork.GetRepository<NHANSU_PHUCAP_KHAC_CHITIET>().Update(exItem);
                    }
                }

                update.ThanhTien = tongThanhTien;
                _unitOfWork.GetRepository<NHANSU_PHUCAP_KHAC>().Update(update);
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
                var userName = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                if (request.Ids != null && request.Ids.Any())
                {
                    foreach (var id in request.Ids)
                    {
                        var data = _unitOfWork.GetRepository<NHANSU_PHUCAP_KHAC>()
                            .Find(x => x.Id == id && !x.IsDeleted);

                        if (data != null)
                        {
                            data.IsDeleted = true;
                            data.NgayXoa = DateTime.Now;
                            data.NguoiXoa = userName;
                            _unitOfWork.GetRepository<NHANSU_PHUCAP_KHAC>().Update(data);

                            var chiTiets = _unitOfWork.GetRepository<NHANSU_PHUCAP_KHAC_CHITIET>()
                                .GetAll(x => x.PhuCapKhacId == id && !x.IsDeleted)
                                .ToList();

                            foreach (var ct in chiTiets)
                            {
                                ct.IsDeleted = true;
                                ct.NgayXoa = DateTime.Now;
                                ct.NguoiXoa = userName;
                                _unitOfWork.GetRepository<NHANSU_PHUCAP_KHAC_CHITIET>().Update(ct);
                            }
                        }
                    }

                    _unitOfWork.Commit();
                    response.Data = string.Join(',', request.Ids);
                }
                else
                {
                    throw new Exception("Danh sách xóa rỗng");
                }
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        // HELPER: Tính toán thuế & thành tiền sau thuế
        private void TinhToanTienChiTiet(PostPhuCapKhacChiTietRequest ct)
        {
            if (ct.IsThue)
            {
                var phanTram = ct.PhanTramThue ?? 0;
                ct.TienThue = Math.Round(ct.SoTien * (phanTram / 100.0), 0);
                ct.ThanhTienSauThue = ct.SoTien - (ct.TienThue ?? 0);
            }
            else
            {
                ct.PhanTramThue = 0;
                ct.TienThue = 0;
                ct.ThanhTienSauThue = ct.SoTien;
            }
        }

        // HELPER: Lấy chi tiết kèm thông tin nhân sự
        private List<MODELPhuCapKhacChiTiet> LayDanhSachChiTiet(Guid phuCapKhacId)
        {
            var chiTiets = _unitOfWork.GetRepository<NHANSU_PHUCAP_KHAC_CHITIET>()
                .GetAll(x => x.PhuCapKhacId == phuCapKhacId && !x.IsDeleted)
                .ToList();

            var nhanSuIds = chiTiets.Select(x => x.NhanSuId).Distinct().ToList();
            var nhanSus = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU>()
                .GetAll(x => nhanSuIds.Contains(x.Id) && !x.IsDeleted)
                .ToList();

            var chucDanhIds = nhanSus.Where(x => x.ChucDanhId.HasValue).Select(x => x.ChucDanhId!.Value).Distinct().ToHashSet();
            var chucDanhs = _unitOfWork.GetRepository<DM_CHUCDANH>()
                .GetAll(x => !x.IsDeleted)
                .Where(x => chucDanhIds.Contains(x.Id))
                .ToList();

            var phongBanIds = nhanSus.Where(x => x.PhongBanId.HasValue).Select(x => x.PhongBanId!.Value).Distinct().ToHashSet();
            var phongBans = _unitOfWork.GetRepository<DM_PHONGBAN>()
                .GetAll(x => !x.IsDeleted)
                .Where(x => phongBanIds.Contains(x.Id))
                .ToList();

            var result = new List<MODELPhuCapKhacChiTiet>();
            foreach (var ct in chiTiets)
            {
                var item = _mapper.Map<MODELPhuCapKhacChiTiet>(ct);
                item.ChiTietGhiChu = ct.GhiChu;
                var ns = nhanSus.FirstOrDefault(x => x.Id == ct.NhanSuId);
                if (ns != null)
                {
                    item.MaNhanSu = ns.MaNhanSu ?? string.Empty;
                    item.HoTen = ns.HoTen ?? string.Empty;
                    item.ClientNhanSu = new MODELCombobox
                    {
                        Value = ns.Id.ToString(),
                        Text = (!string.IsNullOrWhiteSpace(ns.MaNhanSu) ? ns.MaNhanSu + " - " : "") + (ns.HoTen ?? "")
                    };

                    if (ns.ChucDanhId.HasValue)
                    {
                        var cd = chucDanhs.FirstOrDefault(x => x.Id == ns.ChucDanhId.Value);
                        item.TenChucDanh = cd?.TenGoi ?? string.Empty;
                    }

                    if (ns.PhongBanId.HasValue)
                    {
                        var pb = phongBans.FirstOrDefault(x => x.Id == ns.PhongBanId.Value);
                        item.TenPhongBan = pb?.TenGoi ?? string.Empty;
                    }
                }
                result.Add(item);
            }

            return result;
        }
    }
}
