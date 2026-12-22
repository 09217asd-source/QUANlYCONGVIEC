using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.CHUCDANH.Dtos;
using MODELS.DANHMUC.CHUCDANH.Requests;
using MODELS.DUAN.KeHoachChiPhi.Dtos;
using MODELS.DUAN.KeHoachChiPhi.Requests;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Linq;

namespace REPONSITORY.DUAN.KeHoachChiPhi
{
    [RegisterClassAsTransient]
    public class KeHoachChiPhiService : IKeHoachChiPhiService
    {
        private readonly IUnitOfWork _unitOfWork;
        private readonly IMapper _mapper;
        private readonly IHttpContextAccessor _contextAccessor;
        private readonly IWebHostEnvironment _webHostEnvironment;

        public KeHoachChiPhiService(
            IUnitOfWork unitOfWork,
            IMapper mapper,
            IHttpContextAccessor contextAccessor,
            IWebHostEnvironment webHostEnvironment)
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
            _webHostEnvironment = webHostEnvironment;
        }

        public BaseResponse<GetListPagingResponse> GetList(GetListKeHoachRequest request)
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
                    new SqlParameter("@iTextSearch", (object?)request.TextSearch ?? DBNull.Value),
                    new SqlParameter("@iTrangThaiId", (object?)request.TrangThaiId ?? DBNull.Value),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELKeHoachChiPhiGetList>()
                    .ExcuteStoredProcedure("sp_DUAN_KEHOACH_CHIPHI_GetListPaging", parameters)
                    .ToList();

                GetListPagingResponse resposeData = new GetListPagingResponse
                {
                    PageIndex = request.PageIndex,
                    Data = result,
                    TotalRow = Convert.ToInt32(iTotalRow.Value)
                };

