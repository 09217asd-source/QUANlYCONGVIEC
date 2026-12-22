using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.DUAN.QUANLYCONGVIEC_LOI.Dtos;
using MODELS.DUAN.QUANLYCONGVIEC_LOI.Requests;
using System.Text.Json;

namespace REPONSITORY.DUAN.QUANLYCONGVIEC_LOI;

[RegisterClassAsTransient]
public class QUANLYCONGVIEC_LOIService : IQUANLYCONGVIEC_LOIService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly IMapper _mapper;
    private readonly IHttpContextAccessor _contextAccessor;
    private readonly IWebHostEnvironment _webHostEnvironment;

    public QUANLYCONGVIEC_LOIService(IUnitOfWork unitOfWork, IMapper mapper, IHttpContextAccessor contextAccessor, IWebHostEnvironment webHostEnvironment)
    {
        _unitOfWork = unitOfWork;
        _mapper = mapper;
        _contextAccessor = contextAccessor;
        _webHostEnvironment = webHostEnvironment;
    }

    //GET LIST
    public BaseResponse<GetListPagingResponse> GetList(PostQuanLyCongViec_LoiGetListRequest request)
    {
        var response = new BaseResponse<GetListPagingResponse>();
        try
        {
            SqlParameter iTotalRow = new()
            {
                ParameterName = "@oTotalRow",
                SqlDbType = System.Data.SqlDbType.BigInt,
                Direction = System.Data.ParameterDirection.Output
            };

            var parameters = new[]
            {
                new SqlParameter("@iCongViecId", request.CongViecId),
                new SqlParameter("@iTextSearch", request.TextSearch),
                new SqlParameter("@iPageIndex", request.PageIndex),
                new SqlParameter("@iRowsPerPage", request.RowPerPage),
                iTotalRow
            };

            var result = _unitOfWork.GetRepository<MODELQuanLyCongViec_Loi>().ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_LOI_GetListPaging", parameters).ToList();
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


    // danh sách list fix bug để thống kê
    public BaseResponse<GetListPagingResponse> GetListLoiThongKe(PostQuanLyCongViec_LoiGetListRequest request)
    {
        var response = new BaseResponse<GetListPagingResponse>();
        try
        {
            SqlParameter iTotalRow = new()
            {
                ParameterName = "@oTotalRow",
                SqlDbType = System.Data.SqlDbType.BigInt,
                Direction = System.Data.ParameterDirection.Output
            };

            var parameters = new[]
            {

                new SqlParameter("@iCongViecId", request.CongViecId),
                new SqlParameter("@iTaiKhoanId", request.TaiKhoanId),
                new SqlParameter("@iTuNgay", request.TuNgay.HasValue ? request.TuNgay : DBNull.Value),
                new SqlParameter("@iDenNgay", request.DenNgay.HasValue ? request.DenNgay : DBNull.Value),
                new SqlParameter("@iTextSearch", request.TextSearch),
                new SqlParameter("@iPageIndex", request.PageIndex),
                new SqlParameter("@iRowsPerPage", request.RowPerPage),
                iTotalRow
            };

            var result = _unitOfWork.GetRepository<MODELQuanLyCongViec_Loi>().ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_LOI_thongke_GetListPaging", parameters).ToList();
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
    //GET BY ID
    public BaseResponse<MODELQuanLyCongViec_Loi> GetById(GetByIdRequest request)
    {
        var response = new BaseResponse<MODELQuanLyCongViec_Loi>();
        try
        {
            var result = new MODELQuanLyCongViec_Loi();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI>()
                .Find(x => x.Id == request.Id && !x.IsDeleted);
            if (data is null)
            {
                throw new Exception("Không tìm thấy thông tin");
            }
            else
            {
                result = _mapper.Map<MODELQuanLyCongViec_Loi>(data);
                result.ListTepDinhKemLoi = GetListTepDinhKem(result.Id);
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

    //GET BY POST (INSERT/UPDATE)
    //public BaseResponse<PostQuanLyCongViec_LoiRequest> GetByPost(GetByIdRequest request)
    //{
    //    var response = new BaseResponse<PostQuanLyCongViec_LoiRequest>();
    //    try
    //    {
    //        var result = new PostQuanLyCongViec_LoiRequest();
    //        var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI>().Find(x => x.Id == request.Id);
    //        if (data is null)
    //        {
    //            result.Id = Guid.NewGuid();
    //            result.IsEdit = false;
    //        }
    //        else
    //        {
    //            result = _mapper.Map<PostQuanLyCongViec_LoiRequest>(data);

    //            var cvct = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_CHITIET>().Find(x => x.Id == data.ChiTietCongViecId);
    //            result.TenCongViecCon = cvct?.TenCongViecCon;


    //            var cv = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Find(x => x.Id == data.CongViecId);
    //            result.TenCongViec = cv?.TenCongViec;

    //            result.IsEdit = true;
    //            result.ListTepDinhKemLoi = GetListTepDinhKem(result.Id);
    //            //result.
    //        }
    //        response.Data = result;
    //    }
    //    catch (Exception ex)
    //    {
    //        response.Error = true;
    //        response.Message = ex.Message;
    //    }

    //    return response;
    //}

    //INSERT
    //public BaseResponse<MODELQuanLyCongViec_Loi> Insert(PostQuanLyCongViec_LoiRequest request)
    //{
    //    var response = new BaseResponse<MODELQuanLyCongViec_Loi>();
    //    try
    //    {
    //        var isExist = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI>()
    //            .Find(x => x.Id != request.Id && x.TenGoi == request.TenGoi && x.CongViecId == request.CongViecId && !x.IsDeleted);
    //        if (isExist is not null)
    //        {
    //            throw new Exception("Dữ liệu đã tồn tại");
    //        }
    //        var add = _mapper.Map<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI>(request);
    //        add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
    //        add.NgayTao = DateTime.Now;
    //        add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
    //        add.NgaySua = DateTime.Now;
    //        _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI>().Add(add);
    //        #region Thêm tài liệu đính kèm

    //        var dinhKemIds = JsonSerializer.Deserialize<List<Guid>>(request.TepDinhKemLoiIDs);

    //        List<MODELTepDinhKem> lstAttachment = [];
    //        lstAttachment = MODELS.COMMON.CommonFunc.UploadData(add.Id, _webHostEnvironment.WebRootPath, "QUANLYCONGVIEC_LOI", request.FolderUploadLoi);
    //        foreach (var attachment in lstAttachment)
    //        {
    //            var tepDinhKem = new ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI_TEPDINHKEM
    //            {
    //                Id = attachment.Id,
    //                LienKetId = add.Id,
    //                TenFile = attachment.TenFile,
    //                TenMoRong = attachment.TenMoRong,
    //                DoLon = attachment.DoLon.Value,
    //                Url = attachment.Url
    //            };
    //            _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI_TEPDINHKEM>().Add(tepDinhKem);
    //        }
    //        #endregion
    //        _unitOfWork.Commit();

    //        response.Data = _mapper.Map<MODELQuanLyCongViec_Loi>(add);
    //    }
    //    catch (Exception ex)
    //    {
    //        response.Error = true;
    //        response.Message = ex.Message;
    //    }

    //    return response;
    //}

    //UPDATE


    public BaseResponse<PostQuanLyCongViec_LoiRequest> GetByPost(
    GetByIdRequest request)
    {
        var response = new BaseResponse<PostQuanLyCongViec_LoiRequest>();

        try
        {
            if (request == null || !request.Id.HasValue || request.Id == Guid.Empty)
                throw new Exception("Vui lòng truyền Id lỗi hoặc Id công việc để mở popup.");

            var userName = _contextAccessor.HttpContext?.User?.Identity?.Name;
            if (string.IsNullOrWhiteSpace(userName))
                throw new Exception("Phiên đăng nhập không hợp lệ.");

            var taiKhoanRepo = _unitOfWork.GetRepository<TAIKHOAN>();
            var loiRepo = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC_LOI>();
            var congViecRepo = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>();
            var chiTietRepo = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC_CHITIET>();
            var tepRepo = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC_LOI_TEPDINHKEM>();

            var me = taiKhoanRepo.Find(x => x.UserName == userName)
                ?? throw new Exception("Không tìm thấy tài khoản đăng nhập.");

            // Id lỗi → mở dòng lỗi. Id công việc → lấy mẫu tạo mới theo công việc.
            // Không đổi GetByIdRequest và không dùng Guid.Empty để tính quyền thiếu ngữ cảnh.
            var entity = loiRepo.Find(x => x.Id == request.Id.Value);
            if (entity != null && entity.IsDeleted)
                throw new Exception("Kết quả kiểm tra đã bị xóa.");

            var congViecId = entity != null ? entity.CongViecId : request.Id.Value;
            var congViec = congViecRepo.Find(x => x.Id == congViecId && !x.IsDeleted)
                ?? throw new Exception("Không tìm thấy công việc.");

            var nguoiThucHien = taiKhoanRepo.Find(x => x.Id == congViec.NguoiThucHienId)
                ?? throw new Exception("Không tìm thấy người thực hiện.");

            var laNguoiTao = entity != null
                && (string.Equals(entity.NguoiTao?.Trim(), userName, StringComparison.OrdinalIgnoreCase)
                    || string.Equals(entity.NguoiTao?.Trim(), me.Id.ToString(), StringComparison.OrdinalIgnoreCase));
            var laNguoiFix = congViec.NguoiThucHienId == me.Id;
            var laNguoiDuocGiao = congViec.AssignTo == me.Id;
            var laCEO = string.Equals(me.UserName, "ceo", StringComparison.OrdinalIgnoreCase);

            var laQuanLy = nguoiThucHien.NguoiQuanLyId == me.Id
                || _unitOfWork.GetRepository<TAIKHOAN_NGUOIQUANLY>()
                    .GetAll(x => x.TaiKhoanId == nguoiThucHien.Id && x.NguoiQuanLyId == me.Id).Any();

            // Quyền đọc không đồng nghĩa với quyền cập nhật.
            if (!laNguoiDuocGiao && !laNguoiFix && !laNguoiTao && !laQuanLy
                && congViec.NguoiKiemTraId != me.Id && !laCEO)
                throw new Exception("Bạn không có quyền xem kết quả kiểm tra của công việc này.");

            var obj = new PostQuanLyCongViec_LoiRequest
            {
                CongViecId = congViec.Id,
                TenCongViec = congViec.TenCongViec,
                AssignTo = congViec.AssignTo,
                NguoiThucHienId = congViec.NguoiThucHienId,
                TenNguoiThucHien = nguoiThucHien.UserName,
                TenNguoiDangNhap = me.UserName,
                IsNguoiFix = laNguoiFix,
                ThaoTac = "LUU",
                FolderUploadLoi = Guid.NewGuid().ToString(),
                IsTepDinhKemLoi = false,
                ListTepDinhKemLoi = new List<MODELTepDinhKem>(),
                LichSuXuLy = new List<PostQuanLyCongViec_LoiRequest>()
            };

            var coTheTao = congViec.TrangThaiId != 6
                && laNguoiDuocGiao && !laNguoiFix;

            if (entity == null)
            {
                if (!coTheTao)
                    throw new Exception("Chỉ người đang được giao kiểm tra, khác người thực hiện, được tạo lỗi.");

                obj.Id = Guid.Empty;
                obj.IsEdit = false;
                obj.ParentLoiId = null;
                obj.LanXuLy = 1;
                obj.TrangThaiId = null;
                obj.IsCoLoi = true;
                obj.MucDoId = 2;
                obj.NgayTest = DateTime.Now;
                obj.SoGioTest = 0;
                obj.SoGioFix = 0;
                obj.TepDinhKemLoiIDs = "[]";
                obj.CanCreate = true;
                obj.CanEditTest = true;
                obj.CanFix = false;
                obj.CanReview = false;
                obj.CanAttach = true;
                obj.IsLatest = true;
                obj.IsNguoiTest = true;
                obj.TenNguoiTest = me.UserName;
                obj.LockReason = null;
            }
            else
            {
                var chiTiet = chiTietRepo.Find(x => x.Id == entity.ChiTietCongViecId
                    && x.CongViecId == congViec.Id && x.IsDeleted != true)
                    ?? throw new Exception("Chi tiết công việc không hợp lệ.");

                var rootId = entity.ParentLoiId ?? entity.Id;
                var chuoiXuLy = loiRepo.GetAll(x => x.CongViecId == congViec.Id
                    && !x.IsDeleted && (x.Id == rootId || x.ParentLoiId == rootId))
                    .OrderBy(x => x.LanXuLy).ThenBy(x => x.NgayTao).ThenBy(x => x.Id)
                    .ToList();
                var root = chuoiXuLy.FirstOrDefault(x => x.Id == rootId);
                if (root == null || root.ParentLoiId.HasValue
                    || chuoiXuLy.Any(x => x.ChiTietCongViecId != chiTiet.Id))
                    throw new Exception("Chuỗi lịch sử lỗi không hợp lệ.");

                // Cùng thứ tự xác định lần mới nhất như hàm Update.
                var moiNhat = chuoiXuLy.Last();
                var isLatest = moiNhat.Id == entity.Id;
                var dangMo = congViec.TrangThaiId != 6 && entity.TrangThaiId != true;
                var canTest = dangMo && isLatest && laNguoiDuocGiao && !laNguoiFix && laNguoiTao;
                // Giữ quy tắc của Update đính kèm: performer có thể sửa lại fix
                // của lần mới nhất khi lỗi còn mở, dù đã chuyển sang lượt người test.
                var canFix = dangMo && isLatest && laNguoiFix && entity.IsCoLoi;

                var tenNguoiTao = entity.NguoiTao?.Trim();
                var nguoiTest = taiKhoanRepo.Find(x => x.UserName == tenNguoiTao);
                if (nguoiTest == null && Guid.TryParse(tenNguoiTao, out var nguoiTaoId))
                    nguoiTest = taiKhoanRepo.Find(x => x.Id == nguoiTaoId);

                obj.Id = entity.Id;
                obj.IsEdit = true;
                obj.ChiTietCongViecId = entity.ChiTietCongViecId;
                obj.TenCongViecCon = chiTiet.TenCongViecCon;
                obj.TenGoi = entity.TenGoi;
                obj.MoTa = entity.MoTa;
                obj.NgayFix = entity.NgayFix;
                obj.SoGioFix = entity.SoGioFix ?? 0;
                obj.NgayTest = entity.NgayTest;
                obj.SoGioTest = entity.SoGioTest ?? 0;
                obj.MucDoId = entity.MucDoId;
                obj.IsCoLoi = entity.IsCoLoi;
                obj.IsOT = entity.IsOT;
                obj.LyDoOT = entity.LyDoOT;
                obj.YeuCauTest = entity.YeuCauTest;
                obj.YeuCauFix = entity.YeuCauFix;
                obj.LoaiKetQuaId = entity.LoaiKetQuaId;
                obj.NguoiKiemTraId = entity.NguoiKiemTraId;
                obj.MucDoUuTienId = entity.MucDoUuTienId;
                obj.NgayDuyet = entity.NgayDuyet;
                obj.GhiChu = entity.GhiChuNoiBo;
                obj.ParentLoiId = entity.ParentLoiId;
                obj.LanXuLy = entity.LanXuLy;
                obj.TrangThaiId = entity.TrangThaiId;
                obj.TapTinDinhKemJson = entity.TapTinDinhKemJson;
                obj.TenNguoiTest = nguoiTest?.UserName ?? tenNguoiTao;
                obj.IsNguoiTest = laNguoiTao;
                obj.IsLatest = isLatest;
                obj.CanCreate = coTheTao;
                // View hiện có tính CanReview qua CanEditTest: giữ quyền nhóm test
                // để nút Đồng ý/Kiểm tra lại hoạt động. Update vẫn kiểm tra từng thao tác.
                obj.CanEditTest = canTest;
                obj.CanFix = canFix;
                obj.CanReview = canTest && entity.NgayFix.HasValue;
                obj.CanAttach = canFix || (canTest && !entity.NgayFix.HasValue);
                obj.LockReason = congViec.TrangThaiId == 6 ? "Công việc đã hoàn thành."
                    : entity.TrangThaiId == true ? "Kết quả đã đóng, không được cập nhật dòng này."
                    : !isLatest ? "Đây là lần xử lý cũ, chỉ được xem."
                    : canFix ? null
                    : obj.CanReview ? "Đã có kết quả fix: chọn Đồng ý kết quả hoặc Kiểm tra lại."
                    : canTest ? null
                    : "Bạn không có quyền thao tác ở lượt xử lý hiện tại.";

                var tep = tepRepo.GetAll(x => x.LienKetId == entity.Id).ToList();
                obj.ListTepDinhKemLoi = tep.Select(x => new MODELTepDinhKem
                {
                    Id = x.Id,
                    TenFile = x.TenFile,
                    TenMoRong = x.TenMoRong,
                    DoLon = x.DoLon,
                    Url = x.Url,
                    TenTapTinFull = x.TenFile + x.TenMoRong
                }).ToList();
                obj.TepDinhKemLoiIDs = JsonSerializer.Serialize(tep.Select(x => x.Id).ToList());

                // Không lồng lịch sử trong từng phần tử lịch sử.
                obj.LichSuXuLy = chuoiXuLy.Select(x => new PostQuanLyCongViec_LoiRequest
                {
                    Id = x.Id,
                    CongViecId = x.CongViecId,
                    ChiTietCongViecId = x.ChiTietCongViecId,
                    TenGoi = x.TenGoi,
                    MoTa = x.MoTa,
                    IsCoLoi = x.IsCoLoi,
                    MucDoId = x.MucDoId,
                    NgayTest = x.NgayTest,
                    SoGioTest = x.SoGioTest ?? 0,
                    NgayFix = x.NgayFix,
                    SoGioFix = x.SoGioFix ?? 0,
                    ParentLoiId = x.ParentLoiId,
                    LanXuLy = x.LanXuLy,
                    TrangThaiId = x.TrangThaiId,
                    NguoiThucHienId = congViec.NguoiThucHienId,
                    TenNguoiThucHien = nguoiThucHien.UserName,
                    FolderUploadLoi = "",
                    LichSuXuLy = new List<PostQuanLyCongViec_LoiRequest>()
                }).ToList();
            }

            response.Data = obj;
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    //public BaseResponse<MODELQuanLyCongViec_Loi> Insert(
    //PostQuanLyCongViec_LoiRequest request)
    //{
    //    if (request == null)
    //    {
    //        return new BaseResponse<MODELQuanLyCongViec_Loi>
    //        {
    //            Error = true,
    //            Message = "Không có dữ liệu."
    //        };
    //    }

    //    if (request.Id != Guid.Empty)
    //    {
    //        return new BaseResponse<MODELQuanLyCongViec_Loi>
    //        {
    //            Error = true,
    //            Message = "Tạo mới không được truyền Id lỗi đã tồn tại."
    //        };
    //    }

    //    if (!string.IsNullOrWhiteSpace(request.HanhDong)
    //        && !string.Equals(
    //            request.HanhDong,
    //            "save",
    //            StringComparison.OrdinalIgnoreCase))
    //    {
    //        return new BaseResponse<MODELQuanLyCongViec_Loi>
    //        {
    //            Error = true,
    //            Message = "Thao tác tạo mới không hợp lệ."
    //        };
    //    }

    //    request.HanhDong = "save";

    //    // Dùng chung xử lý trong hàm hiện có, không thêm hàm mới.
    //    return Update(request);
    //}
    //public BaseResponse<MODELQuanLyCongViec_Loi> Update(PostQuanLyCongViec_LoiRequest request)
    //{
    //    var response = new BaseResponse<MODELQuanLyCongViec_Loi>();
    //    try
    //    {
    //        var isExist = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI>()
    //            .Find(x => x.Id != request.Id && x.TenGoi == request.TenGoi && x.CongViecId == request.CongViecId && !x.IsDeleted);
    //        if (isExist is not null)
    //        {
    //            throw new Exception("Dữ liệu đã tồn tại");
    //        }
    //        var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI>().Find(x => x.Id == request.Id);
    //        if (update is not null)
    //        {
    //            _mapper.Map(request, update);
    //            update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
    //            update.NgaySua = DateTime.Now;

    //            _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI>().Update(update);
    //            #region Thêm tài liệu đính kèm
    //            var dinhKemIds = JsonSerializer.Deserialize<List<Guid>>(request.TepDinhKemLoiIDs);
    //            var ListDinhKemCanXoa = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI_TEPDINHKEM>().GetAll(x => x.LienKetId == update.Id
    //                && !dinhKemIds.Any(y => y == x.Id)).ToList();
    //            foreach (var attachment in ListDinhKemCanXoa)
    //            {
    //                string fileDelete = Path.Combine(_webHostEnvironment.WebRootPath, attachment.Url);
    //                if (System.IO.File.Exists(fileDelete))
    //                    MODELS.COMMON.TepThungRac.Giu(fileDelete);   // 06/12/2026: vào thùng rác (phục hồi được) thay vì xoá hẳn
    //            }
    //            _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI_TEPDINHKEM>().DeleteRange(ListDinhKemCanXoa);

    //            List<MODELTepDinhKem> lstAttachment = new();
    //            lstAttachment = MODELS.COMMON.CommonFunc.UploadData(update.Id, _webHostEnvironment.WebRootPath, "QUANLYCONGVIEC_LOI", request.FolderUploadLoi);
    //            foreach (var attachment in lstAttachment)
    //            {
    //                ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI_TEPDINHKEM tepDinhKem = new()
    //                {
    //                    Id = attachment.Id,
    //                    LienKetId = update.Id,
    //                    TenFile = attachment.TenFile,
    //                    TenMoRong = attachment.TenMoRong,
    //                    DoLon = attachment.DoLon.Value,
    //                    Url = attachment.Url
    //                };
    //                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI_TEPDINHKEM>().Add(tepDinhKem);
    //            }
    //            #endregion
    //            _unitOfWork.Commit();

    //            response.Data = _mapper.Map<MODELQuanLyCongViec_Loi>(update);
    //        }
    //        else
    //        {
    //            throw new Exception("Không tìm thấy dữ liệu");
    //        }
    //    }
    //    catch (Exception ex)
    //    {
    //        response.Error = true;
    //        response.Message = ex.Message;
    //    }

    //    return response;
    //}

    //DELETE
    public BaseResponse<MODELQuanLyCongViec_Loi> Insert(
            PostQuanLyCongViec_LoiRequest request)
    {
        var response = new BaseResponse<MODELQuanLyCongViec_Loi>();
        try
        {
            if (request == null || !request.CongViecId.HasValue
                || request.CongViecId == Guid.Empty || !request.ChiTietCongViecId.HasValue)
                throw new Exception("Vui lòng chọn công việc và công việc chi tiết.");

            var userName = _contextAccessor.HttpContext?.User?.Identity?.Name;
            if (string.IsNullOrWhiteSpace(userName))
                throw new Exception("Phiên đăng nhập không hợp lệ.");

            var taiKhoanRepo = _unitOfWork.GetRepository<TAIKHOAN>();
            var loiRepo = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC_LOI>();
            var congViecRepo = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>();
            var chiTietRepo = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC_CHITIET>();
            var me = taiKhoanRepo.Find(x => x.UserName == userName)
                ?? throw new Exception("Không tìm thấy tài khoản đăng nhập.");
            var congViec = congViecRepo.Find(x => x.Id == request.CongViecId && !x.IsDeleted)
                ?? throw new Exception("Công việc không tồn tại.");
            var chiTiet = chiTietRepo.Find(x => x.Id == request.ChiTietCongViecId
                && x.CongViecId == congViec.Id && x.IsDeleted != true)
                ?? throw new Exception("Chi tiết công việc không hợp lệ.");
            var nguoiThucHien = taiKhoanRepo.Find(x => x.Id == congViec.NguoiThucHienId)
                ?? throw new Exception("Không tìm thấy người thực hiện.");

            if (congViec.TrangThaiId == 6)
                throw new Exception("Công việc đã hoàn thành, không được tạo lỗi.");
            if (congViec.AssignTo != me.Id || congViec.NguoiThucHienId == me.Id)
                throw new Exception("Chỉ người đang được giao kiểm tra, khác người thực hiện, được tạo lỗi.");
            var thaoTac = string.IsNullOrWhiteSpace(request.ThaoTac)
                ? "LUU" : request.ThaoTac.Trim().ToUpperInvariant();
            if (thaoTac != "LUU")
                throw new Exception("Tạo lần kiểm tra lại phải gọi Update với Id lần xử lý mới nhất.");
            if (string.IsNullOrWhiteSpace(request.TenGoi) || request.TenGoi.Trim().Length > 500)
                throw new Exception("Tên kết quả bắt buộc nhập, tối đa 500 ký tự.");
            if (string.IsNullOrWhiteSpace(request.MoTa))
                throw new Exception("Mô tả bắt buộc nhập.");
            if (!request.IsCoLoi.HasValue)
                throw new Exception("Vui lòng chọn kết quả kiểm tra.");
            if (request.SoGioTest < 0 || double.IsNaN(request.SoGioTest)
                || double.IsInfinity(request.SoGioTest))
                throw new Exception("Số giờ test không hợp lệ.");
            if (request.IsCoLoi == true && !(request.MucDoId >= 1 && request.MucDoId <= 3))
                throw new Exception("Vui lòng chọn mức độ lỗi hợp lệ.");
            if (request.IsOT && string.IsNullOrWhiteSpace(request.LyDoOT))
                throw new Exception("Vui lòng nhập lý do OT.");

            var now = DateTime.Now;
            var target = new DUAN_QUANLYCONGVIEC_LOI
            {
                Id = Guid.NewGuid(),
                CongViecId = congViec.Id,
                ChiTietCongViecId = chiTiet.Id,
                ParentLoiId = null,
                LanXuLy = 1,
                TenGoi = request.TenGoi.Trim(),
                MoTa = request.MoTa.Trim(),
                NgayTest = request.NgayTest,
                SoGioTest = request.SoGioTest,
                IsCoLoi = request.IsCoLoi.Value,
                MucDoId = request.IsCoLoi == true ? request.MucDoId : null,
                IsOT = request.IsOT,
                LyDoOT = request.IsOT ? request.LyDoOT : null,
                YeuCauTest = request.YeuCauTest,
                YeuCauFix = request.YeuCauFix,
                MucDoUuTienId = request.MucDoUuTienId,
                LoaiKetQuaId = request.IsCoLoi.Value ? 1 : 4,
                TrangThaiXuLyId = request.IsCoLoi.Value ? 1 : 6,
                NgayFix = null,
                SoGioFix = null,
                TrangThaiId = !request.IsCoLoi.Value,
                NgayHoanTat = request.IsCoLoi == false ? now : (DateTime?)null,
                NguoiTao = userName,
                NgayTao = now,
                NguoiSua = userName,
                NgaySua = now,
                NguoiKiemTraId = me.Id,
                IsDeleted = false
            };
            // Không nhận ngày/giờ fix, trạng thái, creator hoặc lần xử lý từ client.
            loiRepo.Add(target);
            var capNhatTep = request.IsTepDinhKemLoi;
            if (capNhatTep)
            {
                if (!Guid.TryParse(request.FolderUploadLoi, out var folderId))
                    throw new Exception("Thư mục tải tệp không hợp lệ.");

                var tepRepo = _unitOfWork
                    .GetRepository<DUAN_QUANLYCONGVIEC_LOI_TEPDINHKEM>();

                var tepHienTai = tepRepo
                    .GetAll(x => x.LienKetId == target.Id)
                    .ToList();

                var keepIds = JsonSerializer.Deserialize<List<Guid>>(
                    request.TepDinhKemLoiIDs ?? "[]") ?? new List<Guid>();

                if (keepIds.Except(tepHienTai.Select(x => x.Id)).Any())
                {
                    throw new Exception(
                        "Có tệp đính kèm không thuộc lần xử lý hiện tại.");
                }

                var tepCanXoa = tepHienTai
                    .Where(x => !keepIds.Contains(x.Id))
                    .ToList();

                tepRepo.DeleteRange(tepCanXoa);

                // Giữ cơ chế xử lý tệp hiện có của dự án.
                var uploaded = MODELS.COMMON.CommonFunc.UploadData(
                    target.Id,
                    _webHostEnvironment.WebRootPath,
                    "QUANLYCONGVIEC_LOI",
                    folderId.ToString());

                foreach (var file in uploaded)
                {
                    tepRepo.Add(new DUAN_QUANLYCONGVIEC_LOI_TEPDINHKEM
                    {
                        Id = file.Id,
                        LienKetId = target.Id,
                        TenFile = file.TenFile,
                        TenMoRong = file.TenMoRong,
                        DoLon = file.DoLon ?? 0,
                        Url = file.Url
                    });
                }

                var jsonFiles = new List<object>();

                jsonFiles.AddRange(
                    tepHienTai
                        .Where(x => keepIds.Contains(x.Id))
                        .Select(x => (object)new
                        {
                            x.Id,
                            x.TenFile,
                            x.TenMoRong,
                            x.DoLon,
                            x.Url
                        }));

                jsonFiles.AddRange(
                    uploaded.Select(x => (object)new
                    {
                        x.Id,
                        x.TenFile,
                        x.TenMoRong,
                        x.DoLon,
                        x.Url
                    }));

                // Không ghi trực tiếp JSON tùy ý do client gửi.
                target.TapTinDinhKemJson = JsonSerializer.Serialize(jsonFiles);
            }


            var tatCaLoi = loiRepo.GetAll(x => x.CongViecId == congViec.Id && !x.IsDeleted).ToList();
            // Bổ sung đúng một lần kể cả repository trả kèm entity đang theo dõi.
            tatCaLoi.RemoveAll(x => x.Id == target.Id);
            tatCaLoi.Add(target);
            var tatCaChiTiet = chiTietRepo.GetAll(x => x.CongViecId == congViec.Id
                && x.IsDeleted != true).ToList();
            tatCaChiTiet.RemoveAll(x => x.Id == chiTiet.Id);
            tatCaChiTiet.Add(chiTiet);
            var luuFix = false;
            // Tính trạng thái theo bản ghi kiểm tra mới nhất của từng chuỗi lỗi (bỏ qua lịch sử cũ).
            var cacLanTestMoiNhat = tatCaLoi
                .GroupBy(x => x.ParentLoiId ?? x.Id)
                .Select(g => g.OrderByDescending(x => x.LanXuLy)
                              .ThenByDescending(x => x.NgayTao)
                              .ThenByDescending(x => x.Id)
                              .First())
                .ToList();

            var loiCuaChiTiet = cacLanTestMoiNhat
                .Where(x => x.ChiTietCongViecId == chiTiet.Id)
                .ToList();

            chiTiet.TrangThaiId =
                loiCuaChiTiet.Count > 0
                && loiCuaChiTiet.All(x => x.TrangThaiId == true || !x.IsCoLoi)
                    ? 6
                    : 5;

            chiTiet.NgaySua = now;
            chiTiet.NguoiSua = userName;

            chiTietRepo.Update(chiTiet);

            // Trạng thái cha và người nhận tính trên các lần kiểm tra mới nhất.
            var tatCaChiTietDaKiemTra =
                tatCaChiTiet.Count > 0
                && tatCaChiTiet.All(ct => cacLanTestMoiNhat.Any(x => x.ChiTietCongViecId == ct.Id));

            var tatCaLoiDaDong =
                cacLanTestMoiNhat.Count > 0
                && cacLanTestMoiNhat.All(x => x.TrangThaiId == true || !x.IsCoLoi);

            var tatCaChiTietDaHoanThanh =
                tatCaChiTiet.Count > 0
                && tatCaChiTiet.All(x => x.TrangThaiId == 6);

            var choLanhDaoDuyet =
                !luuFix
                && tatCaChiTietDaKiemTra
                && tatCaLoiDaDong
                && tatCaChiTietDaHoanThanh;

            var coLoiDangMo = cacLanTestMoiNhat.Any(x => x.IsCoLoi && x.TrangThaiId != true);

            Guid? nguoiNhanId = null;
            if (choLanhDaoDuyet)
            {
                // Ưu tiên 1: quản lý trực tiếp của người thực hiện.
                var quanLyTrucTiepId = nguoiThucHien.NguoiQuanLyId;

                if (quanLyTrucTiepId.HasValue
                    && quanLyTrucTiepId.Value != Guid.Empty
                    && quanLyTrucTiepId.Value != nguoiThucHien.Id)
                {
                    var quanLy = taiKhoanRepo.Find(
                        x => x.Id == quanLyTrucTiepId.Value);

                    if (quanLy != null)
                        nguoiNhanId = quanLy.Id;
                }

                // Ưu tiên 2: quản lý trong bảng liên kết.
                if (!nguoiNhanId.HasValue)
                {
                    var quanLyLienKet = _unitOfWork
                        .GetRepository<TAIKHOAN_NGUOIQUANLY>()
                        .GetAll(x => x.TaiKhoanId == nguoiThucHien.Id)
                        .ToList();

                    // Giữ thứ tự xác định của mã hiện tại.
                    // Nếu có cột ưu tiên nghiệp vụ, dùng cột đó thay Guid.
                    foreach (var lienKet in quanLyLienKet
                                 .OrderBy(x => x.NguoiQuanLyId))
                    {
                        var quanLy = taiKhoanRepo.Find(
                            x => x.Id == lienKet.NguoiQuanLyId);

                        if (quanLy == null
                            || quanLy.Id == Guid.Empty
                            || quanLy.Id == nguoiThucHien.Id)
                        {
                            continue;
                        }

                        nguoiNhanId = quanLy.Id;
                        break;
                    }
                }

                // Ưu tiên 3: tài khoản ceo khi không có quản lý hợp lệ.
                if (!nguoiNhanId.HasValue)
                {
                    var ceo = taiKhoanRepo.Find(x => x.UserName == "ceo");

                    if (ceo == null || ceo.Id == Guid.Empty)
                        throw new Exception(
                            "Không tìm thấy người quản lý hoặc tài khoản ceo để chuyển duyệt.");

                    nguoiNhanId = ceo.Id;
                }
            }
            else if (coLoiDangMo)
            {
                // Có lỗi: tự động chuyển về cho người thực hiện (Dev) sửa
                nguoiNhanId = nguoiThucHien.Id;
            }
            else
            {
                // Không có lỗi nhưng chưa test hết các chi tiết khác: giữ cho Tester tiếp tục kiểm tra
                nguoiNhanId = me.Id;
            }

            if (!nguoiNhanId.HasValue || nguoiNhanId.Value == Guid.Empty)
                throw new Exception("Không xác định được người nhận xử lý công việc.");

            if (congViec.AssignTo != nguoiNhanId.Value)
            {
                congViec.SenderId = me.Id;
            }
            congViec.AssignTo = nguoiNhanId.Value;
            congViec.TrangThaiId = coLoiDangMo ? 5 : 4;
            congViec.NgaySua = now; congViec.NguoiSua = userName;
            congViecRepo.Update(congViec);
            var result = _mapper.Map<MODELQuanLyCongViec_Loi>(target);

            _unitOfWork.Commit();
            response.Data = result;
        }
        catch (Exception ex)
        {
            response.Error = true; response.Message = ex.Message;
        }
        return response;
    }
    //public BaseResponse<MODELQuanLyCongViec_Loi> Update(
    //PostQuanLyCongViec_LoiRequest request)
    //{
    //    var response = new BaseResponse<MODELQuanLyCongViec_Loi>();

    //    try
    //    {
    //        if (request == null)
    //        {
    //            throw new Exception("Không có dữ liệu.");
    //        }

    //        var userName = _contextAccessor.HttpContext?
    //            .User?
    //            .Identity?
    //            .Name;

    //        if (string.IsNullOrWhiteSpace(userName))
    //        {
    //            throw new Exception("Bạn chưa đăng nhập.");
    //        }

    //        var me = _unitOfWork.GetRepository<TAIKHOAN>()
    //            .Find(x => x.UserName == userName);

    //        if (me == null)
    //        {
    //            throw new Exception("Không tìm thấy tài khoản đăng nhập.");
    //        }

    //        using var transaction = new TransactionScope(
    //            TransactionScopeOption.Required,
    //            new TransactionOptions
    //            {
    //                IsolationLevel = IsolationLevel.Serializable,
    //                Timeout = TimeSpan.FromSeconds(60)
    //            });

    //        var now = DateTime.Now;

    //        var action = string.IsNullOrWhiteSpace(request.HanhDong)
    //            ? "save"
    //            : request.HanhDong.Trim().ToLowerInvariant();

    //        if (action != "save"
    //            && action != "fix"
    //            && action != "agree"
    //            && action != "retest")
    //        {
    //            throw new Exception("Thao tác không hợp lệ.");
    //        }

    //        bool isInsert = request.Id == Guid.Empty;

    //        var loiRepository = _unitOfWork
    //            .GetRepository<DUAN_QUANLYCONGVIEC_LOI>();

    //        var congViecRepository = _unitOfWork
    //            .GetRepository<DUAN_QUANLYCONGVIEC>();

    //        var chiTietRepository = _unitOfWork
    //            .GetRepository<DUAN_QUANLYCONGVIEC_CHITIET>();

    //        var tepRepository = _unitOfWork
    //            .GetRepository<DUAN_QUANLYCONGVIEC_LOI_TEPDINHKEM>();

    //        DUAN_QUANLYCONGVIEC_LOI loi;
    //        DUAN_QUANLYCONGVIEC congViec;
    //        DUAN_QUANLYCONGVIEC_CHITIET chiTiet;

    //        // =====================================================
    //        // 1. Xác định dữ liệu gốc từ DB
    //        // =====================================================

    //        if (isInsert)
    //        {
    //            if (action != "save")
    //            {
    //                throw new Exception(
    //                    "Tạo mới chỉ được thực hiện thao tác lưu kiểm tra.");
    //            }

    //            if (request.ParentLoiId.HasValue)
    //            {
    //                throw new Exception(
    //                    "Hãy sử dụng nút Kiểm tra lại trên lỗi hiện có.");
    //            }

    //            if (!request.ChiTietCongViecId.HasValue
    //                || request.ChiTietCongViecId == Guid.Empty)
    //            {
    //                throw new Exception("Vui lòng chọn chi tiết công việc.");
    //            }

    //            chiTiet = chiTietRepository.Find(x =>
    //                x.Id == request.ChiTietCongViecId.Value
    //                && x.IsDeleted != true);

    //            if (chiTiet == null)
    //            {
    //                throw new Exception("Không tìm thấy chi tiết công việc.");
    //            }

    //            if (request.CongViecId.HasValue
    //                && request.CongViecId.Value != chiTiet.CongViecId)
    //            {
    //                throw new Exception(
    //                    "Chi tiết không thuộc công việc được chọn.");
    //            }

    //            congViec = congViecRepository.Find(x =>
    //                x.Id == chiTiet.CongViecId
    //                && !x.IsDeleted);

    //            loi = new DUAN_QUANLYCONGVIEC_LOI
    //            {
    //                Id = Guid.NewGuid(),
    //                CongViecId = chiTiet.CongViecId,
    //                ChiTietCongViecId = chiTiet.Id,

    //                ParentLoiId = null,
    //                LanXuLy = 1,

    //                NguoiTao = userName,
    //                NgayTao = now,
    //                IsDeleted = false
    //            };
    //        }
    //        else
    //        {
    //            loi = loiRepository.Find(x =>
    //                x.Id == request.Id
    //                && !x.IsDeleted);

    //            if (loi == null)
    //            {
    //                throw new Exception("Không tìm thấy lỗi.");
    //            }

    //            // Quan hệ lấy từ bản ghi lỗi, không lấy từ request.
    //            congViec = congViecRepository.Find(x =>
    //                x.Id == loi.CongViecId
    //                && !x.IsDeleted);

    //            if (!loi.ChiTietCongViecId.HasValue)
    //            {
    //                throw new Exception(
    //                    "Lỗi chưa được liên kết với chi tiết công việc.");
    //            }

    //            chiTiet = chiTietRepository.Find(x =>
    //                x.Id == loi.ChiTietCongViecId.Value
    //                && x.CongViecId == loi.CongViecId
    //                && x.IsDeleted != true);

    //            if (chiTiet == null)
    //            {
    //                throw new Exception(
    //                    "Chi tiết công việc không tồn tại hoặc không hợp lệ.");
    //            }
    //        }

    //        if (congViec == null)
    //        {
    //            throw new Exception("Không tìm thấy công việc cha.");
    //        }

    //        if (congViec.TrangThaiId == 6)
    //        {
    //            throw new Exception(
    //                "Công việc đã hoàn thành, không được cập nhật lỗi.");
    //        }

    //        if (!congViec.NguoiThucHienId.HasValue
    //            || congViec.NguoiThucHienId == Guid.Empty)
    //        {
    //            throw new Exception("Công việc chưa có người thực hiện.");
    //        }

    //        if (congViec.AssignTo != me.Id)
    //        {
    //            throw new Exception(
    //                "Bạn không phải người đang được giao xử lý công việc.");
    //        }

    //        // =====================================================
    //        // 2. Xác định quyền
    //        // =====================================================

    //        bool isNguoiThucHien =
    //            congViec.NguoiThucHienId.Value == me.Id;

    //        bool isNguoiTaoLoi =
    //            string.Equals(
    //                loi.NguoiTao,
    //                userName,
    //                StringComparison.OrdinalIgnoreCase)
    //            || (
    //                Guid.TryParse(loi.NguoiTao, out var nguoiTaoId)
    //                && nguoiTaoId == me.Id
    //            );

    //        bool canFix =
    //            !isInsert
    //            && isNguoiThucHien
    //            && loi.TrangThaiId != true;

    //        bool canTest =
    //            !isNguoiThucHien
    //            && (isInsert || isNguoiTaoLoi)
    //            && loi.TrangThaiId != true;

    //        if (!isInsert && loi.TrangThaiId == true)
    //        {
    //            throw new Exception(
    //                "Lỗi đã đóng. Không được cập nhật hoặc mở lại lỗi này.");
    //        }

    //        if (isInsert && !canTest)
    //        {
    //            throw new Exception(
    //                "Người thực hiện không được tự tạo kết quả kiểm tra.");
    //        }

    //        // Tương thích FE cũ: người thực hiện bấm Cập nhật.
    //        if (!isInsert && action == "save" && canFix)
    //        {
    //            action = "fix";
    //        }

    //        // =====================================================
    //        // 3. Đọc toàn bộ lỗi và xác định chuỗi xử lý
    //        // =====================================================

    //        var danhSachLoi = loiRepository
    //            .GetAll(x =>
    //                x.CongViecId == congViec.Id
    //                && !x.IsDeleted)
    //            .ToList();

    //        var danhSachChiTiet = chiTietRepository
    //            .GetAll(x =>
    //                x.CongViecId == congViec.Id
    //                && x.IsDeleted != true)
    //            .ToList();

    //        var chuoiLoi = new List<DUAN_QUANLYCONGVIEC_LOI>();

    //        Guid loiGocId = loi.ParentLoiId ?? loi.Id;

    //        if (!isInsert)
    //        {
    //            // Đồng bộ bản ghi dùng để tổng hợp, kể cả repository
    //            // trả GetAll dạng không tracking.
    //            danhSachLoi.RemoveAll(x => x.Id == loi.Id);
    //            danhSachLoi.Add(loi);

    //            chuoiLoi = danhSachLoi
    //                .Where(x =>
    //                    x.Id == loiGocId
    //                    || x.ParentLoiId == loiGocId)
    //                .ToList();

    //            var loiGoc = chuoiLoi.FirstOrDefault(x =>
    //                x.Id == loiGocId);

    //            if (loiGoc == null
    //                || chuoiLoi.Any(x =>
    //                    x.ChiTietCongViecId != loi.ChiTietCongViecId))
    //            {
    //                throw new Exception("Chuỗi lịch sử xử lý lỗi không hợp lệ.");
    //            }

    //            if (chuoiLoi.Any(x => x.LanXuLy > loi.LanXuLy))
    //            {
    //                throw new Exception(
    //                    "Đã có lần kiểm tra mới hơn. Vui lòng mở lần mới nhất.");
    //            }
    //        }

    //        // =====================================================
    //        // 4. Xử lý theo thao tác
    //        // =====================================================

    //        bool themDongMoi = isInsert;

    //        if (action == "fix")
    //        {
    //            if (!canFix)
    //            {
    //                throw new Exception(
    //                    "Chỉ người thực hiện đang được giao việc "
    //                    + "mới được cập nhật kết quả fix.");
    //            }

    //            if (!request.NgayFix.HasValue)
    //            {
    //                throw new Exception("Vui lòng nhập ngày fix.");
    //            }

    //            if (request.SoGioFix < 0
    //                || double.IsNaN(request.SoGioFix)
    //                || double.IsInfinity(request.SoGioFix))
    //            {
    //                throw new Exception("Số giờ fix không hợp lệ.");
    //            }

    //            // Chỉ cập nhật các trường thuộc người thực hiện.
    //            loi.NgayFix = request.NgayFix;
    //            loi.SoGioFix = request.SoGioFix;
    //            loi.TrangThaiId = false;

    //            // Không cập nhật TenGoi, MoTa, IsCoLoi,
    //            // NgayTest, SoGioTest, IsOT, LyDoOT...
    //        }
    //        else if (action == "agree")
    //        {
    //            if (!canTest || isInsert)
    //            {
    //                throw new Exception(
    //                    "Chỉ người tạo lỗi đang được giao việc "
    //                    + "mới được đồng ý kết quả.");
    //            }

    //            if (!loi.NgayFix.HasValue || !loi.SoGioFix.HasValue)
    //            {
    //                throw new Exception(
    //                    "Chưa có kết quả fix để kiểm tra.");
    //            }

    //            // Khi kết quả cuối được chấp nhận, đóng những lần
    //            // còn mở trong cùng chuỗi lỗi.
    //            // Không thay đổi nội dung và minh chứng từng lần.
    //            foreach (var item in chuoiLoi.Where(x =>
    //                x.TrangThaiId != true))
    //            {
    //                item.TrangThaiId = true;
    //                item.NgayHoanTat = now;
    //                item.NguoiSua = userName;
    //                item.NgaySua = now;

    //                loiRepository.Update(item);
    //            }

    //            loi.TrangThaiId = true;
    //            loi.NgayHoanTat = now;
    //        }
    //        else
    //        {
    //            // save hoặc retest
    //            if (!canTest)
    //            {
    //                throw new Exception(
    //                    "Bạn không có quyền cập nhật nội dung kiểm tra.");
    //            }

    //            if (string.IsNullOrWhiteSpace(request.TenGoi)
    //                || request.TenGoi.Trim().Length > 500)
    //            {
    //                throw new Exception(
    //                    "Tên lỗi bắt buộc nhập và không vượt quá 500 ký tự.");
    //            }

    //            if (string.IsNullOrWhiteSpace(request.MoTa))
    //            {
    //                throw new Exception("Vui lòng nhập mô tả kiểm tra.");
    //            }

    //            if (!request.IsCoLoi.HasValue)
    //            {
    //                throw new Exception(
    //                    "Vui lòng chọn kết quả có lỗi hoặc không có lỗi.");
    //            }

    //            if (request.IsCoLoi == true
    //                && (
    //                    !request.MucDoId.HasValue
    //                    || request.MucDoId.Value < 1
    //                    || request.MucDoId.Value > 3
    //                ))
    //            {
    //                throw new Exception("Vui lòng chọn mức độ lỗi hợp lệ.");
    //            }

    //            if (request.SoGioTest < 0
    //                || double.IsNaN(request.SoGioTest)
    //                || double.IsInfinity(request.SoGioTest))
    //            {
    //                throw new Exception("Số giờ test không hợp lệ.");
    //            }

    //            if (request.IsOT
    //                && string.IsNullOrWhiteSpace(request.LyDoOT))
    //            {
    //                throw new Exception("Vui lòng nhập lý do OT.");
    //            }

    //            if ((request.YeuCauTest?.Length ?? 0) > 500
    //                || (request.YeuCauFix?.Length ?? 0) > 500)
    //            {
    //                throw new Exception(
    //                    "Yêu cầu test/fix không được vượt quá 500 ký tự.");
    //            }

    //            if (action == "retest")
    //            {
    //                if (isInsert)
    //                {
    //                    throw new Exception(
    //                        "Kiểm tra lại phải thực hiện trên lỗi hiện có.");
    //                }

    //                if (!loi.NgayFix.HasValue || !loi.SoGioFix.HasValue)
    //                {
    //                    throw new Exception(
    //                        "Chưa có kết quả fix để kiểm tra lại.");
    //                }

    //                if (request.IsCoLoi != true)
    //                {
    //                    throw new Exception(
    //                        "Không đồng ý kết quả phải ghi nhận còn lỗi.");
    //                }

    //                var lanXuLyMoi = Math.Max(
    //                    1,
    //                    chuoiLoi.Max(x => x.LanXuLy)) + 1;

    //                // Tạo dòng mới, không sửa nội dung dòng cũ.
    //                loi = new DUAN_QUANLYCONGVIEC_LOI
    //                {
    //                    Id = Guid.NewGuid(),
    //                    CongViecId = congViec.Id,
    //                    ChiTietCongViecId = chiTiet.Id,

    //                    ParentLoiId = loiGocId,
    //                    LanXuLy = lanXuLyMoi,

    //                    NguoiTao = userName,
    //                    NgayTao = now,
    //                    IsDeleted = false,

    //                    NgayFix = null,
    //                    SoGioFix = null,
    //                    TapTinDinhKemJson = null
    //                };

    //                themDongMoi = true;
    //            }
    //            else
    //            {
    //                if (!isInsert && loi.NgayFix.HasValue)
    //                {
    //                    throw new Exception(
    //                        "Đã có kết quả fix. "
    //                        + "Hãy chọn Đồng ý kết quả hoặc Kiểm tra lại.");
    //                }

    //                if (isInsert
    //                    && danhSachLoi.Any(x =>
    //                        x.ChiTietCongViecId == chiTiet.Id
    //                        && x.TrangThaiId != true))
    //                {
    //                    throw new Exception(
    //                        "Chi tiết đang có lỗi chưa đóng. "
    //                        + "Vui lòng tiếp tục lần xử lý hiện có.");
    //                }
    //            }

    //            // Chỉ gán các trường thuộc người kiểm tra.
    //            loi.TenGoi = request.TenGoi.Trim();
    //            loi.MoTa = request.MoTa;

    //            loi.NgayTest = request.NgayTest;
    //            loi.SoGioTest = request.SoGioTest;

    //            loi.IsCoLoi = request.IsCoLoi.Value;
    //            loi.MucDoId = request.MucDoId;

    //            loi.IsOT = request.IsOT;
    //            loi.LyDoOT = request.IsOT
    //                ? request.LyDoOT
    //                : null;

    //            loi.YeuCauTest = request.YeuCauTest;
    //            loi.YeuCauFix = request.YeuCauFix;
    //            loi.MucDoUuTienId = request.MucDoUuTienId;

    //            loi.NguoiKiemTraId = me.Id;

    //            loi.TrangThaiId = !loi.IsCoLoi;
    //            loi.NgayHoanTat = loi.TrangThaiId == true
    //                ? now
    //                : null;

    //            // Không nhận NgayFix, SoGioFix từ người kiểm tra.
    //        }

    //        // =====================================================
    //        // 5. Tệp đính kèm
    //        // =====================================================

    //        // agree không thay đổi minh chứng.
    //        // retest tạo vòng mới nhưng không mang tệp vòng cũ sang.
    //        if ((action == "save" || action == "fix")
    //            && request.IsTepDinhKemLoi)
    //        {
    //            if (!Guid.TryParse(request.FolderUploadLoi, out _))
    //            {
    //                throw new Exception("Thư mục tải lên không hợp lệ.");
    //            }

    //            var tepGiuLaiIds = JsonSerializer
    //                .Deserialize<List<Guid>>(
    //                    string.IsNullOrWhiteSpace(request.TepDinhKemLoiIDs)
    //                        ? "[]"
    //                        : request.TepDinhKemLoiIDs)
    //                ?? new List<Guid>();

    //            tepGiuLaiIds = tepGiuLaiIds.Distinct().ToList();

    //            var tepHienCo = tepRepository
    //                .GetAll(x => x.LienKetId == loi.Id)
    //                .ToList();

    //            if (tepGiuLaiIds.Any(id =>
    //                !tepHienCo.Any(x => x.Id == id)))
    //            {
    //                throw new Exception(
    //                    "Tệp đính kèm không thuộc lần xử lý hiện tại.");
    //            }

    //            var tepCanXoa = tepHienCo
    //                .Where(x => !tepGiuLaiIds.Contains(x.Id))
    //                .ToList();

    //            tepRepository.DeleteRange(tepCanXoa);

    //            var tepMoi = MODELS.COMMON.CommonFunc.UploadData(
    //                loi.Id,
    //                _webHostEnvironment.WebRootPath,
    //                "QUANLYCONGVIEC_LOI",
    //                request.FolderUploadLoi);

    //            foreach (var item in tepMoi)
    //            {
    //                tepRepository.Add(
    //                    new DUAN_QUANLYCONGVIEC_LOI_TEPDINHKEM
    //                    {
    //                        Id = item.Id,
    //                        LienKetId = loi.Id,
    //                        TenFile = item.TenFile,
    //                        TenMoRong = item.TenMoRong,
    //                        DoLon = item.DoLon ?? 0,
    //                        Url = item.Url
    //                    });
    //            }

    //            // Tạo JSON bằng metadata server đã kiểm soát,
    //            // không ghi trực tiếp JSON đường dẫn client gửi.
    //            loi.TapTinDinhKemJson = JsonSerializer.Serialize(
    //                tepHienCo
    //                    .Where(x => tepGiuLaiIds.Contains(x.Id))
    //                    .Select(x => new
    //                    {
    //                        x.Id,
    //                        x.TenFile,
    //                        x.Url
    //                    })
    //                    .Concat(
    //                        tepMoi.Select(x => new
    //                        {
    //                            x.Id,
    //                            x.TenFile,
    //                            x.Url
    //                        }))
    //                    .ToList());

    //            // Không xóa file vật lý trước khi transaction DB hoàn tất.
    //        }

    //        // =====================================================
    //        // 6. Ghi nhận dòng lỗi
    //        // =====================================================

    //        loi.NguoiSua = userName;
    //        loi.NgaySua = now;

    //        if (themDongMoi)
    //        {
    //            loiRepository.Add(loi);
    //            danhSachLoi.Add(loi);
    //        }
    //        else
    //        {
    //            loiRepository.Update(loi);

    //            danhSachLoi.RemoveAll(x => x.Id == loi.Id);
    //            danhSachLoi.Add(loi);
    //        }

    //        // =====================================================
    //        // 7. Đồng bộ trạng thái chi tiết
    //        // =====================================================

    //        foreach (var item in danhSachChiTiet)
    //        {
    //            var loiTheoChiTiet = danhSachLoi
    //                .Where(x => x.ChiTietCongViecId == item.Id)
    //                .ToList();

    //            // Không tự hoàn thành chi tiết chưa có kết quả kiểm tra.
    //            if (loiTheoChiTiet.Count == 0)
    //            {
    //                continue;
    //            }

    //            var trangThaiMoi = loiTheoChiTiet.All(x =>
    //                x.TrangThaiId == true)
    //                    ? 6
    //                    : 5;

    //            if (item.TrangThaiId != trangThaiMoi)
    //            {
    //                item.TrangThaiId = trangThaiMoi;
    //                item.NguoiSua = userName;
    //                item.NgaySua = now;

    //                chiTietRepository.Update(item);
    //            }
    //        }

    //        // =====================================================
    //        // 8. Đồng bộ AssignTo công việc cha
    //        // =====================================================

    //        bool tatCaLoiDaDong =
    //            danhSachLoi.Count > 0
    //            && danhSachLoi.All(x => x.TrangThaiId == true);

    //        bool tatCaChiTietHoanThanh =
    //            danhSachChiTiet.Count > 0
    //            && danhSachChiTiet.All(x => x.TrangThaiId == 6);

    //        if (action == "fix")
    //        {
    //            // Fix vẫn để lỗi false, nhưng chuyển về người tạo lỗi
    //            // để họ được thực hiện bước đánh giá tiếp theo.
    //            var nguoiKiemTra = _unitOfWork
    //                .GetRepository<TAIKHOAN>()
    //                .Find(x => x.UserName == loi.NguoiTao);

    //            if (nguoiKiemTra == null
    //                && Guid.TryParse(loi.NguoiTao, out var testerId))
    //            {
    //                nguoiKiemTra = _unitOfWork
    //                    .GetRepository<TAIKHOAN>()
    //                    .Find(x => x.Id == testerId);
    //            }

    //            if (nguoiKiemTra == null
    //                || nguoiKiemTra.Id == congViec.NguoiThucHienId)
    //            {
    //                throw new Exception(
    //                    "Không tìm được người tạo lỗi hợp lệ "
    //                    + "để chuyển kiểm tra kết quả fix.");
    //            }

    //            congViec.AssignTo = nguoiKiemTra.Id;
    //            congViec.TrangThaiId = 4;
    //        }
    //        else if (tatCaLoiDaDong && tatCaChiTietHoanThanh)
    //        {
    //            var nguoiThucHien = _unitOfWork
    //                .GetRepository<TAIKHOAN>()
    //                .Find(x => x.Id == congViec.NguoiThucHienId.Value);

    //            Guid? lanhDaoId = nguoiThucHien?.NguoiQuanLyId;

    //            // Ưu tiên 1: Người quản lý trên TAIKHOAN.
    //            if (lanhDaoId.HasValue
    //                && (
    //                    lanhDaoId == Guid.Empty
    //                    || lanhDaoId == congViec.NguoiThucHienId
    //                    || _unitOfWork.GetRepository<TAIKHOAN>()
    //                        .Find(x => x.Id == lanhDaoId.Value) == null
    //                ))
    //            {
    //                lanhDaoId = null;
    //            }

    //            // Ưu tiên 2: Bảng quản lý nhiều cấp.
    //            if (!lanhDaoId.HasValue)
    //            {
    //                var danhSachQuanLy = _unitOfWork
    //                    .GetRepository<TAIKHOAN_NGUOIQUANLY>()
    //                    .GetAll(x =>
    //                        x.TaiKhoanId
    //                            == congViec.NguoiThucHienId.Value)
    //                    .OrderBy(x => x.NguoiQuanLyId)
    //                    .Select(x => (Guid?)x.NguoiQuanLyId)
    //                    .ToList();

    //                foreach (var id in danhSachQuanLy)
    //                {
    //                    if (!id.HasValue
    //                        || id == Guid.Empty
    //                        || id == congViec.NguoiThucHienId)
    //                    {
    //                        continue;
    //                    }

    //                    var taiKhoanQuanLy = _unitOfWork
    //                        .GetRepository<TAIKHOAN>()
    //                        .Find(x => x.Id == id.Value);

    //                    if (taiKhoanQuanLy != null)
    //                    {
    //                        lanhDaoId = taiKhoanQuanLy.Id;
    //                        break;
    //                    }
    //                }
    //            }

    //            // Ưu tiên 3: CEO.
    //            if (!lanhDaoId.HasValue)
    //            {
    //                var ceo = _unitOfWork
    //                    .GetRepository<TAIKHOAN>()
    //                    .Find(x => x.UserName == "ceo");

    //                lanhDaoId = ceo?.Id;
    //            }

    //            if (!lanhDaoId.HasValue || lanhDaoId == Guid.Empty)
    //            {
    //                throw new Exception(
    //                    "Không tìm thấy người quản lý hoặc tài khoản CEO.");
    //            }

    //            congViec.AssignTo = lanhDaoId.Value;

    //            // Chờ lãnh đạo duyệt hoàn thành,
    //            // không tự hoàn thành công việc cha.
    //            congViec.TrangThaiId = 5;
    //        }
    //        else
    //        {
    //            congViec.AssignTo = congViec.NguoiThucHienId;
    //            congViec.TrangThaiId = 4;
    //        }

    //        congViec.NguoiSua = userName;
    //        congViec.NgaySua = now;

    //        congViecRepository.Update(congViec);

    //        // Map trước commit để lỗi mapping không xảy ra
    //        // sau khi dữ liệu đã được ghi thành công.
    //        response.Data = _mapper.Map<MODELQuanLyCongViec_Loi>(loi);

    //        _unitOfWork.Commit();

    //        transaction.Complete();
    //    }
    //    catch (Exception ex)
    //    {
    //        response.Error = true;
    //        response.Message = ex.Message;
    //        response.Data = default;
    //    }

    //    return response;
    //}
    public BaseResponse<MODELQuanLyCongViec_Loi> Update(
 PostQuanLyCongViec_LoiRequest request)
    {
        var response = new BaseResponse<MODELQuanLyCongViec_Loi>();

        try
        {
            if (request == null || request.Id == Guid.Empty)
                throw new Exception("Mã lỗi không hợp lệ.");

            var userName = _contextAccessor.HttpContext?.User?.Identity?.Name;

            if (string.IsNullOrWhiteSpace(userName))
                throw new Exception("Phiên đăng nhập không hợp lệ.");

            var taiKhoanRepo = _unitOfWork.GetRepository<TAIKHOAN>();
            var loiRepo = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC_LOI>();
            var congViecRepo = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>();
            var chiTietRepo = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC_CHITIET>();

            var me = taiKhoanRepo.Find(x => x.UserName == userName);

            if (me == null)
                throw new Exception("Không tìm thấy tài khoản đăng nhập.");

            var entity = loiRepo.Find(
                x => x.Id == request.Id && !x.IsDeleted);

            if (entity == null)
                throw new Exception("Không tìm thấy lỗi.");

            // Truy ngược toàn bộ dữ liệu từ Id lỗi thật.
            var congViec = congViecRepo.Find(
                x => x.Id == entity.CongViecId && !x.IsDeleted);

            if (congViec == null)
                throw new Exception("Công việc không tồn tại.");

            var chiTiet = chiTietRepo.Find(
                x => x.Id == entity.ChiTietCongViecId
                     && x.CongViecId == congViec.Id
                     && x.IsDeleted != true);

            if (chiTiet == null)
                throw new Exception("Chi tiết công việc không hợp lệ.");

            if (request.CongViecId.HasValue
                && request.CongViecId != congViec.Id)
            {
                throw new Exception("Không được thay đổi công việc của lỗi.");
            }

            if (request.ChiTietCongViecId.HasValue
                && request.ChiTietCongViecId != chiTiet.Id)
            {
                throw new Exception("Không được thay đổi chi tiết của lỗi.");
            }

            if (congViec.TrangThaiId == 6)
                throw new Exception("Công việc đã hoàn thành, không được cập nhật.");

            var nguoiThucHien = taiKhoanRepo.Find(
                x => x.Id == congViec.NguoiThucHienId);

            if (nguoiThucHien == null)
                throw new Exception("Không tìm thấy người thực hiện.");

            var tatCaLoi = loiRepo.GetAll(
                    x => x.CongViecId == congViec.Id && !x.IsDeleted)
                .ToList();

            var tatCaChiTiet = chiTietRepo.GetAll(
                    x => x.CongViecId == congViec.Id && x.IsDeleted != true)
                .ToList();

            // Không phụ thuộc repository có trả cùng instance hay không.
            tatCaLoi.RemoveAll(x => x.Id == entity.Id);
            tatCaLoi.Add(entity);

            tatCaChiTiet.RemoveAll(x => x.Id == chiTiet.Id);
            tatCaChiTiet.Add(chiTiet);

            var rootId = entity.ParentLoiId ?? entity.Id;

            var chuoiXuLy = tatCaLoi
                .Where(x => x.Id == rootId || x.ParentLoiId == rootId)
                .ToList();

            var root = chuoiXuLy.FirstOrDefault(x => x.Id == rootId);

            if (root == null
                || root.ParentLoiId.HasValue
                || chuoiXuLy.Any(x => x.ChiTietCongViecId != chiTiet.Id))
            {
                throw new Exception("Chuỗi lịch sử lỗi không hợp lệ.");
            }

            var lanMoiNhat = chuoiXuLy
                .OrderByDescending(x => x.LanXuLy)
                .ThenByDescending(x => x.NgayTao)
                .ThenByDescending(x => x.Id)
                .First();

            if (lanMoiNhat.Id != entity.Id)
                throw new Exception("Chỉ được thao tác trên lần xử lý mới nhất.");

            var thaoTac = string.IsNullOrWhiteSpace(request.ThaoTac)
                ? "LUU"
                : request.ThaoTac.Trim().ToUpperInvariant();

            if (thaoTac != "LUU"
                && thaoTac != "DONG_Y"
                && thaoTac != "KIEM_TRA_LAI")
            {
                throw new Exception("Thao tác không hợp lệ.");
            }

            var laNguoiTao =
                string.Equals(
                    entity.NguoiTao?.Trim(),
                    userName,
                    StringComparison.OrdinalIgnoreCase)
                ||
                string.Equals(
                    entity.NguoiTao?.Trim(),
                    me.Id.ToString(),
                    StringComparison.OrdinalIgnoreCase);

            // Người thực hiện được cập nhật lại kết quả fix
            // của lần mới nhất khi lỗi và công việc chưa hoàn thành.
            // Điều kiện IsLatest đã được kiểm tra phía trên.
            var canFix =
                congViec.NguoiThucHienId == me.Id
                && congViec.TrangThaiId != 6
                && entity.TrangThaiId != true
                && entity.IsCoLoi;

            var canTest =
                congViec.AssignTo == me.Id
                && congViec.NguoiThucHienId != me.Id
                && laNguoiTao;

            if (entity.TrangThaiId == true && thaoTac != "KIEM_TRA_LAI")
            {
                throw new Exception(
                    "Kết quả đã đóng, không được cập nhật. Hãy tạo lần kiểm tra mới.");
            }

            var now = DateTime.Now;
            var target = entity;

            var taoLanMoi = false;
            var luuFix = false;
            var capNhatTep = false;

            if (thaoTac == "DONG_Y")
            {
                if (!canTest)
                    throw new Exception(
                        "Chỉ người tạo đang được giao mới được đồng ý kết quả.");

                if (!entity.NgayFix.HasValue)
                    throw new Exception("Chưa có kết quả fix để kiểm tra.");

                if (!string.IsNullOrWhiteSpace(request.TenGoi))
                {
                    if (request.TenGoi.Trim().Length > 500)
                        throw new Exception("Tên kết quả tối đa 500 ký tự.");
                    target.TenGoi = request.TenGoi.Trim();
                }

                if (!string.IsNullOrWhiteSpace(request.MoTa))
                    target.MoTa = request.MoTa.Trim();

                if (request.NgayTest.HasValue)
                    target.NgayTest = request.NgayTest;

                if (request.SoGioTest >= 0 && !double.IsNaN(request.SoGioTest) && !double.IsInfinity(request.SoGioTest))
                    target.SoGioTest = request.SoGioTest;

                // Đồng ý kết quả -> đạt, không còn lỗi
                target.IsCoLoi = false;
                target.MucDoId = null;
                target.LoaiKetQuaId = 4;
                target.TrangThaiXuLyId = 6;

                target.IsOT = request.IsOT;
                target.LyDoOT = request.IsOT ? request.LyDoOT : null;

                if (request.IsOT && string.IsNullOrWhiteSpace(target.LyDoOT))
                    throw new Exception("Vui lòng nhập lý do OT.");

                target.YeuCauTest = request.YeuCauTest;
                target.YeuCauFix = request.YeuCauFix;
                if (request.MucDoUuTienId.HasValue)
                    target.MucDoUuTienId = request.MucDoUuTienId;

                // Đóng các lần còn mở khi kết quả cuối cùng được chấp nhận.
                // Giữ nguyên nội dung test, ngày/giờ fix và tệp của từng lần.
                foreach (var item in chuoiXuLy.Where(x => x.TrangThaiId != true))
                {
                    item.TrangThaiId = true;
                    item.NgayHoanTat = now;
                    item.NgaySua = now;
                    item.NguoiSua = userName;

                    loiRepo.Update(item);
                }

                target.TrangThaiId = true;
                target.NgayHoanTat = now;

                capNhatTep = request.IsTepDinhKemLoi;
            }
            else if (thaoTac == "LUU" && canFix)
            {
                if (!entity.IsCoLoi)
                    throw new Exception("Kết quả không có lỗi không cần fix.");

                if (!request.NgayFix.HasValue)
                    throw new Exception("Vui lòng nhập ngày fix.");

                if (request.SoGioFix < 0
                    || double.IsNaN(request.SoGioFix)
                    || double.IsInfinity(request.SoGioFix))
                {
                    throw new Exception("Số giờ fix không hợp lệ.");
                }

                // Người thực hiện chỉ được sửa phần fix và tệp.
                target.NgayFix = request.NgayFix;
                target.SoGioFix = request.SoGioFix;
                target.LoaiKetQuaId = 2;
                target.TrangThaiXuLyId = 2;

                // Người kiểm tra mới có quyền xác nhận đã khắc phục.
                target.TrangThaiId = false;
                target.NgayHoanTat = null;

                luuFix = true;
                capNhatTep = request.IsTepDinhKemLoi;
            }
            else
            {
                if (!canTest)
                    throw new Exception("Bạn không có quyền ở lượt xử lý hiện tại.");

                if (thaoTac == "KIEM_TRA_LAI")
                {
                    if (entity.TrangThaiId != true && !entity.NgayFix.HasValue)
                        throw new Exception("Chưa có kết quả fix để kiểm tra lại.");

                    if (request.IsCoLoi != true)
                        throw new Exception(
                            "Không đồng ý kết quả phải chọn Có lỗi.");

                    // Không sửa dòng cũ; tạo dòng mới trong cùng chuỗi.
                    target = new DUAN_QUANLYCONGVIEC_LOI
                    {
                        Id = Guid.NewGuid(),
                        CongViecId = congViec.Id,
                        ChiTietCongViecId = chiTiet.Id,

                        ParentLoiId = rootId,
                        LanXuLy = chuoiXuLy.Max(x => x.LanXuLy) + 1,

                        NguoiTao = userName,
                        NgayTao = now,
                        NguoiKiemTraId = me.Id,
                        LoaiKetQuaId = 1,
                        TrangThaiXuLyId = 1,
                        NgayFix = null,
                        SoGioFix = null,
                        IsDeleted = false
                    };

                    taoLanMoi = true;
                }
                else
                {
                    // Sau fix không cho ghi đè nội dung test của lần cũ.
                    if (entity.NgayFix.HasValue)
                    {
                        throw new Exception(
                            "Hãy chọn Đồng ý kết quả hoặc Kiểm tra lại.");
                    }
                }

                if (string.IsNullOrWhiteSpace(request.TenGoi)
                    || request.TenGoi.Trim().Length > 500)
                {
                    throw new Exception(
                        "Tên kết quả bắt buộc nhập, tối đa 500 ký tự.");
                }

                if (string.IsNullOrWhiteSpace(request.MoTa))
                    throw new Exception("Mô tả bắt buộc nhập.");

                if (!request.IsCoLoi.HasValue)
                    throw new Exception("Vui lòng chọn kết quả kiểm tra.");

                if (request.SoGioTest < 0
                    || double.IsNaN(request.SoGioTest)
                    || double.IsInfinity(request.SoGioTest))
                {
                    throw new Exception("Số giờ test không hợp lệ.");
                }

                if (request.IsCoLoi == true
                    && !(request.MucDoId >= 1 && request.MucDoId <= 3))
                {
                    throw new Exception("Vui lòng chọn mức độ lỗi hợp lệ.");
                }

                if (request.IsOT && string.IsNullOrWhiteSpace(request.LyDoOT))
                    throw new Exception("Vui lòng nhập lý do OT.");

                target.TenGoi = request.TenGoi.Trim();
                target.MoTa = request.MoTa.Trim();

                target.NgayTest = request.NgayTest;
                target.SoGioTest = request.SoGioTest;

                target.IsCoLoi = request.IsCoLoi.Value;
                target.MucDoId = target.IsCoLoi ? request.MucDoId : null;

                target.IsOT = request.IsOT;
                target.LyDoOT = request.IsOT ? request.LyDoOT : null;

                target.YeuCauTest = request.YeuCauTest;
                target.YeuCauFix = request.YeuCauFix;
                target.MucDoUuTienId = request.MucDoUuTienId;
                target.LoaiKetQuaId = target.IsCoLoi ? 1 : 4;
                target.TrangThaiXuLyId = target.IsCoLoi ? 1 : 6;

                target.TrangThaiId = !target.IsCoLoi;
                target.NgayHoanTat =
                    target.TrangThaiId == true ? now : (DateTime?)null;

                capNhatTep = request.IsTepDinhKemLoi;
            }

            if (capNhatTep)
            {
                if (!Guid.TryParse(request.FolderUploadLoi, out var folderId))
                    throw new Exception("Thư mục tải tệp không hợp lệ.");

                var tepRepo = _unitOfWork
                    .GetRepository<DUAN_QUANLYCONGVIEC_LOI_TEPDINHKEM>();

                var tepHienTai = tepRepo
                    .GetAll(x => x.LienKetId == target.Id)
                    .ToList();

                var keepIds = JsonSerializer.Deserialize<List<Guid>>(
                    request.TepDinhKemLoiIDs ?? "[]") ?? new List<Guid>();

                if (keepIds.Except(tepHienTai.Select(x => x.Id)).Any())
                {
                    throw new Exception(
                        "Có tệp đính kèm không thuộc lần xử lý hiện tại.");
                }

                var tepCanXoa = tepHienTai
                    .Where(x => !keepIds.Contains(x.Id))
                    .ToList();

                tepRepo.DeleteRange(tepCanXoa);

                // Giữ cơ chế xử lý tệp hiện có của dự án.
                var uploaded = MODELS.COMMON.CommonFunc.UploadData(
                    target.Id,
                    _webHostEnvironment.WebRootPath,
                    "QUANLYCONGVIEC_LOI",
                    folderId.ToString());

                foreach (var file in uploaded)
                {
                    tepRepo.Add(new DUAN_QUANLYCONGVIEC_LOI_TEPDINHKEM
                    {
                        Id = file.Id,
                        LienKetId = target.Id,
                        TenFile = file.TenFile,
                        TenMoRong = file.TenMoRong,
                        DoLon = file.DoLon ?? 0,
                        Url = file.Url
                    });
                }

                var jsonFiles = new List<object>();

                jsonFiles.AddRange(
                    tepHienTai
                        .Where(x => keepIds.Contains(x.Id))
                        .Select(x => (object)new
                        {
                            x.Id,
                            x.TenFile,
                            x.TenMoRong,
                            x.DoLon,
                            x.Url
                        }));

                jsonFiles.AddRange(
                    uploaded.Select(x => (object)new
                    {
                        x.Id,
                        x.TenFile,
                        x.TenMoRong,
                        x.DoLon,
                        x.Url
                    }));

                // Không ghi trực tiếp JSON tùy ý do client gửi.
                target.TapTinDinhKemJson = JsonSerializer.Serialize(jsonFiles);
            }

            target.NgaySua = now;
            target.NguoiSua = userName;

            if (taoLanMoi)
            {
                loiRepo.Add(target);
                tatCaLoi.Add(target);
            }
            else
            {
                loiRepo.Update(target);
            }

            // Tính trạng thái theo bản ghi kiểm tra mới nhất của từng chuỗi lỗi (bỏ qua lịch sử cũ).
            var cacLanTestMoiNhat = tatCaLoi
                .GroupBy(x => x.ParentLoiId ?? x.Id)
                .Select(g => g.OrderByDescending(x => x.LanXuLy)
                              .ThenByDescending(x => x.NgayTao)
                              .ThenByDescending(x => x.Id)
                              .First())
                .ToList();

            var loiCuaChiTiet = cacLanTestMoiNhat
                .Where(x => x.ChiTietCongViecId == chiTiet.Id)
                .ToList();

            chiTiet.TrangThaiId =
                loiCuaChiTiet.Count > 0
                && loiCuaChiTiet.All(x => x.TrangThaiId == true || !x.IsCoLoi)
                    ? 6
                    : 5;

            chiTiet.NgaySua = now;
            chiTiet.NguoiSua = userName;

            chiTietRepo.Update(chiTiet);

            // Trạng thái cha và người nhận tính trên các lần kiểm tra mới nhất.
            var tatCaChiTietDaKiemTra =
                tatCaChiTiet.Count > 0
                && tatCaChiTiet.All(ct => cacLanTestMoiNhat.Any(x => x.ChiTietCongViecId == ct.Id));

            var tatCaLoiDaDong =
                cacLanTestMoiNhat.Count > 0
                && cacLanTestMoiNhat.All(x => x.TrangThaiId == true || !x.IsCoLoi);

            var tatCaChiTietDaHoanThanh =
                tatCaChiTiet.Count > 0
                && tatCaChiTiet.All(x => x.TrangThaiId == 6);

            var choLanhDaoDuyet =
                !luuFix
                && tatCaChiTietDaKiemTra
                && tatCaLoiDaDong
                && tatCaChiTietDaHoanThanh;

            var coLoiDangMo = cacLanTestMoiNhat.Any(x => x.IsCoLoi && x.TrangThaiId != true);

            // Chỉ BE quyết định người nhận; không lấy request.AssignTo.
            Guid? nguoiNhanId = null;

            if (luuFix)
            {
                // Fix xong phải trả về đúng người test để xác nhận kết quả.
                // Người test là NguoiTao của dòng lỗi đang xử lý.
                var tenNguoiTao = entity.NguoiTao?.Trim();

                if (string.IsNullOrWhiteSpace(tenNguoiTao))
                    throw new Exception("Lỗi chưa có thông tin người tạo để chuyển kiểm tra.");

                var nguoiTest = taiKhoanRepo.Find(
                    x => x.UserName == tenNguoiTao);

                if (nguoiTest == null
                    && Guid.TryParse(tenNguoiTao, out var nguoiTaoId))
                {
                    nguoiTest = taiKhoanRepo.Find(x => x.Id == nguoiTaoId);
                }

                if (nguoiTest == null
                    || nguoiTest.Id == Guid.Empty
                    || nguoiTest.Id == nguoiThucHien.Id)
                {
                    throw new Exception(
                        "Không xác định được người test hợp lệ từ NguoiTao của lỗi.");
                }

                nguoiNhanId = nguoiTest.Id;
            }
            else if (choLanhDaoDuyet)
            {
                // Ưu tiên 1: quản lý trực tiếp của người thực hiện.
                var quanLyTrucTiepId = nguoiThucHien.NguoiQuanLyId;

                if (quanLyTrucTiepId.HasValue
                    && quanLyTrucTiepId.Value != Guid.Empty
                    && quanLyTrucTiepId.Value != nguoiThucHien.Id)
                {
                    var quanLy = taiKhoanRepo.Find(
                        x => x.Id == quanLyTrucTiepId.Value);

                    if (quanLy != null)
                        nguoiNhanId = quanLy.Id;
                }

                // Ưu tiên 2: quản lý trong bảng liên kết.
                if (!nguoiNhanId.HasValue)
                {
                    var quanLyLienKet = _unitOfWork
                        .GetRepository<TAIKHOAN_NGUOIQUANLY>()
                        .GetAll(x => x.TaiKhoanId == nguoiThucHien.Id)
                        .ToList();

                    // Giữ thứ tự xác định của mã hiện tại.
                    // Nếu có cột ưu tiên nghiệp vụ, dùng cột đó thay Guid.
                    foreach (var lienKet in quanLyLienKet
                                 .OrderBy(x => x.NguoiQuanLyId))
                    {
                        var quanLy = taiKhoanRepo.Find(
                            x => x.Id == lienKet.NguoiQuanLyId);

                        if (quanLy == null
                            || quanLy.Id == Guid.Empty
                            || quanLy.Id == nguoiThucHien.Id)
                        {
                            continue;
                        }

                        nguoiNhanId = quanLy.Id;
                        break;
                    }
                }

                // Ưu tiên 3: tài khoản ceo khi không có quản lý hợp lệ.
                if (!nguoiNhanId.HasValue)
                {
                    var ceo = taiKhoanRepo.Find(x => x.UserName == "ceo");

                    if (ceo == null || ceo.Id == Guid.Empty)
                        throw new Exception(
                            "Không tìm thấy người quản lý hoặc tài khoản ceo để chuyển duyệt.");

                    nguoiNhanId = ceo.Id;
                }
            }
            else if (coLoiDangMo)
            {
                // Có lỗi, kiểm tra lại: chuyển người thực hiện (Dev) sửa
                nguoiNhanId = nguoiThucHien.Id;
            }
            else
            {
                // Không có lỗi nhưng chưa test hết các chi tiết khác: giữ cho Tester tiếp tục kiểm tra
                nguoiNhanId = me.Id;
            }

            if (!nguoiNhanId.HasValue || nguoiNhanId.Value == Guid.Empty)
                throw new Exception("Không xác định được người nhận xử lý công việc.");

            if (congViec.AssignTo != nguoiNhanId.Value)
            {
                congViec.SenderId = me.Id;
            }
            congViec.AssignTo = nguoiNhanId.Value;

            // Có lỗi/kiểm tra lại giao người thực hiện -> 5.
            // Đã fix giao người kiểm tra, đang test tiếp việc con khác hoặc chuyển lãnh đạo -> 4.
            // Không tự duyệt công việc cha thành 6.
            congViec.TrangThaiId = (luuFix || choLanhDaoDuyet || !coLoiDangMo) ? 4 : 5;
            congViec.NgaySua = now;
            congViec.NguoiSua = userName;

            congViecRepo.Update(congViec);

            var result = _mapper.Map<MODELQuanLyCongViec_Loi>(target);

            _unitOfWork.Commit();

            response.Data = result;
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    //public BaseResponse<MODELQuanLyCongViec_Loi> Update(
    //PostQuanLyCongViec_LoiRequest request)
    //{
    //    var response = new BaseResponse<MODELQuanLyCongViec_Loi>();

    //    try
    //    {
    //        //using var transaction = new TransactionScope(
    //        //    TransactionScopeOption.Required,
    //        //    new TransactionOptions
    //        //    {
    //        //        IsolationLevel = IsolationLevel.Serializable
    //        //    });

    //        if (request == null || request.Id == Guid.Empty)
    //            throw new Exception("Mã lỗi không hợp lệ.");

    //        var userName = _contextAccessor.HttpContext?.User?.Identity?.Name;

    //        if (string.IsNullOrWhiteSpace(userName))
    //            throw new Exception("Phiên đăng nhập không hợp lệ.");

    //        var taiKhoanRepo = _unitOfWork.GetRepository<TAIKHOAN>();
    //        var loiRepo = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC_LOI>();
    //        var congViecRepo = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>();
    //        var chiTietRepo = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC_CHITIET>();

    //        var me = taiKhoanRepo.Find(x => x.UserName == userName);

    //        if (me == null)
    //            throw new Exception("Không tìm thấy tài khoản đăng nhập.");

    //        var entity = loiRepo.Find(
    //            x => x.Id == request.Id && !x.IsDeleted);

    //        if (entity == null)
    //            throw new Exception("Không tìm thấy lỗi.");

    //        // Truy ngược toàn bộ dữ liệu từ Id lỗi thật.
    //        var congViec = congViecRepo.Find(
    //            x => x.Id == entity.CongViecId && !x.IsDeleted);

    //        if (congViec == null)
    //            throw new Exception("Công việc không tồn tại.");

    //        var chiTiet = chiTietRepo.Find(
    //            x => x.Id == entity.ChiTietCongViecId
    //                 && x.CongViecId == congViec.Id
    //                 && x.IsDeleted != true);

    //        if (chiTiet == null)
    //            throw new Exception("Chi tiết công việc không hợp lệ.");

    //        if (request.CongViecId.HasValue
    //            && request.CongViecId != congViec.Id)
    //        {
    //            throw new Exception("Không được thay đổi công việc của lỗi.");
    //        }

    //        if (request.ChiTietCongViecId.HasValue
    //            && request.ChiTietCongViecId != chiTiet.Id)
    //        {
    //            throw new Exception("Không được thay đổi chi tiết của lỗi.");
    //        }

    //        if (congViec.TrangThaiId == 6)
    //            throw new Exception("Công việc đã hoàn thành, không được cập nhật.");

    //        var nguoiThucHien = taiKhoanRepo.Find(
    //            x => x.Id == congViec.NguoiThucHienId);

    //        if (nguoiThucHien == null)
    //            throw new Exception("Không tìm thấy người thực hiện.");

    //        var tatCaLoi = loiRepo.GetAll(
    //                x => x.CongViecId == congViec.Id && !x.IsDeleted)
    //            .ToList();

    //        var tatCaChiTiet = chiTietRepo.GetAll(
    //                x => x.CongViecId == congViec.Id && x.IsDeleted != true)
    //            .ToList();

    //        // Không phụ thuộc repository có trả cùng instance hay không.
    //        tatCaLoi.RemoveAll(x => x.Id == entity.Id);
    //        tatCaLoi.Add(entity);

    //        tatCaChiTiet.RemoveAll(x => x.Id == chiTiet.Id);
    //        tatCaChiTiet.Add(chiTiet);

    //        var rootId = entity.ParentLoiId ?? entity.Id;

    //        var chuoiXuLy = tatCaLoi
    //            .Where(x => x.Id == rootId || x.ParentLoiId == rootId)
    //            .ToList();

    //        var root = chuoiXuLy.FirstOrDefault(x => x.Id == rootId);

    //        if (root == null
    //            || root.ParentLoiId.HasValue
    //            || chuoiXuLy.Any(x => x.ChiTietCongViecId != chiTiet.Id))
    //        {
    //            throw new Exception("Chuỗi lịch sử lỗi không hợp lệ.");
    //        }

    //        var lanMoiNhat = chuoiXuLy
    //            .OrderByDescending(x => x.LanXuLy)
    //            .ThenByDescending(x => x.NgayTao)
    //            .ThenByDescending(x => x.Id)
    //            .First();

    //        if (lanMoiNhat.Id != entity.Id)
    //            throw new Exception("Chỉ được thao tác trên lần xử lý mới nhất.");

    //        var thaoTac = string.IsNullOrWhiteSpace(request.ThaoTac)
    //            ? "LUU"
    //            : request.ThaoTac.Trim().ToUpperInvariant();

    //        if (thaoTac != "LUU"
    //            && thaoTac != "DONG_Y"
    //            && thaoTac != "KIEM_TRA_LAI")
    //        {
    //            throw new Exception("Thao tác không hợp lệ.");
    //        }

    //        var laNguoiTao =
    //            string.Equals(
    //                entity.NguoiTao,
    //                userName,
    //                StringComparison.OrdinalIgnoreCase)
    //            ||
    //            string.Equals(
    //                entity.NguoiTao,
    //                me.Id.ToString(),
    //                StringComparison.OrdinalIgnoreCase);

    //        var canFix =
    //            congViec.AssignTo == me.Id
    //            && congViec.NguoiThucHienId == me.Id;

    //        var canTest =
    //            congViec.AssignTo == me.Id
    //            && congViec.NguoiThucHienId != me.Id
    //            && laNguoiTao;

    //        if (entity.TrangThaiId == true && thaoTac != "KIEM_TRA_LAI")
    //        {
    //            throw new Exception(
    //                "Kết quả đã đóng, không được cập nhật. Hãy tạo lần kiểm tra mới.");
    //        }

    //        var now = DateTime.Now;
    //        var target = entity;

    //        var taoLanMoi = false;
    //        var luuFix = false;
    //        var capNhatTep = false;

    //        if (thaoTac == "DONG_Y")
    //        {
    //            if (!canTest)
    //                throw new Exception(
    //                    "Chỉ người tạo đang được giao mới được đồng ý kết quả.");

    //            if (!entity.NgayFix.HasValue)
    //                throw new Exception("Chưa có kết quả fix để kiểm tra.");

    //            // Đóng các lần còn mở khi kết quả cuối cùng được chấp nhận.
    //            // Giữ nguyên nội dung test, ngày/giờ fix và tệp của từng lần.
    //            foreach (var item in chuoiXuLy.Where(x => x.TrangThaiId != true))
    //            {
    //                item.TrangThaiId = true;
    //                item.NgayHoanTat = now;
    //                item.NgaySua = now;
    //                item.NguoiSua = userName;

    //                loiRepo.Update(item);
    //            }
    //        }
    //        else if (thaoTac == "LUU" && canFix)
    //        {
    //            if (!entity.IsCoLoi)
    //                throw new Exception("Kết quả không có lỗi không cần fix.");

    //            if (!request.NgayFix.HasValue)
    //                throw new Exception("Vui lòng nhập ngày fix.");

    //            if (request.SoGioFix < 0
    //                || double.IsNaN(request.SoGioFix)
    //                || double.IsInfinity(request.SoGioFix))
    //            {
    //                throw new Exception("Số giờ fix không hợp lệ.");
    //            }

    //            // Người thực hiện chỉ được sửa phần fix và tệp.
    //            target.NgayFix = request.NgayFix;
    //            target.SoGioFix = request.SoGioFix;

    //            // Người kiểm tra mới có quyền xác nhận đã khắc phục.
    //            target.TrangThaiId = false;

    //            luuFix = true;
    //            capNhatTep = request.IsTepDinhKemLoi;
    //        }
    //        else
    //        {
    //            if (!canTest)
    //                throw new Exception("Bạn không có quyền ở lượt xử lý hiện tại.");

    //            if (thaoTac == "KIEM_TRA_LAI")
    //            {
    //                if (entity.TrangThaiId != true && !entity.NgayFix.HasValue)
    //                    throw new Exception("Chưa có kết quả fix để kiểm tra lại.");

    //                if (request.IsCoLoi != true)
    //                    throw new Exception(
    //                        "Không đồng ý kết quả phải chọn Có lỗi.");

    //                // Không sửa dòng cũ; tạo dòng mới trong cùng chuỗi.
    //                target = new DUAN_QUANLYCONGVIEC_LOI
    //                {
    //                    Id = Guid.NewGuid(),
    //                    CongViecId = congViec.Id,
    //                    ChiTietCongViecId = chiTiet.Id,

    //                    ParentLoiId = rootId,
    //                    LanXuLy = chuoiXuLy.Max(x => x.LanXuLy) + 1,

    //                    NguoiTao = userName,
    //                    NgayTao = now,
    //                    NguoiKiemTraId = me.Id,

    //                    NgayFix = null,
    //                    SoGioFix = null,
    //                    IsDeleted = false
    //                };

    //                taoLanMoi = true;
    //            }
    //            else
    //            {
    //                // Sau fix không cho ghi đè nội dung test của lần cũ.
    //                if (entity.NgayFix.HasValue)
    //                {
    //                    throw new Exception(
    //                        "Hãy chọn Đồng ý kết quả hoặc Kiểm tra lại.");
    //                }
    //            }

    //            if (string.IsNullOrWhiteSpace(request.TenGoi)
    //                || request.TenGoi.Trim().Length > 500)
    //            {
    //                throw new Exception(
    //                    "Tên kết quả bắt buộc nhập, tối đa 500 ký tự.");
    //            }

    //            if (string.IsNullOrWhiteSpace(request.MoTa))
    //                throw new Exception("Mô tả bắt buộc nhập.");

    //            if (!request.IsCoLoi.HasValue)
    //                throw new Exception("Vui lòng chọn kết quả kiểm tra.");

    //            if (request.SoGioTest < 0
    //                || double.IsNaN(request.SoGioTest)
    //                || double.IsInfinity(request.SoGioTest))
    //            {
    //                throw new Exception("Số giờ test không hợp lệ.");
    //            }

    //            if (request.IsCoLoi == true
    //                && !(request.MucDoId >= 1 && request.MucDoId <= 3))
    //            {
    //                throw new Exception("Vui lòng chọn mức độ lỗi hợp lệ.");
    //            }

    //            if (request.IsOT && string.IsNullOrWhiteSpace(request.LyDoOT))
    //                throw new Exception("Vui lòng nhập lý do OT.");

    //            target.TenGoi = request.TenGoi.Trim();
    //            target.MoTa = request.MoTa.Trim();

    //            target.NgayTest = request.NgayTest;
    //            target.SoGioTest = request.SoGioTest;

    //            target.IsCoLoi = request.IsCoLoi.Value;
    //            target.MucDoId = target.IsCoLoi ? request.MucDoId : null;

    //            target.IsOT = request.IsOT;
    //            target.LyDoOT = request.IsOT ? request.LyDoOT : null;

    //            target.YeuCauTest = request.YeuCauTest;
    //            target.YeuCauFix = request.YeuCauFix;
    //            target.MucDoUuTienId = request.MucDoUuTienId;

    //            target.TrangThaiId = !target.IsCoLoi;
    //            target.NgayHoanTat =
    //                target.TrangThaiId == true ? now : (DateTime?)null;

    //            capNhatTep = request.IsTepDinhKemLoi;
    //        }

    //        if (capNhatTep)
    //        {
    //            if (!Guid.TryParse(request.FolderUploadLoi, out var folderId))
    //                throw new Exception("Thư mục tải tệp không hợp lệ.");

    //            var tepRepo = _unitOfWork
    //                .GetRepository<DUAN_QUANLYCONGVIEC_LOI_TEPDINHKEM>();

    //            var tepHienTai = tepRepo
    //                .GetAll(x => x.LienKetId == target.Id)
    //                .ToList();

    //            var keepIds = JsonSerializer.Deserialize<List<Guid>>(
    //                request.TepDinhKemLoiIDs ?? "[]") ?? new List<Guid>();

    //            if (keepIds.Except(tepHienTai.Select(x => x.Id)).Any())
    //            {
    //                throw new Exception(
    //                    "Có tệp đính kèm không thuộc lần xử lý hiện tại.");
    //            }

    //            var tepCanXoa = tepHienTai
    //                .Where(x => !keepIds.Contains(x.Id))
    //                .ToList();

    //            tepRepo.DeleteRange(tepCanXoa);

    //            // Không xóa file vật lý trước khi transaction thành công.
    //            var uploaded = MODELS.COMMON.CommonFunc.UploadData(
    //                target.Id,
    //                _webHostEnvironment.WebRootPath,
    //                "QUANLYCONGVIEC_LOI",
    //                folderId.ToString());

    //            foreach (var file in uploaded)
    //            {
    //                tepRepo.Add(new DUAN_QUANLYCONGVIEC_LOI_TEPDINHKEM
    //                {
    //                    Id = file.Id,
    //                    LienKetId = target.Id,
    //                    TenFile = file.TenFile,
    //                    TenMoRong = file.TenMoRong,
    //                    DoLon = file.DoLon ?? 0,
    //                    Url = file.Url
    //                });
    //            }

    //            var jsonFiles = new List<object>();

    //            jsonFiles.AddRange(
    //                tepHienTai
    //                    .Where(x => keepIds.Contains(x.Id))
    //                    .Select(x => (object)new
    //                    {
    //                        x.Id,
    //                        x.TenFile,
    //                        x.TenMoRong,
    //                        x.DoLon,
    //                        x.Url
    //                    }));

    //            jsonFiles.AddRange(
    //                uploaded.Select(x => (object)new
    //                {
    //                    x.Id,
    //                    x.TenFile,
    //                    x.TenMoRong,
    //                    x.DoLon,
    //                    x.Url
    //                }));

    //            // Không ghi trực tiếp JSON tùy ý do client gửi.
    //            target.TapTinDinhKemJson = JsonSerializer.Serialize(jsonFiles);
    //        }

    //        target.NgaySua = now;
    //        target.NguoiSua = userName;

    //        if (taoLanMoi)
    //        {
    //            loiRepo.Add(target);
    //            tatCaLoi.Add(target);
    //        }
    //        else
    //        {
    //            loiRepo.Update(target);
    //        }

    //        // Tính trạng thái theo dữ liệu đã cập nhật trong bộ nhớ.
    //        var loiCuaChiTiet = tatCaLoi
    //            .Where(x => x.ChiTietCongViecId == chiTiet.Id)
    //            .ToList();

    //        chiTiet.TrangThaiId =
    //            loiCuaChiTiet.Count > 0
    //            && loiCuaChiTiet.All(x => x.TrangThaiId == true)
    //                ? 6
    //                : 5;

    //        chiTiet.NgaySua = now;
    //        chiTiet.NguoiSua = userName;

    //        chiTietRepo.Update(chiTiet);

    //        if (luuFix)
    //        {
    //            // Trả người tạo để bước kiểm tra tiếp theo có đúng AssignTo.
    //            var nguoiKiemTra = taiKhoanRepo.Find(
    //                x => x.UserName == entity.NguoiTao);

    //            if (nguoiKiemTra == null
    //                && Guid.TryParse(entity.NguoiTao, out var nguoiTaoId))
    //            {
    //                nguoiKiemTra = taiKhoanRepo.Find(
    //                    x => x.Id == nguoiTaoId);
    //            }

    //            if (nguoiKiemTra == null
    //                || nguoiKiemTra.Id == nguoiThucHien.Id)
    //            {
    //                throw new Exception("Không xác định được người kiểm tra.");
    //            }

    //            congViec.AssignTo = nguoiKiemTra.Id;
    //        }
    //        else
    //        {
    //            var duDieuKienChuyenLanhDao =
    //                tatCaLoi.Count > 0
    //                && tatCaLoi.All(x => x.TrangThaiId == true)
    //                && tatCaChiTiet.Count > 0
    //                && tatCaChiTiet.All(x => x.TrangThaiId == 6);

    //            if (duDieuKienChuyenLanhDao)
    //            {
    //                Guid? lanhDaoId = nguoiThucHien.NguoiQuanLyId;

    //                if (lanhDaoId == Guid.Empty
    //                    || lanhDaoId == nguoiThucHien.Id)
    //                {
    //                    lanhDaoId = null;
    //                }

    //                if (lanhDaoId.HasValue
    //                    && taiKhoanRepo.Find(
    //                        x => x.Id == lanhDaoId.Value) == null)
    //                {
    //                    lanhDaoId = null;
    //                }

    //                if (!lanhDaoId.HasValue)
    //                {
    //                    var quanLyLienKet = _unitOfWork
    //                        .GetRepository<TAIKHOAN_NGUOIQUANLY>()
    //                        .GetAll(x => x.TaiKhoanId == nguoiThucHien.Id)
    //                        .ToList();

    //                    foreach (var item in quanLyLienKet
    //                                 .OrderBy(x => x.NguoiQuanLyId))
    //                    {
    //                        var quanLy = taiKhoanRepo.Find(
    //                            x => x.Id == item.NguoiQuanLyId);

    //                        if (quanLy != null
    //                            && quanLy.Id != nguoiThucHien.Id)
    //                        {
    //                            lanhDaoId = quanLy.Id;
    //                            break;
    //                        }
    //                    }
    //                }

    //                if (!lanhDaoId.HasValue)
    //                {
    //                    lanhDaoId = taiKhoanRepo.Find(
    //                        x => x.UserName == "ceo")?.Id;
    //                }

    //                if (!lanhDaoId.HasValue)
    //                    throw new Exception(
    //                        "Không tìm thấy người quản lý hoặc ceo.");

    //                congViec.AssignTo = lanhDaoId.Value;
    //            }
    //            else
    //            {
    //                congViec.AssignTo = nguoiThucHien.Id;
    //            }
    //        }

    //        congViec.TrangThaiId = 4;
    //        congViec.NgaySua = now;
    //        congViec.NguoiSua = userName;

    //        congViecRepo.Update(congViec);

    //        var result = _mapper.Map<MODELQuanLyCongViec_Loi>(target);

    //        _unitOfWork.Commit();
    //        //transaction.Complete();

    //        response.Data = result;
    //    }
    //    catch (Exception ex)
    //    {
    //        response.Error = true;
    //        response.Message = ex.Message;
    //    }

    //    return response;
    //}
    public BaseResponse<string> Delete(DeleteRequest request)
    {
        var response = new BaseResponse<string>();
        try
        {
            var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI>().Find(x => x.Id == request.Id);
            if (delete is not null)
            {
                delete.IsDeleted = true;
                delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                delete.NgayXoa = DateTime.Now;

                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI>().Update(delete);
            }
            else
            {
                throw new Exception("Không tìm thấy dữ liệu");
            }
            _unitOfWork.Commit();
            response.Data = request.Id.ToString();
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    //DELETE LIST
    public BaseResponse<string> DeleteList(DeleteListRequest request)
    {
        var response = new BaseResponse<string>();
        try
        {
            foreach (var id in request.Ids)
            {
                var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI>().Find(x => x.Id == id);
                if (delete is not null)
                {
                    delete.IsDeleted = true;
                    delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                    delete.NgayXoa = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI>().Update(delete);
                }
                else
                {
                    throw new Exception("Không tìm thấy dữ liệu");
                }
            }
            _unitOfWork.Commit();
            response.Data = string.Join(',', request);
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    private List<MODELTepDinhKem> GetListTepDinhKem(Guid Id)
    {
        var result = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI_TEPDINHKEM>().GetAll(x => x.LienKetId == Id).ToList();
        var mappedResult = _mapper.Map<List<MODELTepDinhKem>>(result);
        mappedResult.ForEach(x =>
        {
            x.TenTapTinFull = x.TenFile + x.TenMoRong;
        });
        return mappedResult;
    }

    #region GetListDuyetCongViecLoi
    public BaseResponse<GetListPagingResponse> GetListDuyetCongViecLoi(PostQuanLyCongViec_LoiGetListRequest request)
    {
        var response = new BaseResponse<GetListPagingResponse>();
        var userName = _contextAccessor.HttpContext.User.Identity.Name;
        var me = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == userName);
        if (me == null)
        {
            throw new Exception("Không tồn tại dữ liệu");
        }
        try
        {
            SqlParameter iTotalRow = new()
            {
                ParameterName = "@oTotalRow",
                SqlDbType = System.Data.SqlDbType.BigInt,
                Direction = System.Data.ParameterDirection.Output
            };

            var parameters = new[]
            {
                new SqlParameter("@iCongViecId", request.CongViecId),
                new SqlParameter("@iUserNameId", me.Id),

                new SqlParameter("@iPageIndex", request.PageIndex),
                new SqlParameter("@iRowsPerPage", request.RowPerPage),
                iTotalRow
            };

            var result = _unitOfWork.GetRepository<MODELQuanLyCongViec_Loi>().ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_LOI_GetListPaging_Duyet", parameters).ToList();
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
    #endregion
    private void UpdateGioCongCongViecChinh(Guid? Id)
    {
        if (Id != null)
        {
            var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Find(x => x.Id == Id);
            update.SoGioThucTe = 0;
            update.TongThoiGianThucHien = 0;

            var listCongViecChiTiet = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_CHITIET>().GetAll(x => x.CongViecId == Id && x.TrangThaiId == 6 && x.IsDeleted != true);
            foreach (var item in listCongViecChiTiet)
            {
                update.SoGioThucTe += item.SoGioCong;
            }
            var ids = listCongViecChiTiet
                    .Select(c => c.Id)
                    .ToList();
            var allLoi = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI>()
                        .GetAll(x => ids.Contains(x.ChiTietCongViecId.Value) && x.IsDeleted != true)
                        .ToList();
            var TongthoiGianloi = allLoi.Sum(x => x.SoGioFix.GetValueOrDefault());
            var TongthoiGianTest = allLoi.Sum(x => x.SoGioTest.GetValueOrDefault());
            update.TongThoiGianThucHien = update.SoGioThucTe + TongthoiGianTest + TongthoiGianloi;
            update.TienDo = update.GioCongDuKien > 0 ? update.TongThoiGianThucHien * 100 / update.GioCongDuKien : 0;


            update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;

            update.NgaySua = DateTime.Now;

            _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Update(update);
            _unitOfWork.Commit();
        }
    }

    #region PheDuyetCongViecTestFixLoi
    public BaseResponse<string> PheDuyetCongViecTestFixLoi(GetByIdRequest request)
    {
        var response = new BaseResponse<string>();
        response.Data = "";
        try
        {
            var updatecvct = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI>().Find(x => x.Id == request.Id);
            if (updatecvct is null)
            {
                return response;
            }

            var cv = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Find(x => x.Id == updatecvct.CongViecId);
            if (cv == null)
            {
                return response;
            }

            var userName = _contextAccessor.HttpContext.User.Identity.Name;
            var currentUser = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
                    .Find(x => x.UserName == userName);
            var nth = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
                    .Find(x => x.Id == cv.NguoiThucHienId);

            if (updatecvct.NguoiSua == null || updatecvct.NguoiSua == "" || ((updatecvct.SoGioTest.HasValue ? updatecvct.SoGioTest.Value : 0) + (updatecvct.SoGioFix.HasValue ? updatecvct.SoGioFix.Value : 0)) > 0)
            {
                return response;
            }

            var nkt = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
                   .Find(x => x.UserName == cv.NguoiSua);

            if (nth != null && (nth.NguoiQuanLyId == currentUser.Id || userName == "ceo") && nkt != null)
            {
                updatecvct.TrangThaiId = true;

                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI>().Update(updatecvct);
                _unitOfWork.Commit();

                UpdateGioCongCongViecChinh(updatecvct.CongViecId);
                response.Data = "OK";
            }
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    #endregion


    #region CapNhatViecLoi
    //UPDATE
    public BaseResponse<string> CapNhatViecTestFixLoi(PostQuanLyCongViec_LoiRequest request)
    {
        var response = new BaseResponse<string>();
        response.Data = "";
        try
        {
            var isExist = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI>()
                .Find(x => x.Id != request.Id && x.TenGoi == request.TenGoi && x.CongViecId == request.CongViecId && !x.IsDeleted);
            if (isExist is not null)
            {
                throw new Exception("Dữ liệu đã tồn tại");
            }
            var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI>().Find(x => x.Id == request.Id);
            if (update is not null)
            {
                _mapper.Map(request, update);

                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI>().Update(update);

                _unitOfWork.Commit();

                response.Data = "OK";
            }
            else
            {
                throw new Exception("Không tìm thấy dữ liệu");
            }
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    #endregion
}