                response.Data = resposeData;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<MODELKeHoachChiPhi> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELKeHoachChiPhi>();
            try
            {
                var plan = _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI>()
                    .Find(x => x.Id == request.Id && !x.IsDeleted);

                Guid duAnId;
                MODELKeHoachChiPhi result;
                int trangThai;
                Guid planId;

                if (plan != null)
                {
                    duAnId = plan.DuAnId;
                    planId = plan.Id;
                    trangThai = plan.TrangThai;
                    result = _mapper.Map<MODELKeHoachChiPhi>(plan);
                }
                else
                {
                    var histPlan = _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI_LICHSU>()
                        .Find(x => x.Id == request.Id && !x.IsDeleted);

                    if (histPlan == null)
                        throw new Exception("Không tìm thấy thông tin");

                    duAnId = histPlan.DuAnId;
                    planId = histPlan.Id;
                    trangThai = histPlan.TrangThai;
                    result = _mapper.Map<MODELKeHoachChiPhi>(histPlan);
                }

                var duAn = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>()
                    .Find(x => x.Id == duAnId && !x.IsDeleted);

                result.TenDuAn = duAn?.TenDuAn;
                result.MaDuAn = duAn?.MaDuAn;
                result.TrangThaiText = GetTrangThaiText(trangThai);
                if (!string.IsNullOrEmpty(result.NguoiDuyet))
                {
                    var nguoiDuyetAccount = _unitOfWork.GetRepository<TAIKHOAN>()
                        .Find(x => x.UserName == result.NguoiDuyet && !x.IsDeleted);
                    if (nguoiDuyetAccount != null)
                    {
                        result.HoTenNguoiDuyet = string.IsNullOrEmpty(nguoiDuyetAccount.HoLot)
                            ? nguoiDuyetAccount.Ten
                            : $"{nguoiDuyetAccount.HoLot} {nguoiDuyetAccount.Ten}".Trim();
                    }
                }
                result.HoTenNguoiDuyet ??= result.NguoiDuyet;
                result.ChiTiet = new List<MODELKeHoachChiPhi_ChiTiet>();

                var details = _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI_CHITIET>()
                    .GetAll(x => x.KeHoachId == planId && !x.IsDeleted)
                    .OrderBy(x => x.NgayTao)
                    .ToList();

                var nhomViecIds = details.Select(x => x.NhomViecId).Distinct().ToList();
                var congViecs = _unitOfWork.GetRepository<DM_CONGVIECTRONGGIAIDOAN>()
                    .GetAll(x => nhomViecIds.Contains(x.Id))
                    .ToDictionary(x => x.Id);
                var loaiCongViecs = _unitOfWork.GetRepository<DM_LOAICONGVIEC>()
                    .GetAll(x => nhomViecIds.Contains(x.Id))
                    .ToDictionary(x => x.Id);

                int stt = 1;
                foreach (var d in details)
                {
                    string? tenNhomViec = null;
                    string? maNhomViec = null;
                    int sort = 999;

                    if (congViecs.TryGetValue(d.NhomViecId, out var cv))
                    {
                        tenNhomViec = cv.TenGoi;
                        maNhomViec = cv.Ma;
                        sort = cv.Sort;
                    }
                    else if (loaiCongViecs.TryGetValue(d.NhomViecId, out var lcv))
                    {
                        tenNhomViec = lcv.TenGoi;
                        maNhomViec = lcv.Ma;
                        sort = lcv.ThuTuUuTien ?? 999;
                    }

                    var item = _mapper.Map<MODELKeHoachChiPhi_ChiTiet>(d);
                    item.TenNhomViec = tenNhomViec;
                    item.MaNhomViec = maNhomViec;
                    item.NhomViecSort = sort;
                    item.NhomViecGroupKey = $"{sort:D3}_{tenNhomViec ?? "Chưa phân nhóm"}";
                    item.STT = stt++;
                    result.ChiTiet.Add(item);
                }

                var tienDos = _unitOfWork.GetRepository<DUAN_KEHOACH_TIENDO>()
                    .GetAll(x => x.KeHoachId == planId && !x.IsDeleted)
                    .OrderBy(x => x.STT)
                    .ThenBy(x => x.NgayTao)
                    .ToList();

                result.TienDo = _mapper.Map<List<MODELKeHoachChiPhi_TienDo>>(tienDos);

                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<PostKeHoachChiPhiRequest> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<PostKeHoachChiPhiRequest>();
            try
            {
                var result = new PostKeHoachChiPhiRequest();
                var plan = _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI>()
                    .Find(x => x.Id == request.Id && !x.IsDeleted);

                if (plan == null)
                {
                    result.Id = Guid.NewGuid();
                    result.IsEdit = false;
                    result.NgayKeHoach = DateTime.Now;
                    result.TrangThai = 0;
                    result.TrangThaiText = GetTrangThaiText(0);
                    result.PhanTramThuong = 5;
                    result.ChiPhiTrienKhai = 0;
                    result.ChiPhiThuong = 0;
                    result.TongChiPhiKeHoach = 0;
                    result.ChiTiet = new List<PostKeHoachChiPhi_ChiTietRequest>();
                    result.TienDo = new List<PostKeHoachChiPhi_TienDoRequest>();
                }
                else
                {
                    var duAn = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>()
                        .Find(x => x.Id == plan.DuAnId && !x.IsDeleted);

                    result = _mapper.Map<PostKeHoachChiPhiRequest>(plan);
                    result.PhanTramThuong ??= 5;
                    result.TenDuAn = duAn?.TenDuAn;
                    result.MaDuAn = duAn?.MaDuAn;
                    result.TrangThaiText = GetTrangThaiText(plan.TrangThai);
                    result.NguoiDuyet = plan.NguoiDuyet;
                    if (!string.IsNullOrEmpty(plan.NguoiDuyet))
                    {
                        var nguoiDuyetAccount = _unitOfWork.GetRepository<TAIKHOAN>()
                            .Find(x => x.UserName == plan.NguoiDuyet && !x.IsDeleted);
                        if (nguoiDuyetAccount != null)
                        {
                            result.HoTenNguoiDuyet = string.IsNullOrEmpty(nguoiDuyetAccount.HoLot)
                                ? nguoiDuyetAccount.Ten
                                : $"{nguoiDuyetAccount.HoLot} {nguoiDuyetAccount.Ten}".Trim();
                        }
                    }
                    result.HoTenNguoiDuyet ??= plan.NguoiDuyet;
                    result.NgayDuyet = plan.NgayDuyet;
                    result.LyDoKhongDuyet = plan.LyDoKhongDuyet;
                    result.IsEdit = true;
                    result.ChiTiet = new List<PostKeHoachChiPhi_ChiTietRequest>();

                    var details = _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI_CHITIET>()
                        .GetAll(x => x.KeHoachId == plan.Id && !x.IsDeleted)
                        .OrderBy(x => x.NgayTao)
                        .ToList();

                    var nhomViecIds = details.Select(x => x.NhomViecId).Distinct().ToList();
                    var congViecs = _unitOfWork.GetRepository<DM_CONGVIECTRONGGIAIDOAN>()
                        .GetAll(x => nhomViecIds.Contains(x.Id))
                        .ToDictionary(x => x.Id);
                    var loaiCongViecs = _unitOfWork.GetRepository<DM_LOAICONGVIEC>()
                        .GetAll(x => nhomViecIds.Contains(x.Id))
                        .ToDictionary(x => x.Id);

                    int stt = 1;
                    foreach (var d in details)
                    {
                        string? tenNhomViec = null;
                        string? maNhomViec = null;
                        int sort = 999;

                        if (congViecs.TryGetValue(d.NhomViecId, out var cv))
                        {
                            tenNhomViec = cv.TenGoi;
                            maNhomViec = cv.Ma;
                            sort = cv.Sort;
                        }
                        else if (loaiCongViecs.TryGetValue(d.NhomViecId, out var lcv))
                        {
                            tenNhomViec = lcv.TenGoi;
                            maNhomViec = lcv.Ma;
                            sort = lcv.ThuTuUuTien ?? 999;
                        }

                        var item = _mapper.Map<PostKeHoachChiPhi_ChiTietRequest>(d);
                        item.TenNhomViec = tenNhomViec;
                        item.MaNhomViec = maNhomViec;
                        item.NhomViecSort = sort;
                        item.NhomViecGroupKey = $"{sort:D3}_{tenNhomViec ?? "Chưa phân nhóm"}";
                        item.STT = stt++;
                        result.ChiTiet.Add(item);
                    }

                    var tienDos = _unitOfWork.GetRepository<DUAN_KEHOACH_TIENDO>()
                        .GetAll(x => x.KeHoachId == plan.Id && !x.IsDeleted)
                        .OrderBy(x => x.STT)
                        .ThenBy(x => x.NgayTao)
                        .ToList();

                    result.TienDo = _mapper.Map<List<PostKeHoachChiPhi_TienDoRequest>>(tienDos);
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
    
        public BaseResponse<MODELKeHoachChiPhi> Insert(PostKeHoachChiPhiRequest request)
        {
            var response = new BaseResponse<MODELKeHoachChiPhi>();
            try
            {
                if (request.DuAnId == Guid.Empty)
                    throw new Exception("Dự án không hợp lệ.");

                var daCoKeHoach = _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI>()
                    .GetAll(x => x.DuAnId == request.DuAnId && !x.IsDeleted)
                    .Any();

                if (daCoKeHoach)
                {
                    throw new Exception("Dự án này đã có kế hoạch chi phí, không thể tạo mới.");
                }

                var detailsRequest = request.ChiTiet ?? new List<PostKeHoachChiPhi_ChiTietRequest>();
                double chiPhiTrienKhai = request.ChiPhiTrienKhai ?? detailsRequest.Sum(x => x.ThanhTien);
                double phanTramThuong = request.PhanTramThuong ?? 0;
                double chiPhiThuong = request.ChiPhiThuong ?? Math.Round(chiPhiTrienKhai * (phanTramThuong / 100.0), 2);
                double tongChiPhi = chiPhiTrienKhai + chiPhiThuong;
                int soNhomViec = detailsRequest.Select(x => x.NhomViecId).Distinct().Count();
                var now = DateTime.Now;
                var currentUser = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";

                var plan = new DUAN_KEHOACH_CHIPHI
                {
                    Id = request.Id.HasValue && request.Id.Value != Guid.Empty ? request.Id.Value : Guid.NewGuid(),
                    DuAnId = request.DuAnId,
                    NgayKeHoach = request.NgayKeHoach,
                    ChiPhiTrienKhai = chiPhiTrienKhai,
                    PhanTramThuong = phanTramThuong,
                    ChiPhiThuong = chiPhiThuong,
                    TongChiPhiKeHoach = tongChiPhi,
                    SoNhomViec = soNhomViec,
                    TrangThai = request.TrangThai,
                    PhienBan = 0,
                    TongTrangQuyDoi = request.TongTrangQuyDoi,
                    TyLeA4 = request.TyLeA4,
                    SoTrangA4 = request.SoTrangA4,
                    TyLeA3 = request.TyLeA3,
                    SoTrangA3 = request.SoTrangA3,
                    TyLeA2_A0 = request.TyLeA2_A0,
                    SoTrangA2_A0 = request.SoTrangA2_A0,
                    SoTrangTrenFile = request.SoTrangTrenFile,
                    TongSoFile = request.TongSoFile,
                    SoTruongTrenFile = request.SoTruongTrenFile,
                    TongSoTruong = request.TongSoTruong,
                    GhiChuA4 = request.GhiChuA4,
                    GhiChuA3 = request.GhiChuA3,
                    GhiChuA2_A0 = request.GhiChuA2_A0,
                    NgayTao = now,
                    NguoiTao = currentUser,
                    NgaySua = now,
                    NguoiSua = currentUser,
                    IsActived = true,
                    IsDeleted = false
                };

                // Đi thẳng tới đã duyệt: tự động gán người duyệt và ngày duyệt
                if (plan.TrangThai == 2)
                {
                    plan.NguoiDuyet = currentUser;
                    plan.NgayDuyet = now;
                }

                _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI>().Add(plan);

                foreach (var d in detailsRequest)
                {
                    var detail = new DUAN_KEHOACH_CHIPHI_CHITIET
                    {
                        Id = Guid.NewGuid(),
                        KeHoachId = plan.Id,
                        NhomViecId = d.NhomViecId,
                        NoiDungChi = d.NoiDungChi,
                        CachTinhId = d.CachTinhId,
                        SoNhanSu = d.SoNhanSu,
                        KhoiLuong = d.KhoiLuong,
                        DonGia = d.DonGia,
                        ThanhTien = d.ThanhTien,
                        GhiChu = d.GhiChu,
                        DVT = d.DVT,
                        SoLuong = d.SoLuong,
                        ThoiGian = d.ThoiGian,
                        DonViThoiGian = (string.IsNullOrWhiteSpace(d.DonViThoiGian) ? null : d.DonViThoiGian.Trim()),
                        IsDauRa = d.IsDauRa,
                        HeSoQuyDoi = d.HeSoQuyDoi > 0 ? d.HeSoQuyDoi : 1,
                        NgayTao = now,
                        NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system",
                        NgaySua = now,
                        NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system",
                        IsActived = true,
                        IsDeleted = false
                    };

                    _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI_CHITIET>().Add(detail);
                }

                var tienDosRequest = request.TienDo ?? new List<PostKeHoachChiPhi_TienDoRequest>();
                int sttTienDo = 1;
                foreach (var td in tienDosRequest)
                {
                    var tienDo = new DUAN_KEHOACH_TIENDO
                    {
                        Id = Guid.NewGuid(),
                        KeHoachId = plan.Id,
                        STT = td.STT > 0 ? td.STT : sttTienDo,
                        NoiDungCongViec = td.NoiDungCongViec,
                        DVT = td.DVT,
                        SoLuong = td.SoLuong,
                        TocDo = td.TocDo,
                        SoTram = td.SoTram,
                        SoNgay = td.SoNgay,
                        GhiChu = td.GhiChu,
                        NgayTao = now,
                        NguoiTao = currentUser,
                        NgaySua = now,
                        NguoiSua = currentUser,
                        IsActived = true,
                        IsDeleted = false
                    };
                    sttTienDo++;

                    _unitOfWork.GetRepository<DUAN_KEHOACH_TIENDO>().Add(tienDo);
                }

                _unitOfWork.Commit();
                response.Data = _mapper.Map<MODELKeHoachChiPhi>(plan);
                return response;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        /// <summary>16/12/2026: dòng do tab «Kế hoạch thực hiện» của dự án sở hữu ([KHTT] công việc, [KHNL] nguồn lực không gắn công việc) — màn Chi phí dự án không sửa / xoá / thêm.</summary>
        private static bool LaDongTab04(string? ghiChu) => ghiChu != null && (ghiChu.StartsWith("[KHTT]") || ghiChu.StartsWith("[KHNL]"));

        /// <summary>16/12/2026: tiền thưởng khi kế hoạch có dòng của tab «Kế hoạch thực hiện». Số gửi lên khớp «% × chi phí triển khai gửi lên» = thưởng theo % → tính lại theo tổng thật
        /// (máy khách có thể đang giữ số cũ của các dòng đó); không khớp = số thưởng người dùng cố ý giữ → để nguyên.</summary>
        private static double ThuongTheoTongThat(double? thuongGui, double? trienKhaiGui, double phanTram, double trienKhaiThat)
        {
            double theoPct = Math.Round(trienKhaiThat * (phanTram / 100.0), 2);
            if (!thuongGui.HasValue) return theoPct;
            return trienKhaiGui.HasValue && Math.Abs(thuongGui.Value - trienKhaiGui.Value * phanTram / 100.0) <= 1 ? theoPct : thuongGui.Value;
        }

        public BaseResponse<MODELKeHoachChiPhi> Update(PostKeHoachChiPhiRequest request)
        {
            var response = new BaseResponse<MODELKeHoachChiPhi>();
            try
            {
                if (!request.Id.HasValue || request.Id.Value == Guid.Empty)
                    throw new Exception("Id kế hoạch không hợp lệ.");

                var plan = _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI>()
                    .Find(x => x.Id == request.Id.Value && !x.IsDeleted);

                if (plan == null)
                    throw new Exception("Không tìm thấy kế hoạch chi phí.");

                // Code cũ: chặn sửa khi đã duyệt
                // if (plan.TrangThai == 2)
                //     throw new Exception("Kế hoạch đã được duyệt, vui lòng chọn 'Đề nghị điều chỉnh' để tạo phiên bản mới.");

                var detailsRequest = request.ChiTiet ?? new List<PostKeHoachChiPhi_ChiTietRequest>();
                // 12/12/2026 khuya — chủ dự án «toàn bộ dữ liệu và hiển thị đồng bộ với Kế hoạch chi phí», nguồn chung = «Kế hoạch thực hiện»:
                // 16/12/2026: thêm dòng «[KHNL]» (nhân sự / máy / chi phí khác không gắn công việc ở tab «Kế hoạch thực hiện», sp_DUAN_KHTH_NguonLuc_DongBo) — giữ như «[KHTT]».
                // dòng ghi chú «[KHTT]» do sp_DUAN_KeHoachThucHien sở hữu → lưu popup Kế hoạch chi phí KHÔNG xoá / ghi đè / thêm dòng [KHTT]
                // (lưới popup có thể cũ hơn bảng Kế hoạch thực hiện), tổng chi phí vẫn cộng đủ các dòng đó.
                var khttCu = _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI_CHITIET>()
                    .GetAll(x => x.KeHoachId == plan.Id && !x.IsDeleted && x.GhiChu != null && (x.GhiChu.StartsWith("[KHTT]") || x.GhiChu.StartsWith("[KHNL]"))).ToList();
                var khttIds = khttCu.Select(x => x.Id).ToHashSet();
                detailsRequest = detailsRequest
                    .Where(x => !(x.Id.HasValue && khttIds.Contains(x.Id.Value)) && !LaDongTab04(x.GhiChu))
                    .ToList();
                double chiPhiTrienKhai = khttCu.Count > 0
                    ? detailsRequest.Sum(x => x.ThanhTien) + khttCu.Sum(x => x.ThanhTien)
                    : (request.ChiPhiTrienKhai ?? detailsRequest.Sum(x => x.ThanhTien));
                double phanTramThuong = request.PhanTramThuong ?? 0;
                double chiPhiThuong = khttCu.Count > 0 ? ThuongTheoTongThat(request.ChiPhiThuong, request.ChiPhiTrienKhai, phanTramThuong, chiPhiTrienKhai)
                    : (request.ChiPhiThuong ?? Math.Round(chiPhiTrienKhai * (phanTramThuong / 100.0), 2));
                double tongChiPhi = chiPhiTrienKhai + chiPhiThuong;
                int soNhomViec = detailsRequest.Select(x => x.NhomViecId).Concat(khttCu.Select(x => x.NhomViecId)).Distinct().Count();
                var now = DateTime.Now;

                var currentUser = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";

                // Cập nhật Header
                plan.NgayKeHoach = request.NgayKeHoach;
                plan.ChiPhiTrienKhai = chiPhiTrienKhai;
                plan.PhanTramThuong = phanTramThuong;
                plan.ChiPhiThuong = chiPhiThuong;
                plan.TongChiPhiKeHoach = tongChiPhi;
                plan.SoNhomViec = soNhomViec;
                plan.TrangThai = request.TrangThai;
                plan.TongTrangQuyDoi = request.TongTrangQuyDoi;
                plan.TyLeA4 = request.TyLeA4;
                plan.SoTrangA4 = request.SoTrangA4;
                plan.TyLeA3 = request.TyLeA3;
                plan.SoTrangA3 = request.SoTrangA3;
                plan.TyLeA2_A0 = request.TyLeA2_A0;
                plan.SoTrangA2_A0 = request.SoTrangA2_A0;
                plan.SoTrangTrenFile = request.SoTrangTrenFile;
                plan.TongSoFile = request.TongSoFile;
                plan.SoTruongTrenFile = request.SoTruongTrenFile;
                plan.TongSoTruong = request.TongSoTruong;
                plan.GhiChuA4 = request.GhiChuA4;
                plan.GhiChuA3 = request.GhiChuA3;
                plan.GhiChuA2_A0 = request.GhiChuA2_A0;
                plan.NgaySua = now;
                plan.NguoiSua = currentUser;

                // Tự động gán người duyệt/ngày duyệt nếu là đã duyệt
                if (plan.TrangThai == 2)
                {
                    if (string.IsNullOrEmpty(plan.NguoiDuyet))
                    {
                        plan.NguoiDuyet = currentUser;
                    }
                    if (!plan.NgayDuyet.HasValue)
                    {
                        plan.NgayDuyet = now;
                    }
                }

                _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI>().Update(plan);

                // Danh sách chi tiết hiện tại trong DB
                var oldDetails = _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI_CHITIET>()
                    .GetAll(x => x.KeHoachId == plan.Id && !x.IsDeleted)
                    .ToList();

                var oldDetailDict = oldDetails.ToDictionary(x => x.Id);
                var requestDetailIds = detailsRequest
                    .Where(x => x.Id.HasValue && x.Id.Value != Guid.Empty)
                    .Select(x => x.Id!.Value)
                    .ToHashSet();

                // 1. Chỉ xóa những dòng trong DB mà ID không tồn tại trong danh sách truyền lên
                var detailsToDelete = oldDetails.Where(x => !requestDetailIds.Contains(x.Id) && !khttIds.Contains(x.Id)).ToList();
                foreach (var item in detailsToDelete)
                {
                    item.IsDeleted = true;
                    item.NgayXoa = now;
                    item.NguoiXoa = currentUser;
                    _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI_CHITIET>().Update(item);
                }

                // 2. Thêm mới hoặc cập nhật lại dữ liệu
                foreach (var d in detailsRequest)
                {
                    if (d.Id.HasValue && d.Id.Value != Guid.Empty && oldDetailDict.TryGetValue(d.Id.Value, out var existingDetail))
                    {
                        // Cập nhật dòng đã tồn tại
                        existingDetail.NhomViecId = d.NhomViecId;
                        existingDetail.NoiDungChi = d.NoiDungChi;
                        existingDetail.CachTinhId = d.CachTinhId;
                        existingDetail.SoNhanSu = d.SoNhanSu;
                        existingDetail.KhoiLuong = d.KhoiLuong;
                        existingDetail.DonGia = d.DonGia;
                        existingDetail.ThanhTien = d.ThanhTien;
                        existingDetail.GhiChu = d.GhiChu;
                        existingDetail.DVT = d.DVT;
                        existingDetail.SoLuong = d.SoLuong;
                        existingDetail.ThoiGian = d.ThoiGian;
                        existingDetail.DonViThoiGian = (string.IsNullOrWhiteSpace(d.DonViThoiGian) ? null : d.DonViThoiGian.Trim());
                        existingDetail.IsDauRa = d.IsDauRa;
                        existingDetail.HeSoQuyDoi = d.HeSoQuyDoi > 0 ? d.HeSoQuyDoi : 1;
                        existingDetail.NgaySua = now;
                        existingDetail.NguoiSua = currentUser;

                        _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI_CHITIET>().Update(existingDetail);
                    }
                    else
                    {
                        // Thêm mới dòng chưa có
                        var detail = new DUAN_KEHOACH_CHIPHI_CHITIET
                        {
                            Id = (d.Id.HasValue && d.Id.Value != Guid.Empty) ? d.Id.Value : Guid.NewGuid(),
                            KeHoachId = plan.Id,
                            NhomViecId = d.NhomViecId,
                            NoiDungChi = d.NoiDungChi,
                            CachTinhId = d.CachTinhId,
                            SoNhanSu = d.SoNhanSu,
                            KhoiLuong = d.KhoiLuong,
                            DonGia = d.DonGia,
                            ThanhTien = d.ThanhTien,
                            GhiChu = d.GhiChu,
                            DVT = d.DVT,
                            SoLuong = d.SoLuong,
                            ThoiGian = d.ThoiGian,
                            DonViThoiGian = (string.IsNullOrWhiteSpace(d.DonViThoiGian) ? null : d.DonViThoiGian.Trim()),
                            IsDauRa = d.IsDauRa,
                            HeSoQuyDoi = d.HeSoQuyDoi > 0 ? d.HeSoQuyDoi : 1,
                            NgayTao = now,
                            NguoiTao = currentUser,
                            NgaySua = now,
                            NguoiSua = currentUser,
                            IsActived = true,
                            IsDeleted = false
                        };

                        _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI_CHITIET>().Add(detail);
                    }
                }

                var tienDosRequest = request.TienDo ?? new List<PostKeHoachChiPhi_TienDoRequest>();
                var oldTienDos = _unitOfWork.GetRepository<DUAN_KEHOACH_TIENDO>()
                    .GetAll(x => x.KeHoachId == plan.Id && !x.IsDeleted)
                    .ToList();

                var oldTienDoDict = oldTienDos.ToDictionary(x => x.Id);
                var requestTienDoIds = tienDosRequest
                    .Where(x => x.Id.HasValue && x.Id.Value != Guid.Empty)
                    .Select(x => x.Id!.Value)
                    .ToHashSet();

                var tienDosToDelete = oldTienDos.Where(x => !requestTienDoIds.Contains(x.Id)).ToList();
                foreach (var item in tienDosToDelete)
                {
                    item.IsDeleted = true;
                    item.NgayXoa = now;
                    item.NguoiXoa = currentUser;
                    _unitOfWork.GetRepository<DUAN_KEHOACH_TIENDO>().Update(item);
                }

                int sttTienDo = 1;
                foreach (var td in tienDosRequest)
                {
                    int rowStt = td.STT > 0 ? td.STT : sttTienDo;
                    sttTienDo++;

                    if (td.Id.HasValue && td.Id.Value != Guid.Empty && oldTienDoDict.TryGetValue(td.Id.Value, out var existingTienDo))
                    {
                        existingTienDo.STT = rowStt;
                        existingTienDo.NoiDungCongViec = td.NoiDungCongViec;
                        existingTienDo.DVT = td.DVT;
                        existingTienDo.SoLuong = td.SoLuong;
                        existingTienDo.TocDo = td.TocDo;
                        existingTienDo.SoTram = td.SoTram;
                        existingTienDo.SoNgay = td.SoNgay;
                        existingTienDo.GhiChu = td.GhiChu;
                        existingTienDo.NgaySua = now;
                        existingTienDo.NguoiSua = currentUser;

                        _unitOfWork.GetRepository<DUAN_KEHOACH_TIENDO>().Update(existingTienDo);
                    }
                    else
                    {
                        var tienDo = new DUAN_KEHOACH_TIENDO
                        {
                            Id = (td.Id.HasValue && td.Id.Value != Guid.Empty) ? td.Id.Value : Guid.NewGuid(),
                            KeHoachId = plan.Id,
                            STT = rowStt,
                            NoiDungCongViec = td.NoiDungCongViec,
                            DVT = td.DVT,
                            SoLuong = td.SoLuong,
                            TocDo = td.TocDo,
                            SoTram = td.SoTram,
                            SoNgay = td.SoNgay,
                            GhiChu = td.GhiChu,
                            NgayTao = now,
                            NguoiTao = currentUser,
                            NgaySua = now,
                            NguoiSua = currentUser,
                            IsActived = true,
                            IsDeleted = false
                        };

                        _unitOfWork.GetRepository<DUAN_KEHOACH_TIENDO>().Add(tienDo);
                    }
                }

                _unitOfWork.Commit();
                response.Data = _mapper.Map<MODELKeHoachChiPhi>(plan);
                return response;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<string> DeleteList(DeleteListRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                if (request.Ids == null || !request.Ids.Any())
                    throw new Exception("Danh sách xóa không hợp lệ.");

                var now = DateTime.Now;
                var currentUser = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                var duAnIds = new HashSet<Guid>();

                foreach (var id in request.Ids)
                {
                    var plan = _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI>()
                        .Find(x => x.Id == id && !x.IsDeleted);

                    if (plan != null)
                    {
                        duAnIds.Add(plan.DuAnId);
                    }
                    else
                    {
                        var histPlan = _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI_LICHSU>()
                            .Find(x => x.Id == id && !x.IsDeleted);
                        if (histPlan != null)
                        {
                            duAnIds.Add(histPlan.DuAnId);
                        }
                        else
                        {
                            duAnIds.Add(id);
                        }
                    }
                }

                var allPlans = _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI>()
                    .GetAll(x => duAnIds.Contains(x.DuAnId) && !x.IsDeleted)
                    .ToList();

                var allHistoryPlans = _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI_LICHSU>()
                    .GetAll(x => duAnIds.Contains(x.DuAnId) && !x.IsDeleted)
                    .ToList();

                if (!allPlans.Any() && !allHistoryPlans.Any())
                    throw new Exception("Không tìm thấy kế hoạch chi phí để xóa.");

                // 16/12/2026 (chủ dự án «Chặn xoá»): xoá là xoá mọi phiên bản của dự án → đã duyệt, hoặc đang điều chỉnh mà lịch sử có bản đã duyệt, thì không xoá; muốn đổi thì điều chỉnh có lý do
                var daDuyet = allPlans.Where(x => x.TrangThai == 2).Select(x => x.DuAnId)
                    .Concat(allHistoryPlans.Where(x => x.TrangThai == 2).Select(x => x.DuAnId)).Distinct().ToList();
                if (daDuyet.Any())
                {
                    var ma = _unitOfWork.GetRepository<DUAN_QUANLYDUAN>().GetAll(x => daDuyet.Contains(x.Id)).Select(x => x.MaDuAn).Take(5).ToList();
                    throw new Exception("Kế hoạch đã duyệt không xoá được" + (ma.Any() ? ": " + string.Join(", ", ma) + (daDuyet.Count > ma.Count ? "…" : "") : "") + ". Cần thay đổi thì sửa kế hoạch và ghi lý do điều chỉnh.");
                }

                foreach (var p in allPlans)
                {
                    p.IsDeleted = true;
                    p.NgayXoa = now;
                    p.NguoiXoa = currentUser;
                    _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI>().Update(p);
                }

                foreach (var hp in allHistoryPlans)
                {
                    hp.IsDeleted = true;
                    hp.NgayXoa = now;
                    hp.NguoiXoa = currentUser;
                    _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI_LICHSU>().Update(hp);
                }

                var allTargetPlanIds = allPlans.Select(x => x.Id)
                    .Concat(allHistoryPlans.Select(x => x.Id))
                    .ToList();

                var allDetails = _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI_CHITIET>()
                    .GetAll(x => allTargetPlanIds.Contains(x.KeHoachId) && !x.IsDeleted)
                    .ToList();

                foreach (var d in allDetails)
                {
                    d.IsDeleted = true;
                    d.NgayXoa = now;
                    d.NguoiXoa = currentUser;
                    _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI_CHITIET>().Update(d);
                }

                var allTienDos = _unitOfWork.GetRepository<DUAN_KEHOACH_TIENDO>()
                    .GetAll(x => allTargetPlanIds.Contains(x.KeHoachId) && !x.IsDeleted)
                    .ToList();

                foreach (var td in allTienDos)
                {
                    td.IsDeleted = true;
                    td.NgayXoa = now;
                    td.NguoiXoa = currentUser;
                    _unitOfWork.GetRepository<DUAN_KEHOACH_TIENDO>().Update(td);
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

        public BaseResponse<bool> GuiDuyet(PostGuiDuyetKeHoachChiPhiRequest request)
        {
            var response = new BaseResponse<bool>();
            try
            {
                if (request.Ids == null || !request.Ids.Any())
                    throw new Exception("Danh sách gửi duyệt không hợp lệ.");

                var now = DateTime.Now;
                bool hasUpdated = false;

                foreach (var id in request.Ids)
                {
                    var plan = _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI>()
                        .Find(x => x.Id == id && !x.IsDeleted);

                    if (plan == null)
                        continue;

                    // Cho phép gửi duyệt nếu trạng thái là Chưa gửi (0) hoặc Từ chối/Không duyệt (3, 4)
                    if (plan.TrangThai != 0 && plan.TrangThai != 3 && plan.TrangThai != 4)
                        continue;

                    plan.TrangThai = 1;
                    plan.LyDoKhongDuyet = null;
                    plan.NgaySua = now;
                    plan.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";

                    _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI>().Update(plan);
                    hasUpdated = true;
                }

                if (hasUpdated)
                {
                    _unitOfWork.Commit();
                }

                response.Data = true;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<bool> Duyet(DuyetKeHoachChiPhiRequest request)
        {
            var response = new BaseResponse<bool>();
            try
            {
                var plan = _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI>()
                    .Find(x => x.Id == request.Id && !x.IsDeleted);

                if (plan == null)
                    throw new Exception("Không tìm thấy kế hoạch chi phí.");

                if (plan.TrangThai == 2)   // 16/12/2026: đã duyệt là khoá — không duyệt đè / trả lại, chỉ sửa qua «Điều chỉnh kế hoạch»
                    throw new Exception("Kế hoạch đã được duyệt — muốn thay đổi thì dùng «Điều chỉnh kế hoạch».");

                var now = DateTime.Now;
                string? lyDo = request.LyDoKhongDuyet;

                // Kiểm tra lý do khi từ chối / không duyệt
                if (request.TrangThai == 3 && string.IsNullOrWhiteSpace(lyDo))
                {
                    throw new Exception("Vui lòng nhập lý do không duyệt.");
                }

                // Cập nhật dữ liệu điều chỉnh nếu có
                if (request.ChiTiet != null)
                {
                    if (request.NgayKeHoach.HasValue)
                    {
                        plan.NgayKeHoach = request.NgayKeHoach.Value;
                    }
                    // 16/12/2026: giữ nguyên dòng của tab «Kế hoạch thực hiện» như khi Lưu (Update)
                    var dongTab04 = _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI_CHITIET>()
                        .GetAll(x => x.KeHoachId == plan.Id && !x.IsDeleted && x.GhiChu != null && (x.GhiChu.StartsWith("[KHTT]") || x.GhiChu.StartsWith("[KHNL]"))).ToList();
                    var idTab04 = dongTab04.Select(x => x.Id).ToHashSet();
                    request.ChiTiet = request.ChiTiet.Where(x => !(x.Id.HasValue && idTab04.Contains(x.Id.Value)) && !LaDongTab04(x.GhiChu)).ToList();
                    double chiPhiTrienKhai = dongTab04.Count > 0 ? request.ChiTiet.Sum(x => x.ThanhTien) + dongTab04.Sum(x => x.ThanhTien)
                        : (request.ChiPhiTrienKhai ?? request.ChiTiet.Sum(x => x.ThanhTien));
                    double phanTramThuong = request.PhanTramThuong ?? (plan.PhanTramThuong ?? 0);
                    double chiPhiThuong = dongTab04.Count > 0 ? ThuongTheoTongThat(request.ChiPhiThuong, request.ChiPhiTrienKhai, phanTramThuong, chiPhiTrienKhai)
                    : (request.ChiPhiThuong ?? Math.Round(chiPhiTrienKhai * (phanTramThuong / 100.0), 2));
                    plan.ChiPhiTrienKhai = chiPhiTrienKhai;
                    plan.PhanTramThuong = phanTramThuong;
                    plan.ChiPhiThuong = chiPhiThuong;
                    plan.TongChiPhiKeHoach = chiPhiTrienKhai + chiPhiThuong;
                    plan.SoNhomViec = request.ChiTiet.Select(x => x.NhomViecId).Concat(dongTab04.Select(x => x.NhomViecId)).Distinct().Count();

                    var oldDetails = _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI_CHITIET>()
                        .GetAll(x => x.KeHoachId == plan.Id && !x.IsDeleted)
                        .ToList();

                    var oldDetailDict = oldDetails.ToDictionary(x => x.Id);
                    var requestDetailIds = request.ChiTiet
                        .Where(x => x.Id.HasValue && x.Id.Value != Guid.Empty)
                        .Select(x => x.Id!.Value)
                        .ToHashSet();

                    var detailsToDelete = oldDetails.Where(x => !requestDetailIds.Contains(x.Id) && !idTab04.Contains(x.Id)).ToList();
                    foreach (var item in detailsToDelete)
                    {
                        item.IsDeleted = true;
                        item.NgayXoa = now;
                        item.NguoiXoa = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                        _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI_CHITIET>().Update(item);
                    }

                    foreach (var d in request.ChiTiet)
                    {
                        if (d.Id.HasValue && d.Id.Value != Guid.Empty && oldDetailDict.TryGetValue(d.Id.Value, out var existingDetail))
                        {
                            existingDetail.NhomViecId = d.NhomViecId;
                            existingDetail.NoiDungChi = d.NoiDungChi;
                            existingDetail.CachTinhId = d.CachTinhId;
                            existingDetail.SoNhanSu = d.SoNhanSu;
                            existingDetail.KhoiLuong = d.KhoiLuong;
                            existingDetail.DonGia = d.DonGia;
                            existingDetail.ThanhTien = d.ThanhTien;
                            existingDetail.GhiChu = d.GhiChu;
                            existingDetail.DVT = d.DVT;
                            existingDetail.SoLuong = d.SoLuong;
                            existingDetail.ThoiGian = d.ThoiGian;
                            existingDetail.DonViThoiGian = (string.IsNullOrWhiteSpace(d.DonViThoiGian) ? null : d.DonViThoiGian.Trim());
                            existingDetail.IsDauRa = d.IsDauRa;
                            existingDetail.HeSoQuyDoi = d.HeSoQuyDoi > 0 ? d.HeSoQuyDoi : 1;
                            existingDetail.NgaySua = now;
                            existingDetail.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";

                            _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI_CHITIET>().Update(existingDetail);
                        }
                        else
                        {
                            var detail = new DUAN_KEHOACH_CHIPHI_CHITIET
                            {
                                Id = (d.Id.HasValue && d.Id.Value != Guid.Empty) ? d.Id.Value : Guid.NewGuid(),
                                KeHoachId = plan.Id,
                                NhomViecId = d.NhomViecId,
                                NoiDungChi = d.NoiDungChi,
                                CachTinhId = d.CachTinhId,
                                SoNhanSu = d.SoNhanSu,
                                KhoiLuong = d.KhoiLuong,
                                DonGia = d.DonGia,
                                ThanhTien = d.ThanhTien,
                                GhiChu = d.GhiChu,
                                DVT = d.DVT,
                                SoLuong = d.SoLuong,
                                ThoiGian = d.ThoiGian,
                                DonViThoiGian = (string.IsNullOrWhiteSpace(d.DonViThoiGian) ? null : d.DonViThoiGian.Trim()),
                                IsDauRa = d.IsDauRa,
                                HeSoQuyDoi = d.HeSoQuyDoi > 0 ? d.HeSoQuyDoi : 1,
                                NgayTao = now,
                                NguoiTao = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system",
                                NgaySua = now,
                                NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system",
                                IsActived = true,
                                IsDeleted = false
                            };

                            _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI_CHITIET>().Add(detail);
                        }
                    }
                }

                if (request.TienDo != null)
                {
                    var currentUser = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                    var oldTienDos = _unitOfWork.GetRepository<DUAN_KEHOACH_TIENDO>()
                        .GetAll(x => x.KeHoachId == plan.Id && !x.IsDeleted)
                        .ToList();

                    var oldTienDoDict = oldTienDos.ToDictionary(x => x.Id);
                    var requestTienDoIds = request.TienDo
                        .Where(x => x.Id.HasValue && x.Id.Value != Guid.Empty)
                        .Select(x => x.Id!.Value)
                        .ToHashSet();

                    var tienDosToDelete = oldTienDos.Where(x => !requestTienDoIds.Contains(x.Id)).ToList();
                    foreach (var item in tienDosToDelete)
                    {
                        item.IsDeleted = true;
                        item.NgayXoa = now;
                        item.NguoiXoa = currentUser;
                        _unitOfWork.GetRepository<DUAN_KEHOACH_TIENDO>().Update(item);
                    }

                    int sttTienDo = 1;
                    foreach (var td in request.TienDo)
                    {
                        int rowStt = td.STT > 0 ? td.STT : sttTienDo;
                        sttTienDo++;

                        if (td.Id.HasValue && td.Id.Value != Guid.Empty && oldTienDoDict.TryGetValue(td.Id.Value, out var existingTienDo))
                        {
                            existingTienDo.STT = rowStt;
                            existingTienDo.NoiDungCongViec = td.NoiDungCongViec;
                            existingTienDo.DVT = td.DVT;
                            existingTienDo.SoLuong = td.SoLuong;
                            existingTienDo.TocDo = td.TocDo;
                            existingTienDo.SoTram = td.SoTram;
                            existingTienDo.SoNgay = td.SoNgay;
                            existingTienDo.GhiChu = td.GhiChu;
                            existingTienDo.NgaySua = now;
                            existingTienDo.NguoiSua = currentUser;

                            _unitOfWork.GetRepository<DUAN_KEHOACH_TIENDO>().Update(existingTienDo);
                        }
                        else
                        {
                            var tienDo = new DUAN_KEHOACH_TIENDO
                            {
                                Id = (td.Id.HasValue && td.Id.Value != Guid.Empty) ? td.Id.Value : Guid.NewGuid(),
                                KeHoachId = plan.Id,
                                STT = rowStt,
                                NoiDungCongViec = td.NoiDungCongViec,
                                DVT = td.DVT,
                                SoLuong = td.SoLuong,
                                TocDo = td.TocDo,
                                SoTram = td.SoTram,
                                SoNgay = td.SoNgay,
                                GhiChu = td.GhiChu,
                                NgayTao = now,
                                NguoiTao = currentUser,
                                NgaySua = now,
                                NguoiSua = currentUser,
                                IsActived = true,
                                IsDeleted = false
                            };

                            _unitOfWork.GetRepository<DUAN_KEHOACH_TIENDO>().Add(tienDo);
                        }
                    }
                }

                plan.TrangThai = request.TrangThai;
                plan.NgaySua = now;
                plan.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";

                if (request.TrangThai == 2)
                {
                    plan.NguoiDuyet = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
                    plan.NgayDuyet = now;
                    plan.LyDoKhongDuyet = null;
                }
                else if (request.TrangThai == 3)
                {
                    plan.LyDoKhongDuyet = lyDo;
                }

                _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI>().Update(plan);
                _unitOfWork.Commit();

                response.Data = true;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<MODELKeHoachChiPhi> DeNghiDieuChinh(DeNghiDieuChinhRequest request)
        {
            var response = new BaseResponse<MODELKeHoachChiPhi>();
            try
            {
                var plan = _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI>()
                    .Find(x => x.Id == request.Id && !x.IsDeleted);

                if (plan == null)
                    throw new Exception("Không tìm thấy kế hoạch chi phí gốc.");

                var now = DateTime.Now;
                var currentUser = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";

                // 1. Lưu bản ghi version cũ vào DUAN_KEHOACH_CHIPHI_LICHSU
                var historyId = Guid.NewGuid();
                var historyPlan = new DUAN_KEHOACH_CHIPHI_LICHSU
                {
                    Id = historyId,
                    DuAnId = plan.DuAnId,
                    NgayKeHoach = plan.NgayKeHoach,
                    TongChiPhiKeHoach = plan.TongChiPhiKeHoach,
                    SoNhomViec = plan.SoNhomViec,
                    TrangThai = plan.TrangThai,
                    NguoiDuyet = plan.NguoiDuyet,
                    NgayDuyet = plan.NgayDuyet,
                    LyDoDieuChinh = request.LyDoDieuChinh,
                    PhienBan = plan.PhienBan,
                    NgayTao = plan.NgayTao,
                    NguoiTao = plan.NguoiTao,
                    NgaySua = plan.NgaySua,
                    NguoiSua = plan.NguoiSua,
                    IsActived = plan.IsActived,
                    IsDeleted = false
                };
                _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI_LICHSU>().Add(historyPlan);

                // 2. Clone snapshot chi tiết của version cũ gắn với historyId vào DUAN_KEHOACH_CHIPHI_CHITIET
                var currentDetails = _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI_CHITIET>()
                    .GetAll(x => x.KeHoachId == plan.Id && !x.IsDeleted)
                    .ToList();

                foreach (var cd in currentDetails)
                {
                    var histDetail = new DUAN_KEHOACH_CHIPHI_CHITIET
                    {
                        Id = Guid.NewGuid(),
                        KeHoachId = historyId,
                        NhomViecId = cd.NhomViecId,
                        NoiDungChi = cd.NoiDungChi,
                        CachTinhId = cd.CachTinhId,
                        SoNhanSu = cd.SoNhanSu,
                        KhoiLuong = cd.KhoiLuong,
                        DonGia = cd.DonGia,
                        ThanhTien = cd.ThanhTien,
                        GhiChu = cd.GhiChu,
                        DVT = cd.DVT,
                        SoLuong = cd.SoLuong,
                        ThoiGian = cd.ThoiGian,
                        DonViThoiGian = (string.IsNullOrWhiteSpace(cd.DonViThoiGian) ? null : cd.DonViThoiGian.Trim()),
                        IsDauRa = cd.IsDauRa,
                        HeSoQuyDoi = cd.HeSoQuyDoi > 0 ? cd.HeSoQuyDoi : 1,
                        NgayTao = cd.NgayTao,
                        NguoiTao = cd.NguoiTao,
                        NgaySua = cd.NgaySua,
                        NguoiSua = cd.NguoiSua,
                        IsActived = true,
                        IsDeleted = false
                    };
                    _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI_CHITIET>().Add(histDetail);
                }

                var currentTienDos = _unitOfWork.GetRepository<DUAN_KEHOACH_TIENDO>()
                    .GetAll(x => x.KeHoachId == plan.Id && !x.IsDeleted)
                    .ToList();

                foreach (var ctd in currentTienDos)
                {
                    var histTienDo = new DUAN_KEHOACH_TIENDO
                    {
                        Id = Guid.NewGuid(),
                        KeHoachId = historyId,
                        STT = ctd.STT,
                        NoiDungCongViec = ctd.NoiDungCongViec,
                        DVT = ctd.DVT,
                        SoLuong = ctd.SoLuong,
                        TocDo = ctd.TocDo,
                        SoTram = ctd.SoTram,
                        SoNgay = ctd.SoNgay,
                        GhiChu = ctd.GhiChu,
                        NgayTao = ctd.NgayTao,
                        NguoiTao = ctd.NguoiTao,
                        NgaySua = ctd.NgaySua,
                        NguoiSua = ctd.NguoiSua,
                        IsActived = true,
                        IsDeleted = false
                    };
                    _unitOfWork.GetRepository<DUAN_KEHOACH_TIENDO>().Add(histTienDo);
                }

                // 3. Tăng version bản ghi hiện tại trong DUAN_KEHOACH_CHIPHI, reset trạng thái về Chưa gửi (0), xóa người duyệt
                plan.PhienBan = plan.PhienBan + 1;
                plan.TrangThai = 0; // Chưa gửi / Nháp để người dùng tiếp tục chỉnh sửa
                plan.NguoiDuyet = null;
                plan.NgayDuyet = null;
                plan.LyDoKhongDuyet = null;
                plan.NgaySua = now;
                plan.NguoiSua = currentUser;

                _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI>().Update(plan);
                _unitOfWork.Commit();

                response.Data = _mapper.Map<MODELKeHoachChiPhi>(plan);
                return response;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<List<MODELKeHoachChiPhi>> GetListPhienBan(GetByIdRequest request)
        {
            var response = new BaseResponse<List<MODELKeHoachChiPhi>>();
            try
            {
                var currentPlans = _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI>()
                    .GetAll(x => x.DuAnId == request.Id && !x.IsDeleted)
                    .Select(x => new MODELKeHoachChiPhi
                    {
                        Id = x.Id,
                        DuAnId = x.DuAnId,
                        NgayKeHoach = x.NgayKeHoach,
                        TongChiPhiKeHoach = x.TongChiPhiKeHoach,
                        SoNhomViec = x.SoNhomViec,
                        TrangThai = x.TrangThai,
                        NguoiDuyet = x.NguoiDuyet,
                        NgayDuyet = x.NgayDuyet,
                        LyDoKhongDuyet = x.LyDoKhongDuyet,
                        PhienBan = x.PhienBan
                    })
                    .ToList();

                var historyPlans = _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI_LICHSU>()
                    .GetAll(x => x.DuAnId == request.Id && !x.IsDeleted)
                    .Select(x => new MODELKeHoachChiPhi
                    {
                        Id = x.Id,
                        DuAnId = x.DuAnId,
                        NgayKeHoach = x.NgayKeHoach,
                        TongChiPhiKeHoach = x.TongChiPhiKeHoach,
                        SoNhomViec = x.SoNhomViec,
                        TrangThai = x.TrangThai,
                        NguoiDuyet = x.NguoiDuyet,
                        NgayDuyet = x.NgayDuyet,
                        LyDoDieuChinh = x.LyDoDieuChinh,
                        PhienBan = x.PhienBan
                    })
                    .ToList();

                var allPlans = currentPlans.Concat(historyPlans).OrderByDescending(x => x.PhienBan).ToList();

                var userNames = allPlans
                    .Where(x => !string.IsNullOrEmpty(x.NguoiDuyet))
                    .Select(x => x.NguoiDuyet!)
                    .Distinct()
                    .ToList();

                if (userNames.Any())
                {
                    var accounts = _unitOfWork.GetRepository<TAIKHOAN>()
                        .GetAll(x => userNames.Contains(x.UserName) && !x.IsDeleted)
                        .ToDictionary(
                            x => x.UserName,
                            x => string.IsNullOrEmpty(x.HoLot) ? x.Ten : $"{x.HoLot} {x.Ten}".Trim()
                        );

                    foreach (var p in allPlans)
                    {
                        if (!string.IsNullOrEmpty(p.NguoiDuyet) && accounts.TryGetValue(p.NguoiDuyet, out var hoTen))
                        {
                            p.HoTenNguoiDuyet = hoTen;
                        }
                        else
                        {
                            p.HoTenNguoiDuyet = p.NguoiDuyet;
                        }
                    }
                }

                response.Data = allPlans;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<List<MODELCombobox>> GetComboboxDuAnChuaCoKeHoach(GetByIdRequest request)
        {
            var response = new BaseResponse<List<MODELCombobox>>();
            try
            {
                var duAnDaCoKeHoach = _unitOfWork.GetRepository<DUAN_KEHOACH_CHIPHI>()
                    .GetAll(x => !x.IsDeleted)
                    .Select(x => x.DuAnId)
                    .Distinct()
                    .ToList();

                if (request != null && request.Id.HasValue && request.Id.Value != Guid.Empty)
                {
                    duAnDaCoKeHoach.Remove(request.Id.Value);
                }

                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>()
                    .GetAll(x => !x.IsDeleted && x.IsActived && !duAnDaCoKeHoach.Contains(x.Id))
                    .OrderBy(x => x.TenDuAn)
                    .ToList();

                response.Data = data.Select(x => new MODELCombobox
                {
                    Text = !string.IsNullOrEmpty(x.MaDuAn) ? $"{x.MaDuAn} – {x.TenDuAn}" : x.TenDuAn,
                    Value = x.Id.ToString()
                }).ToList();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<ModelKeHoachChiPhiExport> Export(GetByIdRequest request)
        {
            var response = new BaseResponse<ModelKeHoachChiPhiExport>();
            try
            {
                var parameters = new[]
                {
                    new SqlParameter("@iKeHoachId", request.Id),
                };

                var result = _unitOfWork.GetRepository<ModelKeHoachChiPhiExport>()
                    .ExcuteStoredProcedure("sp_DUAN_KEHOACH_CHIPHI_GetDataExport", parameters)
                    .Select(x =>
                    {
                        x.ChiTiets = JsonConvert.DeserializeObject<List<ModelKeHoachChiPhiExportChiTiet>>(x.JsonChiTiet);

                        return x;
                    })
                    .FirstOrDefault();

                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        #region Hỗ trợ
        public static string GetTrangThaiText(int trangThai) => trangThai switch
        {
            0 => "Chưa gửi",
            1 => "Chờ duyệt",
            2 => "Đã duyệt",
            3 => "Từ chối",
            _ => "Không xác định"
        };
        #endregion
    }
}
