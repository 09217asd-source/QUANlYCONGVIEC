using MODELS.DUAN.GIOCONG;
using AutoDependencyRegistration.Attributes;
using Microsoft.EntityFrameworkCore;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using System.Collections.Concurrent;
using System.Linq;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DUAN.PHANHOI.Requests;
using MODELS.DUAN.QUANLICONGVIEC_CHITIET.Dtos;
using MODELS.DUAN.QUANLICONGVIEC_CHITIET.Requests;
using MODELS.DUAN.QUANLYCONGVIEC.Dtos;
using MODELS.DUAN.QUANLYCONGVIEC.Requests;
using MODELS.DUAN.QUANLYCONGVIEC_LOI.Dtos;
using MODELS.DUAN.QUANLYCONGVIEC_LOI.Requests;
using MODELS.DUAN.QUANLYDUAN.Requests;
using MODELS.DUAN.THONGKEKETQUACONGVIEC.Dtos;
using MODELS.THONGKE.THONGKESOGIOCONG.Dtos;
using MODELS.THONGKE.THONGKESOGIOCONG.Requests;
using Newtonsoft.Json;
using System.Data;
using System.Globalization;
using System.Text;


namespace REPONSITORY.DUAN.QUANLYCONGVIEC;

[RegisterClassAsTransient]
public class QUANLYCONGVIECService : IQUANLYCONGVIECService
{

    // Nhớ tạm vị trí theo IP: nhân viên nào vừa gửi GPS thì người khác cùng IP dùng lại
    private static readonly ConcurrentDictionary<string, (decimal Lat, decimal Lon, double Acc, DateTime Utc)> _viTriIp = new();

    public void GhiViTriTruyCap(string ip, decimal lat, decimal lon, double? doChinhXac = null)
    {
        if (string.IsNullOrWhiteSpace(ip)) return;
        // Ghi đè nếu mẫu mới chính xác hơn, hoặc mẫu cũ đã quá 10 phút
        var acc = doChinhXac ?? 99999;
        if (_viTriIp.TryGetValue(ip, out var cu) && DateTime.UtcNow - cu.Utc < TimeSpan.FromMinutes(10) && cu.Acc < acc) return;
        _viTriIp[ip] = (lat, lon, acc, DateTime.UtcNow);
        if (_viTriIp.Count > 5000)
            foreach (var k in _viTriIp.Where(p => DateTime.UtcNow - p.Value.Utc > TimeSpan.FromHours(12)).Select(p => p.Key).ToList())
                _viTriIp.TryRemove(k, out _);
    }

    // Vị trí cho việc mới khi không có GPS: bộ nhớ tạm theo IP, rồi những người cùng IP gần đây (Nhật ký) -> ưu tiên chấm công, sau đó công việc
    public (decimal Lat, decimal Lon)? ViTriTheoIp(string ip)
    {
        try
        {
            if (string.IsNullOrWhiteSpace(ip)) return null;
            var tu = DateTime.Now.AddHours(-12);
            // (2) Người cùng IP vừa truy cập (Nhật ký) -> ưu tiên vị trí chấm công gần nhất của họ
            var users = _unitOfWork.GetRepository<Log>().GetAll(x => x.IpAddress == ip && x.Date >= tu && x.UserName != null && x.UserName != "")
                .Select(x => x.UserName).Distinct().Take(50).ToList();
            if (users.Count > 0)
            {
                var ids = _unitOfWork.GetRepository<TAIKHOAN>().GetAll(x => users.Contains(x.UserName)).Select(x => x.Id).ToList();
                if (ids.Count > 0)
                {
                    var cc = _unitOfWork.GetRepository<CHAMCONG_LICHSU>().GetAll(x => ids.Contains(x.NhanVienId) && x.LAT != null && x.LON != null)
                        .OrderByDescending(x => x.NgayTao).Select(x => new { x.LAT, x.LON }).FirstOrDefault();
                    if (cc != null && cc.LAT.HasValue && cc.LON.HasValue) return (cc.LAT.Value, cc.LON.Value);
                }
            }
            // (3) Không có thì lấy vị trí gần nhất đã ghi nhận của IP (GPS vừa nhớ), rồi tới vị trí việc gần nhất của người cùng IP
            if (_viTriIp.TryGetValue(ip, out var c) && DateTime.UtcNow - c.Utc < TimeSpan.FromHours(12)) return (c.Lat, c.Lon);
            if (users.Count > 0)
            {
                var cv = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>().GetAll(x => !x.IsDeleted && x.LAT != null && x.LON != null && users.Contains(x.NguoiTao))
                    .OrderByDescending(x => x.NgayTao).Select(x => new { x.LAT, x.LON }).FirstOrDefault();
                if (cv != null && cv.LAT.HasValue && cv.LON.HasValue) return (cv.LAT.Value, cv.LON.Value);
            }
        }
        catch { }
        return null;
    }

    private IUnitOfWork _unitOfWork;
    private IMapper _mapper;
    private IHttpContextAccessor _contextAccessor;
    // 12/12/2026 P1-1: «ceo» trong Quản lý công việc = ceo HOẶC người admin phân công chức năng SYS_MENU «Công việc · Lãnh đạo toàn công ty»
    private bool LaCeoCV => global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.CeoHoacCo(_contextAccessor?.HttpContext, "qlcv_giaoviectoancongtycontroller");
    private IWebHostEnvironment _webHostEnvironment;

    // Phase 22 (30/11/2026): người đăng nhập có phải người duyệt hoàn thành của việc (DUAN_QUANLYCONGVIEC_DUYETHT / mặc định) — lấy service qua RequestServices, không đổi constructor
    private bool LaNguoiDuyetHoanThanh(Guid congViecId)
    {
        var dv = _contextAccessor.HttpContext?.RequestServices?.GetService(typeof(IQcvViTriDuyetService)) as IQcvViTriDuyetService;
        return dv != null && dv.LaNguoiDuyet(congViecId);
    }

    public QUANLYCONGVIECService(
        IHttpContextAccessor contextAccessor,
        IUnitOfWork unitOfWork,
        IMapper mapper,
        IWebHostEnvironment webHostEnvironment)
    {
        _unitOfWork = unitOfWork;
        _mapper = mapper;
        _webHostEnvironment = webHostEnvironment;
        _contextAccessor = contextAccessor;
    }


    public BaseResponse<List<MODELCombobox>> GetComboBoxTrangThaiNew(GetListQuanLyCongViecRequest request)
    {
        BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
        try
        {


            var parameters = new[]
            {
                new SqlParameter("@iDuAnId",
                    request.DuAnId.HasValue ? request.DuAnId : DBNull.Value),
                new SqlParameter("@iGiaiDoanId",
                    request.GiaiDoanId.HasValue ? request.GiaiDoanId : DBNull.Value),
                new SqlParameter("@iTrangThaiId", request.TrangThaiId),
                new SqlParameter("@iTuNgay",
                    request.TuNgay.HasValue ? request.TuNgay : DBNull.Value),
                new SqlParameter("@iDenNgay",
                    request.DenNgay.HasValue ? request.DenNgay : DBNull.Value),
                new SqlParameter("@iCongViecTrongGiaiDoanId",
                    request.CongViecTrongGiaiDoanId.HasValue ? request.CongViecTrongGiaiDoanId : DBNull.Value),
                new SqlParameter("@iNguoiThucHienId",
                    request.NguoiThucHienId.HasValue ? request.NguoiThucHienId : DBNull.Value),
                new SqlParameter("@iNguoiKiemTraId",
                    request.NguoiKiemTraId.HasValue ? request.NguoiKiemTraId : DBNull.Value),
                new SqlParameter("@iAssignTo",
                    request.AssignTo.HasValue ? request.AssignTo : DBNull.Value),
                new SqlParameter("@iTextSearch", request.TextSearch),
                new SqlParameter("@iPageIndex", request.PageIndex),

                new SqlParameter("@iRowsPerPage", request.RowPerPage)
            };

            var result = _unitOfWork.GetRepository<MODELCombobox>()
                .ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_GetListPaging_TrangThai", parameters)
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

    //GET LIST
    public BaseResponse<GetListPagingResponse> GetList(GetListQuanLyCongViecRequest request)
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
                new SqlParameter("@iDuAnId",
                    request.DuAnId.HasValue ? request.DuAnId : DBNull.Value),
                new SqlParameter("@iGiaiDoanId",
                    request.GiaiDoanId.HasValue ? request.GiaiDoanId : DBNull.Value),
                new SqlParameter("@iTrangThaiId", request.TrangThaiId),
                new SqlParameter("@iTuNgay",
                    request.TuNgay.HasValue ? request.TuNgay : DBNull.Value),
                new SqlParameter("@iDenNgay",
                    request.DenNgay.HasValue ? request.DenNgay : DBNull.Value),
                new SqlParameter("@iCongViecTrongGiaiDoanId",
                    request.CongViecTrongGiaiDoanId.HasValue ? request.CongViecTrongGiaiDoanId : DBNull.Value),
                new SqlParameter("@iNguoiThucHienId",
                    request.NguoiThucHienId.HasValue ? request.NguoiThucHienId : DBNull.Value),
                new SqlParameter("@iNguoiKiemTraId",
                    request.NguoiKiemTraId.HasValue ? request.NguoiKiemTraId : DBNull.Value),
                new SqlParameter("@iAssignTo",
                    request.AssignTo.HasValue ? request.AssignTo : DBNull.Value),
                new SqlParameter("@iTextSearch", request.TextSearch),
                new SqlParameter("@iPageIndex", request.PageIndex),
                new SqlParameter("@iRowsPerPage", request.RowPerPage),
                iTotalRow
            };

            var result = _unitOfWork.GetRepository<MODELQuanLyCongViec>()
                .ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_GetListPaging", parameters)
                .ToList();

            GetListPagingResponse resposeData = new GetListPagingResponse();
            resposeData.PageIndex = request.PageIndex;
            resposeData.Data = result;
            resposeData.TotalRow = Convert.ToInt32(iTotalRow.Value);

            response.Data = resposeData;



            //var responseData = new GetListPagingResponse
            //{
            //    PageIndex = request.PageIndex,
            //    Data = result,
            //    TotalRow = Convert.ToInt32(iTotalRow.Value)
            //};
            //response.Data = responseData;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    public static string RemoveDiacritics(string text)
    {
        if (string.IsNullOrWhiteSpace(text)) return text;

        var normalized = text.Normalize(NormalizationForm.FormD);
        var sb = new StringBuilder();

        foreach (var c in normalized)
        {
            var unicodeCategory = CharUnicodeInfo.GetUnicodeCategory(c);
            if (unicodeCategory != UnicodeCategory.NonSpacingMark)
            {
                sb.Append(c);
            }
        }

        return sb.ToString().Normalize(NormalizationForm.FormC);
    }
    #region GetListPhanViec
    // Đếm 6 tab trạng thái màn Phân việc trong một lượt (thay 6–9 lần gọi GetListPhanViec chỉ để lấy tổng)
    public BaseResponse<MODELDemTabPhanViec> DemTabPhanViec(GetListQuanLyCongViecRequest request)
    {
        var response = new BaseResponse<MODELDemTabPhanViec>();
        try
        {
            var userName = _contextAccessor.HttpContext?.User?.Identity?.Name;
            if (string.IsNullOrWhiteSpace(userName)) throw new Exception("Không xác định được tài khoản đăng nhập.");
            var me = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == userName && !x.IsDeleted);
            if (me == null) throw new Exception("Không tồn tại dữ liệu tài khoản.");
            var parameters = new[]
            {
                new SqlParameter("@iPhongBanId", (object?)request.PhongBanId ?? DBNull.Value),
                new SqlParameter("@iDuAnId", (object?)request.DuAnId ?? DBNull.Value),
                new SqlParameter("@iGiaiDoanId", (object?)request.GiaiDoanId ?? DBNull.Value),
                new SqlParameter("@iUserNameId", me.Id),
                new SqlParameter("@iCongViecTrongGiaiDoanId", (object?)request.CongViecTrongGiaiDoanId ?? DBNull.Value),
                new SqlParameter("@iTrangThaiId", request.TrangThaiId),
                new SqlParameter("@iTuNgay", (object?)request.TuNgay ?? DBNull.Value),
                new SqlParameter("@iDenNgay", (object?)request.DenNgay ?? DBNull.Value),
                new SqlParameter("@iNguoiThucHienId", (object?)request.NguoiThucHienId ?? DBNull.Value),
                new SqlParameter("@iNguoiKiemTraId", (object?)request.NguoiKiemTraId ?? DBNull.Value),
                new SqlParameter("@iAssignTo", (object?)request.AssignTo ?? DBNull.Value),
                new SqlParameter("@iTextSearch", string.IsNullOrWhiteSpace(request.TextSearch) ? DBNull.Value : request.TextSearch.Trim()),
                new SqlParameter("@iChuDauTu", SqlDbType.NVarChar, 4000) { Value = string.IsNullOrWhiteSpace(request.ChuDauTu) ? DBNull.Value : RemoveDiacritics(request.ChuDauTu.Trim()) }
            };
            // 06/12/2026: lọc tỉnh/thành — CHỈ gửi khi có chọn tỉnh (PROD chưa chạy qlcv_loc_tinh_06-12.sql vẫn chạy như cũ khi không lọc tỉnh)
            if (request.TinhThanhId is Guid tinhDem && tinhDem != Guid.Empty)
                parameters = parameters.Append(new SqlParameter("@iTinhThanhId", tinhDem)).ToArray();
            response.Data = _unitOfWork.GetRepository<MODELDemTabPhanViec>()
                .ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_PhanViec_DemTab", parameters)
                .FirstOrDefault() ?? new MODELDemTabPhanViec();
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }
    public BaseResponse<GetListPagingResponse> GetListPhanViec(GetListQuanLyCongViecRequest request)
    {
        var response = new BaseResponse<GetListPagingResponse>();

        try
        {
            var userName = _contextAccessor.HttpContext?.User?.Identity?.Name;
            if (string.IsNullOrWhiteSpace(userName)) throw new Exception("Không xác định được tài khoản đăng nhập.");

            var me = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == userName && !x.IsDeleted);
            if (me == null) throw new Exception("Không tồn tại dữ liệu tài khoản.");

            var iTotalRow = new SqlParameter("@oTotalRow", SqlDbType.BigInt) { Direction = ParameterDirection.Output };

            var parameters = new[]
            {
            new SqlParameter("@iPhongBanId", (object?)request.PhongBanId ?? DBNull.Value),
            new SqlParameter("@iDuAnId", (object?)request.DuAnId ?? DBNull.Value),
            new SqlParameter("@iGiaiDoanId", (object?)request.GiaiDoanId ?? DBNull.Value),
            new SqlParameter("@iTrangThaiId", request.TrangThaiId),
            new SqlParameter("@iTuNgay", (object?)request.TuNgay ?? DBNull.Value),
            new SqlParameter("@iDenNgay", (object?)request.DenNgay ?? DBNull.Value),
            new SqlParameter("@iCongViecTrongGiaiDoanId", (object?)request.CongViecTrongGiaiDoanId ?? DBNull.Value),
            new SqlParameter("@iNguoiThucHienId", (object?)request.NguoiThucHienId ?? DBNull.Value),
            new SqlParameter("@iNguoiKiemTraId", (object?)request.NguoiKiemTraId ?? DBNull.Value),
            new SqlParameter("@iAssignTo", (object?)request.AssignTo ?? DBNull.Value),
            new SqlParameter("@iUserNameId", me.Id),
            new SqlParameter("@iTextSearch", string.IsNullOrWhiteSpace(request.TextSearch) ? DBNull.Value : request.TextSearch.Trim()),
            new SqlParameter("@iChuDauTu", SqlDbType.NVarChar, 4000) { Value = string.IsNullOrWhiteSpace(request.ChuDauTu) ? DBNull.Value : RemoveDiacritics(request.ChuDauTu.Trim()) },
            new SqlParameter("@iTrangThai", string.IsNullOrWhiteSpace(request.TrangThai) ? DBNull.Value : request.TrangThai.Trim()),
            new SqlParameter("@iPageIndex", request.PageIndex),
            new SqlParameter("@iRowsPerPage", request.RowPerPage),
            new SqlParameter("@iIsLanhDao", (object?)request.IsLanhDao ?? DBNull.Value),
            new SqlParameter("@iIsXacNhan", (object?)request.IsXacNhan ?? DBNull.Value),
            // 01/12/2026: tab "Chưa xác định" — đặt TRƯỚC tham số OUTPUT (thư viện có thể ghép EXEC theo vị trí, OUTPUT cuối)
            new SqlParameter("@iChuaXacDinh", (object?)request.ChuaXacDinh ?? DBNull.Value),
            new SqlParameter("@iTab", SqlDbType.NVarChar, 20) { Value = string.IsNullOrWhiteSpace(request.Tab) ? DBNull.Value : request.Tab.Trim().ToLowerInvariant() },   // 01/12/2026: tab nghiệp vụ (trước OUTPUT)
            new SqlParameter("@iNhomTheo", SqlDbType.NVarChar, 10) { Value = string.IsNullOrWhiteSpace(request.NhomTheo) ? DBNull.Value : request.NhomTheo.Trim().ToLowerInvariant() },   // 03/12/2026: gom nhóm ở máy chủ (trước OUTPUT)
            iTotalRow
        };
            // 06/12/2026: lọc tỉnh/thành — đặt TRƯỚC @oTotalRow (OUTPUT cuối); CHỈ gửi khi có chọn tỉnh (PROD chưa chạy qlcv_loc_tinh_06-12.sql vẫn chạy như cũ khi không lọc tỉnh)
            if (request.TinhThanhId is Guid tinhDs && tinhDs != Guid.Empty)
                parameters = parameters.Take(parameters.Length - 1).Append(new SqlParameter("@iTinhThanhId", tinhDs)).Append(iTotalRow).ToArray();

            var result = _unitOfWork.GetRepository<MODELQuanLyCongViecPhanViec>()
                .ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_GetList_PhanViec_Paging_V3", parameters)
                .ToList();

            // 01/12/2026: cột "Người duyệt HT" — chỉ việc đã hoàn thành; đọc riêng (sp_QCV_NguoiDuyetHT_TheoDs), lỗi thì bỏ qua, không làm hỏng danh sách
            try
            {
                var xong = result.Where(x => x.TrangThaiId == 6).Select(x => x.Id).ToList();
                if (xong.Count > 0 && _contextAccessor.HttpContext?.RequestServices?.GetService(typeof(IQcvViTriDuyetService)) is IQcvViTriDuyetService dv)
                {
                    var ds = dv.NguoiDuyetHT(xong);
                    foreach (var r in result)
                        if (ds.TryGetValue(r.Id, out var v)) { r.NguoiDuyetHT = v.Ten; r.IsDuyetHTSuyRa = v.SuyRa; }
                }
            }
            catch { }
            // 02/12/2026: cờ «có quyền duyệt» cho việc chưa hoàn thành (nút Duyệt ngay trên dòng) — lỗi thì bỏ qua, không làm hỏng danh sách
            try
            {
                var mo = result.Where(x => x.TrangThaiId != 6).Select(x => x.Id).ToList();
                if (mo.Count > 0 && _contextAccessor.HttpContext?.RequestServices?.GetService(typeof(IQcvViTriDuyetService)) is IQcvViTriDuyetService dv2)
                {
                    var co = dv2.CoQuyenVaSanSang(mo);
                    foreach (var r in result) { r.CoQuyenDuyet = co.Quyen.Contains(r.Id); r.SanSangDuyetHT = co.SanSangHT.Contains(r.Id); r.SanSangXacNhan = co.SanSangXN.Contains(r.Id); }
                }
            }
            catch { }

            response.Data = new GetListPagingResponse
            {
                PageIndex = request.PageIndex,
                Data = result,
                TotalRow = iTotalRow.Value == DBNull.Value ? 0 : Convert.ToInt32(iTotalRow.Value)
            };
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    #endregion
    public BaseResponse<GetListPagingResponse> GetListChiTiet(GetListQuanLyCongViecRequest request)
    {


        var response = new BaseResponse<GetListPagingResponse>();
        try
        {
            var userName = _contextAccessor.HttpContext.User.Identity.Name;
            var me = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == userName);
            if (me == null)
            {
                throw new Exception("Không tồn tại dữ liệu");
            }
            SqlParameter iTotalRow = new()
            {
                ParameterName = "@oTotalRow",
                SqlDbType = System.Data.SqlDbType.BigInt,
                Direction = System.Data.ParameterDirection.Output
            };

            var parameters = new[]
            {
                new SqlParameter("@iCongViecId",
                    request.CongViecId.HasValue ? request.CongViecId : DBNull.Value),

                new SqlParameter("@iPageIndex", request.PageIndex),
                new SqlParameter("@iRowsPerPage", request.RowPerPage),
                iTotalRow
            };

            var result = _unitOfWork.GetRepository<MODELQuanLiCongViecChiTiet>()
                .ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_GetList_ChiTiet", parameters)
                .ToList();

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
    public BaseResponse<GetListPagingResponse> GetListPhanViecFromChuDauTu(GetListQuanLyCongViecRequest request)
    {
        var response = new BaseResponse<GetListPagingResponse>();
        try
        {
            var userName = _contextAccessor.HttpContext.User.Identity.Name;
            var me = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == userName);
            if (me == null)
            {
                throw new Exception("Không tồn tại dữ liệu");
            }
            SqlParameter iTotalRow = new()
            {
                ParameterName = "@oTotalRow",
                SqlDbType = System.Data.SqlDbType.BigInt,
                Direction = System.Data.ParameterDirection.Output
            };

            var parameters = new[]
            {
                new SqlParameter("@iDuAnId",
                    request.DuAnId.HasValue ? request.DuAnId : DBNull.Value),
                new SqlParameter("@iGiaiDoanId",
                    request.GiaiDoanId.HasValue ? request.GiaiDoanId : DBNull.Value),
                new SqlParameter("@iTrangThaiId", request.TrangThaiId),


                new SqlParameter("@iCongViecTrongGiaiDoanId",
                    request.CongViecTrongGiaiDoanId.HasValue ? request.CongViecTrongGiaiDoanId : DBNull.Value),
                new SqlParameter("@iNguoiThucHienId",
                    request.NguoiThucHienId.HasValue ? request.NguoiThucHienId : DBNull.Value),
                new SqlParameter("@iNguoiKiemTraId",
                    request.NguoiKiemTraId.HasValue ? request.NguoiKiemTraId : DBNull.Value),
                new SqlParameter("@iAssignTo",
                    request.AssignTo.HasValue ? request.AssignTo : DBNull.Value),
                new SqlParameter("@iUserNameId", me.Id),
                new SqlParameter("@iTextSearch", request.TextSearch),
                 new SqlParameter
{
    ParameterName = "@iChuDauTu",
    SqlDbType = SqlDbType.NVarChar,
    Size = -1,
    Value = string.IsNullOrEmpty(request.ChuDauTu) ? DBNull.Value : RemoveDiacritics(request.ChuDauTu)
},
                new SqlParameter("@iTrangThai", request.TrangThai),
                new SqlParameter("@iPageIndex", request.PageIndex),
                new SqlParameter("@iRowsPerPage", request.RowPerPage),
                iTotalRow
            };

            var result = _unitOfWork.GetRepository<MODELQuanLyCongViecPhanViec>()
                .ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_GetList_PhanViec_Paging_FromChuDauTu", parameters)
                .ToList();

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
    #region GetListPhanViecCon
    public BaseResponse<List<MODELPhanViecCon>> GetListPhanViecCon(GetByIdRequest request)
    {
        var response = new BaseResponse<List<MODELPhanViecCon>>();
        try
        {
            var parameters = new[]
            {
                new SqlParameter("@iId",
                    request.Id.HasValue ? request.Id  : DBNull.Value)
            };

            var result = _unitOfWork.GetRepository<MODELPhanViecCon>()
            .ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_GetList_CongViecCon", parameters)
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


    #endregion

    #region Get list chu dau tu QUANLYCONGVIEC_GETLIST_PHANVIEC_CHUDAUTU



    public BaseResponse<List<MODELCombobox>> GetListChuDauTu(GetListQuanLyDuAnRequest request)
    {
        var response = new BaseResponse<List<MODELCombobox>>();
        try
        {
            SqlParameter iTotalRow = new()
            {

                SqlDbType = System.Data.SqlDbType.BigInt,
                Direction = System.Data.ParameterDirection.Output
            };

            var parameters = new[]
            {

                new SqlParameter("@iTextSearch", request.TextSearch)
            };


            var result = _unitOfWork.GetRepository<MODELCombobox>()
             .ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_GetList_PhanViec_ChuDauTu", parameters)
             .ToList();


            response.Data = result.OrderBy(m => m.Value).ToList();

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }



    #endregion


    //GET Tong
    public BaseResponse<List<MODELQuanLyCongViec>> Tong()
    {
        // trả về dạng danh sách
        var response = new BaseResponse<List<MODELQuanLyCongViec>>();
        try
        {

            var data = _unitOfWork.GetRepository<MODELQuanLyCongViec>()
                .ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_GetTong")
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
    public BaseResponse<List<MODELThongKeKetQuaCongViec>> ThongKeKetQuaCongViec()
    {

        var response = new BaseResponse<List<MODELThongKeKetQuaCongViec>>();
        try
        {

            var data = _unitOfWork.GetRepository<MODELThongKeKetQuaCongViec>()
                .ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_ThongKeKetQua")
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


    #region get by id
    //GET BY ID
    public BaseResponse<MODELQuanLyCongViec> GetById(GetByIdRequest request)
    {
        var response = new BaseResponse<MODELQuanLyCongViec>();
        try
        {
            var result = new MODELQuanLyCongViec();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>()
                .Find(x => x.Id == request.Id && !x.IsDeleted);
            if (data is null)
            {
                throw new Exception("Không tìm thấy thông tin");
            }
            else
            {
                result = _mapper.Map<MODELQuanLyCongViec>(data);
                result.TienDo *= 100;
                result.ListTepDinhKem = GetListTepDinhKem(result.Id);
                var da = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>().Find(x => x.Id == data.DuAnId);
                if (da != null)
                {
                    result.TenDuAn = da.TenDuAn;
                }
                var cf = _unitOfWork.GetRepository<ENTITIES.DBContent.SYS_CONFIG>()
                         .GetAll()
                         .FirstOrDefault();
                var songaytoida = cf?.NgayNhapViecToiDa ?? 2;
                result.NgayNhapViecToiDa = songaytoida;
                var loaicongviec = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOAICONGVIEC>().Find(x => x.CongViecId == result.Id);

                if (loaicongviec != null && loaicongviec.LoaiCongViecId != Guid.Empty)
                {
                    result.LoaiCongViecId = loaicongviec?.LoaiCongViecId;
                }
                else
                {
                    if (result.NguoiThucHienId.HasValue)
                    {
                        var loaicongviecdefault = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN_LOAICONGVIEC>().Find(x => x.TaiKhoanId == result.NguoiThucHienId);
                        result.LoaiCongViecId = loaicongviecdefault?.LoaiCongViecId;
                    }
                }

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

    #endregion

    #region Mo ta thao tac xu ly cong viec GetByPost
    //GET BY POST (INSERT/UPDATE)
    /*
    

**1. Xác định người đăng nhập và vai trò**

| Đối tượng | Điều kiện xác định |
|---|---|
| Người thực hiện | ID người đăng nhập trùng `NguoiThucHienId` |
| Lãnh đạo/Trưởng phòng | `ViewBag.IsLanhDao == true` hoặc `Model.IsTruongPhong == true` |
| CEO | `ViewBag.IsCEO`, `ViewBag.IsCeo`, role `CEO` hoặc tên đăng nhập `ceo` |
| Người dùng thường | Không thuộc nhóm Lãnh đạo/Trưởng phòng/CEO |

ID người đăng nhập ưu tiên lấy từ `ViewBag.UserId`, sau đó từ claims. Phía JavaScript có thêm phương án lấy từ `window.__myId`.

**Quy tắc “là Người thực hiện” được ưu tiên khi chọn nhân sự:** dù người đó là Lãnh đạo/CEO, họ vẫn không được chọn chính mình ở AssignTo hoặc Người kiểm tra.

**2. Quyền chọn AssignTo và Người kiểm tra**

Các quyền trong bảng chịu sự chi phối của điều kiện khóa toàn form tại mục 5.

| Trường hợp | AssignTo | Người kiểm tra | Mặc định AssignTo khi trống | Mặc định Người kiểm tra khi trống |
|---|---|---|---|---|
| Người đăng nhập là Người thực hiện | Bất kỳ người nào, trừ chính mình | Bất kỳ người nào, trừ chính mình | Lãnh đạo phòng → Người phụ trách → CEO | Lãnh đạo phòng → Người phụ trách → CEO |
| Lãnh đạo/CEO, không phải Người thực hiện | Bất kỳ người nào, kể cả chính mình | Bất kỳ người nào, kể cả chính mình | Người thực hiện | Lãnh đạo phòng → Người phụ trách → CEO |
| Người dùng thường, không phải Người thực hiện, công việc chưa hoàn thành và trạng thái đang chọn khác 6 | Bất kỳ người nào, kể cả chính mình | Bất kỳ người nào, kể cả chính mình | Người thực hiện | Lãnh đạo phòng → Người phụ trách → CEO |
| Người dùng thường, không phải Người thực hiện, công việc đã hoàn thành khi mở form | Không được chọn chính mình | Không được chọn chính mình; có thể bị khóa nếu đã xác nhận và đã có Người kiểm tra | Không tự điền theo quy tắc chuyển việc | Không tự điền theo quy tắc chuyển việc |

Thứ tự mặc định lấy từ:

```csharp
Model.NguoiQuanLyId
Model.PhuTrachId
Model.CEOId
```

Nguyên tắc điền mặc định:

- Chỉ điền khi giá trị là rỗng, `null`, `"0"` hoặc `Guid.Empty`.
- Không ghi đè một lựa chọn đã có.
- Khi người đăng nhập là Người thực hiện, bỏ qua ứng viên mặc định trùng chính mình.
- Nếu không có ứng viên hợp lệ, trường vẫn trống và việc lưu bị chặn.
- Việc điền được gọi khi tải danh sách, thay đổi lựa chọn và kiểm tra trước khi lưu.

Nếu chọn chính mình trái quy tắc, view thông báo và trả về lựa chọn trước đó hoặc xóa lựa chọn. Dữ liệu cũ đã trùng chính mình không được tự thay thế; kiểm tra khi lưu sẽ chặn.

**3. Quyền sửa các trường chính**

Bảng này áp dụng khi form chưa bị khóa toàn bộ.

| Trường | Chưa xác nhận | Đã xác nhận — người dùng thường | Đã xác nhận — Lãnh đạo/CEO |
|---|---|---|---|
| Người thực hiện | Được chọn | Khóa | Khóa |
| Tên công việc | Được sửa | Khóa | Được sửa |
| Dự án | Được chọn | Khóa | Được chọn |
| AssignTo | Theo quy tắc nhân sự | Theo quy tắc nhân sự | Theo quy tắc nhân sự |
| Người kiểm tra | Theo quy tắc nhân sự | Theo quy tắc nhân sự và điều kiện khóa | Được chọn nếu không phải Người thực hiện; nếu là Người thực hiện thì không chọn chính mình |
| Dự kiến từ ngày/đến ngày | Được sửa nếu công việc chưa hoàn thành | Khóa | Được sửa nếu công việc chưa hoàn thành |
| Giờ công dự kiến | Được sửa | Khóa khi trạng thái khác 6 | Được sửa |

Riêng **ngày dự kiến**, view khóa khi:

- Công việc đã ở trạng thái 6 lúc mở form; hoặc
- Công việc đã xác nhận và người đăng nhập không có quyền Lãnh đạo/CEO; hoặc
- Trạng thái đang chọn là 6.

Ngày bị khóa vẫn được giữ nguyên khi gửi dữ liệu lưu, kể cả người dùng sửa giá trị trên trình duyệt.

**4. Nguyên tắc chọn trạng thái**

Danh sách trạng thái thực tế được lấy từ API `GetComboBoxTrangThaiBYUserName`. View tiếp tục lọc quyền thao tác trên danh sách API trả về.

| Điều kiện | Trạng thái được thao tác |
|---|---|
| Chưa xác nhận | Chỉ 1 hoặc 2 |
| Đã xác nhận | Không được quay về 1 |
| Không có công việc chi tiết | Không được chọn hoặc lưu 4, 5, 6, kể cả Lãnh đạo/CEO |
| Người đăng nhập là Người thực hiện | Không được chọn mới trạng thái 5 hoặc 6, kể cả có quyền Lãnh đạo/CEO |
| Người dùng thường | Không được chuyển sang 6 hoặc chuyển khỏi trạng thái 6 ban đầu |
| Lãnh đạo/CEO, không phải Người thực hiện | Có thể chọn 6 khi đã xác nhận, có công việc chi tiết và API cung cấp trạng thái đó |

Khi chọn trạng thái không hợp lệ, view thông báo và trả về trạng thái hợp lệ trước đó.

Khi thay đổi Người thực hiện:

- Có Người thực hiện: view đặt trạng thái về 2.
- Bỏ Người thực hiện và công việc chưa xác nhận: đặt trạng thái về 1.
- Người dùng thường đang mở công việc có trạng thái ban đầu 6: không tự đổi trạng thái theo thao tác này.

**View chưa kiểm tra đầy đủ từng bước chuyển**, chẳng hạn bắt buộc `2 → 3 → 4` hoặc `7 → 8 → 4`. Nó kiểm tra điều kiện vai trò, xác nhận, công việc chi tiết và trạng thái hoàn thành.

**5. Các trường hợp đặc biệt của công việc hoàn thành**

Có hai nhánh riêng:

| Trường hợp | Hành vi |
|---|---|
| Đang sửa, người đăng nhập là Người thực hiện, trạng thái 6 nhưng chưa có Người kiểm tra | View đổi trạng thái trên form về 4; database chỉ thay đổi sau khi lưu thành công |
| Đang sửa, đã xác nhận, trạng thái 6, người đăng nhập là Người thực hiện nhưng không có quyền Lãnh đạo/CEO, đồng thời đủ Người thực hiện + Người kiểm tra + AssignTo | Khóa toàn form và chặn lưu |

Khi khóa toàn form, người dùng vẫn có thể đóng cửa sổ và sử dụng các nút điều hướng được loại trừ khỏi khóa.

**Điều kiện khóa toàn form hiện phụ thuộc vào việc đã có Người kiểm tra và AssignTo.** Nếu thiếu một trong hai, nhánh khóa toàn bộ không chạy; các kiểm tra trạng thái và nhân sự vẫn áp dụng.

Ngoài ra, nếu trạng thái 6 được đổi về 4 do thiếu Người kiểm tra, ngày dự kiến vẫn bị khóa vì công việc đã hoàn thành lúc mở form.

**6. Nút lưu và nút xác nhận hoàn thành**

| Trường hợp | Nhãn nút lưu chính |
|---|---|
| Đã xác nhận | **Cập nhật** |
| Thêm mới, chưa xác nhận | **Lưu** |
| Đang sửa, chưa xác nhận, trạng thái 2 | **Phê duyệt** |
| Đang sửa, chưa xác nhận, trạng thái 1 | **Cập nhật** |
| Thêm mới | Có thêm nút **Lưu và thêm** |

Trong hàm đặt nhãn vẫn còn các nhánh “Yêu cầu test”, “Yêu cầu kiểm tra lại”, “Duyệt hoàn thành”, nhưng trạng thái 4/5/6 của công việc chưa xác nhận bị kiểm tra trạng thái chặn.

Nút **Xác nhận hoàn thành** riêng xuất hiện khi:

- Công việc đã xác nhận.
- Trạng thái trong model là 4 hoặc 5.
- Người đăng nhập có quyền Lãnh đạo/CEO.

Nút này gọi:

```javascript
LuuThongTin(false, true)
```

**Nó gửi `IsDuyet = true`, không tự đặt `TrangThaiId = 6`.** Việc chuyển sang hoàn thành phụ thuộc xử lý backend.

Khi trạng thái đang chọn là 6, nút lưu chính cũng gửi cờ duyệt hoàn thành, dù nhãn hiển thị vẫn là **Cập nhật**.

**7. Nguyên tắc dữ liệu phụ thuộc và giá trị ban đầu**

| Thao tác/điều kiện | Hành vi |
|---|---|
| Thêm mới | Ngày dự kiến bắt đầu và kết thúc mặc định là hôm nay theo UTC+7; giờ công dự kiến là `0.5` |
| Chưa chọn dự án | Ẩn/khóa giai đoạn; xóa giai đoạn và nhóm công việc |
| Đã chọn dự án | Cho chọn giai đoạn và tải dữ liệu liên quan |
| Chưa chọn giai đoạn | Ẩn/khóa nhóm công việc và xóa lựa chọn nhóm |
| Đã chọn dự án và giai đoạn | Cho chọn nhóm công việc |
| Chưa có Người thực hiện | Ẩn Người kiểm tra và loại công việc; xóa các lựa chọn tương ứng khi không bị khóa |
| Có Người thực hiện | Hiện các trường tương ứng, áp dụng khóa và mặc định nhân sự |

Danh sách nhân sự dùng chung nguồn `TaiKhoan/GetList_Combobox`. Vì vậy, “bất kỳ người nào” ở đây là **bất kỳ tài khoản nào API này trả về**.

**8. Công việc chi tiết, kiểm thử, giờ công và cảnh báo**

- Nội dung công việc chi tiết và kiểm thử được hiển thị khi **đang sửa và đã xác nhận**.
- Công việc đã xác nhận mặc định mở vùng công việc chi tiết; trường hợp khác mở thông tin chung.
- Quyền thao tác từng dòng công việc chi tiết nằm trong partial `ListChiTietCongViec.cshtml`; không thể xác định đầy đủ chỉ từ view này.
- Phần lỗi có các thao tác xem, thêm, cập nhật, xóa. Xóa yêu cầu chọn ít nhất một dòng và xác nhận thao tác.
- Thời gian test là trường chỉ đọc, được tính từ dữ liệu lỗi.
- Giờ thực hiện, giờ test và giờ sửa lỗi được cộng để hiển thị tổng thời gian thực tế.
- Tổng giờ công chi tiết đạt hoặc vượt giờ dự kiến sẽ hiện cảnh báo; view không chặn lưu chỉ vì cảnh báo này.
- Ngày bắt đầu sớm hơn ngưỡng `hôm nay + NgayNhapViecToiDa` sẽ hiện cảnh báo. Đây cũng là cảnh báo, không phải điều kiện chặn lưu trong luồng hiện tại.

**9. Quy trình lưu**

Luồng lưu thực hiện theo thứ tự:

1. Điền mặc định nhân sự nếu còn trống.
2. Cập nhật cảnh báo dữ liệu thiếu.
3. Kiểm tra khóa công việc hoàn thành.
4. Kiểm tra trạng thái hợp lệ.
5. Kiểm tra AssignTo, Người kiểm tra và tài khoản đăng nhập.
6. Kiểm tra quyền hoàn thành.
7. Kiểm tra định dạng ngày giờ.
8. Hiện hộp thoại xác nhận.
9. Kiểm tra lại, xử lý tệp đính kèm và gửi dữ liệu đến `/QuanLyCongViec/Post`.

Các trường bị khóa được gửi lại bằng giá trị gốc, gồm Tên công việc, Dự án, Người thực hiện, Người kiểm tra, ngày dự kiến và giờ công dự kiến tùy điều kiện.

Lưu thành công sẽ đóng popup và làm mới danh sách theo cấu hình. Với **Lưu và thêm**, sau khi thêm thành công, view mở form thêm mới tiếp theo.

**10. Những điểm cần lưu ý khi dùng mô tả này làm quy chế nghiệp vụ**

- **Khóa toàn form có ưu tiên cao hơn quyền chọn nhân sự.** Người thực hiện có thể được phép chọn người khác theo quy tắc chung nhưng vẫn không thao tác được khi rơi vào nhánh khóa hoàn thành.
- **Người thực hiện là Lãnh đạo/CEO vẫn bị chặn chọn mới 5/6**, nhưng nút “Xác nhận hoàn thành” riêng có thể xuất hiện cho họ. Backend cần giải quyết nhất quán hai trường hợp này.
- **Cảnh báo thiếu dữ liệu không đồng nghĩa tất cả đều chặn lưu.** View tạo `kendoValidator`, nhưng luồng lưu hiện không gọi `.validate()`; các kiểm tra chặn lưu rõ ràng là nhân sự, trạng thái, quyền hoàn thành và định dạng ngày giờ.
- **Số công việc chi tiết được xác định lúc mở form.** Thêm chi tiết trong phiên đang mở chưa chắc cập nhật điều kiện cho phép 4/5/6; thông báo hiện yêu cầu mở lại form.
- **Một số cờ quyền/khóa được tính lúc mở form**, trong khi nhận diện Người thực hiện phía JavaScript thay đổi theo lựa chọn hiện tại. Khi đổi Người thực hiện ở công việc chưa xác nhận, có thể xuất hiện trường hợp quyền chưa cập nhật đồng bộ.
- Quyền sửa/xóa phản hồi, công việc chi tiết, tải tệp và kết quả xử lý `IsDuyet` cần đối chiếu thêm controller/API và partial liên quan.
     */
    #endregion

    #region GetByPost
    /// <summary>
    /// Kiem tra bo sung xem là lãnh đạo cấp trên của người thực hiện hay không
    /// </summary>
    /// <param name="userId"></param>
    /// <param name="nguoiThucHienId"></param>
    /// <returns></returns>
    public bool KiemTraLanhDaoNhieuCap(Guid userId, Guid? nguoiThucHienId)
    {
        if (userId == Guid.Empty
            || !nguoiThucHienId.HasValue
            || nguoiThucHienId.Value == Guid.Empty
            || userId == nguoiThucHienId.Value)
        {
            return false;
        }

        SqlParameter oIsLanhDaoNhieuCap = new()
        {
            ParameterName = "@oIsLanhDaoNhieuCap",
            SqlDbType = System.Data.SqlDbType.Bit,
            Direction = System.Data.ParameterDirection.Output
        };

        var parameters = new[]
        {
        new SqlParameter("@iUserId", System.Data.SqlDbType.UniqueIdentifier)
        {
            Value = userId
        },
        new SqlParameter("@iNguoiThucHienId", System.Data.SqlDbType.UniqueIdentifier)
        {
            Value = nguoiThucHienId.Value
        },
        oIsLanhDaoNhieuCap
    };

        _unitOfWork.GetRepository<MODELKiemTraLanhDaoNhieuCap>()
            .ExcuteStoredProcedure(
                "sp_TAIKHOAN_KiemTraLanhDaoNhieuCap",
                parameters
            )
            .ToList();

        return oIsLanhDaoNhieuCap.Value != null
            && oIsLanhDaoNhieuCap.Value != DBNull.Value
            && Convert.ToBoolean(oIsLanhDaoNhieuCap.Value);
    }

    public BaseResponse<PostQuanLyCongViecRequest> GetByPost(GetByIdRequest request)
    {
        var response = new BaseResponse<PostQuanLyCongViecRequest>();
        try
        {
            var userName = _contextAccessor.HttpContext?.User?.Identity?.Name;
            if (string.IsNullOrWhiteSpace(userName)) throw new Exception("Không xác định được tài khoản đăng nhập.");

            var repoCongViec = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>();
            var repoTaiKhoan = _unitOfWork.GetRepository<TAIKHOAN>();
            var repoConfig = _unitOfWork.GetRepository<SYS_CONFIG>();
            var repoChungTu = _unitOfWork.GetRepository<DM_QUANLYCONGVIEC_CHUNGTU>();
            var repoNguoiQuanLy = _unitOfWork.GetRepository<TAIKHOAN_NGUOIQUANLY>();
            var repoDuAn = _unitOfWork.GetRepository<DUAN_QUANLYDUAN>();
            var repoLoaiCongViec = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC_LOAICONGVIEC>();
            var repoTaiKhoanLoaiCongViec = _unitOfWork.GetRepository<TAIKHOAN_LOAICONGVIEC>();
            var repoTrangThai = _unitOfWork.GetRepository<SYS_TRANGTHAICONGVIEC>();

            var me = repoTaiKhoan.Find(x => x.UserName == userName);
            if (me == null) throw new Exception("Không tồn tại tài khoản đăng nhập.");

            var isCEO = LaCeoCV;
            var ngayNhapViecToiDa = repoConfig.GetAll().Select(x => (int?)x.NgayNhapViecToiDa).FirstOrDefault() ?? 2;
            var id = request.Id ?? Guid.Empty;
            var data = id == Guid.Empty ? null : repoCongViec.Find(x => x.Id == id && !x.IsDeleted);

            var ceo = repoTaiKhoan.Find(x => x.UserName.ToLower() == "ceo");

            if (data == null)
            {
                var quanly_new = repoNguoiQuanLy.GetAll(x => x.TaiKhoanId == me.Id).FirstOrDefault();
                var nguoiThucHien_new = repoTaiKhoan.GetAll(x => x.Id == me.Id).FirstOrDefault();
                response.Data = new PostQuanLyCongViecRequest
                {
                    Id = Guid.NewGuid(),
                    IsEdit = false,
                    NguoiThucHienId = me.Id,
                    TrangThaiId = 2,
                    NgayNhapViecToiDa = ngayNhapViecToiDa,
                    CurrentId = me.Id,
                    IsCEO = isCEO,
                    IsTruongPhong = isCEO,
                    NguoiQuanLyId = nguoiThucHien_new?.NguoiQuanLyId,
                    PhuTrachId = quanly_new?.NguoiQuanLyId,
                    CEOId = ceo?.Id,
                    IsAllowedToUpdate = true,
                    ListChungTuId = new List<Guid>(),
                    ListTepDinhKem = new List<MODELS.BASE.MODELTepDinhKem>()

                };
                return response;
            }

            var result = _mapper.Map<PostQuanLyCongViecRequest>(data);
            result.IsEdit = true;
            result.CurrentId = me.Id;
            result.IsCEO = isCEO;
            result.BanGoc = JsonConvert.SerializeObject(BanGocCongViec(data));   // 15/12/2026: phát hiện hai người cùng sửa
            result.NgayNhapViecToiDa = ngayNhapViecToiDa;
            result.TienDo = (result.TienDo ?? 0) * 100;
            var nguoiThucHien = data.NguoiThucHienId.HasValue && data.NguoiThucHienId.Value != Guid.Empty ? repoTaiKhoan.GetAll(x => x.Id == data.NguoiThucHienId.Value).FirstOrDefault() : null;
            result.NguoiQuanLyId = nguoiThucHien?.NguoiQuanLyId;


            var isQuanLyTrucTiep = nguoiThucHien?.NguoiQuanLyId.HasValue == true && nguoiThucHien.NguoiQuanLyId.Value == me.Id;
            var isNguoiQuanLyNgoaiPhong = false;

            if (data.NguoiThucHienId.HasValue && data.NguoiThucHienId.Value != Guid.Empty)
            {
                isNguoiQuanLyNgoaiPhong = repoNguoiQuanLy.Find(x => x.TaiKhoanId == data.NguoiThucHienId.Value && x.NguoiQuanLyId == me.Id) != null;
            }
            //Mới bổ sung: Lãnh đạo của lãnh đạo người thực hiện
            // var isLanhDaoNhieuCap = KiemTraLanhDaoNhieuCap(me.Id,data.NguoiThucHienId);

            // Phase 22: người duyệt hoàn thành (được chọn hoặc mặc định — kể cả trưởng phòng) có quyền như quản lý trực tiếp
            var laNguoiDuyetHT = !(isCEO || isQuanLyTrucTiep || isNguoiQuanLyNgoaiPhong) && LaNguoiDuyetHoanThanh(data.Id);
            result.IsTruongPhong = isCEO || isQuanLyTrucTiep || isNguoiQuanLyNgoaiPhong || laNguoiDuyetHT;//|| isLanhDaoNhieuCap;

            if (data.TrangThaiId == 6)
            {
                result.IsAllowedToUpdate = isCEO || isQuanLyTrucTiep || isNguoiQuanLyNgoaiPhong || laNguoiDuyetHT;

            }
            result.NgayHoanThanh = data.NgayHoanThanh;
            result.ListChungTuId = repoChungTu.GetAll(x => x.LienKetId == data.Id && x.ChungTuId.HasValue).Select(x => x.ChungTuId!.Value).ToList();

            if (data.DuAnId != Guid.Empty)
            {
                var duAn = repoDuAn.Find(x => x.Id == data.DuAnId);
                result.TenDuAn = duAn?.TenDuAn;
            }

            result.ListTepDinhKem = GetListTepDinhKem(result.Id);
            result.listCongViecChiTiet = GetListCongViecChiTiet(data.Id);


            result.CEOId = ceo?.Id;
            if (result.NguoiThucHienId.HasValue)
            {
                var quanly = repoNguoiQuanLy.GetAll(x => x.TaiKhoanId == result.NguoiThucHienId.Value).FirstOrDefault();
                result.PhuTrachId = quanly?.NguoiQuanLyId;
            }
            if (result.listCongViecChiTiet?.Count > 0)
            {
                var trangThaiIds = result.listCongViecChiTiet.Where(x => x.TrangThaiId.HasValue).Select(x => x.TrangThaiId!.Value).Distinct().ToList();

                if (trangThaiIds.Count > 0)
                {
                    var trangThaiDictionary = repoTrangThai.GetAll(x => trangThaiIds.Contains(x.Id)).ToDictionary(x => x.Id, x => x.TenGoi);

                    foreach (var item in result.listCongViecChiTiet)
                    {
                        if (item.ClientTrangThaiCongViec == null) continue;

                        if (item.TrangThaiId.HasValue && trangThaiDictionary.TryGetValue(item.TrangThaiId.Value, out var tenTrangThai))
                        {
                            item.ClientTrangThaiCongViec.Text = tenTrangThai;
                            item.ClientTrangThaiCongViec.Value = item.TrangThaiId.Value.ToString();
                        }
                        else
                        {
                            item.ClientTrangThaiCongViec.Text = null;
                            item.ClientTrangThaiCongViec.Value = null;
                        }
                    }
                }
            }

            var loaiCongViec = repoLoaiCongViec.Find(x => x.CongViecId == data.Id);

            if (loaiCongViec != null && loaiCongViec.LoaiCongViecId != Guid.Empty)
            {
                result.LoaiCongViecId = loaiCongViec.LoaiCongViecId;
            }
            else if (data.NguoiThucHienId.HasValue && data.NguoiThucHienId.Value != Guid.Empty)
            {
                var loaiCongViecMacDinh = repoTaiKhoanLoaiCongViec.Find(x => x.TaiKhoanId == data.NguoiThucHienId.Value);
                result.LoaiCongViecId = loaiCongViecMacDinh?.LoaiCongViecId;
            }

            if (data.SenderId.HasValue && data.SenderId.Value != Guid.Empty)
            {
                var sender = repoTaiKhoan.Find(x => x.Id == data.SenderId.Value);
                if (sender != null) result.Sender = $"{sender.HoLot?.Trim()} {sender.Ten?.Trim()}".Trim();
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
    #endregion

    //public BaseResponse<PostQuanLyCongViecRequest> GetByPost(GetByIdRequest request)
    //{
    //    var response = new BaseResponse<PostQuanLyCongViecRequest>();
    //    try
    //    {
    //        var result = new PostQuanLyCongViecRequest();
    //        var data = _unitOfWork
    //            .GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>()
    //            .Find(x => x.Id == request.Id);
    //        var listchungtu = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYCONGVIEC_CHUNGTU>().GetAll(x => x.LienKetId == request.Id).ToList();
    //        var currentUser = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
    //            .Find(x => x.UserName == _contextAccessor.HttpContext.User.Identity.Name);

    //        if (data is null)
    //        {
    //            result.Id = Guid.NewGuid();
    //            result.IsEdit = false;
    //            var cf = _unitOfWork.GetRepository<ENTITIES.DBContent.SYS_CONFIG>()
    //                      .GetAll()
    //                      .FirstOrDefault();
    //            var songaytoida = cf?.NgayNhapViecToiDa ?? 2;
    //            result.NgayNhapViecToiDa = songaytoida;
    //            result.NguoiThucHienId = currentUser.Id;
    //            result.TrangThaiId = 2;

    //        }
    //        else
    //        {
    //            result = _mapper.Map<PostQuanLyCongViecRequest>(data);
    //            var cf = _unitOfWork.GetRepository<ENTITIES.DBContent.SYS_CONFIG>()
    //                       .GetAll()
    //                       .FirstOrDefault();
    //            var songaytoida = cf?.NgayNhapViecToiDa ?? 2;
    //            result.NgayNhapViecToiDa = songaytoida;
    //            var nguoiThucHienUser = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
    //                .Find(x => x.Id == result.NguoiThucHienId && result.NguoiThucHienId != null);
    //            // Kiểm tra nếu Công Việc đang ở trạng thái Hoàn thành
    //            // Thì chỉ có Trưởng Phòng hoặc CEO mới có quyền cập nhật công việc


    //            var userName = _contextAccessor.HttpContext.User.Identity.Name;
    //            var me = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == userName);
    //            if (me == null)
    //            {
    //                throw new Exception("Không tồn tại dữ liệu");
    //            }
    //            result.IsCEO = _contextAccessor.HttpContext.User.Identity.Name == MODELS.COMMON.CommonConst.UserCEO;
    //            //result.IsEdit
    //            result.IsTruongPhong = false;


    //            #region isNguoiQuanLyNgoaiPhong Kiêm tra người quản lý ngoài phòng ban: isNguoiQuanLyNgoaiPhong :23-06-2026 hieuhh
    //            var isNguoiQuanLyNgoaiPhong = false;
    //            var NguoiQuanLyNgoaiPhong = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN_NGUOIQUANLY>()
    //           .Find(x => x.TaiKhoanId == result.NguoiThucHienId && x.NguoiQuanLyId == currentUser.Id);
    //            if (NguoiQuanLyNgoaiPhong != null)
    //            {
    //                isNguoiQuanLyNgoaiPhong = true;
    //            }

    //            #endregion
    //            var nth = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.Id == data.NguoiThucHienId);

    //            if (nth != null && nth.NguoiQuanLyId.HasValue && nth.NguoiQuanLyId.Value == me.Id || isNguoiQuanLyNgoaiPhong || me.UserName == "ceo")
    //            {
    //                result.IsTruongPhong = true;
    //            }





    //            result.CurrentId = me.Id;
    //            result.NguoiQuanLyId = nth?.NguoiQuanLyId;

    //            if (data.TrangThaiId == 6)
    //            {
    //                if ((currentUser != null && nguoiThucHienUser != null) || _contextAccessor.HttpContext.User.Identity.Name == MODELS.COMMON.CommonConst.UserCEO)
    //                {
    //                    if (nguoiThucHienUser.NguoiQuanLyId == currentUser.Id || _contextAccessor.HttpContext.User.Identity.Name == MODELS.COMMON.CommonConst.UserCEO)
    //                    {
    //                        result.IsAllowedToUpdate = true;
    //                    }
    //                    else
    //                    {
    //                        result.IsAllowedToUpdate = false;
    //                    }
    //                }
    //            }


    //            result.IsEdit = true;
    //            result.TienDo *= 100;
    //            //map chung tu
    //            result.ListChungTuId = listchungtu
    //            .Where(x => x.ChungTuId.HasValue)
    //            .Select(x => x.ChungTuId.Value)
    //            .ToList();
    //            var da = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>().Find(x => x.Id == data.DuAnId);
    //            if (da != null)
    //            {
    //                result.TenDuAn = da.TenDuAn;
    //            }

    //            result.ListTepDinhKem = GetListTepDinhKem(result.Id);

    //            result.listCongViecChiTiet = GetListCongViecChiTiet(data.Id);

    //            if (result.listCongViecChiTiet?.Any() == true)
    //            {

    //                var trangThaiIds = result.listCongViecChiTiet
    //                  .Where(x => x.TrangThaiId.HasValue)
    //                  .Select(x => x.TrangThaiId.Value)
    //                  .Distinct()
    //                  .ToList();

    //                var trangThaiCongViec = _unitOfWork
    //                    .GetRepository<ENTITIES.DBContent.SYS_TRANGTHAICONGVIEC>()
    //                    .GetAll(x => trangThaiIds.Contains(x.Id))
    //                    .ToDictionary(x => x.Id, x => x.TenGoi);

    //                foreach (var item in result.listCongViecChiTiet)
    //                {

    //                    if (item.TrangThaiId.HasValue && trangThaiCongViec.TryGetValue(item.TrangThaiId.Value, out var trangThai))
    //                    {
    //                        item.ClientTrangThaiCongViec.Text = trangThai;
    //                        item.ClientTrangThaiCongViec.Value = item.TrangThaiId.ToString();
    //                    }
    //                    else
    //                    {
    //                        item.ClientTrangThaiCongViec.Text = null;
    //                        item.ClientTrangThaiCongViec.Value = null;
    //                    }
    //                }
    //            }

    //            var loaicongviec = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOAICONGVIEC>().Find(x => x.CongViecId == result.Id);
    //            if (loaicongviec != null && loaicongviec.LoaiCongViecId != Guid.Empty)
    //            {
    //                result.LoaiCongViecId = loaicongviec?.LoaiCongViecId;
    //            }
    //            else
    //            {
    //                if (result.NguoiThucHienId.HasValue)
    //                {
    //                    var loaicongviecdefault = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN_LOAICONGVIEC>().Find(x => x.TaiKhoanId == data.NguoiThucHienId);
    //                    result.LoaiCongViecId = loaicongviecdefault?.LoaiCongViecId;
    //                }
    //            }

    //            if (data.SenderId.HasValue && data.SenderId != Guid.Empty)
    //            {
    //                var sender = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.Id == data.SenderId.Value);
    //                result.Sender = $"{sender?.HoLot?.Trim()} {sender?.Ten.Trim()}";
    //            }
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
    // 13/12/2026 — chủ dự án (P0-E «một lõi ghi giờ»): trần CHUNG một dòng giờ = 16 giờ, như ghi giờ nhanh (sp_QCV_XL_GhiGio)
    // và thêm chi tiết (sp_QCV_XL_ThemChiTiet). Trước đây popup Chi tiết công việc không kiểm (PROD từ 09/2026 có 37 dòng > 24 giờ).
    // Dòng CŨ đã vượt trần mà không tăng giờ thì vẫn lưu được (không chặn sửa phần khác của việc).
    public const double TRAN_GIO_DONG = 16;
    private static void KiemTranGioDong(IEnumerable<PostQuanLiCongViec_ChiTietRequest> moi, List<DUAN_QUANLYCONGVIEC_CHITIET> cu)
    {
        foreach (var x in moi ?? Enumerable.Empty<PostQuanLiCongViec_ChiTietRequest>())
        {
            var g = x.SoGioCong ?? 0;
            if (g < 0) throw new Exception("Số giờ công không được âm.");
            if (g <= TRAN_GIO_DONG) continue;
            var c = cu?.FirstOrDefault(y => y.Id == x.Id);
            if (c != null && (c.SoGioCong ?? 0) >= g) continue;
            throw new Exception("Một dòng giờ tối đa " + TRAN_GIO_DONG + " giờ («" + (x.TenCongViecCon ?? "") + "»: " + g.ToString("0.##") + " giờ). Việc nhiều ngày hãy ghi mỗi ngày một dòng.");
        }
    }

    // ===== 15/12/2026 — P0 an toàn khi lưu (chủ dự án «Làm nhóm P0») =====
    // «Bản gốc» = giá trị các ô chính lúc mở popup; popup gửi lại khi lưu → máy chủ biết ô nào vừa bị người khác đổi.
    // So theo TỪNG Ô (không so NgaySua) vì tự lưu việc con / khối lượng / ưu tiên trong chính popup cũng đổi NgaySua.
    // Tiến độ, giờ thực tế không so: máy chủ tự tính lại mỗi lần ghi giờ.
    private const string DAU_TRUNG_SUA = "[SB_TRUNG_SUA]";
    private static string VanTay(string? t)
    {
        t = (t ?? "").Replace("\r\n", "\n").Trim();
        return t.Length == 0 ? "" : Convert.ToHexString(System.Security.Cryptography.SHA256.HashData(Encoding.UTF8.GetBytes(t))).Substring(0, 16);
    }
    private static Dictionary<string, string> BanGocCongViec(DUAN_QUANLYCONGVIEC x)
    {
        static string G(Guid? g) => g.HasValue && g.Value != Guid.Empty ? g.Value.ToString() : "";
        static string N(DateTime? d) => d.HasValue ? d.Value.ToString("yyyy-MM-dd") : "";
        return new Dictionary<string, string>
        {
            ["Tên công việc"] = VanTay(x.TenCongViec), ["Dự án"] = G(x.DuAnId), ["Người thực hiện"] = G(x.NguoiThucHienId),
            ["Người kiểm tra"] = G(x.NguoiKiemTraId), ["Chuyển đến"] = G(x.AssignTo), ["Trạng thái"] = x.TrangThaiId.ToString(),
            ["Từ ngày"] = N(x.DuKienTuNgay), ["Đến ngày"] = N(x.DuKienDenNgay),
            ["Giờ công dự kiến"] = (x.GioCongDuKien ?? 0).ToString("0.##", CultureInfo.InvariantCulture),
            ["Kết quả công việc"] = VanTay(x.KetQuaCongViec), ["Ghi chú"] = VanTay(x.GhiChu), ["Hướng dẫn sử dụng nhanh"] = VanTay(x.HuongDanSuDungNhanh)
        };
    }
    /// <summary>Ô nào người khác đã đổi sau khi mở popup (khác bản gốc) mà lần lưu này sẽ đè lên (khác giá trị đang có).</summary>
    private static List<string> OBiTrungSua(string? banGocJson, Dictionary<string, string> dangCo, Dictionary<string, string> sapLuu)
    {
        if (string.IsNullOrWhiteSpace(banGocJson)) return new List<string>();   // màn khác / trang cũ không gửi → như trước
        Dictionary<string, string>? goc;
        try { goc = JsonConvert.DeserializeObject<Dictionary<string, string>>(banGocJson); } catch { return new List<string>(); }
        return goc == null ? new List<string>() : dangCo.Where(x => goc.TryGetValue(x.Key, out var g) && (g ?? "") != x.Value && sapLuu[x.Key] != x.Value).Select(x => x.Key).ToList();
    }
    // Giữ bản sao dòng việc con TRƯỚC khi xoá (bảng DUAN_QUANLYCONGVIEC_CHITIET_DAXOA) — xem / phục hồi trong popup.
    private void GiuBanSaoViecCon(Guid congViecId, List<DUAN_QUANLYCONGVIEC_CHITIET> ds, string userName)
    {
        _unitOfWork.GetRepository<object>().ExcuteStoredProcedure("sp_QCV_ViecCon_DaXoa", new[]
        {
            new SqlParameter("@iUserName", userName), new SqlParameter("@iLenh", "luu"),
            new SqlParameter("@iCongViecId", congViecId), new SqlParameter("@iIds", string.Join(",", ds.Select(x => x.Id)))
        });
    }

    public BaseResponse<MODELQuanLyCongViec> Insert(PostQuanLyCongViecRequest request)
    {
        var response = new BaseResponse<MODELQuanLyCongViec>();
        try
        {
            var cu = ViecDaTao(request, false);
            if (cu != null) return new() { Data = cu };
            if (request.Id == Guid.Empty) request.Id = Guid.NewGuid();
            var chungtu = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYCONGVIEC_CHUNGTU>();

            var add = _mapper.Map<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>(request);
            add.TienDo /= 100;
            if (add.LAT.HasValue) add.LAT = Math.Round(add.LAT.Value, 8);
            if (add.LON.HasValue) add.LON = Math.Round(add.LON.Value, 8);


            if (add.NguoiThucHienId is not null && add.NguoiThucHienId != Guid.Empty && add.AssignTo is null)
            {
                add.TrangThaiId = add.TrangThaiId == 1 ? 2 : add.TrangThaiId;
                add.AssignTo = request.NguoiThucHienId;
            }
            if (add.AssignTo != null && add.NguoiThucHienId == null)
            {
                add.TrangThaiId = add.TrangThaiId == 1 ? 2 : add.TrangThaiId;
                if (add.TrangThaiId == 1)
                {
                    add.TrangThaiId = 2;
                }
                add.NguoiThucHienId = add.AssignTo;

            }
            if (add.AssignTo != null)
            {
                add.TrangThaiId = 2;
            }
            // Mốc chuẩn (so theo ngày, bỏ giờ phút)
            DateTime today = DateTime.Today;
            var cf = _unitOfWork.GetRepository<ENTITIES.DBContent.SYS_CONFIG>()
                              .GetAll()
                              .FirstOrDefault();
            var songaytoida = cf?.NgayNhapViecToiDa ?? 2;
            // 1) DuKienTuNgay không nhỏ hơn cách 2 ngày của ngày hiện tại (>= today - 2)
            DateTime minTuNgay = today.AddDays(-songaytoida);

            // 2) DuKienDenNgay >= ngày hiện tại, nếu nhỏ hơn thì = now (anh yêu cầu = now)
            DateTime now = DateTime.Now;

            if (request.DuKienTuNgay.HasValue)
            {
                var tuNgay = request.DuKienTuNgay.Value; // giữ cả giờ nếu có

                if (tuNgay.Date < minTuNgay)
                    tuNgay = minTuNgay; // có thể dùng minTuNgay (00:00) theo ngày

                add.DuKienTuNgay = tuNgay;
            }
            else
            {
                // Nếu không có thì vẫn đảm bảo không nhỏ hơn today-2
                add.DuKienTuNgay = minTuNgay;
            }

            if (request.DuKienDenNgay.HasValue)
            {
                var denNgay = request.DuKienDenNgay.Value;

                if (denNgay.Date < today)
                    denNgay = denNgay.Date; // 11/12/2026 (2): hạn lùi (nhập việc khai báo kết quả) GIỮ như đã nhập, chỉ ngày — KPI tính hạn = ngày tạo, không trừ phần nhập lùi (chủ dự án «Cho phép giữ hạn lùi»)

                add.DuKienDenNgay = denNgay;
            }
            else
            {
                // Nếu không có thì set = now để đảm bảo >= hôm nay
                add.DuKienDenNgay = today;   // 11/12/2026: chỉ ngày
            }

            // 3) DuKienTuNgay không lớn hơn DuKienDenNgay
            if (add.DuKienTuNgay.HasValue && add.DuKienDenNgay.HasValue &&
                add.DuKienTuNgay.Value > add.DuKienDenNgay.Value)
            {
                add.DuKienTuNgay = add.DuKienDenNgay;
            }



            #region Kiểm tra nếu tài khoản đang đăng nhập là quản lý của người thực hiện thì IsXacNhan = true
            var currentUser = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
                .Find(x => x.UserName == _contextAccessor.HttpContext.User.Identity.Name);
            var nguoiThucHienUser = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
                .Find(x => x.Id == add.NguoiThucHienId && add.NguoiThucHienId != null);
            if ((currentUser != null && nguoiThucHienUser != null) || LaCeoCV)
            {
                if (LaCeoCV || (nguoiThucHienUser != null && currentUser != null && nguoiThucHienUser.NguoiQuanLyId == currentUser.Id))   // 04/12/2026: ceo + việc chưa có người thực hiện → trước đây lỗi null
                {
                    //  add.IsXacNhan = true;
                    //  add.AssignTo = add.NguoiThucHienId;
                }
                else
                {
                    //trường hợp người đang đăng nhập không phải là người quản lý hoặc CEO thì không cho insert trạng thái "Hoàn thành"
                    if (request.TrangThaiId == 6)
                    {
                        throw new Exception("Không có quyền chuyển trạng thái công việc sang \"Hoàn thành\"");
                    }
                }
            }
            #endregion

            if (Guid.Parse(_contextAccessor.HttpContext.User.Claims.FirstOrDefault(x => x.Type == "name").Value) != add.AssignTo)
            {
                add.SenderId = Guid.Parse(_contextAccessor.HttpContext.User.Claims.FirstOrDefault(x => x.Type == "name").Value);
            }
            add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
            add.NgayTao = DateTime.Now;
            add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
            add.NgaySua = DateTime.Now;
            _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Add(add);

            #region Thêm tài liệu đính kèm và chứng từ
            var dinhKemIds = System.Text.Json.JsonSerializer.Deserialize<List<Guid>>(request.TepDinhKemIDs);
            List<MODELTepDinhKem> lstAttachment = [];
            lstAttachment = MODELS.COMMON.CommonFunc.UploadData(add.Id, _webHostEnvironment.WebRootPath, "QUANLYCONGVIEC", request.FolderUpload);
            foreach (var attachment in lstAttachment)
            {
                var tepDinhKem = new ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_TEPDINHKEM
                {
                    Id = attachment.Id,
                    LienKetId = add.Id,
                    TenFile = attachment.TenFile,
                    TenMoRong = attachment.TenMoRong,
                    DoLon = attachment.DoLon.Value,
                    Url = attachment.Url
                };
                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_TEPDINHKEM>().Add(tepDinhKem);
            }
            if (request.ListChungTuId is not null)
            {
                foreach (var t in request.ListChungTuId)
                {
                    var chungtuinsert = new ENTITIES.DBContent.DM_QUANLYCONGVIEC_CHUNGTU()
                    {
                        Id = Guid.NewGuid(),
                        LienKetId = add.Id,
                        ChungTuId = t
                    };
                    _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYCONGVIEC_CHUNGTU>().Add(chungtuinsert);

                }
            }
            #endregion

            #region THÔNG BÁO
            var thongBao = new ENTITIES.DBContent.HETHONG_THONGBAO();
            thongBao.Id = Guid.NewGuid();
            thongBao.TieuDe = "Có một công việc mới cần thực hiện";
            thongBao.NoiDung = request.GhiChu;
            thongBao.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
            thongBao.NgayTao = DateTime.Now;
            thongBao.Type = 1;
            _unitOfWork.GetRepository<HETHONG_THONGBAO>().Add(thongBao);
            HashSet<string> listAssignName = new HashSet<string>();
            if (request.AssignTo != null)
            {
                var assignTo = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.Id == request.AssignTo);
                var thongBao_NguoiDung = new ENTITIES.DBContent.THONGBAO_NGUOIDUNG();
                thongBao_NguoiDung.Id = Guid.NewGuid();
                thongBao_NguoiDung.TaiKhoanId = assignTo.Id;
                thongBao_NguoiDung.ThongBaoId = thongBao.Id;
                thongBao_NguoiDung.Delivered_At = DateTime.Now;
                _unitOfWork.GetRepository<THONGBAO_NGUOIDUNG>().Add(thongBao_NguoiDung);
                listAssignName.Add(assignTo.UserName);
                NhacGiaoViec(add, assignTo.Id);   // 03/12/2026: lời nhắc «việc chuyển đến bạn» có mô tả + mở thẳng xử lý
            }
            if (request.NguoiThucHienId != null && request.AssignTo != request.NguoiThucHienId)
            {
                var nguoiThucHien = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.Id == add.NguoiThucHienId);
                var thongBao_NguoiDung = new ENTITIES.DBContent.THONGBAO_NGUOIDUNG();
                thongBao_NguoiDung.Id = Guid.NewGuid();
                thongBao_NguoiDung.TaiKhoanId = nguoiThucHien.Id;
                thongBao_NguoiDung.ThongBaoId = thongBao.Id;
                thongBao_NguoiDung.Delivered_At = DateTime.Now;
                _unitOfWork.GetRepository<THONGBAO_NGUOIDUNG>().Add(thongBao_NguoiDung);
                listAssignName.Add(nguoiThucHien.UserName);
            }
            if (request.NguoiKiemTraId != null && request.NguoiKiemTraId != request.AssignTo)
            {
                var nguoiKiemThu = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.Id == request.NguoiKiemTraId);
                var thongBao_NguoiDung = new ENTITIES.DBContent.THONGBAO_NGUOIDUNG();
                thongBao_NguoiDung.Id = Guid.NewGuid();
                thongBao_NguoiDung.TaiKhoanId = nguoiKiemThu.Id;
                thongBao_NguoiDung.ThongBaoId = thongBao.Id;
                thongBao_NguoiDung.Delivered_At = DateTime.Now;
                thongBao_NguoiDung.Is_Read = false;
                _unitOfWork.GetRepository<THONGBAO_NGUOIDUNG>().Add(thongBao_NguoiDung);
                listAssignName.Add(nguoiKiemThu.UserName);
            }
            #endregion

            // Nội dung yêu cầu
            if (request.YeuCauId != null && request.YeuCauId != Guid.Empty)
            {
                var isExist = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().GetAll(x => x.YeuCauId == request.YeuCauId && !x.IsDeleted);
                if (isExist.Any())
                {
                    throw new Exception("Yêu cầu này đã có công việc thực hiện");
                }

                var yeuCau = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_NOIDUNGYEUCAU>().Find(x => x.Id == request.YeuCauId);
                if (yeuCau != null)
                {
                    yeuCau.TinhTrangId = 5; // Đang xử lý
                    yeuCau.NguoiXuLyId = add.NguoiThucHienId;
                    yeuCau.NgaySua = DateTime.Now;
                    yeuCau.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_NOIDUNGYEUCAU>().Update(yeuCau);

                    var tepDinhKem = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_NOIDUNGYEUCAU_TEPDINHKEM>().GetAll(x => x.LienKetId == request.YeuCauId).ToList();
                    foreach (var item in tepDinhKem)
                    {
                        var newTepDinhKem = new ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_TEPDINHKEM
                        {
                            Id = Guid.NewGuid(),
                            LienKetId = add.Id,
                            TenFile = item.TenFile,
                            TenMoRong = item.TenMoRong,
                            DoLon = item.DoLon,
                            Url = item.Url
                        };
                        _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_TEPDINHKEM>().Add(newTepDinhKem);
                    }
                }
            }

            LuuKemLoaiQuyTrinh(add.Id, request.LoaiCongViecId);

            // 11/12/2026 khuya — chủ dự án: «Form giao việc: khi lưu thì tự tạo công việc cho người thực hiện và mặc định được Xác nhận luôn».
            // Giao cho NGƯỜI KHÁC + người giao có thẩm quyền với người thực hiện (cùng quy tắc nút «Xác nhận nhanh»: ceo, hoặc người thực hiện
            // nằm trong cây cấp dưới / được uỷ quyền quản lý — sp_CheckIsLanhDaoCongViec) → IsXacNhan = 1 ngay, người kiểm tra mặc định = người giao,
            // ghi lịch sử «Giao việc». Tự đăng ký cho mình / giao cho người ngoài thẩm quyền → giữ chờ xác nhận như cũ. Lỗi ở bước này không làm hỏng việc đã lưu.
            try
            {
                var tenDn = _contextAccessor.HttpContext.User.Identity.Name;
                var nguoiGiao = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == tenDn);
                if (!add.IsXacNhan && add.NguoiThucHienId.HasValue && add.NguoiThucHienId != Guid.Empty && nguoiGiao != null
                    && add.NguoiThucHienId != nguoiGiao.Id && add.TrangThaiId != 6 && CheckIsLanhDaoCongViec(add.Id))
                {
                    var ttCu = add.TrangThaiId;
                    add.IsXacNhan = true;
                    if (!add.NguoiKiemTraId.HasValue || add.NguoiKiemTraId == Guid.Empty) add.NguoiKiemTraId = nguoiGiao.Id;
                    if (add.TrangThaiId <= 1) add.TrangThaiId = 2;
                    _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Update(add);
                    GhiLichSuXacNhanTrangThai(add, ttCu, false, "Giao việc");
                    _unitOfWork.Commit();
                }
            }
            catch { /* không chặn việc đã giao */ }

            response.Data = _mapper.Map<MODELQuanLyCongViec>(add);
            response.Data.LoaiCongViecId = request.LoaiCongViecId;
            response.Data.listAssignName = listAssignName;
        }
        catch (Exception ex)
        {
            if (ex.GetBaseException() is Microsoft.Data.SqlClient.SqlException sql)
            {
                if (sql.Number is 2601 or 2627) return KetQuaTrungKhoa(request, false);
                if (sql.Number is >= 51000 and <= 51004) return new() { Error = true, Message = sql.Message };
            }
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }

    private BaseResponse<MODELQuanLyCongViec> KetQuaTrungKhoa(PostQuanLyCongViecRequest request, bool keHoach)
    {
        try
        {
            var cu = ViecDaTao(request, keHoach);
            if (cu != null) return new() { Data = cu };
        }
        catch (InvalidOperationException ex) { return new() { Error = true, Message = ex.Message }; }
        return new() { Error = true, Message = "Dữ liệu bị trùng khi tạo công việc. Vui lòng tải lại." };
    }

    // P17 cấp sẵn Id khi mở form. Dùng chính khóa này khi mạng gửi lại cùng đơn.
    private MODELQuanLyCongViec? ViecDaTao(PostQuanLyCongViecRequest request, bool keHoach)
    {
        var user = _contextAccessor.HttpContext?.User.Identity?.Name;
        if (request.Id == Guid.Empty || string.IsNullOrWhiteSpace(user)) return null;
        var db = ((IUnitOfWork<QUANLYDUAN_2024Context>)_unitOfWork).Context;
        var cu = db.Set<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().AsNoTracking()
            .FirstOrDefault(x => x.Id == request.Id && x.NguoiTao == user && !x.IsDeleted
                && x.DuAnId == request.DuAnId && x.TenCongViec == request.TenCongViec
                && (x.IsKeHoach == 1) == keHoach);
        if (cu == null) return null;
        var viec = _mapper.Map<MODELQuanLyCongViec>(cu);
        viec.LoaiCongViecId = db.Set<DUAN_QUANLYCONGVIEC_LOAICONGVIEC>().AsNoTracking()
            .Where(x => x.CongViecId == cu.Id).Select(x => (Guid?)x.LoaiCongViecId).FirstOrDefault();
        if (viec.LoaiCongViecId.GetValueOrDefault() != request.LoaiCongViecId.GetValueOrDefault()
            || cu.NguoiThucHienId != (request.NguoiThucHienId ?? request.AssignTo))
            throw new InvalidOperationException("Công việc đã được tạo với loại việc hoặc người thực hiện khác. Vui lòng tải lại.");
        viec.listAssignName = [];
        return viec;
    }

    // Loại việc gắn ở bảng phụ có thể được EF lưu sau việc chính.
    // Truyền lựa chọn trên cùng phiên SQL để trigger W02 xử lý ngay trong lần lưu.
    private void LuuKemLoaiQuyTrinh(Guid id, Guid? loai)
    {
        if (!loai.HasValue || loai == Guid.Empty)
        {
            _unitOfWork.Commit();
            return;
        }
        var context = ((IUnitOfWork<QUANLYDUAN_2024Context>)_unitOfWork).Context;
        if (!context.Set<DM_LOAICONGVIEC>().Any(x => x.Id == loai.Value && x.IsActived == true && x.IsDeleted == false))
            throw new InvalidOperationException("Loại công việc không tồn tại hoặc đã ngừng sử dụng.");
        _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC_LOAICONGVIEC>().Add(new DUAN_QUANLYCONGVIEC_LOAICONGVIEC
        {
            Id = Guid.NewGuid(),
            CongViecId = id,
            LoaiCongViecId = loai.Value
        });
        var db = context.Database;
        db.OpenConnection();
        try
        {
            db.ExecuteSqlInterpolated($"EXEC sys.sp_set_session_context N'QTD_Id',{id}; EXEC sys.sp_set_session_context N'QTD_Loai',{loai.Value};");
            _unitOfWork.Commit();
        }
        finally
        {
            try { db.ExecuteSqlRaw("EXEC sys.sp_set_session_context N'QTD_Id',NULL; EXEC sys.sp_set_session_context N'QTD_Loai',NULL;"); }
            finally { db.CloseConnection(); }
        }
    }

    #region InsertKeHoach
    public BaseResponse<MODELQuanLyCongViec> InsertKeHoach(PostQuanLyCongViecRequest request)
    {
        var response = new BaseResponse<MODELQuanLyCongViec>();
        try
        {
            var cu = ViecDaTao(request, true);
            if (cu != null) return new() { Data = cu };
            if (request.Id == Guid.Empty) request.Id = Guid.NewGuid();
            var chungtu = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYCONGVIEC_CHUNGTU>();

            var add = _mapper.Map<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>(request);
            add.TienDo /= 100;
            if (add.LAT.HasValue) add.LAT = Math.Round(add.LAT.Value, 8);
            if (add.LON.HasValue) add.LON = Math.Round(add.LON.Value, 8);


            if (add.NguoiThucHienId is not null && add.NguoiThucHienId != Guid.Empty && add.AssignTo is null)
            {
                add.TrangThaiId = add.TrangThaiId == 1 ? 2 : add.TrangThaiId;
                add.AssignTo = request.NguoiThucHienId;
            }
            if (add.AssignTo != null && add.NguoiThucHienId == null)
            {
                add.TrangThaiId = add.TrangThaiId == 1 ? 2 : add.TrangThaiId;
                if (add.TrangThaiId == 1)
                {
                    add.TrangThaiId = 2;
                }
                add.NguoiThucHienId = add.AssignTo;
            }
            if (add.AssignTo != null)
            {
                add.TrangThaiId = 2;
            }
            // Mốc chuẩn (so theo ngày, bỏ giờ phút)
            DateTime today = DateTime.Today;
            var cf = _unitOfWork.GetRepository<ENTITIES.DBContent.SYS_CONFIG>()
                              .GetAll()
                              .FirstOrDefault();
            var songaytoida = cf?.NgayNhapViecToiDa ?? 2;
            // 1) DuKienTuNgay không nhỏ hơn cách 2 ngày của ngày hiện tại (>= today - 2)
            DateTime minTuNgay = today.AddDays(-songaytoida);

            // 2) DuKienDenNgay >= ngày hiện tại, nếu nhỏ hơn thì = now (anh yêu cầu = now)
            DateTime now = DateTime.Now;

            if (request.DuKienTuNgay.HasValue)
            {
                var tuNgay = request.DuKienTuNgay.Value; // giữ cả giờ nếu có

                if (tuNgay.Date < minTuNgay)
                    tuNgay = minTuNgay; // có thể dùng minTuNgay (00:00) theo ngày

                add.DuKienTuNgay = tuNgay;
            }
            else
            {
                // Nếu không có thì vẫn đảm bảo không nhỏ hơn today-2
                add.DuKienTuNgay = minTuNgay;
            }

            if (request.DuKienDenNgay.HasValue)
            {
                var denNgay = request.DuKienDenNgay.Value;

                if (denNgay.Date < today)
                    denNgay = denNgay.Date;   // 11/12/2026 (2): giữ hạn lùi như đã nhập, chỉ ngày (KPI tính hạn = ngày tạo)

                add.DuKienDenNgay = denNgay;
            }
            else
            {
                // Nếu không có thì set = now để đảm bảo >= hôm nay
                add.DuKienDenNgay = today;   // 11/12/2026: chỉ ngày
            }

            // 3) DuKienTuNgay không lớn hơn DuKienDenNgay
            if (add.DuKienTuNgay.HasValue && add.DuKienDenNgay.HasValue &&
                add.DuKienTuNgay.Value > add.DuKienDenNgay.Value)
            {
                add.DuKienTuNgay = add.DuKienDenNgay;
            }



            add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
            add.NgayTao = DateTime.Now;
            add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
            add.NgaySua = DateTime.Now;
            add.IsKeHoach = 1;
            _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Add(add);


            LuuKemLoaiQuyTrinh(add.Id, request.LoaiCongViecId);
            response.Data = _mapper.Map<MODELQuanLyCongViec>(add);
            response.Data.LoaiCongViecId = request.LoaiCongViecId;

        }
        catch (Exception ex)
        {
            if (ex.GetBaseException() is Microsoft.Data.SqlClient.SqlException sql)
            {
                if (sql.Number is 2601 or 2627) return KetQuaTrungKhoa(request, true);
                if (sql.Number is >= 51000 and <= 51004) return new() { Error = true, Message = sql.Message };
            }
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }
    #endregion

    #region checkTruongPhong
    private bool CheckIsLanhDaoCongViec(Guid? iCongViecId)
    {
        bool ischeck = false;

        try
        {

            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
            var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);
            var isLeader = LaCeoCV;
            var parameters = new[]
            {

                new SqlParameter("@iUserName",userName),
                    new SqlParameter("@iCongViecId", (object?)iCongViecId ?? DBNull.Value),
            };

            var result = _unitOfWork.GetRepository<CheckKanban>()
              .ExcuteStoredProcedure("sp_CheckIsLanhDaoCongViec", parameters)?.FirstOrDefault() ?? new CheckKanban();
            return result?.isXacNhan ?? false;


        }
        catch (Exception ex)
        {

        }

        return ischeck;
    }


    #endregion
    #region Update

    public BaseResponse<MODELQuanLyCongViec> Update(PostQuanLyCongViecRequest request)
    {
        var response = new BaseResponse<MODELQuanLyCongViec>();
        try
        {
            var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Find(x => x.Id == request.Id);
            var assignHienTai = update.AssignTo;
            var repo = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYCONGVIEC_CHUNGTU>();
            var danhSachHienTai = repo.GetAll(x => x.LienKetId == request.Id).ToList();
            var danhSachMoi = request.ListChungTuId ?? new List<Guid>();
            foreach (var item in danhSachHienTai)
            {
                if (!danhSachMoi.Contains(item.Id))
                {
                    repo.Delete(item);
                }
            }
            foreach (var id in danhSachMoi)
            {
                if (!danhSachHienTai.Any(x => x.Id == id))
                {
                    var moi = new ENTITIES.DBContent.DM_QUANLYCONGVIEC_CHUNGTU
                    {
                        Id = Guid.NewGuid(),
                        ChungTuId = id,
                        LienKetId = request.Id
                    };
                    repo.Add(moi);
                }
            }

            if (update is not null)
            {
                var nguoiThucHien = update.NguoiThucHienId;
                var nguoiKiemTra = update.NguoiKiemTraId;
                var assign = update.AssignTo;
                var wasXacNhan = update.IsXacNhan;
                var userName = _contextAccessor.HttpContext.User.Identity.Name;
                SqlParameter checkUpdate = new SqlParameter()
                {
                    ParameterName = "@oCheckUpdate",
                    SqlDbType = System.Data.SqlDbType.Bit,
                    Direction = System.Data.ParameterDirection.Output
                };
                var parameters = new[]
                {
                    new SqlParameter("@congViecId", update.Id),
                    new SqlParameter("@TrangThaiId", request.TrangThaiId),
                    new SqlParameter("@iUserName", userName),
                    checkUpdate
                };
                _unitOfWork.GetRepository<object>().ExcuteStoredProcedure("sp_CHECKUPDATETRANGTHAIDUYET", parameters);
                bool checkKq = bool.Parse(checkUpdate.Value.ToString());
                if (checkKq == false)
                {
                    throw new Exception("Không thể cập nhật trạng thái công việc");
                }
                int currentTrangThai = update.TrangThaiId;



                var dknbd = update.DuKienTuNgay;
                var dknkt = update.DuKienDenNgay;
                var ttnbd = update.ThucTeTuNgay;
                var ttnkt = update.ThucTeDenNgay;
                var oldLat = update.LAT;
                var oldLon = update.LON;
                var banDangCo = BanGocCongViec(update);
                var nguoiSuaTruoc = update.NguoiSua; var ngaySuaTruoc = update.NgaySua;

                // 15/12/2026 P0-2: ô chữ mình KHÔNG sửa (gửi lên = bản lúc mở) mà người khác vừa đổi → giữ bản mới của họ, khỏi hỏi
                if (!request.GhiDe && !string.IsNullOrWhiteSpace(request.BanGoc))
                {
                    var goc = new Dictionary<string, string>();
                    try { goc = JsonConvert.DeserializeObject<Dictionary<string, string>>(request.BanGoc) ?? goc; } catch { }
                    string? Giu(string o, string? gui, string? dang) => goc.TryGetValue(o, out var g) && VanTay(gui) == g && VanTay(dang) != g ? dang : gui;
                    request.TenCongViec = Giu("Tên công việc", request.TenCongViec, update.TenCongViec);
                    request.KetQuaCongViec = Giu("Kết quả công việc", request.KetQuaCongViec, update.KetQuaCongViec);
                    request.GhiChu = Giu("Ghi chú", request.GhiChu, update.GhiChu);
                    request.HuongDanSuDungNhanh = Giu("Hướng dẫn sử dụng nhanh", request.HuongDanSuDungNhanh, update.HuongDanSuDungNhanh);
                }

                _mapper.Map(request, update);
                update.LAT = oldLat;
                update.LON = oldLon;

                // 15/12/2026 P0-2: người khác vừa đổi ô mà lần lưu này sẽ đè lên → hỏi lại (chưa ghi gì); «Lưu đè» gửi GhiDe = true
                if (!request.GhiDe)
                {
                    var trung = OBiTrungSua(request.BanGoc, banDangCo, BanGocCongViec(update));
                    if (trung.Count > 0)
                        throw new Exception(DAU_TRUNG_SUA + JsonConvert.SerializeObject(new { O = trung, Nguoi = nguoiSuaTruoc, Luc = ngaySuaTruoc?.ToString("HH:mm dd/MM/yyyy") }));
                }

                // 15/12/2026 P0-1: CHỈ xoá dòng người dùng thật sự bấm xoá (XoaViecConIds). Dòng vắng trong danh sách gửi lên =
                // vừa được ghi từ nơi khác (ghi giờ nhanh, điện thoại…) → GIỮ. Trước đây bị xoá hẳn, không dấu vết.
                request.listCongViecChiTiet ??= new List<PostQuanLiCongViec_ChiTietRequest>();
                var ListChiTietConHienTai = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_CHITIET>().GetAll(x => x.CongViecId == update.Id && x.IsDeleted != true).ToList();
                var idXoa = new HashSet<Guid>((request.XoaViecConIds ?? "").Split(',', StringSplitOptions.RemoveEmptyEntries).Select(x => Guid.TryParse(x.Trim(), out var g) ? g : Guid.Empty).Where(x => x != Guid.Empty));
                var dongCanXoa = ListChiTietConHienTai.Where(x => idXoa.Contains(x.Id)).ToList();
                // Dòng cũ nơi khác vừa xoá (không còn trong CSDL) → không thêm lại thành dòng mới
                request.listCongViecChiTiet = request.listCongViecChiTiet.Where(x => x.Id == Guid.Empty || ListChiTietConHienTai.Any(y => y.Id == x.Id && !idXoa.Contains(y.Id))).ToList();
                // Dòng cũ không sửa trong popup → lấy số đang có trong CSDL, không ghi đè bằng số lúc mở popup
                foreach (var x in request.listCongViecChiTiet.Where(x => x.DaSua == false && x.Id != Guid.Empty))
                    x.SoGioCong = ListChiTietConHienTai.First(y => y.Id == x.Id).SoGioCong;
                var dongGiuLai = ListChiTietConHienTai.Where(x => !idXoa.Contains(x.Id) && !request.listCongViecChiTiet.Any(y => y.Id == x.Id)).ToList();

                if (request.IsDuyet == true)
                {
                    request.TrangThaiId = 6;
                    update.TrangThaiId = 6;
                    update.AssignTo = update.NguoiThucHienId;
                    if (update.NgayHoanThanh == null)
                    {
                        update.NgayHoanThanh = DateTime.Now;
                    }

                }
                if (request.TrangThaiId == 4 || request.TrangThaiId == 6)
                {
                    if (update.NgayHoanThanh == null)
                    {
                        update.NgayHoanThanh = DateTime.Now;
                    }
                }


                #region Kiểm tra một số quyền cập nhật dữ liệu nếu người đang đăng nhập là quản lý của người thực hiện công việc
                var currentUserName = _contextAccessor.HttpContext?.User?.Identity?.Name;
                var isCEO = LaCeoCV;

                var currentUser = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
                    .Find(x => x.UserName == currentUserName);

                var checkExecutorId = (nguoiThucHien != null && nguoiThucHien != Guid.Empty)
                    ? nguoiThucHien
                    : update.NguoiThucHienId;

                var nguoiThucHienUser = checkExecutorId.HasValue && checkExecutorId.Value != Guid.Empty
                    ? _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.Id == checkExecutorId.Value)
                    : null;

                if (isCEO || (currentUser != null && nguoiThucHienUser != null))
                {
                    #region isNguoiQuanLyNgoaiPhong Kiêm tra người quản lý ngoài phòng ban: isNguoiQuanLyNgoaiPhong :23-06-2026 hieuhh
                    var isNguoiQuanLyNgoaiPhong = false;
                    if (currentUser != null && checkExecutorId.HasValue && checkExecutorId.Value != Guid.Empty)
                    {
                        var NguoiQuanLyNgoaiPhong = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN_NGUOIQUANLY>()
                            .Find(x => x.TaiKhoanId == checkExecutorId.Value && x.NguoiQuanLyId == currentUser.Id);
                        if (NguoiQuanLyNgoaiPhong != null)
                        {
                            isNguoiQuanLyNgoaiPhong = true;
                        }
                    }
                    #endregion

                    // Tài khoản đang đăng nhập là quản lý của người thực hiện thì IsXacNhan = true
                    var isNguoiQuanLyTrucTiep = currentUser != null && nguoiThucHienUser?.NguoiQuanLyId == currentUser.Id;
                    if (isCEO || isNguoiQuanLyTrucTiep || isNguoiQuanLyNgoaiPhong || (currentUser != null && currentUser.Id != checkExecutorId && LaNguoiDuyetHoanThanh(update.Id)))
                    {
                        update.IsXacNhan = true;

                        // Chỉ tự trả AssignTo về NguoiThucHienId khi duyệt lần đầu (không chọn AssignTo riêng) hoặc AssignTo đang rỗng
                        var isFirstApprovalWithoutCustomAssign = !wasXacNhan
                            && (request.AssignTo == null || request.AssignTo == Guid.Empty || request.AssignTo == assign);

                        if (isFirstApprovalWithoutCustomAssign || update.AssignTo == null || update.AssignTo == Guid.Empty)
                        {
                            update.AssignTo = update.NguoiThucHienId;
                        }
                    }
                    else
                    {
                        ////Nếu người cập nhật công việc không phải là người quản lý thì không cho cập nhật trạng thái hoàn thành công việc
                        if (request.TrangThaiId == 6 && currentTrangThai != 6)
                        {
                            throw new Exception("Không có quyền chuyển trạng thái công việc sang \"Hoàn thành\"");
                        }

                        if (currentTrangThai == 6)
                        {
                            throw new Exception("Chỉ có trưởng phòng mới có thể cập nhật các công việc đã hoàn thành");
                        }

                        if (currentUser != null && currentUser.Id != assign)
                        {
                            throw new Exception("Chỉ có người Assign hiện tại mới có quyền cập nhật công việc này");
                        }
                    }
                }
                #endregion
                var isupdatengay = CheckIsLanhDaoCongViec(update.Id) || !update.IsXacNhan || update.TrangThaiId != 6;

                if (!isupdatengay)
                {
                    update.DuKienTuNgay = dknbd;
                    update.DuKienDenNgay = dknkt;
                    update.ThucTeTuNgay = ttnbd;
                    update.ThucTeDenNgay = ttnkt;
                }


                update.TienDo /= 100;
                if (update.NguoiThucHienId is not null && update.NguoiThucHienId != Guid.Empty && assign is null)
                {
                    update.TrangThaiId = update.TrangThaiId == 1 ? 2 : update.TrangThaiId;
                    update.AssignTo = update.NguoiThucHienId;
                }
                if (assign is not null && update.AssignTo != Guid.Empty && update.NguoiThucHienId is null)
                {
                    update.TrangThaiId = update.TrangThaiId == 1 ? 2 : update.TrangThaiId;
                    update.NguoiThucHienId = update.AssignTo;
                }
                // update lại số giờ thực tế và tổng thời gian để lưu vào database vì khi lưu chi tiết không làm thay đổi số giờ thực tế (kh bắt đc js) nên lưu cái cũ
                if (request.listCongViecChiTiet.Count() > 0 || request.listCongViecChiTiet.Count() == 0)
                {
                    request.SoGioThucTe = 0;
                    request.TongThoiGianThucHien = 0;
                    double sumtongthoigianloi = 0;
                    foreach (var item in request.listCongViecChiTiet)
                    {
                        request.SoGioThucTe += item.SoGioCong ?? 0;
                    }
                    request.SoGioThucTe += dongGiuLai.Sum(x => x.SoGioCong ?? 0);   // 15/12/2026: cộng cả dòng ghi từ nơi khác
                    var ids = request.listCongViecChiTiet
                            .Select(c => c.Id).Concat(dongGiuLai.Select(c => c.Id))
                            .ToList();
                    var allLoi = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI>()
                                .GetAll(x => ids.Contains(x.ChiTietCongViecId.Value) && x.IsDeleted != true)
                                .ToList();
                    var TongthoiGianloi = allLoi.Sum(x => x.SoGioFix.GetValueOrDefault());
                    request.TongThoiGianThucHien = request.SoGioThucTe + request.ThoiGianTest + TongthoiGianloi;
                    update.SoGioThucTe = request.SoGioThucTe;
                    update.TongThoiGianThucHien = request.TongThoiGianThucHien;

                }

                //if (request.DuKienTuNgay.HasValue)
                //{
                //    DateTime today = DateTime.Today;
                //    DateTime d2 = request.DuKienTuNgay.Value.Date;
                //    var cf = _unitOfWork.GetRepository<ENTITIES.DBContent.SYS_CONFIG>()
                //               .GetAll()
                //               .FirstOrDefault();
                //    var songaytoida = cf?.NgayNhapViecToiDa ?? 2;
                //    if (d2 < today.AddDays(-songaytoida))
                //    {
                //        update.DuKienTuNgay = update.DuKienTuNgay;
                //    }
                //    else
                //    {


                //    }

                //}
                update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                update.NgaySua = DateTime.Now;


                if (assignHienTai != update.AssignTo)
                {
                    update.SenderId = Guid.Parse(_contextAccessor.HttpContext.User.Claims.FirstOrDefault(x => x.Type == "name").Value);
                }

                if (request.LoaiCongViecId != Guid.Empty && request.LoaiCongViecId.HasValue)
                {
                    var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOAICONGVIEC>().Find(x => x.CongViecId == request.Id);
                    if (delete != null && delete.LoaiCongViecId != request.LoaiCongViecId)
                    {

                        _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOAICONGVIEC>().Delete(delete);
                        DUAN_QUANLYCONGVIEC_LOAICONGVIEC accLoaicv = new DUAN_QUANLYCONGVIEC_LOAICONGVIEC()
                        {
                            Id = Guid.NewGuid(),
                            CongViecId = request.Id,
                            LoaiCongViecId = request.LoaiCongViecId.Value

                        };
                        _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOAICONGVIEC>().Add(accLoaicv);
                    }
                    else if (delete == null)
                    {
                        DUAN_QUANLYCONGVIEC_LOAICONGVIEC accLoaicv = new DUAN_QUANLYCONGVIEC_LOAICONGVIEC()
                        {
                            Id = Guid.NewGuid(),
                            CongViecId = request.Id,
                            LoaiCongViecId = request.LoaiCongViecId.Value

                        };
                        _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOAICONGVIEC>().Add(accLoaicv);
                    }

                }


                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Update(update);

                #region Thêm tài liệu đính kèm
                var dinhKemIds = System.Text.Json.JsonSerializer.Deserialize<List<Guid>>(request.TepDinhKemIDs);
                var ListDinhKemCanXoa = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_TEPDINHKEM>().GetAll(x => x.LienKetId == update.Id
                    && !dinhKemIds.Any(y => y == x.Id)).ToList();
                foreach (var attachment in ListDinhKemCanXoa)
                {
                    string fileDelete = Path.Combine(_webHostEnvironment.WebRootPath, attachment.Url);
                    if (System.IO.File.Exists(fileDelete))
                        MODELS.COMMON.TepThungRac.Giu(fileDelete);   // 06/12/2026: vào thùng rác (phục hồi được) thay vì xoá hẳn
                }
                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_TEPDINHKEM>().DeleteRange(ListDinhKemCanXoa);

                List<MODELTepDinhKem> lstAttachment = new();
                lstAttachment = MODELS.COMMON.CommonFunc.UploadData(update.Id, _webHostEnvironment.WebRootPath, "QUANLYCONGVIEC", request.FolderUpload);
                foreach (var attachment in lstAttachment)
                {
                    ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_TEPDINHKEM tepDinhKem = new()
                    {
                        Id = attachment.Id,
                        LienKetId = update.Id,
                        TenFile = attachment.TenFile,
                        TenMoRong = attachment.TenMoRong,
                        DoLon = attachment.DoLon.Value,
                        Url = attachment.Url
                    };
                    _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_TEPDINHKEM>().Add(tepDinhKem);
                }
                #endregion
                HashSet<string> listAssignName = new HashSet<string>();

                #region CODE FIX LẠI 10/02/2025 
                // 15/12/2026 P0-1: xoá đúng dòng người dùng đã xoá, giữ bản sao phục hồi được + ghi lịch sử
                if (dongCanXoa.Count > 0)
                {
                    GiuBanSaoViecCon(update.Id, dongCanXoa, userName);
                    _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_CHITIET>().DeleteRange(dongCanXoa);
                    foreach (var x in dongCanXoa)
                        _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LICHSU>().Add(new ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LICHSU
                        {
                            Id = Guid.NewGuid(), CongViecId = update.Id, TrangThaiCu = currentTrangThai, TrangThaiMoi = update.TrangThaiId,
                            NguoiThucHienId = update.NguoiThucHienId, NguoiKiemTraId = update.NguoiKiemTraId,
                            NoiDung = $"[XOACHITIET] Xoá việc con «{x.TenCongViecCon}» ({(x.SoGioCong ?? 0):0.##} giờ, {x.NgayHoanThanh:dd/MM/yyyy}) bởi {userName}.",
                            CreatedBy = currentUser?.Id, CreatedDate = DateTime.Now
                        });
                }
                if (request.listCongViecChiTiet.Count() > 0)
                {
                    if (request.listCongViecChiTiet.Any(x => (string.IsNullOrEmpty(x.LyDoOT) || string.IsNullOrEmpty(x.LyDoOT)) && x.IsOT))
                    {
                        throw new Exception("Lý do OT không được rỗng khi chọn OT");
                    }

                    KiemTranGioDong(request.listCongViecChiTiet, ListChiTietConHienTai);   // 13/12/2026 P0-E: trần 16 giờ / dòng
                    foreach (var x in request.listCongViecChiTiet.Where(x => x.Id == Guid.Empty && (x.TrangThaiId ?? 0) == 0))   // 15/12/2026 P0-6: tên / ngày / giờ đã kiểm ở validator
                        throw new Exception("Dòng «" + x.TenCongViecCon + "» chưa chọn trạng thái.");
                    foreach (var item in request.listCongViecChiTiet)
                    {
                        var datachild_update = ListChiTietConHienTai.Find(x => x.Id == item.Id && x.IsDeleted != true);
                        if (datachild_update != null && item.DaSua == false) continue;   // 15/12/2026: không sửa trong popup → giữ nguyên
                        if (datachild_update != null)
                        {
                            datachild_update.TenCongViecCon = item.TenCongViecCon;


                            if (item.NgayHoanThanh.HasValue)
                            {
                                DateTime actualFinish = item.NgayHoanThanh.Value;
                                DateTime defaultDate = update.DuKienTuNgay ?? DateTime.Now;

                                if (update.DuKienTuNgay.HasValue && actualFinish < update.DuKienTuNgay.Value)
                                {
                                    // ❌ Ngày hoàn thành nhỏ hơn ngày dự kiến → ép về ngày dự kiến
                                    datachild_update.NgayHoanThanh = update.DuKienTuNgay.Value;
                                }
                                else
                                {
                                    // ✅ Giữ nguyên ngày hoàn thành
                                    datachild_update.NgayHoanThanh = actualFinish;
                                }
                            }
                            else
                            {
                                // Không có ngày hoàn thành → dùng ngày dự kiến hoặc hôm nay
                                datachild_update.NgayHoanThanh = update.DuKienTuNgay ?? DateTime.Now;
                            }


                            datachild_update.SoGioCong = item.SoGioCong;
                            datachild_update.TrangThaiId = item.TrangThaiId.HasValue ? Convert.ToInt32(item.TrangThaiId.Value) : 1;
                            datachild_update.IsOT = item.IsOT;
                            datachild_update.LyDoOT = item.LyDoOT;
                            datachild_update.NguoiTao = update.NguoiTao;
                            datachild_update.NguoiSua = update.NguoiSua;
                            //datachild_update.TrangThaiId = 3;
                            datachild_update.Weight = item.Weight;
                            datachild_update.ReturnCount = item.ReturnCount;
                            datachild_update.BlockedFlag = item.BlockedFlag;
                            datachild_update.Priority = item.Priority;   // 15/12/2026 P0-3: trước đây bỏ sót



                            _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_CHITIET>().Update(datachild_update);
                        }
                        else
                        {
                            //add task nhỏ
                            var data_add_subTask = new DUAN_QUANLYCONGVIEC_CHITIET();
                            data_add_subTask.Id = Guid.NewGuid();
                            data_add_subTask.TenCongViecCon = item.TenCongViecCon;
                            data_add_subTask.SoGioCong = item.SoGioCong;
                            data_add_subTask.TrangThaiId = Convert.ToInt32(item.TrangThaiId);
                            data_add_subTask.NgayHoanThanh = item.NgayHoanThanh.Value.Date.ToLocalTime();
                            data_add_subTask.IsOT = item.IsOT;
                            data_add_subTask.LyDoOT = item.LyDoOT;
                            // 15/12/2026 P0-3: lưu đúng Độ khó / Ưu tiên / Trả về / Dừng đã chọn (trước đây lấy mặc định CSDL: ưu tiên «Thấp»)
                            data_add_subTask.Weight = item.Weight ?? 1;
                            data_add_subTask.Priority = item.Priority ?? 2;
                            data_add_subTask.ReturnCount = item.ReturnCount ?? 0;
                            data_add_subTask.BlockedFlag = item.BlockedFlag ?? false;
                            data_add_subTask.LAT = item.LAT.HasValue ? Math.Round(item.LAT.Value, 8) : null;
                            data_add_subTask.LON = item.LON.HasValue ? Math.Round(item.LON.Value, 8) : null;
                            //data_add_subTask.TrangThaiId = 3;
                            data_add_subTask.NgayTao = DateTime.Now;
                            data_add_subTask.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                            data_add_subTask.CongViecId = Guid.Parse(update.Id.ToString());
                            _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_CHITIET>().Add(data_add_subTask);
                        }
                    }
                }
                #endregion

                var thongBao = new ENTITIES.DBContent.HETHONG_THONGBAO();
                thongBao.Id = Guid.NewGuid();
                thongBao.TieuDe = "Có một công việc mới cần thực hiện";
                thongBao.NoiDung = request.GhiChu;
                thongBao.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                thongBao.NgayTao = DateTime.Now;
                thongBao.Type = 1;
                thongBao.IsActived = true;
                _unitOfWork.GetRepository<HETHONG_THONGBAO>().Add(thongBao);
                response.Data = _mapper.Map<MODELQuanLyCongViec>(update);
                if (nguoiThucHien is not null && assign is not null && update.AssignTo.HasValue && assign != update.AssignTo)
                {
                    var AssignTo = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.Id == update.AssignTo.Value);
                    if (AssignTo != null)
                    {
                        response.Data.AssignName = AssignTo.UserName;
                        var LichSuCongViecRequets = new DUAN_LICHSUGIAOVIEC
                        {
                            Id = Guid.NewGuid(),
                            CongViecId = request.Id,
                            TrangThaiId = update.TrangThaiId,
                            NguoiDangThucHien = assign,
                            NgayBatDau = DateTime.Now,
                            NguoiTao = _contextAccessor.HttpContext.User.Identity.Name,
                            NgayTao = DateTime.Now,
                            NguoiSua = _contextAccessor.HttpContext.User.Identity.Name,
                            NgaySua = DateTime.Now
                        };
                        _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_LICHSUGIAOVIEC>().Add(LichSuCongViecRequets);

                        var thongBao_NguoiDung = new ENTITIES.DBContent.THONGBAO_NGUOIDUNG();
                        thongBao_NguoiDung.Id = Guid.NewGuid();
                        thongBao_NguoiDung.TaiKhoanId = AssignTo.Id;
                        thongBao_NguoiDung.ThongBaoId = thongBao.Id;
                        thongBao_NguoiDung.Delivered_At = DateTime.Now;
                        thongBao_NguoiDung.Is_Read = false;
                        _unitOfWork.GetRepository<THONGBAO_NGUOIDUNG>().Add(thongBao_NguoiDung);
                        listAssignName.Add(AssignTo.UserName);
                        NhacGiaoViec(update, AssignTo.Id);   // 03/12/2026: lời nhắc «việc chuyển đến bạn» có mô tả + mở thẳng xử lý
                    }
                }

                // Nội dung yêu cầu
                if (request.YeuCauId != null && request.YeuCauId != Guid.Empty)
                {
                    var yeuCau = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_NOIDUNGYEUCAU>().Find(x => x.Id == request.YeuCauId);
                    if (yeuCau != null)
                    {
                        switch (update.TrangThaiId)
                        {
                            case 1: // Chưa phân công
                                yeuCau.TinhTrangId = null;
                                break;
                            case 2: // Đã phân công
                            case 3: // Đang thực hiện
                                yeuCau.TinhTrangId = 5; // Đang xử lý
                                break;
                            case 4: // Đang chờ duyệt/test
                                yeuCau.TinhTrangId = 2; // Đang kiểm tra
                                break;
                            case 5: // Lỗi
                                yeuCau.TinhTrangId = 8; // Đang kiểm tra
                                break;
                            case 6: // Hoàn thành
                                yeuCau.TinhTrangId = 3; // 
                                break;
                        }

                        yeuCau.NguoiXuLyId = update.NguoiThucHienId;
                        yeuCau.NgayXuLy = request.listCongViecChiTiet.OrderByDescending(x => x.NgayHoanThanh).FirstOrDefault()?.NgayHoanThanh;
                        yeuCau.NgaySua = DateTime.Now;
                        yeuCau.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_NOIDUNGYEUCAU>().Update(yeuCau);
                    }
                }

                GhiLichSuXacNhanTrangThai(update, currentTrangThai, wasXacNhan, "Cập nhật"); // lịch sử xác nhận/trạng thái

                _unitOfWork.Commit();
                response.Data.LoaiCongViecId = request.LoaiCongViecId;
                response.Data.listAssignName = listAssignName;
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
    #region UpdateKeHoach
    public BaseResponse<MODELQuanLyCongViec> UpdateKeHoach(PostQuanLyCongViecRequest request)
    {
        var response = new BaseResponse<MODELQuanLyCongViec>();
        try
        {
            var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Find(x => x.Id == request.Id);

            if (update is not null)
            {
                var nguoiThucHien = update.NguoiThucHienId;
                var nguoiKiemTra = update.NguoiKiemTraId;

                var userName = _contextAccessor.HttpContext.User.Identity.Name;
                SqlParameter checkUpdate = new SqlParameter()
                {
                    ParameterName = "@oCheckUpdate",
                    SqlDbType = System.Data.SqlDbType.Bit,
                    Direction = System.Data.ParameterDirection.Output
                };
                var parameters = new[]
                {
                    new SqlParameter("@congViecId", update.Id),
                    new SqlParameter("@TrangThaiId", update.TrangThaiId),
                    new SqlParameter("@iUserName", userName),
                    checkUpdate
                };
                _unitOfWork.GetRepository<object>().ExcuteStoredProcedure("sp_CHECKUPDATETRANGTHAIDUYET", parameters);
                bool checkKq = bool.Parse(checkUpdate.Value.ToString());
                if (checkKq == false)
                {
                    throw new Exception("Không thể cập nhật trạng thái công việc");
                }

                int currentTrangThai = update.TrangThaiId;
                var oldLat = update.LAT;
                var oldLon = update.LON;
                _mapper.Map(request, update);
                update.LAT = oldLat;
                update.LON = oldLon;

                #region Kiểm tra một số quyền cập nhật dữ liệu nếu người đang đăng nhập là quản lý của người thực hiện công việc
                var currentUser = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
                    .Find(x => x.UserName == _contextAccessor.HttpContext.User.Identity.Name);
                var nguoiThucHienUser = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
                    .Find(x => x.Id == update.NguoiThucHienId && update.NguoiThucHienId != null);
                if ((currentUser != null && nguoiThucHienUser != null) || LaCeoCV)
                {
                    // Tài khoản đang đăng nhập là quản lý của người thực hiện thì IsXacNhan = true
                    // 04/12/2026: ceo lưu việc CHƯA có người thực hiện (gỡ người ở thanh Phân công nhanh) → trước đây nguoiThucHienUser null gây lỗi; ceo xét trước, kết quả như cũ
                    if (LaCeoCV || (nguoiThucHienUser != null && currentUser != null && nguoiThucHienUser.NguoiQuanLyId == currentUser.Id))
                    {
                        update.IsXacNhan = true;
                    }
                    else
                    {
                        ////Nếu người cập nhật công việc không phải là người quản lý thì không cho cập nhật trạng thái hoàn thành công việc
                        if (request.TrangThaiId == 6 && currentTrangThai != 6)
                        {
                            throw new Exception("Không có quyền chuyển trạng thái công việc sang \"Hoàn thành\"");
                        }

                        if (currentTrangThai == 6)
                        {
                            throw new Exception("Chỉ có trưởng phòng mới có thể cập nhật các công việc đã hoàn thành");
                        }


                    }
                }
                #endregion




                update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;

                update.NgaySua = DateTime.Now;
                update.NguoiThucHienId = request.NguoiThucHienId;
                update.ThucTeTuNgay = request.ThucTeTuNgay;
                update.ThucTeDenNgay = request.ThucTeDenNgay;
                update.TenCongViec = request.TenCongViec;

                update.CongViecGiaiDoanId = request.CongViecGiaiDoanId;
                update.IsKeHoach = 1;
                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Update(update);

                response.Data = _mapper.Map<MODELQuanLyCongViec>(update);

                _unitOfWork.Commit();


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



    #region XacNhanNhanh
    public BaseResponse<string> XacNhanNhanh(GetByIdRequest request)
    {
        var response = new BaseResponse<string>();
        try
        {
            var cv = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Find(x => x.Id == request.Id);
            if (cv is not null && cv.NguoiThucHienId != null)
            {
                var userName = _contextAccessor.HttpContext.User.Identity.Name;
                var me = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == userName);
                if (me == null)
                {
                    throw new Exception("Không tồn tại dữ liệu");
                }
                var isupdate = CheckIsLanhDaoCongViec(cv.Id);
                if (isupdate)
                {
                    var trangThaiCuXN = cv.TrangThaiId;      // lịch sử xác nhận/trạng thái
                    var daXacNhanTruocXN = cv.IsXacNhan;

                    cv.IsXacNhan = true;
                    if (!cv.NguoiKiemTraId.HasValue)
                    {
                        cv.NguoiKiemTraId = me.Id;
                    }
                    cv.NguoiSua = me.UserName;
                    cv.NgaySua = DateTime.Now;
                    cv.TrangThaiId = 2;
                    _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Update(cv);
                    GhiLichSuXacNhanTrangThai(cv, trangThaiCuXN, daXacNhanTruocXN, "Xác nhận nhanh");
                    _unitOfWork.Commit();
                }
                else
                {
                    // [03/12/2026] trước đây không có quyền vẫn trả về Id → giao diện tưởng đã xác nhận
                    throw new Exception("Bạn không có quyền xác nhận công việc này (chỉ người giao / lãnh đạo công việc).");
                }
            }
            else
            {
                throw new Exception("Không tìm thấy dữ liệu");
            }

            response.Data = request.Id.ToString();
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    #endregion
    //DELETE
    public BaseResponse<string> Delete(DeleteRequest request)
    {
        var response = new BaseResponse<string>();
        try
        {
            var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Find(x => x.Id == request.Id);
            if (delete is not null)
            {
                delete.IsDeleted = true;
                delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                delete.NgayXoa = DateTime.Now;

                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Update(delete);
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
                var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Find(x => x.Id == id);
                if (delete is not null)
                {
                    delete.IsDeleted = true;
                    delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                    delete.NgayXoa = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Update(delete);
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

    public BaseResponse<List<MODELCombobox>> GetAllComboBox(PostQuanLyCongViecGetAllRequest request)
    {
        var response = new BaseResponse<List<MODELCombobox>>();
        var data = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>()
            .GetAll(x => x.DuAnId == request.DuAnId && !x.IsDeleted)
            .ToList();
        response.Data = data.Select(x => new MODELCombobox
        {
            Text = x.TenCongViec,
            Value = x.Id.ToString()
        }).OrderBy(x => x.Text).ToList();
        return response;
    }

    public BaseResponse<List<MODELCombobox>> GetComboBoxTrangThai(GetAllRequest request)
    {
        var response = new BaseResponse<List<MODELCombobox>>();
        var data = _unitOfWork.GetRepository<ENTITIES.DBContent.SYS_TRANGTHAICONGVIEC>()
            .GetAll()
            .ToList();
        response.Data = data.Select(x => new MODELCombobox
        {
            Text = x.TenGoi,
            Value = x.Id.ToString(),
        }).OrderBy(x => x.Value).ToList();

        return response;
    }
    public BaseResponse<List<MODELCombobox>> GetComboBoxTrangThaiForUserName(GetAllRequest request)
    {
        var response = new BaseResponse<List<MODELCombobox>>();

        var userName = _contextAccessor.HttpContext.User.Identity.Name;

        var parameters = new[]
        {
            new SqlParameter("@iUsername",userName)
        };
        var data = _unitOfWork.GetRepository<SYS_TRANGTHAICONGVIEC>().ExcuteStoredProcedure("sp_GETALLTRANGTHAIBYUSERNAM_GETCOMBOX", parameters).ToList();
        response.Data = data.Select(x => new MODELCombobox
        {
            Text = x.TenGoi,
            Value = x.Id.ToString(),
        }).OrderBy(x => x.Value).ToList();
        return response;
    }

    public BaseResponse<List<MODELTongSoCongViec>> GetTongSoCongViec(PostTongSoCongViecRequest request)
    {
        var response = new BaseResponse<List<MODELTongSoCongViec>>();
        try
        {
            var parameter = new[]
            {
                new SqlParameter("@iTaiKhoanId", request.taiKhoanId)
            };
            var result = _unitOfWork.GetRepository<MODELTongSoCongViec>().ExcuteStoredProcedure("sp_DUAN_CONGVIEC_THEOTAIKHOAN", parameter).ToList();
            response.Data = result;
        }
        catch (Exception e)
        {
            response.Error = true;
            response.Message = e.Message;
        }

        return response;
    }

    public BaseResponse<MODELTongSoGioCong> GetTongSoGioCongTrongCongViec(PostTongSoCongViecRequest request)
    {
        var response = new BaseResponse<MODELTongSoGioCong>();
        try
        {
            var parameter = new[]
            {
                new SqlParameter("@iTaiKhoanId", request.taiKhoanId)
            };
            var result = _unitOfWork.GetRepository<MODELTongSoGioCong>().ExcuteStoredProcedure("sp_DUAN_TONGSOGIOCONG_THEOTAIKHOAN", parameter);
            var data = new MODELTongSoGioCong();
            foreach (var iten in result)
            {
                data = iten;
            }
            response.Data = data;
        }
        catch (Exception e)
        {
            response.Error = true;
            response.Message = e.Message;
        }

        return response;
    }
    private List<PostQuanLiCongViec_ChiTietRequest> GetListCongViecChiTiet(Guid Id)
    {
        var result = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_CHITIET>().GetAll(x => x.CongViecId == Id && x.IsDeleted != true).Select(x => new   // 15/12/2026: dòng đã xoá ở «Việc của tôi» không hiện lại
        {
            Id = x.Id,
            TenCongViecCon = x.TenCongViecCon,
            SoGioCong = x.SoGioCong,
            NgayHoanThanh = x.NgayHoanThanh,
            TrangThaiId = x.TrangThaiId,
            IsOT = x.IsOT,
            LyDoOT = x.LyDoOT,
            Weight = x.Weight ?? 1.0,
            Priority = x.Priority ?? 2,
            ReturnCount = x.ReturnCount ?? 0,
            BlockedFlag = x.BlockedFlag ?? false,
            LAT = x.LAT,
            LON = x.LON

        }).OrderByDescending(x => x.NgayHoanThanh).ToList();
        List<PostQuanLiCongViec_ChiTietRequest> list = new List<PostQuanLiCongViec_ChiTietRequest>();
        foreach (var item in result)
        {
            var ctcv = new PostQuanLiCongViec_ChiTietRequest();
            ctcv.Id = item.Id;
            ctcv.TenCongViecCon = item.TenCongViecCon;
            ctcv.NgayHoanThanh = item.NgayHoanThanh;
            ctcv.SoGioCong = item.SoGioCong;
            ctcv.TrangThaiId = item.TrangThaiId;
            ctcv.IsOT = item.IsOT;
            ctcv.LyDoOT = item.LyDoOT;
            ctcv.Weight = item.Weight;
            ctcv.Priority = item.Priority;
            ctcv.ReturnCount = item.ReturnCount;
            ctcv.BlockedFlag = item.BlockedFlag;
            ctcv.LAT = item.LAT;
            ctcv.LON = item.LON;
            list.Add(ctcv);
        }
        return list;
    }
    //private List<PostQuanLyChiTietCongViecLoiRequest> GetListChiTietCongViecLoi(Guid Id)
    //{
    //    var result = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI>().GetAll(x => x.CongViecId == Id)
    //        .Select(x => new { NgayFix = x.NgayFix, SoGioFix = x.SoGioFix , TrangThaiId = x.TrangThaiId  }).ToList();
    //    List<PostQuanLyChiTietCongViecLoiRequest> list = new List<PostQuanLyChiTietCongViecLoiRequest>();
    //    foreach (var item in result)
    //    {
    //        var ctcvl = new PostQuanLyChiTietCongViecLoiRequest();
    //        ctcvl.SoGioFix = item.SoGioFix;
    //        ctcvl.NgayFix = item.NgayFix;
    //        ctcvl.TrangThaiId = item.TrangThaiId;
    //        list.Add(ctcvl);
    //    }
    //    return list;
    //}
    private List<MODELTepDinhKem> GetListTepDinhKem(Guid Id)
    {
        var result = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_TEPDINHKEM>().GetAll(x => x.LienKetId == Id).ToList();
        var mappedResult = _mapper.Map<List<MODELTepDinhKem>>(result);
        mappedResult.ForEach(x =>
        {
            x.TenTapTinFull = x.TenFile + x.TenMoRong;
        });
        return mappedResult;
    }
    //private List<PostSubTaskRequests> GetListSubTask(Guid Id)
    //{
    //    var result = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().GetAll(x => x.ParentId == Id).Select(x => new
    //    {
    //        TenCongViec = x.TenCongViec,
    //        AssignTo = x.AssignTo,
    //        TrangThaiId = x.TrangThaiId,
    //        DuKienTuNgay = x.DuKienTuNgay,
    //        DuKienDenNgay = x.DuKienDenNgay,
    //        GhiChu = x.GhiChu
    //    }).ToList();
    //    List<PostSubTaskRequests> list = new List<PostSubTaskRequests>();
    //    foreach(var item in result) 
    //    {
    //        var subTask = new PostSubTaskRequests();
    //        subTask.TenCongViec = item.TenCongViec;
    //        subTask.NgayBatDau = item.DuKienTuNgay;
    //        subTask.NgayHetHan = item.DuKienDenNgay;
    //        subTask.AssignToId = item.AssignTo;
    //        subTask.TrangThaiId = item.TrangThaiId;
    //        list.Add(subTask);
    //    }
    //    return list;
    //}

    public BaseResponse<List<MODELCombobox>> GetAllComboBoxWithDuAn(PostQuanLyCongViecGetAllRequest request)
    {
        var response = new BaseResponse<List<MODELCombobox>>();
        var data = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>()
            .GetAll(x => x.DuAnId == request.DuAnId && !x.IsDeleted)
            .ToList();
        response.Data = data.Select(x => new MODELCombobox
        {
            Text = x.TenCongViec,
            Value = x.Id.ToString()
        }).OrderBy(x => x.Text).ToList();
        return response;
    }
    public BaseResponse<List<MODELCombobox>> GetAllForComboboxChiTietCongViec(GetByIdRequest request)
    {
        BaseResponse<List<MODELCombobox>> response = new();
        var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_CHITIET>()
            .GetAll(x => x.IsDeleted != true && x.CongViecId == request.Id).ToList();
        response.Data = data.Select(x => new MODELCombobox
        {
            Text = x.TenCongViecCon,
            Value = x.Id.ToString(),
        }).OrderBy(x => x.Text).ToList();

        return response;
    }

    public BaseResponse<List<MODELCombobox>> GetDanhSachChuDauTuDuAnGiaiDoan()
    {
        BaseResponse<List<MODELCombobox>> response = new();

        var duAnList = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>()
            .GetAll(x => x.IsDeleted != true).ToList();


        var giaiDoanList = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_GIAIDOANDUAN>()
            .GetAll(x => x.IsDeleted != true).ToList();
        var congViecList = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>()
            .GetAll(x => x.IsDeleted != true).ToList();

        var result = duAnList
            .GroupBy(da => da.ChuDauTu)
            .Select(gChuDauTu => new
            {
                text = gChuDauTu.Key,
                level = "ChuDauTu",
                expanded = true,
                items = gChuDauTu.Select(da => new
                {
                    text = da.TenDuAn,
                    id = da.Id,
                    level = "DuAn",
                    parentChuDauTu = gChuDauTu.Key,
                    items = giaiDoanList
                        .Join(congViecList.Where(c => c.DuAnId == da.Id),
                              gd => gd.Id,
                              cv => cv.GiaiDoanId,
                              (gd, cv) => new { gd, cv })
                        .GroupBy(x => x.gd.Id)
                        .Select(g => new
                        {
                            text = g.First().gd.TenGoi
                                 + $" ({g.Min(x => x.cv.DuKienTuNgay):dd/MM/yyyy} - {g.Max(x => x.cv.DuKienDenNgay):dd/MM/yyyy})",
                            id = g.Key,
                            level = "GiaiDoan",
                            parentDuAnId = da.Id,
                            parentChuDauTu = gChuDauTu.Key
                        }).ToList()
                }).ToList()
            }).ToList();

        return response;
    }


    public BaseResponse<List<MODELCombobox>> GetComboBoxTrangThaiFromDate(GetListQuanLyCongViecRequest request)
    {
        BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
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
                  new SqlParameter("@iUserName", userName),
                new SqlParameter("@iTuNgay",
                    request.TuNgay.HasValue ? request.TuNgay : DBNull.Value),
                  new SqlParameter("@iNguoiThucHienId",
                    request.NguoiThucHienId.HasValue ? request.NguoiThucHienId : DBNull.Value),
                new SqlParameter("@iDenNgay",
                    request.DenNgay.HasValue ? request.DenNgay : DBNull.Value),

            };

            var result = _unitOfWork.GetRepository<MODELCombobox>()
                .ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_GetListPaging_TrangThai_FromDate", parameters)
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
    #region dashboard hieuhh

    // ===== Helpers =====
    private static DateTime StartOfDay(DateTime dt) => dt.Date;
    private static DateTime EndOfDay(DateTime dt) => dt.Date.AddDays(1).AddTicks(-1);

    private static decimal QualityFactor(int returnCount) => returnCount switch
    {
        <= 0 => 1.0m,
        1 => 0.7m,
        _ => 0.5m
    };

    private static decimal OnTimeFactor(DateTime? due, DateTime? done)
    {
        if (due == null || done == null) return 1.0m;
        var lateDays = (done.Value.Date - due.Value.Date).Days;
        if (lateDays <= 0) return 1.0m;
        if (lateDays <= 2) return 0.8m;
        return 0.6m;
    }
    public BaseResponse<GetThongKeSoGioCongRequest> GetThongKeSoGioCongRequestDefault(GetByIdRequest param)
    {
        var response = new BaseResponse<GetThongKeSoGioCongRequest>();

        try
        {
            GetThongKeSoGioCongRequest result = new GetThongKeSoGioCongRequest();
            var userName = _contextAccessor.HttpContext?.User?.Identity?.Name;
            if (string.IsNullOrWhiteSpace(userName)) throw new Exception("Chưa đăng nhập.");

            var me = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == userName);
            if (me == null) throw new Exception("Không tồn tại dữ liệu tài khoản.");

            result.userId = param?.Id ?? me.Id;
            result.PhongBanId = me.PhongBanId.HasValue ? me.PhongBanId.Value : Guid.Empty;

            var listcapduoi = _unitOfWork.GetRepository<TAIKHOAN>().GetAll(x => x.NguoiQuanLyId == me.Id
            && x.IsDeleted == false && x.IsActived == true).ToList()
                .Select(m => m.Id).ToList();
            if (LaCeoCV)
            {
                listcapduoi = _unitOfWork.GetRepository<TAIKHOAN>().GetAll(x => x.IsDeleted == false && x.IsActived == true).ToList()
                .Select(m => m.Id).ToList();
            }
            result.IsManager = (LaCeoCV) || listcapduoi.Count > 0;
            result.teamUserIds = listcapduoi;

            response.Data = result;

            response.Error = false;
            response.Message = "OK";
            return response;
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
            response.Data = default!;
            return response;
        }
    }

    public BaseResponse<GetListPagingResponse> GetDanhSachCapDuoiDashboard(GetListPagingRequest request)
    {

        BaseResponse<GetListPagingResponse> response = new BaseResponse<GetListPagingResponse>();

        try
        {
            // ===== 1. Lấy user hiện tại =====
            var userName = _contextAccessor.HttpContext?.User?.Identity?.Name;
            if (string.IsNullOrWhiteSpace(userName))
                throw new Exception("Chưa đăng nhập.");

            var me = _unitOfWork.GetRepository<TAIKHOAN>()
                                .Find(x => x.UserName == userName);

            if (me == null)
                throw new Exception("Không tồn tại dữ liệu tài khoản.");

            // ===== 2. Chuẩn hoá khoảng ngày =====
            var now = DateTime.Now;

            var from = request?.TuNgay ?? now.Date.AddDays(-13);
            var to = request?.DenNgay ?? now.Date.AddDays(1).AddTicks(-1);

            if (from > to)
            {
                var tmp = from;
                from = to;
                to = tmp;
            }
            SqlParameter iTotalRow = new()
            {
                ParameterName = "@oTotalRow",
                SqlDbType = System.Data.SqlDbType.BigInt,
                Direction = System.Data.ParameterDirection.Output
            };
            // ===== 3. Build tham số cho SP =====
            var parameters = new[]
            {
        new SqlParameter("@iUserNameId",request.TaiKhoanDangNhapId?? me.Id),

        new SqlParameter("@iTuNgay",
            (object?)from ?? DBNull.Value),

        new SqlParameter("@iDenNgay",
            (object?)to ?? DBNull.Value),

                new SqlParameter("@iPageIndex", request.PageIndex),
                new SqlParameter("@iRowsPerPage", request.RowPerPage),
                iTotalRow
    };


            // ===== 4. Gọi SP =====
            var result = _unitOfWork
                .GetRepository<TeamRankingRowDto>()
                .ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_ThongKe_CongViec_Dashboard", parameters)
                .ToList();

            GetListPagingResponse resposeData = new GetListPagingResponse();
            resposeData.PageIndex = request.PageIndex;
            resposeData.Data = result;
            response.Data = resposeData;
            response.Error = false;
            response.Message = "OK";
            return response;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
            response.Data = default!;
            return response;
        }
    }
    public List<MODELQuanLyCongViecPhanViec> GetTasksForThongKe(GetThongKeSoGioCongRequest param)
    {
        // ===== 1. Lấy user hiện tại =====
        var userName = _contextAccessor.HttpContext?.User?.Identity?.Name;
        if (string.IsNullOrWhiteSpace(userName))
            throw new Exception("Chưa đăng nhập.");

        var me = _unitOfWork.GetRepository<TAIKHOAN>()
                            .Find(x => x.UserName == userName);

        if (me == null)
            throw new Exception("Không tồn tại dữ liệu tài khoản.");

        // ===== 2. Chuẩn hoá khoảng ngày =====
        var now = param?.now == default ? DateTime.Now : param.now;

        var from = param?.TuNgay ?? now.Date.AddDays(-13);        // default 14 ngày
        var to = param?.DenNgay ?? now.Date.AddDays(1).AddTicks(-1);

        if (from > to)
        {
            var tmp = from;
            from = to;
            to = tmp;
        }

        // ===== 3. Build tham số cho SP =====
        var parameters = new[]
        {
        new SqlParameter("@iUserNameId", me.Id),

        new SqlParameter("@iTuNgay",
            (object?)from ?? DBNull.Value),

        new SqlParameter("@iDenNgay",
            (object?)to ?? DBNull.Value),

        new SqlParameter("@iNguoiThucHienId",
            (object?)param?.userId ?? DBNull.Value)
    };

        // ===== 4. Gọi SP =====
        var tasks = _unitOfWork
            .GetRepository<MODELQuanLyCongViecPhanViec>()
            .ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_ThongKe_CongViec", parameters)
            .ToList();

        return tasks;
    }

    // ================== EMPLOYEE ==================
    public BaseResponse<EmployeeDashboardSummaryDto> GetEmployeeSummary(GetThongKeSoGioCongRequest param)
    {
        var response = new BaseResponse<EmployeeDashboardSummaryDto>();

        try
        {
            // ====== VALIDATE & NORMALIZE INPUT ======
            if (param == null) throw new Exception("Request rỗng.");

            var now = param.now == default ? DateTime.Now : param.now;

            // Range done: ưu tiên TuNgay/DenNgay; nếu null thì default 14 ngày (tuỳ anh)
            var from = param.TuNgay ?? now.Date.AddDays(-13);
            var to = param.DenNgay ?? now.Date.AddDays(1).AddTicks(-1);

            // đảm bảo from <= to
            if (from > to)
            {
                var tmp = from;
                from = to;
                to = tmp;
            }

            var todayStart = StartOfDay(now);
            var todayEnd = EndOfDay(now);
            var due24h = now.AddHours(24);

            // ====== AUTH USER (nếu cần) ======
            var userName = _contextAccessor.HttpContext?.User?.Identity?.Name;
            if (string.IsNullOrWhiteSpace(userName)) throw new Exception("Chưa đăng nhập.");

            var me = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == userName);
            if (me == null) throw new Exception("Không tồn tại dữ liệu tài khoản.");

            // ====== BUILD SP PARAMS ======
            // NOTE: nếu SP nhận uniqueidentifier thì UserId phải Guid
            var parameters = new[]
            {
            new SqlParameter("@iTuNgay", (object)from ?? DBNull.Value),
            new SqlParameter("@iDenNgay", (object)to ?? DBNull.Value),
            new SqlParameter("@iNguoiThucHienId", (object)param.userId ?? me.Id),
            new SqlParameter("@iUserNameId", me.Id)
        };

            var tasksQ = _unitOfWork.GetRepository<MODELQuanLyCongViecPhanViec>()
                .ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_ThongKe_CongViec", parameters)
                .ToList();

            // ====== EMP SUMMARY ======
            var todayTasks = tasksQ.Count(t =>
                t.TrangThaiId != (int)TrangThaiCongViec.HOANTHANH &&
                (
                    (t.DuKienDenNgay != null && t.DuKienDenNgay >= todayStart && t.DuKienDenNgay <= todayEnd) ||
                    (t.DuKienTuNgay != null && t.DuKienTuNgay >= todayStart && t.DuKienTuNgay <= todayEnd)
                ));

            var dueIn24hCount = tasksQ.Count(t =>
                t.TrangThaiId != (int)TrangThaiCongViec.HOANTHANH &&
                t.DuKienDenNgay != null &&
                t.DuKienDenNgay >= now &&
                t.DuKienDenNgay <= due24h);

            var overdueCount = tasksQ.Count(t =>
                t.TrangThaiId != (int)TrangThaiCongViec.HOANTHANH &&
                t.DuKienDenNgay != null &&
                t.DuKienDenNgay < now);

            // Done trong khoảng [from,to]
            var doneQ = tasksQ.Where(t =>
                t.TrangThaiId == (int)TrangThaiCongViec.HOANTHANH &&
                t.ThucTeDenNgay != null &&
                t.ThucTeDenNgay >= from &&
                t.ThucTeDenNgay <= to
            );

            var doneTotal = doneQ.Count();

            var doneOnTime = doneQ.Count(t =>
                t.DuKienDenNgay == null ||
                t.ThucTeDenNgay!.Value <= t.DuKienDenNgay.Value
            );

            var onTimeRate = doneTotal == 0 ? 0m : (decimal)doneOnTime / doneTotal;

            // ProductivityScore = Σ(Weight * Quality * OnTime) / max(totalHours,1)
            var doneList = doneQ.Select(t => new
            {
                Weight = (decimal?)(t.Weight) ?? 0m,
                ReturnCount = (int?)(t.ReturnCount) ?? 0,
                t.DuKienDenNgay,
                t.ThucTeDenNgay,
                ActualHours = (decimal?)(t.ActualHours) ?? 0m
            }).ToList();

            decimal scoreSum = 0m;
            decimal hoursSum = 0m;

            foreach (var t in doneList)
            {
                var q = QualityFactor(t.ReturnCount);
                var ot = OnTimeFactor(t.DuKienDenNgay, t.ThucTeDenNgay);
                scoreSum += t.Weight * q * ot;
                hoursSum += t.ActualHours;
            }

            var productivityScore = scoreSum / Math.Max(hoursSum, 1m);

            // ReworkRate = Returned / Done
            var returned = doneQ.Count(t => (t.ReturnCount) > 0);
            var reworkRate = doneTotal == 0 ? 0m : (decimal)returned / doneTotal;

            // ====== STREAK (30 ngày gần nhất) ======
            // Logic: nếu đến cuối ngày đó vẫn có task overdue => break
            int streak = 0;
            for (int i = 0; i < 30; i++)
            {
                var dayStart = now.Date.AddDays(-i);
                var dayEnd = dayStart.AddDays(1); // exclusive

                var overdueThatDay = tasksQ.Any(t =>
                    t.TrangThaiId != (int)TrangThaiCongViec.HOANTHANH &&
                    t.DuKienDenNgay != null &&
                    t.DuKienDenNgay < dayEnd // quá hạn trước cuối ngày đó
                );

                if (overdueThatDay) break;
                streak++;
            }

            response.Data = new EmployeeDashboardSummaryDto()
            {
                TodayTasks = todayTasks,
                DueIn24h = dueIn24hCount,
                Overdue = overdueCount,
                OnTimeRate = onTimeRate,
                ProductivityScore = productivityScore,
                OnTimeStreakDays = streak,
                ReworkRate = reworkRate
            };

            response.Error = false;
            response.Message = "OK";
            return response;
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
            response.Data = default!;
            return response;
        }
    }


    public BaseResponse<List<PriorityTaskDto>> GetEmployeePriorityTasks(GetThongKeSoGioCongRequest param)
    {
        var response = new BaseResponse<List<PriorityTaskDto>>();
        try
        {
            var due24h = param.now.AddHours(24);


            var tasksQ = GetTasksForThongKe(param);

            var list = tasksQ
                .Where(t => t.NguoiThucHienId == param.userId && t.TrangThaiId != (int)TrangThaiCongViec.HOANTHANH)
                .Select(t => new
                {
                    t.Id,
                    t.TenCongViec,
                    t.Status,
                    t.Priority,
                    t.Weight,
                    t.DuKienDenNgay,
                    t.BlockedFlag,
                    IsOverdue = (t.DuKienDenNgay != null && t.DuKienDenNgay < param.now),
                    DueIn24h = (t.DuKienDenNgay != null && t.DuKienDenNgay >= param.now && t.DuKienDenNgay <= due24h)
                })
                .OrderByDescending(x => x.IsOverdue)
                .ThenByDescending(x => x.DueIn24h)
                .ThenByDescending(x => x.BlockedFlag)
                .ThenByDescending(x => x.Priority)
                .ThenByDescending(x => x.Weight)
                .ThenBy(x => x.DuKienDenNgay)
                .Take(param.limit)
                .ToList();

            response.Data = list.Select(x => new PriorityTaskDto(
                x.Id, x.TenCongViec, x.Status, x.Priority, x.Weight, x.DuKienDenNgay,
                x.IsOverdue, x.DueIn24h, x.BlockedFlag
            )).ToList();

            response.Error = false;
            response.Message = "OK";
            return response;
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
            response.Data = new List<PriorityTaskDto>();
            return response;
        }
    }

    public BaseResponse<List<TrendPointDto>> GetEmployeeTrend(GetThongKeSoGioCongRequest param)
    {
        var response = new BaseResponse<List<TrendPointDto>>();
        try
        {
            var from = DateOnly.FromDateTime(param.now.Date.AddDays(-(param.days - 1)));
            var to = DateOnly.FromDateTime(param.now.Date);


            var tasksQ = GetTasksForThongKe(param);
            var doneAgg = tasksQ
                .Where(t => t.NguoiThucHienId == param.userId
                            && t.TrangThaiId == (int)TrangThaiCongViec.HOANTHANH
                            && t.ThucTeDenNgay != null)
                .Select(t => new
                {
                    Date = DateOnly.FromDateTime(t.ThucTeDenNgay!.Value),
                    t.Weight,
                    t.ActualHours
                })
                .Where(x => x.Date >= from && x.Date <= to)
                .GroupBy(x => x.Date)
                .Select(g => new { Date = g.Key, DoneWeight = g.Sum(x => x.Weight), Hours = g.Sum(x => x.ActualHours) })
                .ToList();

            var map = doneAgg.ToDictionary(x => x.Date, x => (x.DoneWeight, x.Hours));

            var result = new List<TrendPointDto>();
            for (int i = 0; i < param.days; i++)
            {
                var d = DateOnly.FromDateTime(param.now.Date.AddDays(-(param.days - 1 - i)));
                var dateStr = d.ToString("yyyy-MM-dd");

                if (map.TryGetValue(d, out var v))
                    result.Add(new TrendPointDto(dateStr, v.DoneWeight, v.Hours));
                else
                    result.Add(new TrendPointDto(dateStr, 0, 0));
            }

            response.Data = result;
            response.Error = false;
            response.Message = "OK";
            return response;
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
            response.Data = new List<TrendPointDto>();
            return response;
        }
    }

    public BaseResponse<List<RankingRowDto>> GetTeamRanking(GetThongKeSoGioCongRequest param)
    {
        var response = new BaseResponse<List<RankingRowDto>>();
        try
        {
            var userName = _contextAccessor.HttpContext.User.Identity.Name;
            var me = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == userName);
            if (me == null) throw new Exception("Không tồn tại dữ liệu");

            GetListQuanLyCongViecRequest request = new GetListQuanLyCongViecRequest();
            var parameters = new[]
            {
            new SqlParameter("@iTuNgay", request.TuNgay.HasValue ? request.TuNgay : DBNull.Value),
            new SqlParameter("@iDenNgay", request.DenNgay.HasValue ? request.DenNgay : DBNull.Value),
        };

            var tasksQ = _unitOfWork.GetRepository<MODELQuanLyCongViecPhanViec>()
                .ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_ThongKe_CongViec", parameters).AsQueryable();

            var agg = tasksQ
                .Where(t => t.NguoiThucHienId.HasValue
                            && param.userIds.Contains(t.NguoiThucHienId.Value)
                            && t.TrangThaiId == (int)TrangThaiCongViec.HOANTHANH
                            && t.ThucTeDenNgay != null
                            && t.ThucTeDenNgay >= param.from
                            && t.ThucTeDenNgay <= param.to)
                .Select(t => new { t.NguoiThucHienId, t.Weight, t.ReturnCount, t.DuKienDenNgay, t.ThucTeDenNgay, t.ActualHours })
                .ToList();

            var groups = agg
                .GroupBy(x => x.NguoiThucHienId)
                .Select(g =>
                {
                    decimal scoreSum = 0, hoursSum = 0, doneWeight = 0;
                    int doneCount = 0;

                    foreach (var t in g)
                    {
                        doneCount++;
                        doneWeight += t.Weight;
                        scoreSum += t.Weight * QualityFactor(t.ReturnCount) * OnTimeFactor(t.DuKienDenNgay, t.ThucTeDenNgay);
                        hoursSum += t.ActualHours;
                    }

                    var score = scoreSum / Math.Max(hoursSum, 1);
                    return new RankingRowDto(g.Key!.Value, $"User-{g.Key.ToString()![..8]}", score, doneCount, doneWeight);
                })
                .OrderByDescending(x => x.Score)
                .ThenByDescending(x => x.DoneWeight)
                .Take(10)
                .ToList();

            response.Data = groups;
            response.Error = false;
            response.Message = "OK";
            return response;
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
            response.Data = new List<RankingRowDto>();
            return response;
        }
    }

    // ================== MANAGER ==================
    public BaseResponse<ManagerSummaryDto> GetManagerSummary(GetThongKeSoGioCongRequest param)
    {
        var response = new BaseResponse<ManagerSummaryDto>();
        try
        {
            var userName = _contextAccessor.HttpContext.User.Identity.Name;
            var me = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == userName);
            if (me == null) throw new Exception("Không tồn tại dữ liệu");

            GetListQuanLyCongViecRequest request = new GetListQuanLyCongViecRequest();
            var parameters = new[]
            {
            new SqlParameter("@iTuNgay", request.TuNgay.HasValue ? request.TuNgay : DBNull.Value),
            new SqlParameter("@iDenNgay", request.DenNgay.HasValue ? request.DenNgay : DBNull.Value),
        };

            var tasksQ = _unitOfWork.GetRepository<MODELQuanLyCongViecPhanViec>()
                .ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_ThongKe_CongViec", parameters).AsQueryable();
            var teamUserIds = _unitOfWork.GetRepository<TAIKHOAN>().GetAll(x => x.NguoiQuanLyId == me.Id
          && x.IsDeleted == false && x.IsActived == true).ToList()
              .Select(m => m.Id).ToList();
            if (LaCeoCV)
            {
                teamUserIds = _unitOfWork.GetRepository<TAIKHOAN>().GetAll(x => x.IsDeleted == false && x.IsActived == true).ToList()
                .Select(m => m.Id).ToList();
            }
            var openTasks = tasksQ
                .Where(t => t.NguoiThucHienId.HasValue
                            && teamUserIds.Contains(t.NguoiThucHienId.Value)
                            && t.TrangThaiId != (int)TrangThaiCongViec.HOANTHANH)
                .Count();

            var overdue = tasksQ
                .Where(t => t.NguoiThucHienId.HasValue
                            && teamUserIds.Contains(t.NguoiThucHienId.Value)
                            && t.TrangThaiId != (int)TrangThaiCongViec.HOANTHANH
                            && t.DuKienDenNgay != null
                            && t.DuKienDenNgay < param.now)
                .Count();

            var overdueRate = openTasks == 0 ? 0 : (decimal)overdue / openTasks;

            var velocity = tasksQ
                .Where(t => t.NguoiThucHienId.HasValue
                            && teamUserIds.Contains(t.NguoiThucHienId.Value)
                            && t.TrangThaiId == (int)TrangThaiCongViec.HOANTHANH
                            && t.ThucTeDenNgay != null
                            && t.ThucTeDenNgay >= param.from
                            && t.ThucTeDenNgay <= param.to)
                .Sum(t => (decimal?)t.Weight) ?? 0;

            var doneCount = tasksQ
                .Where(t => t.NguoiThucHienId.HasValue
                            && teamUserIds.Contains(t.NguoiThucHienId.Value)
                            && t.TrangThaiId == (int)TrangThaiCongViec.HOANTHANH
                            && t.ThucTeDenNgay != null
                            && t.ThucTeDenNgay >= param.from
                            && t.ThucTeDenNgay <= param.to)
                .Count();

            var returned = tasksQ
                .Where(t => t.NguoiThucHienId.HasValue
                            && teamUserIds.Contains(t.NguoiThucHienId.Value)
                            && t.TrangThaiId == (int)TrangThaiCongViec.HOANTHANH
                            && t.ThucTeDenNgay != null
                            && t.ThucTeDenNgay >= param.from
                            && t.ThucTeDenNgay <= param.to
                            && t.ReturnCount > 0)
                .Count();

            var returnRate = doneCount == 0 ? 0 : (decimal)returned / doneCount;

            var riskProjects = tasksQ
                .Where(t => t.NguoiThucHienId.HasValue
                            && teamUserIds.Contains(t.NguoiThucHienId.Value)
                            && t.TrangThaiId != (int)TrangThaiCongViec.HOANTHANH
                            && t.DuKienDenNgay != null
                            && t.DuKienDenNgay < param.now)
                .Select(t => t.DuAnId)
                .Distinct()
                .Count();

            var openWeightByUser = tasksQ
                .Where(t => t.NguoiThucHienId.HasValue
                            && teamUserIds.Contains(t.NguoiThucHienId.Value)
                            && t.TrangThaiId != (int)TrangThaiCongViec.HOANTHANH)
                .GroupBy(t => t.NguoiThucHienId)
                .Select(g => new { UserId = g.Key, OpenWeight = g.Sum(x => x.Weight) })
                .ToList();

            var capHoursByUser = teamUserIds.ToDictionary(id => id, _ => 40m);
            int overloadedPeople = openWeightByUser.Count(x => (x.OpenWeight / Math.Max(capHoursByUser[x.UserId!.Value], 1)) > 1.2m);

            response.Data = new ManagerSummaryDto(openTasks, overdueRate, riskProjects, overloadedPeople, velocity, returnRate);
            response.Error = false;
            response.Message = "OK";
            return response;
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
            response.Data = default!;
            return response;
        }
    }

    public BaseResponse<List<ProjectHealthRowDto>> GetProjectHealth(GetThongKeSoGioCongRequest param)
    {
        var response = new BaseResponse<List<ProjectHealthRowDto>>();
        try
        {
            var userName = _contextAccessor.HttpContext.User.Identity.Name;
            var me = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == userName);
            if (me == null) throw new Exception("Không tồn tại dữ liệu");

            GetListQuanLyCongViecRequest request = new GetListQuanLyCongViecRequest();
            var parameters = new[]
            {
            new SqlParameter("@iTuNgay", request.TuNgay.HasValue ? request.TuNgay : DBNull.Value),
            new SqlParameter("@iDenNgay", request.DenNgay.HasValue ? request.DenNgay : DBNull.Value),
        };

            var tasksQ = _unitOfWork.GetRepository<MODELQuanLyCongViecPhanViec>()
                .ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_ThongKe_CongViec", parameters).AsQueryable();
            var teamUserIds = _unitOfWork.GetRepository<TAIKHOAN>().GetAll(x => x.NguoiQuanLyId == me.Id
         && x.IsDeleted == false && x.IsActived == true).ToList()
             .Select(m => m.Id).ToList();
            if (LaCeoCV)
            {
                teamUserIds = _unitOfWork.GetRepository<TAIKHOAN>().GetAll(x => x.IsDeleted == false && x.IsActived == true).ToList()
                .Select(m => m.Id).ToList();
            }
            var tasks = tasksQ
                .Where(t => t.NguoiThucHienId.HasValue && teamUserIds.Contains(t.NguoiThucHienId.Value))
                .Select(t => new { t.DuAnId, t.TrangThaiId, t.Weight, t.DuKienDenNgay, t.ThucTeDenNgay })
                .ToList();

            var proj = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>()
                .GetAll()
                .Select(p => new { p.Id, p.TenDuAn, p.ThoiGianBatDau, p.ThoiGianKetThuc, p.QuyThoiGianThucHien })
                .ToList();

            var projMap = proj.ToDictionary(x => x.Id);

            var byProj = tasks
                .GroupBy(x => x.DuAnId)
                .Select(g =>
                {
                    var p = (g.Key.HasValue && projMap.TryGetValue(g.Key.Value, out var pv)) ? pv : null;

                    var totalWeight = g.Sum(x => x.Weight);
                    var doneWeight = g.Where(x =>
                            x.TrangThaiId == (int)TrangThaiCongViec.HOANTHANH
                            && x.ThucTeDenNgay != null
                            && x.ThucTeDenNgay >= param.from
                            && x.ThucTeDenNgay <= param.to)
                        .Sum(x => x.Weight);

                    var progress = totalWeight == 0 ? 0 : doneWeight / totalWeight;

                    var overdueTasks = g.Count(x =>
                        x.TrangThaiId != (int)TrangThaiCongViec.HOANTHANH
                        && x.DuKienDenNgay != null
                        && x.DuKienDenNgay < param.now);

                    decimal plannedProgress = 0.5m;
                    if (p?.ThoiGianBatDau != null && p?.ThoiGianKetThuc != null && p.ThoiGianKetThuc > p.ThoiGianBatDau)
                    {
                        var dur = (p.ThoiGianKetThuc.Value.Date - p.ThoiGianBatDau.Value.Date).TotalDays;
                        var spent = (param.now.Date - p.ThoiGianBatDau.Value.Date).TotalDays;
                        plannedProgress = (decimal)Math.Clamp(spent / Math.Max(dur, 1), 0, 1);
                    }
                    var spi = plannedProgress <= 0 ? 1 : (progress / plannedProgress);

                    return new ProjectHealthRowDto(
                        g.Key!.Value,
                        p?.TenDuAn ?? $"Project-{g.Key.ToString()![..8]}",
                        doneWeight,
                        totalWeight,
                        progress,
                        overdueTasks,
                        spi
                    );
                })
                .OrderByDescending(x => x.OverdueTasks)
                .ThenBy(x => x.Progress)
                .Take(10)
                .ToList();

            response.Data = byProj;
            response.Error = false;
            response.Message = "OK";
            return response;
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
            response.Data = new List<ProjectHealthRowDto>();
            return response;
        }
    }

    public BaseResponse<List<WorkloadRowDto>> GetWorkload(GetThongKeSoGioCongRequest param)
    {
        var response = new BaseResponse<List<WorkloadRowDto>>();
        try
        {
            var userName = _contextAccessor.HttpContext.User.Identity.Name;
            var me = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == userName);
            if (me == null) throw new Exception("Không tồn tại dữ liệu");

            GetListQuanLyCongViecRequest request = new GetListQuanLyCongViecRequest();
            var parameters = new[]
            {
            new SqlParameter("@iTuNgay", request.TuNgay.HasValue ? request.TuNgay : DBNull.Value),
            new SqlParameter("@iDenNgay", request.DenNgay.HasValue ? request.DenNgay : DBNull.Value),
        };

            var tasksQ = _unitOfWork.GetRepository<MODELQuanLyCongViecPhanViec>()
                .ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_ThongKe_CongViec", parameters).AsQueryable();
            var teamUserIds = _unitOfWork.GetRepository<TAIKHOAN>().GetAll(x => x.NguoiQuanLyId == me.Id
         && x.IsDeleted == false && x.IsActived == true).ToList()
             .Select(m => m.Id).ToList();
            if (LaCeoCV)
            {
                teamUserIds = _unitOfWork.GetRepository<TAIKHOAN>().GetAll(x => x.IsDeleted == false && x.IsActived == true).ToList()
                .Select(m => m.Id).ToList();
            }
            var open = tasksQ
                .Where(t => t.NguoiThucHienId.HasValue
                            && teamUserIds.Contains(t.NguoiThucHienId.Value)
                            && t.TrangThaiId != (int)TrangThaiCongViec.HOANTHANH)
                .GroupBy(t => t.NguoiThucHienId.Value)
                .Select(g => new { UserId = g.Key, OpenWeight = g.Sum(x => x.Weight) })
                .ToList();

            var data = open
                .Select(x =>
                {
                    var cap = 40m;
                    var idx = x.OpenWeight / Math.Max(cap, 1);
                    return new WorkloadRowDto(x.UserId, $"User-{x.UserId.ToString()[..8]}", x.OpenWeight, cap, idx);
                })
                .OrderByDescending(x => x.WorkloadIndex)
                .ToList();

            response.Data = data;
            response.Error = false;
            response.Message = "OK";
            return response;
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
            response.Data = new List<WorkloadRowDto>();
            return response;
        }
    }

    public BaseResponse<List<AlertDto>> GetManagerAlerts(GetThongKeSoGioCongRequest param)
    {
        var response = new BaseResponse<List<AlertDto>>();
        try
        {
            var userName = _contextAccessor.HttpContext.User.Identity.Name;
            var me = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == userName);
            if (me == null) throw new Exception("Không tồn tại dữ liệu");

            GetListQuanLyCongViecRequest request = new GetListQuanLyCongViecRequest();
            var parameters = new[]
            {
            new SqlParameter("@iTuNgay", request.TuNgay.HasValue ? request.TuNgay : DBNull.Value),
            new SqlParameter("@iDenNgay", request.DenNgay.HasValue ? request.DenNgay : DBNull.Value),
        };

            var tasksQ = _unitOfWork.GetRepository<MODELQuanLyCongViecPhanViec>()
                .ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_ThongKe_CongViec", parameters).AsQueryable();

            var alerts = new List<AlertDto>();
            var teamUserIds = _unitOfWork.GetRepository<TAIKHOAN>().GetAll(x => x.NguoiQuanLyId == me.Id
         && x.IsDeleted == false && x.IsActived == true).ToList()
             .Select(m => m.Id).ToList();
            if (LaCeoCV)
            {
                teamUserIds = _unitOfWork.GetRepository<TAIKHOAN>().GetAll(x => x.IsDeleted == false && x.IsActived == true).ToList()
                .Select(m => m.Id).ToList();
            }
            var overdueCount = tasksQ
                .Where(t => t.NguoiThucHienId.HasValue
                            && teamUserIds.Contains(t.NguoiThucHienId.Value)
                            && t.TrangThaiId != (int)TrangThaiCongViec.HOANTHANH
                            && t.DuKienDenNgay != null
                            && t.DuKienDenNgay < param.now)
                .Count();

            if (overdueCount > 0)
                alerts.Add(new AlertDto("OVERDUE", $"Có {overdueCount} công việc quá hạn trong team.", "warn"));

            var blocked = tasksQ
                .Where(t => t.NguoiThucHienId.HasValue
                            && teamUserIds.Contains(t.NguoiThucHienId.Value)
                            && t.TrangThaiId != (int)TrangThaiCongViec.HOANTHANH
                            && (t.BlockedFlag || t.TrangThaiId == (int)TinhTrangCongViec.Blocked))
                .GroupBy(t => t.NguoiThucHienId)
                .Select(g => new { UserId = g.Key, Cnt = g.Count() })
                .OrderByDescending(x => x.Cnt)
                .FirstOrDefault();

            if (blocked != null && blocked.Cnt >= 3)
                alerts.Add(new AlertDto("BLOCKED", $"User-{blocked.UserId.ToString()![..8]} đang bị blocked {blocked.Cnt} việc.", "error"));

            response.Data = alerts;
            response.Error = false;
            response.Message = "OK";
            return response;
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
            response.Data = new List<AlertDto>();
            return response;
        }
    }

    #endregion

    #region GetThongTinCongViecSauCung
    public BaseResponse<MODELMessage> GetThongTinCongViecSauCung(GetByIdRequest request)
    {
        BaseResponse<MODELMessage> response = new BaseResponse<MODELMessage>();
        try
        {


            var parameters = new[]
            {

                       new SqlParameter("@iDuAnId",
                    request.Id.HasValue ? request.Id : DBNull.Value),


            };

            var result = _unitOfWork.GetRepository<MODELMessage>()
                .ExcuteStoredProcedure("sp_GetLatestMessage_ByDuAn", parameters)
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

    #endregion

    #region GetListPhanViec

    public BaseResponse<GetListPagingResponse> GetListPhanViecDuAn(GetListQuanLyCongViecRequest request)
    {
        var response = new BaseResponse<GetListPagingResponse>();
        try
        {
            if (request.PageIndex < 0) request.PageIndex = 0;
            if (request.RowPerPage <= 0) request.RowPerPage = 20;

            var userName = _contextAccessor.HttpContext.User.Identity.Name;
            var me = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == userName);
            if (me == null)
            {
                throw new Exception("Không tồn tại dữ liệu");
            }
            SqlParameter iTotalRow = new()
            {
                ParameterName = "@oTotalRow",
                SqlDbType = System.Data.SqlDbType.BigInt,
                Direction = System.Data.ParameterDirection.Output
            };

            var parameters = new[]
            {
                new SqlParameter("@iDuAnId",
                    request.DuAnId.HasValue ? request.DuAnId : DBNull.Value),
                new SqlParameter("@iGiaiDoanId",
                    request.GiaiDoanId.HasValue ? request.GiaiDoanId : DBNull.Value),
                new SqlParameter("@iTrangThaiId", request.TrangThaiId),
                new SqlParameter("@iTuNgay",
                    request.TuNgay.HasValue ? request.TuNgay : DBNull.Value),
                new SqlParameter("@iDenNgay",
                    request.DenNgay.HasValue ? request.DenNgay : DBNull.Value),
                new SqlParameter("@iCongViecTrongGiaiDoanId",
                    request.CongViecTrongGiaiDoanId.HasValue ? request.CongViecTrongGiaiDoanId : DBNull.Value),
                new SqlParameter("@iNguoiThucHienId",
                    request.NguoiThucHienId.HasValue ? request.NguoiThucHienId : DBNull.Value),
                new SqlParameter("@iNguoiKiemTraId",
                    request.NguoiKiemTraId.HasValue ? request.NguoiKiemTraId : DBNull.Value),
                new SqlParameter("@iAssignTo",
                    request.AssignTo.HasValue ? request.AssignTo : DBNull.Value),
                new SqlParameter("@iUserNameId", me.Id),
                new SqlParameter("@iTextSearch", request.TextSearch),
                new SqlParameter
                {
                    ParameterName = "@iChuDauTu",
                    SqlDbType = SqlDbType.NVarChar,
                    Size = -1,
                    Value = string.IsNullOrEmpty(request.ChuDauTu) ? DBNull.Value : RemoveDiacritics(request.ChuDauTu)
                },
                new SqlParameter("@iTrangThai", request.TrangThai),
                new SqlParameter("@iPageIndex", request.PageIndex),
                new SqlParameter("@iRowsPerPage", request.RowPerPage),
                iTotalRow
            };

            var result = _unitOfWork.GetRepository<MODELCongViecFromDuAn>()
                .ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_GetList_PhanViec_Paging_fromDuAn", parameters)
                .ToList();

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
    #region GetListBaoCaoChiTiet

    public BaseResponse<GetListPagingResponse> GetListBaoCaoChiTiet(GetListQuanLyCongViecRequest request)
    {
        var response = new BaseResponse<GetListPagingResponse>();
        try
        {
            var userName = _contextAccessor.HttpContext.User.Identity.Name;
            var me = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == userName);
            if (me == null)
            {
                throw new Exception("Không tồn tại dữ liệu");
            }
            SqlParameter iTotalRow = new()
            {
                ParameterName = "@oTotalRow",
                SqlDbType = System.Data.SqlDbType.BigInt,
                Direction = System.Data.ParameterDirection.Output
            };

            var parameters = new[]
           {
                new SqlParameter("@iCongViecId",
                    request.CongViecId.HasValue ? request.CongViecId : DBNull.Value),

                new SqlParameter("@iPageIndex", request.PageIndex),
                new SqlParameter("@iRowsPerPage", request.RowPerPage),
                iTotalRow
            };

            var result = _unitOfWork.GetRepository<MODELBaoCaoDto>()
                .ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_Bao_Cao_Chi_Tiet", parameters)
                .ToList();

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


    #region GetListBaoCao
    public BaseResponse<GetListPagingResponse> GetListBaoCao(GetListQuanLyCongViecRequest request)
    {
        var response = new BaseResponse<GetListPagingResponse>();
        try
        {
            var userName = _contextAccessor.HttpContext.User.Identity.Name;
            var me = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == userName);
            if (me == null)
            {
                throw new Exception("Không tồn tại dữ liệu");
            }
            SqlParameter iTotalRow = new()
            {
                ParameterName = "@oTotalRow",
                SqlDbType = System.Data.SqlDbType.BigInt,
                Direction = System.Data.ParameterDirection.Output
            };

            var parameters = new[]
            {
                new SqlParameter("@iDuAnId",
                    request.DuAnId.HasValue ? request.DuAnId : DBNull.Value),
                new SqlParameter("@iGiaiDoanId",
                    request.GiaiDoanId.HasValue ? request.GiaiDoanId : DBNull.Value),
                new SqlParameter("@iTrangThaiId", request.TrangThaiId),
                new SqlParameter("@iTuNgay",
                    request.TuNgay.HasValue ? request.TuNgay : DBNull.Value),
                new SqlParameter("@iDenNgay",
                    request.DenNgay.HasValue ? request.DenNgay : DBNull.Value),
                new SqlParameter("@iCongViecTrongGiaiDoanId",
                    request.CongViecTrongGiaiDoanId.HasValue ? request.CongViecTrongGiaiDoanId : DBNull.Value),
                  new SqlParameter("@iPhongBanId",
                    request.PhongBanId.HasValue ? request.PhongBanId : DBNull.Value),
                new SqlParameter("@iNguoiThucHienId",
                    request.NguoiThucHienId.HasValue ? request.NguoiThucHienId : DBNull.Value),
                new SqlParameter("@iNguoiKiemTraId",
                    request.NguoiKiemTraId.HasValue ? request.NguoiKiemTraId : DBNull.Value),

                new SqlParameter("@iDoiTuongId",
                    request.DoiTuongId.HasValue ? request.DoiTuongId.Value : 0),

                new SqlParameter("@iAssignTo",
                    request.AssignTo.HasValue ? request.AssignTo : DBNull.Value),
                new SqlParameter("@iUserNameId", me.Id),
                new SqlParameter("@iTextSearch", request.TextSearch),
                new SqlParameter
                {
                    ParameterName = "@iChuDauTu",
                    SqlDbType = SqlDbType.NVarChar,
                    Size = -1,
                    Value = string.IsNullOrEmpty(request.ChuDauTu) ? DBNull.Value : RemoveDiacritics(request.ChuDauTu)
                },
                new SqlParameter("@iTrangThai", request.TrangThai),
                new SqlParameter("@iPageIndex", request.PageIndex),
                new SqlParameter("@iRowsPerPage", request.RowPerPage),
                iTotalRow
            };

            var result = _unitOfWork.GetRepository<MODELQuanLyCongViecPhanViec>()
                .ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_Bao_Cao", parameters)
                .ToList();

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




    #region GetThongTinDoiTuong
    public BaseResponse<MODELMessage> GetThongTinFromDoiTuong(GetListQuanLyCongViecRequest request)
    {
        BaseResponse<MODELMessage> response = new BaseResponse<MODELMessage>();
        try
        {

            var userName = _contextAccessor.HttpContext.User.Identity.Name;
            var me = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == userName);
            if (me == null)
            {
                throw new Exception("Không tồn tại dữ liệu");
            }
            var parameters = new[]
            {

                      new SqlParameter("@iDoiTuongId",
                    request.DoiTuongId.HasValue ? request.DoiTuongId.Value : 0),
                        new SqlParameter("@iUserName", userName),
            };

            var result = _unitOfWork.GetRepository<MODELMessage>()
                .ExcuteStoredProcedure("sp_TaiKhoan_FromDoiTuong", parameters)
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

    #endregion

    #region GetByPostFromKeHoach
    public BaseResponse<PostQuanLyCongViecRequest> GetByPostFromKeHoach(PostQuanLyCongViecRequest request)
    {
        var response = new BaseResponse<PostQuanLyCongViecRequest>();
        try
        {
            var result = new PostQuanLyCongViecRequest();
            var data = _unitOfWork
                .GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>()
                .Find(x => x.Id == request.Id);
            var listchungtu = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYCONGVIEC_CHUNGTU>().GetAll(x => x.LienKetId == request.Id).ToList();
            var currentUser = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
                .Find(x => x.UserName == _contextAccessor.HttpContext.User.Identity.Name);


            if (data is null)
            {
                result.Id = Guid.NewGuid();
                result.IsEdit = false;
                var cf = _unitOfWork.GetRepository<ENTITIES.DBContent.SYS_CONFIG>()
                          .GetAll()
                          .FirstOrDefault();
                var songaytoida = cf?.NgayNhapViecToiDa ?? 2;
                result.NgayNhapViecToiDa = songaytoida;
                result.NguoiThucHienId = currentUser.Id;

            }
            else
            {
                result = _mapper.Map<PostQuanLyCongViecRequest>(data);
                var cf = _unitOfWork.GetRepository<ENTITIES.DBContent.SYS_CONFIG>()
                           .GetAll()
                           .FirstOrDefault();
                var songaytoida = cf?.NgayNhapViecToiDa ?? 2;
                result.NgayNhapViecToiDa = songaytoida;
                var nguoiThucHienUser = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
                    .Find(x => x.Id == result.NguoiThucHienId && result.NguoiThucHienId != null);
                // Kiểm tra nếu Công Việc đang ở trạng thái Hoàn thành
                // Thì chỉ có Trưởng Phòng hoặc CEO mới có quyền cập nhật công việc
                if (data.TrangThaiId == 6)
                {
                    if ((currentUser != null && nguoiThucHienUser != null) || LaCeoCV)
                    {
                        if (LaCeoCV || (nguoiThucHienUser != null && currentUser != null && nguoiThucHienUser.NguoiQuanLyId == currentUser.Id))   // 04/12/2026: ceo + việc chưa có người thực hiện → trước đây lỗi null
                        {
                            result.IsAllowedToUpdate = true;
                        }
                        else
                        {
                            result.IsAllowedToUpdate = false;
                        }
                    }
                }
                #region isNguoiQuanLyNgoaiPhong Kiêm tra người quản lý ngoài phòng ban: isNguoiQuanLyNgoaiPhong :23-06-2026 hieuhh
                var isNguoiQuanLyNgoaiPhong = false;
                var NguoiQuanLyNgoaiPhong = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN_NGUOIQUANLY>()
               .Find(x => x.TaiKhoanId == result.NguoiThucHienId && x.NguoiQuanLyId == currentUser.Id);
                if (NguoiQuanLyNgoaiPhong != null)
                {
                    isNguoiQuanLyNgoaiPhong = true;
                }
                #endregion
                if (nguoiThucHienUser.NguoiQuanLyId == currentUser.Id || isNguoiQuanLyNgoaiPhong || LaCeoCV)
                {
                    result.IsTruongPhong = true;
                }

                result.IsEdit = true;
                result.TienDo *= 100;
                //map chung tu
                result.ListChungTuId = listchungtu
                .Where(x => x.ChungTuId.HasValue)
                .Select(x => x.ChungTuId.Value)
                .ToList();
                var da = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>().Find(x => x.Id == data.DuAnId);
                if (da != null)
                {
                    result.TenDuAn = da.TenDuAn;
                }

                result.ListTepDinhKem = GetListTepDinhKem(result.Id);

                result.listCongViecChiTiet = GetListCongViecChiTiet(data.Id);

                if (result.listCongViecChiTiet?.Any() == true)
                {

                    var trangThaiIds = result.listCongViecChiTiet
                      .Where(x => x.TrangThaiId.HasValue)
                      .Select(x => x.TrangThaiId.Value)
                      .Distinct()
                      .ToList();

                    var trangThaiCongViec = _unitOfWork
                        .GetRepository<ENTITIES.DBContent.SYS_TRANGTHAICONGVIEC>()
                        .GetAll(x => trangThaiIds.Contains(x.Id))
                        .ToDictionary(x => x.Id, x => x.TenGoi);

                    foreach (var item in result.listCongViecChiTiet)
                    {

                        if (item.TrangThaiId.HasValue && trangThaiCongViec.TryGetValue(item.TrangThaiId.Value, out var trangThai))
                        {
                            item.ClientTrangThaiCongViec.Text = trangThai;
                            item.ClientTrangThaiCongViec.Value = item.TrangThaiId.ToString();
                        }
                        else
                        {
                            item.ClientTrangThaiCongViec.Text = null;
                            item.ClientTrangThaiCongViec.Value = null;
                        }
                    }
                }

                var loaicongviec = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOAICONGVIEC>().Find(x => x.CongViecId == result.Id);
                if (loaicongviec != null && loaicongviec.LoaiCongViecId != Guid.Empty)
                {
                    result.LoaiCongViecId = loaicongviec?.LoaiCongViecId;
                }
                else
                {
                    if (result.NguoiThucHienId.HasValue)
                    {
                        var loaicongviecdefault = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN_LOAICONGVIEC>().Find(x => x.TaiKhoanId == data.NguoiThucHienId);
                        result.LoaiCongViecId = loaicongviecdefault?.LoaiCongViecId;
                    }
                }

            }
            result.CongViecGiaiDoanId = request.CongViecGiaiDoanId;
            result.GiaiDoanId = request.GiaiDoanId;
            result.DuAnId = request.DuAnId;
            result.IsKeHoach = 1;
            var repoTaiKhoan = _unitOfWork.GetRepository<TAIKHOAN>();
            var repoNguoiQuanLy = _unitOfWork.GetRepository<TAIKHOAN_NGUOIQUANLY>();
            var ceo = repoTaiKhoan.Find(x => x.UserName.ToLower() == "ceo");
            result.CEOId = ceo?.Id;
            var quanly = repoNguoiQuanLy.Find(x => x.TaiKhoanId == result.NguoiThucHienId);
            result.PhuTrachId = quanly?.NguoiQuanLyId;
            response.Data = result;
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    #endregion
    #region GetListCongViecLapKeHoach
    public BaseResponse<GetListPagingResponse> GetListCongViecLapKeHoach(GetListQuanLyCongViecRequest request)
    {
        var response = new BaseResponse<GetListPagingResponse>();
        try
        {
            var userName = _contextAccessor.HttpContext.User.Identity.Name;
            var me = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == userName);
            if (me == null)
            {
                throw new Exception("Không tồn tại dữ liệu");
            }
            SqlParameter iTotalRow = new()
            {
                ParameterName = "@oTotalRow",
                SqlDbType = System.Data.SqlDbType.BigInt,
                Direction = System.Data.ParameterDirection.Output
            };

            var parameters = new[]
            {
                new SqlParameter("@iDuAnId",
                    request.DuAnId.HasValue ? request.DuAnId : DBNull.Value),
                new SqlParameter("@iGiaiDoanId",
                    request.GiaiDoanId.HasValue ? request.GiaiDoanId : DBNull.Value),
                  new SqlParameter("@iCongViecGiaiDoanId",
                    request.CongViecTrongGiaiDoanId.HasValue ? request.CongViecTrongGiaiDoanId : DBNull.Value),
                new SqlParameter("@iTextSearch", request.TextSearch),

                new SqlParameter("@iPageIndex", request.PageIndex),
                new SqlParameter("@iRowsPerPage", request.RowPerPage),
                iTotalRow
            };

            var result = _unitOfWork.GetRepository<MODELQuanLyCongViecPhanViec>()
                .ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_GetList_KeHoach", parameters)
                .ToList();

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

    #region GetListBuocThucHien
    public BaseResponse<GetListPagingResponse> GetListBuocThucHien(GetListQuanLyCongViecRequest request)
    {
        var response = new BaseResponse<GetListPagingResponse>();
        try
        {
            var userName = _contextAccessor.HttpContext.User.Identity.Name;
            var me = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == userName);
            if (me == null)
            {
                throw new Exception("Không tồn tại dữ liệu");
            }
            SqlParameter iTotalRow = new()
            {
                ParameterName = "@oTotalRow",
                SqlDbType = System.Data.SqlDbType.BigInt,
                Direction = System.Data.ParameterDirection.Output
            };

            var parameters = new[]
            {
                new SqlParameter("@iDuAnId",
                    request.DuAnId.HasValue ? request.DuAnId : DBNull.Value),
                 new SqlParameter("@iGiaiDoanId",
                    request.GiaiDoanId.HasValue ? request.GiaiDoanId : DBNull.Value),
                  new SqlParameter("@iCongViecGiaiDoanId",
                    request.CongViecTrongGiaiDoanId.HasValue ? request.CongViecTrongGiaiDoanId : DBNull.Value),
                new SqlParameter("@iTextSearch", request.TextSearch),

                new SqlParameter("@iPageIndex", request.PageIndex),
                new SqlParameter("@iRowsPerPage", request.RowPerPage),
                iTotalRow
            };

            var result = _unitOfWork.GetRepository<MODELQuanLyCongViecPhanViec>()
                .ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_GroupBy_GiaiDoan", parameters)
                .ToList();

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



    #region Import File excel


    public BaseResponse<ImportBatchResult> ImportKeHoachBatch(PostQuanLyCongViecImportBatchRequest req)
    {
        var response = new BaseResponse<ImportBatchResult>();
        try
        {
            if (req.DuAnId == null || req.DuAnId == Guid.Empty)
                throw new Exception("Thiếu DuAnId.");

            if (req.Rows == null || req.Rows.Count == 0)
                throw new Exception("Không có dữ liệu import.");

            int chunkSize = req.ChunkSize <= 0 ? 100 : Math.Min(req.ChunkSize, 500);

            var repo = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>();
            var rs = new ImportBatchResult();

            // carry-forward toàn file
            string? lastTen = null;
            string? lastNhom = null;

            int idx = 0;
            while (idx < req.Rows.Count)
            {
                var chunk = req.Rows.Skip(idx).Take(chunkSize).ToList();

                foreach (var row in chunk)
                {
                    try
                    {
                        if (row?.Data == null) throw new Exception("Data null.");

                        // ===== carry-forward theo yêu cầu =====
                        var ten = (row.Data.TenCongViec ?? "").Trim();
                        var nhom = (row.Data.NhomCongViec ?? "").Trim();

                        if (string.IsNullOrWhiteSpace(ten))
                        {
                            if (!string.IsNullOrWhiteSpace(lastTen))
                                row.Data.TenCongViec = lastTen;
                        }
                        else
                        {
                            row.Data.TenCongViec = ten;
                            lastTen = ten;

                            // lastNhom chỉ update khi Ten != rỗng
                            if (!string.IsNullOrWhiteSpace(nhom))
                            {
                                row.Data.NhomCongViec = nhom;
                                lastNhom = nhom;
                            }
                        }

                        if (string.IsNullOrWhiteSpace((row.Data.NhomCongViec ?? "").Trim()))
                        {
                            if (!string.IsNullOrWhiteSpace(lastNhom))
                                row.Data.NhomCongViec = lastNhom;
                        }
                        else
                        {
                            row.Data.NhomCongViec = row.Data.NhomCongViec!.Trim();
                        }

                        // ===== validate tối thiểu (TenCongViec & TenCongViecCon đều cho phép rỗng) =====
                        ValidateImportRow(row.Data); // ✅ nhận PostQuanLyCongViecImportData

                        // ===== build entity (ép DuAnId/GiaiDoanId tại đây) =====
                        var entity = BuildEntityForInsertKeHoach(req.DuAnId, req.GiaiDoanId, row.Data);

                        ///  InsertKeHoach(entity);


                        rs.Ok++;
                        rs.Results.Add(new ImportBatchRowResult
                        {
                            RowNumber = row.RowNumber,
                            Success = true,
                            Id = entity.Id,
                            Message = "OK"
                        });
                    }
                    catch (Exception exRow)
                    {
                        rs.Fail++;
                        rs.Results.Add(new ImportBatchRowResult
                        {
                            RowNumber = row?.RowNumber ?? 0,
                            Success = false,
                            Message = exRow.Message
                        });
                    }
                }

                _unitOfWork.Commit();
                idx += chunkSize;
            }

            response.Data = rs;
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }

    private static void ValidateImportRow(PostQuanLyCongViecImportData d)
    {
        // ✅ theo yêu cầu: TenCongViec rỗng OK, TenCongViecCon rỗng OK
        // Nếu bạn vẫn muốn bắt buộc NhomCongViec thì bật lại:
        // if (string.IsNullOrWhiteSpace(d.NhomCongViec))
        //     throw new Exception("NhomCongViec rỗng.");

        // Nếu cần bắt buộc ngày:
        // if (!d.DuKienTuNgay.HasValue) throw new Exception("DuKienTuNgay rỗng.");
        // if (!d.DuKienDenNgay.HasValue) throw new Exception("DuKienDenNgay rỗng.");
    }

    private PostQuanLyCongViecRequest BuildEntityForInsertKeHoach(
        Guid? duAnId,
        Guid? giaiDoanId,
        PostQuanLyCongViecImportData d)
    {
        // TODO: map đúng field entity của bạn
        var e = new PostQuanLyCongViecRequest
        {
            Id = Guid.NewGuid(),
            DuAnId = duAnId!.Value,
            GiaiDoanId = giaiDoanId,

            TenCongViec = d.TenCongViec,


            DuKienTuNgay = d.DuKienTuNgay,
            DuKienDenNgay = d.DuKienDenNgay,

            TrangThaiId = 0,
            IsXacNhan = true,
            IsKeHoach = 1
        };

        return e;
    }

    // ==========================================================
    // 3.2) Validate tối thiểu cho import
    // ==========================================================
    private static void ValidateImportRow(PostQuanLyCongViecRequest request)
    {
        if (string.IsNullOrWhiteSpace(request.TenCongViec))
            throw new Exception("Tên công việc bắt buộc nhập (TenCongViec).");

        if (!request.DuKienTuNgay.HasValue)
            throw new Exception("Dự kiến từ ngày không được để trống (DuKienTuNgay).");

        if (!request.DuKienDenNgay.HasValue)
            throw new Exception("Dự kiến đến ngày không được để trống (DuKienDenNgay).");

        if (request.DuAnId == null || request.DuAnId == Guid.Empty)
            throw new Exception("Dự án bắt buộc chọn (DuAnId).");

        if (request.GiaiDoanId == null || request.GiaiDoanId == Guid.Empty)
            throw new Exception("Giai đoạn bắt buộc chọn (GiaiDoanId).");
    }

    // ==========================================================
    // 3.3) TÁCH logic InsertKeHoach -> build entity (không commit)
    //      (copy từ InsertKeHoach của anh và giữ nguyên logic)
    // ==========================================================
    private ENTITIES.DBContent.DUAN_QUANLYCONGVIEC BuildEntityForInsertKeHoach(PostQuanLyCongViecRequest request)
    {
        var add = _mapper.Map<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>(request);

        // giữ y chang logic anh: TienDo /= 100 (nếu null thì tránh lỗi)
        if (add.TienDo.HasValue) add.TienDo /= 100;

        // ===== logic assign/trạng thái y chang =====
        if (add.NguoiThucHienId is not null && add.NguoiThucHienId != Guid.Empty && add.AssignTo is null)
        {
            add.TrangThaiId = add.TrangThaiId == 1 ? 2 : add.TrangThaiId;
            add.AssignTo = request.NguoiThucHienId;
        }
        if (add.AssignTo != null && add.NguoiThucHienId == null)
        {
            add.TrangThaiId = add.TrangThaiId == 1 ? 2 : add.TrangThaiId;
            if (add.TrangThaiId == 1) add.TrangThaiId = 2;
            add.NguoiThucHienId = add.AssignTo;
        }
        if (add.AssignTo != null)
        {
            add.TrangThaiId = 2;
        }
        var now = DateTime.Now;
        if (!request.DuKienTuNgay.HasValue) request.DuKienTuNgay = now;
        if (!request.DuKienDenNgay.HasValue) request.DuKienDenNgay = request.DuKienTuNgay.Value.AddDays(7);

        // nếu muốn: đảm bảo Den >= Tu
        if (request.DuKienDenNgay < request.DuKienTuNgay)
            request.DuKienDenNgay = request.DuKienTuNgay.Value.AddDays(7);
        // ===== logic ngày y chang =====
        DateTime today = DateTime.Today;

        var cf = _unitOfWork.GetRepository<ENTITIES.DBContent.SYS_CONFIG>()
                            .GetAll()
                            .FirstOrDefault();

        var songaytoida = cf?.NgayNhapViecToiDa ?? 2;
        DateTime minTuNgay = today.AddDays(-songaytoida);


        if (request.DuKienTuNgay.HasValue)
        {
            var tuNgay = request.DuKienTuNgay.Value;
            if (tuNgay.Date < minTuNgay) tuNgay = minTuNgay;
            add.DuKienTuNgay = tuNgay;
        }
        else
        {
            add.DuKienTuNgay = minTuNgay;
        }

        if (request.DuKienDenNgay.HasValue)
        {
            var denNgay = request.DuKienDenNgay.Value;
            if (denNgay.Date < today) denNgay = denNgay.Date;   // 11/12/2026 (2): giữ hạn lùi như đã nhập, chỉ ngày (KPI tính hạn = ngày tạo)
            add.DuKienDenNgay = denNgay;
        }
        else
        {
            add.DuKienDenNgay = today;   // 11/12/2026: chỉ ngày
        }

        if (add.DuKienTuNgay.HasValue && add.DuKienDenNgay.HasValue &&
            add.DuKienTuNgay.Value > add.DuKienDenNgay.Value)
        {
            add.DuKienTuNgay = add.DuKienDenNgay;
        }

        // ===== audit y chang =====
        var user = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";
        add.NguoiTao = user;
        add.NgayTao = DateTime.Now;
        add.NguoiSua = user;
        add.NgaySua = DateTime.Now;

        // ===== ép IsKeHoach =====
        add.IsKeHoach = 1;

        // Nếu Id rỗng thì sinh (để tránh trùng)
        if (add.Id == Guid.Empty) add.Id = Guid.NewGuid();

        // cờ active/deleted nếu FE không set
        // (tuỳ hệ thống anh, nếu DB bắt buộc set)
        // add.IsActived = true; add.IsDeleted = false;

        return add;
    }


    #endregion


    #region GetInfoCongViec
    public BaseResponse<PostQuanLyCongViecRequest> GetInfoCongViec(GetByIdRequest request)
    {
        var response = new BaseResponse<PostQuanLyCongViecRequest>();
        try
        {
            var result = new PostQuanLyCongViecRequest();
            var data = _unitOfWork
                .GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>()
                .Find(x => x.Id == request.Id);
            var listchungtu = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_QUANLYCONGVIEC_CHUNGTU>().GetAll(x => x.LienKetId == request.Id).ToList();
            var currentUser = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
                .Find(x => x.UserName == _contextAccessor.HttpContext.User.Identity.Name);


            if (data is null)
            {
                result.Id = Guid.NewGuid();
                result.IsEdit = false;
                var cf = _unitOfWork.GetRepository<ENTITIES.DBContent.SYS_CONFIG>()
                          .GetAll()
                          .FirstOrDefault();
                var songaytoida = cf?.NgayNhapViecToiDa ?? 2;
                result.NgayNhapViecToiDa = songaytoida;
                result.NguoiThucHienId = currentUser.Id;

            }
            else
            {
                result = _mapper.Map<PostQuanLyCongViecRequest>(data);
                var cf = _unitOfWork.GetRepository<ENTITIES.DBContent.SYS_CONFIG>()
                           .GetAll()
                           .FirstOrDefault();
                var songaytoida = cf?.NgayNhapViecToiDa ?? 2;
                result.NgayNhapViecToiDa = songaytoida;
                var nguoiThucHienUser = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
                    .Find(x => x.Id == result.NguoiThucHienId && result.NguoiThucHienId != null);
                // Kiểm tra nếu Công Việc đang ở trạng thái Hoàn thành
                // Thì chỉ có Trưởng Phòng hoặc CEO mới có quyền cập nhật công việc


                var userName = _contextAccessor.HttpContext.User.Identity.Name;
                var me = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == userName);
                if (me == null)
                {
                    throw new Exception("Không tồn tại dữ liệu");
                }
                result.IsCEO = LaCeoCV;
                //result.IsEdit
                result.IsTruongPhong = false;

                var nth = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.Id == data.NguoiThucHienId);

                if (nth != null && nth.NguoiQuanLyId.HasValue && nth.NguoiQuanLyId.Value == me.Id || LaCeoCV)
                {

                    result.IsTruongPhong = true;
                }
                result.CurrentId = me.Id;
                result.NguoiQuanLyId = nth?.NguoiQuanLyId;




                result.IsEdit = true;
                result.TienDo *= 100;
                //map chung tu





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
    #endregion

    #region GetListDuyetCongViecCon
    public BaseResponse<GetListPagingResponse> GetListDuyetCongViecCon(GetListQuanLyCongViecRequest request)
    {
        var response = new BaseResponse<GetListPagingResponse>();
        try
        {
            var userName = _contextAccessor.HttpContext.User.Identity.Name;
            var me = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == userName);
            if (me == null)
            {
                throw new Exception("Không tồn tại dữ liệu");
            }
            SqlParameter iTotalRow = new()
            {
                ParameterName = "@oTotalRow",
                SqlDbType = System.Data.SqlDbType.BigInt,
                Direction = System.Data.ParameterDirection.Output
            };
            var parameters = new[]
            {
                new SqlParameter("@iCongViecId",
                    request.CongViecId.HasValue ? request.CongViecId : DBNull.Value),
                new SqlParameter("@iUserNameId", me.Id),
                 new SqlParameter("@iPageIndex", request.PageIndex),
                new SqlParameter("@iRowsPerPage", request.RowPerPage),
                iTotalRow


            };

            var result = _unitOfWork.GetRepository<PostQuanLiCongViec_ChiTietRequest>()
            .ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_CHITIET_GetPaging_Duyet", parameters)
            .ToList();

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

    #region GetListEditCongViecCon
    public BaseResponse<GetListPagingResponse> GetListEditCongViecCon(GetListQuanLyCongViecRequest request)
    {
        var response = new BaseResponse<GetListPagingResponse>();
        try
        {
            var userName = _contextAccessor.HttpContext.User.Identity.Name;
            var me = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == userName);
            if (me == null)
            {
                throw new Exception("Không tồn tại dữ liệu");
            }
            SqlParameter iTotalRow = new()
            {
                ParameterName = "@oTotalRow",
                SqlDbType = System.Data.SqlDbType.BigInt,
                Direction = System.Data.ParameterDirection.Output
            };
            var parameters = new[]
            {
                new SqlParameter("@iCongViecId",
                    request.CongViecId.HasValue ? request.CongViecId : DBNull.Value),
                new SqlParameter("@iUserNameId", me.Id),
                 new SqlParameter("@iPageIndex", request.PageIndex),
                new SqlParameter("@iRowsPerPage", request.RowPerPage),
                iTotalRow


            };

            var result = _unitOfWork.GetRepository<PostQuanLiCongViec_ChiTietRequest>()
            .ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_CHITIET_GetPaging_Edit", parameters)
            .ToList();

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

    #region UpdateCongViecCon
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

    public BaseResponse<MODELQuanLyCongViec> UpdateDanhSachCongViecCon(PostQuanLyCongViecRequest request)
    {
        var response = new BaseResponse<MODELQuanLyCongViec>();
        try
        {
            var userName = _contextAccessor.HttpContext.User.Identity.Name;
            var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Find(x => x.Id == request.Id);
            var currentUser = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
                    .Find(x => x.UserName == userName);

            if (update is not null)
            {


                #region update duyet cong viec

                if (request.listCongViecChiTiet.Count() > 0)
                {
                    if (request.listCongViecChiTiet.Any(x => (string.IsNullOrEmpty(x.LyDoOT) || string.IsNullOrEmpty(x.LyDoOT)) && x.IsOT))
                    {
                        throw new Exception("Lý do OT không được rỗng khi chọn OT");
                    }

                    var ListChiTietConHienTai = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_CHITIET>().GetAll(x => x.CongViecId == request.Id && x.IsDeleted != true).ToList();
                    KiemTranGioDong(request.listCongViecChiTiet, ListChiTietConHienTai);   // 13/12/2026 P0-E: trần 16 giờ / dòng

                    foreach (var item in request.listCongViecChiTiet)
                    {
                        var datachild_update = ListChiTietConHienTai.Find(x => x.Id == item.Id && x.IsDeleted != true);
                        if (datachild_update != null)
                        {
                            datachild_update.TenCongViecCon = item.TenCongViecCon;


                            if (item.NgayHoanThanh.HasValue)
                            {
                                DateTime actualFinish = item.NgayHoanThanh.Value;
                                DateTime defaultDate = update.DuKienTuNgay ?? DateTime.Now;

                                if (update.DuKienTuNgay.HasValue && actualFinish < update.DuKienTuNgay.Value)
                                {

                                    datachild_update.NgayHoanThanh = update.DuKienTuNgay.Value;
                                }
                                else
                                {

                                    datachild_update.NgayHoanThanh = actualFinish;
                                }
                            }
                            else
                            {

                                datachild_update.NgayHoanThanh = update.DuKienTuNgay ?? DateTime.Now;
                            }

                            datachild_update.SoGioCong = item.SoGioCong;

                            datachild_update.TrangThaiId = 8;
                            datachild_update.IsOT = item.IsOT;
                            datachild_update.LyDoOT = item.LyDoOT;
                            datachild_update.NguoiTao = update.NguoiTao;
                            datachild_update.NguoiSua = update.NguoiSua;

                            datachild_update.Weight = item.Weight;
                            datachild_update.ReturnCount = item.ReturnCount;
                            datachild_update.BlockedFlag = item.BlockedFlag;
                            datachild_update.Weight = item.Weight;
                            datachild_update.NguoiSua = currentUser.UserName;

                            _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_CHITIET>().Update(datachild_update);
                        }
                    }
                    _unitOfWork.Commit();
                }
                #endregion

                #region Update Cong viec chinh
                var oldLat = update.LAT;
                var oldLon = update.LON;
                _mapper.Map(request, update);
                update.LAT = oldLat;
                update.LON = oldLon;

                update.TienDo /= 100;


                if (request.listCongViecChiTiet.Count() > 0 || request.listCongViecChiTiet.Count() == 0)
                {
                    update.SoGioThucTe = 0;
                    update.TongThoiGianThucHien = 0;
                    double sumtongthoigianloi = 0;
                    var listCongViecChiTiet = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_CHITIET>().GetAll(x => x.CongViecId == request.Id && x.IsDeleted != true);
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

                }

                update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;

                update.NgaySua = DateTime.Now;


                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Update(update);
                _unitOfWork.Commit();
                #endregion
                response.Data = _mapper.Map<MODELQuanLyCongViec>(update);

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
    #region PheDuyetCongViecCon
    public BaseResponse<string> PheDuyetCongViecCon(GetByIdRequest request)
    {
        var response = new BaseResponse<string>();
        response.Data = "";
        try
        {
            var updatecvct = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_CHITIET>().Find(x => x.Id == request.Id);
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
            if (nth != null && (nth.NguoiQuanLyId == currentUser.Id || LaCeoCV))
            {
                updatecvct.TrangThaiId = 6;
                updatecvct.NgaySua = DateTime.Now;
                updatecvct.NguoiSua = currentUser.UserName;
                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_CHITIET>().Update(updatecvct);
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
    #region XoaCongViecCon
    public BaseResponse<string> XoaCongViecCon(GetByIdRequest request)
    {
        var response = new BaseResponse<string>();
        response.Data = "";
        try
        {
            var updatecvct = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_CHITIET>().Find(x => x.Id == request.Id);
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
            if (nth != null && (nth.NguoiQuanLyId == currentUser.Id || nth.Id == currentUser.Id || LaCeoCV))
            {
                updatecvct.IsDeleted = true;
                updatecvct.NgayXoa = DateTime.Now;
                updatecvct.NguoiXoa = currentUser.UserName;
                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_CHITIET>().Update(updatecvct);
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

    #region CapNhatCongViecCon
    #region CapNhatTruongViecCon (02/12/2026 — tự lưu từng trường)
    /// <summary>
    /// Ghi ĐÚNG MỘT trường cho từng việc con trong request.Ids. Quyền (kiểm ở máy chủ): CHỈ AssignTo của công việc chính (người dùng chốt 02/12/2026);
    /// công việc đã Hoàn thành → không sửa; giờ công đã duyệt (DuyetGio = 1) → chỉ ceo sửa giờ/ngày.
    /// Sau khi ghi: tính lại giờ công công việc chính (UpdateGioCongCongViecChinh) như API cũ.
    /// </summary>
    public BaseResponse<List<CapNhatTruongViecConKetQua>> CapNhatTruongViecCon(CapNhatTruongViecConRequest request)
    {
        var response = new BaseResponse<List<CapNhatTruongViecConKetQua>> { Data = new List<CapNhatTruongViecConKetQua>() };
        try
        {
            var truong = (request?.Truong ?? "").Trim();
            var cho = new HashSet<string>(StringComparer.OrdinalIgnoreCase) { "TenCongViecCon", "TrangThaiId", "NgayHoanThanh", "SoGioCong", "Weight", "Priority", "BlockedFlag", "IsOT", "LyDoOT" };
            if (!cho.Contains(truong)) throw new Exception("Trường không được phép cập nhật nhanh: " + truong);
            var ids = (request.Ids ?? new List<Guid>()).Where(x => x != Guid.Empty).Distinct().ToList();
            if (ids.Count == 0 || ids.Count > 500) throw new Exception("Danh sách việc con không hợp lệ.");

            var giaTri = request.GiaTri?.Trim();
            var vi = CultureInfo.InvariantCulture;
            // Kiểm & đổi kiểu giá trị TRƯỚC khi ghi (sai → không ghi gì)
            string? ten = null; int? trangThai = null; DateTime? ngay = null; double? so = null; int? uuTien = null; bool? co = null;
            switch (truong.ToLowerInvariant())
            {
                case "tencongvieccon":
                    if (string.IsNullOrWhiteSpace(giaTri)) throw new Exception("Tên việc con không được để trống.");
                    ten = giaTri.Length > 500 ? giaTri.Substring(0, 500) : giaTri; break;
                case "trangthaiid":
                    if (!int.TryParse(giaTri, out var tt) || tt < 1 || tt > 9) throw new Exception("Trạng thái không hợp lệ.");
                    trangThai = tt; break;
                case "ngayhoanthanh":
                    if (!DateTime.TryParseExact(giaTri, new[] { "yyyy-MM-dd", "yyyy-MM-ddTHH:mm:ss", "dd/MM/yyyy" }, vi, DateTimeStyles.None, out var nd)) throw new Exception("Ngày hoàn thành không hợp lệ (việc con bắt buộc có ngày).");
                    ngay = nd.Date; break;
                case "sogiocong":
                case "weight":
                    if (!double.TryParse((giaTri ?? "").Replace(',', '.'), NumberStyles.Float, vi, out var d) || d < 0 || d > 1000) throw new Exception("Giá trị số không hợp lệ.");
                    so = Math.Round(d, 2); break;
                case "priority":
                    if (!int.TryParse(giaTri, out var p) || p < 1 || p > 5) throw new Exception("Mức ưu tiên phải từ 1 đến 5.");
                    uuTien = p; break;
                case "blockedflag":
                case "isot":
                    if (!bool.TryParse(giaTri, out var b)) throw new Exception("Giá trị đúng/sai không hợp lệ.");
                    co = b; break;
                case "lydoot":
                    break;
            }

            var userName = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "";
            var me = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == userName);
            if (me == null) throw new Exception("Không xác định được tài khoản đăng nhập.");
            bool laCeo = LaCeoCV;

            var repoCt = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC_CHITIET>();
            var cts = repoCt.GetAll(x => ids.Contains(x.Id) && x.IsDeleted != true).ToList();
            var cvIds = cts.Select(x => x.CongViecId).Distinct().ToList();
            var cvs = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>().GetAll(x => cvIds.Contains(x.Id)).ToList().ToDictionary(x => x.Id);

            var daSua = new HashSet<Guid>();
            foreach (var id in ids)
            {
                var kq = new CapNhatTruongViecConKetQua { Id = id };
                response.Data.Add(kq);
                var ct = cts.FirstOrDefault(x => x.Id == id);
                if (ct == null) { kq.Loi = "Không tìm thấy việc con."; continue; }
                if (!cvs.TryGetValue(ct.CongViecId, out var cv)) { kq.Loi = "Không tìm thấy công việc chính."; continue; }
                // NGUYÊN TẮC (người dùng 02/12/2026): CHỈ người đang được chuyển xử lý (AssignTo) của công việc chính mới thao tác
                if (cv.AssignTo != me.Id) { kq.Loi = "Chỉ người đang được chuyển xử lý (AssignTo) của công việc mới được sửa việc con."; continue; }
                if (cv.TrangThaiId == 6) { kq.Loi = "Công việc đã hoàn thành — không sửa việc con."; continue; }
                if ((so.HasValue && truong.Equals("SoGioCong", StringComparison.OrdinalIgnoreCase) || ngay.HasValue) && ct.DuyetGio == 1 && !laCeo) { kq.Loi = "Giờ công việc con đã duyệt — chỉ CEO được sửa giờ/ngày."; continue; }

                switch (truong.ToLowerInvariant())
                {
                    case "tencongvieccon": ct.TenCongViecCon = ten!; break;
                    case "trangthaiid": ct.TrangThaiId = trangThai!.Value; break;
                    case "ngayhoanthanh": ct.NgayHoanThanh = ngay!.Value; break;
                    case "sogiocong": ct.SoGioCong = so; break;
                    case "weight": ct.Weight = so; break;
                    case "priority": ct.Priority = uuTien; break;
                    case "blockedflag": ct.BlockedFlag = co; break;
                    case "isot": ct.IsOT = co!.Value; break;
                    case "lydoot": ct.LyDoOT = string.IsNullOrWhiteSpace(giaTri) ? null : (giaTri.Length > 1000 ? giaTri.Substring(0, 1000) : giaTri); break;
                }
                ct.NgaySua = DateTime.Now;
                ct.NguoiSua = userName;
                repoCt.Update(ct);
                kq.Ok = true;
                daSua.Add(ct.CongViecId);
            }
            if (daSua.Count > 0)
            {
                _unitOfWork.Commit();
                foreach (var cvId in daSua) UpdateGioCongCongViecChinh(cvId);
                var cvMoi = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>().GetAll(x => daSua.Contains(x.Id)).ToList().ToDictionary(x => x.Id, x => x.SoGioThucTe);
                foreach (var kq in response.Data.Where(x => x.Ok))
                {
                    var ct = cts.First(x => x.Id == kq.Id);
                    if (cvMoi.TryGetValue(ct.CongViecId, out var g)) kq.SoGioThucTeCha = g;
                }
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

    public BaseResponse<string> CapNhatCongViecCon(PostQuanLiCongViec_ChiTietRequest request)
    {
        var response = new BaseResponse<string>();
        response.Data = "";
        try
        {
            var userName = _contextAccessor.HttpContext.User.Identity.Name;
            var currentUser = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
                    .Find(x => x.UserName == userName);
            var updatecvct = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_CHITIET>().Find(x => x.Id == request.Id);
            if (updatecvct is null)
            {
                return response;
            }

            var cv = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Find(x => x.Id == updatecvct.CongViecId);
            if (cv == null)
            {
                return response;
            }


            var nth = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
                    .Find(x => x.Id == cv.NguoiThucHienId);
            if (nth != null && (nth.NguoiQuanLyId == currentUser.Id || LaCeoCV || nth.Id == currentUser.Id))
            {
                updatecvct.NgaySua = DateTime.Now;
                updatecvct.NguoiSua = userName;
                _mapper.Map(request, updatecvct);
                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_CHITIET>().Update(updatecvct);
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

    #region
    public BaseResponse<MODELThongKeXuLy> ThongKeXuLyCongViec(GetListQuanLyCongViecRequest request)
    {
        var response = new BaseResponse<MODELThongKeXuLy>();

        try
        {
            var userName = _contextAccessor.HttpContext?.User?.Identity?.Name;
            if (string.IsNullOrWhiteSpace(userName))
                throw new Exception("Không xác định được tài khoản đăng nhập");

            userName = userName.Trim();

            var me = _unitOfWork.GetRepository<TAIKHOAN>()
                .Find(x => x.UserName.ToLower() == userName.ToLower());

            if (me == null)
                throw new Exception("Không tồn tại dữ liệu");

            var parameters = new[]
            {
            new SqlParameter("@iDuAnId", (object?)request.DuAnId ?? DBNull.Value),
            new SqlParameter("@iGiaiDoanId", (object?)request.GiaiDoanId ?? DBNull.Value),
            new SqlParameter("@iUserNameId", me.Id),
            new SqlParameter("@iCongViecTrongGiaiDoanId", (object?)request.CongViecTrongGiaiDoanId ?? DBNull.Value),
            new SqlParameter("@iTrangThaiId", (object?)request.TrangThaiId ?? DBNull.Value),
            new SqlParameter("@iTuNgay", (object?)request.TuNgay ?? DBNull.Value),
            new SqlParameter("@iDenNgay", (object?)request.DenNgay ?? DBNull.Value),
            new SqlParameter("@iNguoiThucHienId", (object?)request.NguoiThucHienId ?? DBNull.Value),
            new SqlParameter("@iNguoiKiemTraId", (object?)request.NguoiKiemTraId ?? DBNull.Value),
            new SqlParameter("@iAssignTo", (object?)request.AssignTo ?? DBNull.Value),

            new SqlParameter
            {
                ParameterName = "@iChuDauTu",
                SqlDbType = SqlDbType.NVarChar,
                Size = -1,
                Value = string.IsNullOrWhiteSpace(request.ChuDauTu)
                    ? DBNull.Value
                    : request.ChuDauTu.Trim()
            }
        };

            var result = _unitOfWork.GetRepository<MODELThongKeXuLy>()
                .ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_ThongKeXuLyCongViec", parameters)
                .FirstOrDefault();

            response.Data = result ?? new MODELThongKeXuLy();
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    #endregion

    #region PostCongViecConNew
    public BaseResponse<string> PostCongViecConNew(PostQuanLiCongViec_ChiTietRequest request)
    {
        var response = new BaseResponse<string>();
        response.Data = "";
        try
        {
            var userName = _contextAccessor.HttpContext?.User?.Identity?.Name;
            var cv = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Find(x => x.Id == request.CongViecId);
            if (cv == null)
            {
                return response;
            }
            var currentUser = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
                   .Find(x => x.UserName == userName);
            var nth = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
                    .Find(x => x.Id == cv.NguoiThucHienId);
            if (nth != null && (nth.NguoiQuanLyId == currentUser.Id || LaCeoCV || nth.Id == currentUser.Id))
            {
                var add = _mapper.Map<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_CHITIET>(request);
                if (add.Id == Guid.Empty) add.Id = Guid.NewGuid();
                if (add.LAT.HasValue) add.LAT = Math.Round(add.LAT.Value, 8);
                if (add.LON.HasValue) add.LON = Math.Round(add.LON.Value, 8);
                add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgayTao = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgaySua = DateTime.Now;
                add.TrangThaiId = 3;
                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_CHITIET>().Add(add);

                _unitOfWork.Commit();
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



    #region Cay luan chuyen/cay thoi gian
    /// <summary>
    /// GetLuanChuyenCongViec
    /// </summary>
    /// <param name="congViecId"></param>
    /// <returns></returns>
    public BaseResponse<LuanChuyenCongViecVm> GetLuanChuyenCongViec(GetByIdRequest param)
    {
        var response = new BaseResponse<LuanChuyenCongViecVm>();
        try
        {
            if (param == null || !param.Id.HasValue)
                return response;
            var congViecId = param.Id.Value;

            var model = GetThongTinCongViec(congViecId);
            model.Events = GetEvents(congViecId);
            response.Data = model;
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;

    }
    /// <summary>
    /// GetTreeLuanChuyen
    /// </summary>
    /// <param name="congViecId"></param>
    /// <returns></returns>
    public BaseResponse<List<TreeLuanChuyenNodeDto>> GetTreeLuanChuyen(GetByIdRequest param)
    {
        var response = new BaseResponse<List<TreeLuanChuyenNodeDto>>();
        try
        {
            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
            var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);
            if (me != null)
            {
                userName = me.UserName;
            }

            if (param == null || !param.Id.HasValue)
                return response;
            var congViecId = param.Id.Value;

            var list = new List<TreeLuanChuyenNodeDto>();

            var parameters = new[]
            {
                new SqlParameter("@iUserNameId", me?.Id),
                new SqlParameter("@iCongViecId",congViecId)
            };

            list = _unitOfWork.GetRepository<TreeLuanChuyenNodeDto>()
            .ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_GetTreeLuanChuyen", parameters)
            .ToList();
            response.Data = list;
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }

    public BaseResponse<List<TreeLuanChuyenDuAnItem>> GetChiTietHoatDongDuAn(GetByIdRequest param)
    {

        BaseResponse<List<TreeLuanChuyenDuAnItem>> response = new BaseResponse<List<TreeLuanChuyenDuAnItem>>();
        try
        {


            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
            var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);

            var parameters = new[]
            {
                  new SqlParameter("@iUserNameId", me.Id),
                  new SqlParameter("@iDuAnId",
                    param.Id.HasValue ? param.Id : DBNull.Value)

            };

            var result = _unitOfWork.GetRepository<TreeLuanChuyenDuAnItem>()
                .ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_GetTreeLuanChuyen_DuAn", parameters)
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
    private LuanChuyenCongViecVm GetThongTinCongViec(Guid congViecId)
    {

        var parameters = new[]
        {
                new SqlParameter("@Id",congViecId)
        };
        var result = new LuanChuyenCongViecVm();
        var list = _unitOfWork.GetRepository<LuanChuyenCongViecVm>()
        .ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_GetThongTinById", parameters)
        .ToList();
        if (list.Count > 0)
            result = list.FirstOrDefault();
        return result;
    }

    private List<LuanChuyenEventVm> GetEvents(Guid congViecId)
    {
        var list = new List<LuanChuyenEventVm>();
        var parameters = new[]
        {
                new SqlParameter("@iCongViecId",congViecId)
            };

        list = _unitOfWork.GetRepository<LuanChuyenEventVm>()
        .ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_GetLuanChuyen", parameters)
        .ToList();

        return list;


    }
    #endregion


    #region kanban version 2
    #region Ghi lịch sử xác nhận / đổi trạng thái công việc (đánh giá Hhq - 26/11/2026)
    /// <summary>
    /// Ghi DUAN_QUANLYCONGVIEC_LICHSU khi công việc được XÁC NHẬN lần đầu (IsXacNhan false→true)
    /// và khi ĐỔI TRẠNG THÁI. Người xác nhận ban đầu = người quyết định hoàn thành trong đánh giá.
    /// Chỉ Add, không Commit (người gọi Commit); lỗi ghi lịch sử không làm hỏng thao tác lưu chính.
    /// </summary>
    private void GhiLichSuXacNhanTrangThai(ENTITIES.DBContent.DUAN_QUANLYCONGVIEC cv, int? trangThaiCu, bool daXacNhanTruoc, string nguon)
    {
        try
        {
            if (cv == null) return;
            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
            var me = string.IsNullOrWhiteSpace(userName) ? null
                : _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);
            var repo = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LICHSU>();
            if (!daXacNhanTruoc && cv.IsXacNhan)
            {
                repo.Add(new ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LICHSU
                {
                    Id = Guid.NewGuid(), CongViecId = cv.Id, TrangThaiCu = trangThaiCu, TrangThaiMoi = cv.TrangThaiId,
                    NguoiThucHienId = cv.NguoiThucHienId, NguoiKiemTraId = cv.NguoiKiemTraId,
                    NoiDung = $"[XACNHAN] Xác nhận công việc ({nguon}) bởi {userName}.",
                    CreatedBy = me?.Id, CreatedDate = DateTime.Now
                });
            }
            if (trangThaiCu != cv.TrangThaiId)
            {
                repo.Add(new ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LICHSU
                {
                    Id = Guid.NewGuid(), CongViecId = cv.Id, TrangThaiCu = trangThaiCu, TrangThaiMoi = cv.TrangThaiId,
                    NguoiThucHienId = cv.NguoiThucHienId, NguoiKiemTraId = cv.NguoiKiemTraId,
                    NoiDung = $"[TRANGTHAI] Chuyển trạng thái {trangThaiCu} → {cv.TrangThaiId} ({nguon}) bởi {userName}.",
                    CreatedBy = me?.Id, CreatedDate = DateTime.Now
                });
            }
        }
        catch { /* không chặn thao tác lưu */ }
    }
    #endregion

    private CurrentUserContext GetCurrentUserContext()
    {
        var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;

        if (string.IsNullOrWhiteSpace(userName))
            return new CurrentUserContext();

        var repo = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>();

        var me = repo
            .GetAll(x => x.UserName != null && x.UserName.ToLower() == userName.ToLower())
            .FirstOrDefault();

        if (me == null)
            return new CurrentUserContext();

        return new CurrentUserContext
        {
            UserId = me.Id,
            IsTruongPhong = repo.GetAll(x => x.NguoiQuanLyId == me.Id && !x.IsDeleted).Any(),
            IsAdmin = LaCeoCV
        };
    }

    public BaseResponse<CurrentUserContext> GetCurrentUserCongViec()
    {
        try
        {
            return new BaseResponse<CurrentUserContext>
            {
                Data = GetCurrentUserContext(),
                Error = false,
                Message = "OK"
            };
        }
        catch (Exception ex)
        {
            return new BaseResponse<CurrentUserContext>
            {
                Error = true,
                Message = ex.Message,
                Data = new CurrentUserContext()
            };
        }
    }
    public BaseResponse<List<KanbanBoardItemDto>> GetBoardAsync(KanbanBoardFilterRequest request)
    {

        BaseResponse<List<KanbanBoardItemDto>> response = new BaseResponse<List<KanbanBoardItemDto>>();
        try
        {

            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
            var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);
            var isLeader = LaCeoCV;
            var parameters = new[]
            {

                  new SqlParameter("@DuAnId", request.DuAnId),
                   new SqlParameter("@Keyword",request.Keyword),
                    new SqlParameter("@NguoiThucHienId", request.NguoiThucHienId),
                   new SqlParameter("@NguoiKiemTraId",request.NguoiKiemTraId),
                   new SqlParameter("@AssignTo",request.AssignTo),
                               new SqlParameter("@CongViecId",request.CongViecId),
                                   new SqlParameter("@TrangThaiId",request.TrangThaiId),
                               new SqlParameter("@ChiQuaHan",request.ChiQuaHan),
                                   new SqlParameter("@ChiViecCuaToi",request.ChiViecCuaToi),
                               new SqlParameter("@CurrentUserId",me.Id),
                               new SqlParameter("@AnHoanThanh",request.AnHoanThanh),
                               new SqlParameter("@OnlyParent",request.OnlyParent),
                               new SqlParameter("@TakePerColumn",request.TakePerColumn)
            };

            var result = _unitOfWork.GetRepository<KanbanBoardItemDto>()
              .ExcuteStoredProcedure("sp_QCVPRO_KanbanBoard_Fast", parameters).ToList();

            response.Data = result;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    public BaseResponse<List<KanbanUserDto>> GetUsersAsync(Guid? duAnId)
    {

        BaseResponse<List<KanbanUserDto>> response = new BaseResponse<List<KanbanUserDto>>();
        try
        {

            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
            var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);
            var isLeader = LaCeoCV;


            var result = _unitOfWork.GetRepository<TAIKHOAN>().GetAll(x => !x.IsDeleted)
                .OrderBy(x => x.UserName)
                .Select(x => new KanbanUserDto
                {
                    Id = x.Id,
                    TenGoi = x.UserName
                })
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

    public BaseResponse<KanbanTaskDetailDto> GetTaskDetailAsync(Guid? id)
    {

        BaseResponse<KanbanTaskDetailDto> response = new BaseResponse<KanbanTaskDetailDto>();
        try
        {
            var entity = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Find(x => x.Id == id);
            if (entity == null) return null;

            var tenCha = entity.CongViecLienQuanId.HasValue
                ? _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().GetAll(x => x.Id == entity.CongViecLienQuanId.Value).Select(x => x.TenCongViec).FirstOrDefault()
                : null;

            var tenNTH = entity.NguoiThucHienId.HasValue
                ? _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => x.Id == entity.NguoiThucHienId.Value).Select(x => x.UserName).FirstOrDefault()
                : null;


            var tenNKT = entity.NguoiKiemTraId.HasValue
            ? _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => x.Id == entity.NguoiKiemTraId.Value).Select(x => x.UserName).FirstOrDefault()
            : null;

            var subTaskEntities = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>().GetAll(x => !x.IsDeleted)
            .Where(x => x.CongViecLienQuanId == entity.Id)
                .OrderBy(x => x.TrangThaiId)
                .ThenBy(x => x.DuKienDenNgay)
          .ToList();


            var subTasks = new List<KanbanBoardItemDto>();
            var idNguoi = subTaskEntities.SelectMany(x => new[] { x.NguoiThucHienId, x.NguoiKiemTraId }).Where(x => x.HasValue).Select(x => x!.Value).Distinct().ToList();
            var tenNguoi = idNguoi.Count == 0 ? new Dictionary<Guid, string>() : _unitOfWork.GetRepository<TAIKHOAN>().GetAll(t => idNguoi.Contains(t.Id)).Select(t => new { t.Id, t.UserName }).ToList().ToDictionary(t => t.Id, t => t.UserName);
            foreach (var x in subTaskEntities)
            {
                var xNTH = x.NguoiThucHienId.HasValue ? tenNguoi.GetValueOrDefault(x.NguoiThucHienId.Value) : null;
                var xNKT = x.NguoiKiemTraId.HasValue ? tenNguoi.GetValueOrDefault(x.NguoiKiemTraId.Value) : null;

                subTasks.Add(new KanbanBoardItemDto
                {
                    Id = x.Id,
                    TenCongViec = x.TenCongViec,
                    TrangThaiId = x.TrangThaiId,
                    NguoiThucHienId = x.NguoiThucHienId,
                    TenNguoiThucHien = xNTH,
                    NguoiKiemTraId = x.NguoiKiemTraId,
                    TenNguoiKiemTra = xNKT,
                    DuKienDenNgay = x.DuKienDenNgay,
                    PhanTramHoanThanh = (decimal)x.TienDo,
                    IsSubTask = 1,
                    IsQuaHan = x.DuKienDenNgay.HasValue && x.TrangThaiId != 6 && x.DuKienDenNgay.Value.Date < DateTime.Now.Date ? 1 : 0
                });
            }

            var parameters = new[]
            {

                               new SqlParameter("@CongViecId",id),
                                   new SqlParameter("@Top",10),

            };

            var histories = _unitOfWork.GetRepository<KanbanTaskHistoryDto>()
              .ExcuteStoredProcedure("sp_QCVPRO_KanbanTaskHistory_GetByCongViecId", parameters).ToList();


            var result = new KanbanTaskDetailDto
            {
                Id = entity.Id,

                TenCongViec = entity.TenCongViec ?? string.Empty,
                GhiChu = entity.GhiChu ?? string.Empty,

                TrangThaiId = entity.TrangThaiId,
                TrangThaiText = GetText(entity.TrangThaiId) ?? string.Empty,

                DuAnId = entity.DuAnId,

                TenCongViecCha = tenCha ?? string.Empty,
                TenNguoiThucHien = tenNTH ?? string.Empty,
                TenNguoiKiemTra = tenNKT ?? string.Empty,

                DuKienTuNgay = entity.DuKienTuNgay,
                DuKienDenNgay = entity.DuKienDenNgay,

                GioCongDuKien = entity.GioCongDuKien.HasValue
           ? Convert.ToDecimal(entity.GioCongDuKien.Value)
           : 0,

                SoGioThucTe = entity.SoGioThucTe.HasValue
           ? Convert.ToDecimal(entity.SoGioThucTe.Value)
           : 0,

                PhanTramHoanThanh = entity.TienDo ?? 0,

                SubTasks = subTasks ?? new List<KanbanBoardItemDto>(),
                Histories = histories ?? new List<KanbanTaskHistoryDto>()
            };

            response.Data = result;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    public BaseResponse<bool> CreateChiTietTaskAsync(CreateChiTietTaskRequest request)
    {

        BaseResponse<bool> response = new BaseResponse<bool>();
        var currentUser = GetCurrentUserContext();
        response.Data = false;
        try
        {

            var parent = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Find(x => x.Id == request.ParentTaskId);
            if (parent == null)
            {
                response.Message = "Không tìm thấy công việc cha.";
                return response;
            }


            if (parent.TrangThaiId != (int)TrangThaiCongViec.DangLam)
            {
                response.Message = "Chỉ được tạo công việc chi tiết khi công việc cha đang ở trạng thái Đang làm.";
                return response;
            }


            if (!currentUser.IsTruongPhong && parent.NguoiThucHienId != currentUser.UserId)
            {
                response.Message = "Chỉ người thực hiện hoặc trưởng phòng mới được tạo công việc chi tiết.";
                return response;
            }

            var entity = new DUAN_QUANLYCONGVIEC
            {
                Id = Guid.NewGuid(),
                TenCongViec = request.TenCongViec,
                DuAnId = parent.DuAnId,
                GiaiDoanId = parent.GiaiDoanId,
                CongViecGiaiDoanId = parent.CongViecGiaiDoanId,
                CongViecLienQuanId = parent.Id,
                GhiChu = request.GhiChu,
                NguoiThucHienId = request.NguoiThucHienId ?? currentUser.UserId,
                AssignTo = currentUser.UserId,
                TrangThaiId = (int)TrangThaiCongViec.DangLam,
                DuKienTuNgay = request.DuKienTuNgay,
                DuKienDenNgay = request.DuKienDenNgay,
                GioCongDuKien = request.GioCongDuKien,
                SoGioThucTe = 0,
                TienDo = 0,
                NgayTao = DateTime.Now,
                NgaySua = DateTime.Now

            };

            _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Add(entity);
            _unitOfWork.Commit();



            var history = new ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LICHSU
            {
                Id = Guid.NewGuid(),
                CongViecId = entity.Id,
                TrangThaiMoi = entity.TrangThaiId,
                NguoiThucHienId = entity.NguoiThucHienId,
                NoiDung = $"Tạo công việc chi tiết thuộc công việc cha '{parent.TenCongViec}'.",
                CreatedBy = currentUser.UserId,
                CreatedDate = DateTime.Now
            };
            _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LICHSU>().Add(history);
            _unitOfWork.Commit();

            response.Message = "Đã tạo công việc chi tiết.";
            response.Data = true;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    private string BuildHistoryContent(UpdateTaskStatusRequest request)
    {
        var s = $"Chuyển từ '{GetText(request.FromStatusId)}' sang '{GetText(request.ToStatusId)}'.";
        if (request.NguoiKiemTraId.HasValue) s += " Có phân công người kiểm tra.";
        if (request.NguoiXuLyLoiId.HasValue) s += " Có phân công người xử lý lỗi.";
        if (!string.IsNullOrWhiteSpace(request.GhiChu)) s += " Ghi chú: " + request.GhiChu;
        return s;
    }
    public BaseResponse<Guid> AddHistoryAsync(DUAN_QUANLYCONGVIEC entity, UpdateTaskStatusRequest request)
    {
        BaseResponse<Guid> response = new BaseResponse<Guid>();
        response.Data = Guid.Empty;
        try
        {
            var currentUser = GetCurrentUserContext();
            var add = new ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LICHSU
            {
                Id = Guid.NewGuid(),
                CongViecId = entity.Id,
                TrangThaiCu = request.FromStatusId,
                TrangThaiMoi = request.ToStatusId,
                NguoiThucHienId = entity.NguoiThucHienId,
                NguoiKiemTraId = request.NguoiKiemTraId,
                NguoiXuLyLoiId = request.NguoiXuLyLoiId,
                NoiDung = BuildHistoryContent(request),
                CreatedBy = currentUser.UserId,
                CreatedDate = DateTime.Now
            };
            _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LICHSU>().Add(add);
            _unitOfWork.Commit();

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    public BaseResponse<bool> UpdateStatusAsync(UpdateTaskStatusRequest request)
    {

        BaseResponse<bool> response = new BaseResponse<bool>();
        response.Data = false;
        try
        {
            var currentUser = GetCurrentUserContext();
            var entity = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Find(x => x.Id == request.Id);
            if (entity == null)
            {
                response.Message = "Không tìm thấy công việc.";
                return response;
            }


            if (entity.TrangThaiId != request.FromStatusId)
            {
                response.Message = "Trạng thái hiện tại đã thay đổi, vui lòng tải lại.";
                return response;
            }


            var validate = ValidateTransitionAsync(entity, request);
            if (!validate.Data)
            {

                return validate;
            }

            entity.TrangThaiId = request.ToStatusId;
            entity.NgaySua = DateTime.Now;


            if (request.ToStatusId == (int)TrangThaiCongViec.HoanThanh)
            {
                entity.NgayHoanThanh = DateTime.Now;
                entity.TienDo = 100;
            }

            if (!string.IsNullOrWhiteSpace(request.GhiChu))
            {
                entity.GhiChu = string.IsNullOrWhiteSpace(entity.GhiChu)
                    ? request.GhiChu
                    : entity.GhiChu + Environment.NewLine + request.GhiChu;
            }



            _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Update(entity);
            _unitOfWork.Commit();

            AddHistoryAsync(entity, request);

            response.Message = "Cập nhật trạng thái thành công.";
            response.Data = true;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    public BaseResponse<bool> ValidateTransitionAsync(
    DUAN_QUANLYCONGVIEC entity,
    UpdateTaskStatusRequest request)
    {
        BaseResponse<bool> response = new BaseResponse<bool>
        {
            Data = false,
            Error = false,
            Message = string.Empty
        };

        try
        {
            var currentUser = GetCurrentUserContext();
            if (entity == null)
            {
                response.Message = "Không tìm thấy công việc.";
                return response;
            }

            if (request == null)
            {
                response.Message = "Dữ liệu yêu cầu không hợp lệ.";
                return response;
            }

            // Kiểm tra trạng thái hiện tại của entity có khớp với request không
            if (entity.TrangThaiId != request.FromStatusId)
            {
                response.Message = "Trạng thái hiện tại của công việc đã thay đổi, vui lòng tải lại dữ liệu.";
                return response;
            }

            if (currentUser.IsAdmin)
            {
                response.Data = true;
                return response;
            }

            int from = request.FromStatusId;
            int to = request.ToStatusId;

            bool isTruongPhong = currentUser.IsTruongPhong;
            bool isNguoiThucHien = entity.NguoiThucHienId == currentUser.UserId;
            bool isNguoiKiemTra = entity.NguoiKiemTraId == currentUser.UserId;

            // 1. Mới -> Đã giao
            if (from == 1 && to == 2)
            {
                response.Data = isTruongPhong;
                if (!response.Data)
                    response.Message = "Chỉ trưởng phòng mới được chuyển từ Mới sang Đã giao.";

                return response;
            }

            // 2. Đã giao -> Đang làm
            if (from == 2 && to == 3)
            {
                response.Data = isTruongPhong || isNguoiThucHien;
                if (!response.Data)
                    response.Message = "Chỉ trưởng phòng hoặc người thực hiện mới được chuyển sang Đang làm.";

                return response;
            }

            // 3. Đang làm -> Test
            if (from == 3 && to == 4)
            {
                if (!(isTruongPhong || isNguoiThucHien))
                {
                    response.Data = false;
                    response.Message = "Chỉ người thực hiện hoặc trưởng phòng mới được chuyển sang Test.";
                    return response;
                }

                if (!request.NguoiKiemTraId.HasValue || request.NguoiKiemTraId == Guid.Empty)
                {
                    response.Data = false;
                    response.Message = "Khi chuyển sang Test, bắt buộc chọn người kiểm tra.";
                    return response;
                }

                response.Data = true;
                return response;
            }

            // 4. Test -> Chờ xác nhận
            if (from == 4 && to == 5)
            {
                response.Data = isTruongPhong || isNguoiKiemTra;
                if (!response.Data)
                    response.Message = "Chỉ người kiểm tra hoặc trưởng phòng mới được chuyển sang Chờ xác nhận.";

                return response;
            }

            // 5. Test -> Lỗi
            if (from == 4 && to == 7)
            {
                if (!(isTruongPhong || isNguoiKiemTra))
                {
                    response.Data = false;
                    response.Message = "Chỉ người kiểm tra hoặc trưởng phòng mới được chuyển sang Lỗi / Trả lại.";
                    return response;
                }

                if (!request.NguoiXuLyLoiId.HasValue || request.NguoiXuLyLoiId == Guid.Empty)
                {
                    response.Data = false;
                    response.Message = "Khi chuyển sang Lỗi, bắt buộc chọn người xử lý lỗi.";
                    return response;
                }

                response.Data = true;
                return response;
            }

            // 6. Lỗi -> Sửa lỗi
            if (from == 7 && to == 8)
            {
                response.Data = isTruongPhong || isNguoiThucHien;
                if (!response.Data)
                    response.Message = "Chỉ người xử lý lỗi hoặc trưởng phòng mới được chuyển sang Sửa lỗi.";

                return response;
            }

            // 7. Sửa lỗi -> Test
            if (from == 8 && to == 4)
            {
                if (!(isTruongPhong || isNguoiThucHien))
                {
                    response.Data = false;
                    response.Message = "Chỉ người xử lý lỗi hoặc trưởng phòng mới được chuyển từ Sửa lỗi sang Test.";
                    return response;
                }

                if (!request.NguoiKiemTraId.HasValue || request.NguoiKiemTraId == Guid.Empty)
                {
                    response.Data = false;
                    response.Message = "Khi chuyển lại sang Test, bắt buộc chọn người kiểm tra.";
                    return response;
                }

                response.Data = true;
                return response;
            }

            // 8. Chờ xác nhận -> Hoàn thành
            if (from == 5 && to == 6)
            {
                response.Data = isTruongPhong;
                if (!response.Data)
                    response.Message = "Chỉ trưởng phòng mới được xác nhận Hoàn thành.";

                return response;
            }

            response.Data = false;
            response.Message = "Không được phép chuyển trạng thái theo quy trình hiện tại.";
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Data = false;
            response.Message = ex.Message;
        }

        return response;
    }
    private Task ApplyTransitionAsync(DUAN_QUANLYCONGVIEC entity, UpdateTaskStatusRequest request)
    {
        if (request.ToStatusId == (int)TrangThaiCongViec.Test)
        {
            entity.NguoiKiemTraId = request.NguoiKiemTraId;
        }

        if (request.FromStatusId == (int)TrangThaiCongViec.Test && request.ToStatusId == (int)TrangThaiCongViec.Loi)
        {
            entity.NguoiThucHienId = request.NguoiXuLyLoiId;
        }

        return Task.CompletedTask;
    }
    #endregion

    #region quan ly nhac viec Reminder
    /// <summary>
    /// sp_DUAN_REMINDER_DASHBOARD_ADVANCED
    /// </summary>
    /// <param name="param"></param>
    /// <returns></returns>
    public BaseResponse<List<ReminderItemVm>> sp_DUAN_REMINDER_DASHBOARD_ADVANCED(GetAllRequest param)
    {

        BaseResponse<List<ReminderItemVm>> response = new BaseResponse<List<ReminderItemVm>>();
        try
        {

            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
            var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);
            var isLeader = LaCeoCV;
            var parameters = new[]
            {

                  new SqlParameter("@iUserId",
                    me.Id),
                   new SqlParameter("@iIsLanhDao",isLeader)

            };

            var result = _unitOfWork.GetRepository<ReminderItemVm>()
                .ExcuteStoredProcedure("sp_DUAN_REMINDER_DASHBOARD_ADVANCED", parameters).ToList();


            response.Data = result;


        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    /// <summary>
    /// sp_DUAN_REMINDER_CHART_SUMMARY
    /// </summary>
    /// <param name="param"></param>
    /// <returns></returns>
    public BaseResponse<List<ReminderChartItemVm>> sp_DUAN_REMINDER_CHART_SUMMARY(GetAllRequest param)
    {

        BaseResponse<List<ReminderChartItemVm>> response = new BaseResponse<List<ReminderChartItemVm>>();
        try
        {

            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
            var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);
            var isLeader = LaCeoCV;
            var parameters = new[]
            {

                  new SqlParameter("@iUserId",
                    me.Id),
                   new SqlParameter("@iIsLanhDao",isLeader)

            };

            var result = _unitOfWork.GetRepository<ReminderChartItemVm>()
                .ExcuteStoredProcedure("sp_DUAN_REMINDER_CHART_SUMMARY", parameters).ToList();


            response.Data = result;


        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    public BaseResponse<List<ReminderHeatmapItemVm>> sp_DUAN_REMINDER_HEATMAP(GetAllRequest param)
    {

        BaseResponse<List<ReminderHeatmapItemVm>> response = new BaseResponse<List<ReminderHeatmapItemVm>>();
        try
        {

            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
            var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);
            var isLeader = LaCeoCV;
            var parameters = new[]
            {

                  new SqlParameter("@iUserId",
                    me.Id),
                   new SqlParameter("@iIsLanhDao",isLeader)

            };

            var result = _unitOfWork.GetRepository<ReminderHeatmapItemVm>()
                .ExcuteStoredProcedure("sp_DUAN_REMINDER_HEATMAP", parameters).ToList();


            response.Data = result;


        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    public BaseResponse<List<ReminderLeaderWidgetVm>> sp_DUAN_REMINDER_LEADER_WIDGETS(GetAllRequest param)
    {

        BaseResponse<List<ReminderLeaderWidgetVm>> response = new BaseResponse<List<ReminderLeaderWidgetVm>>();
        try
        {

            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
            var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);
            var isLeader = LaCeoCV;
            var parameters = new[]
            {

                  new SqlParameter("@iUserId",
                    me.Id)

            };

            var result = _unitOfWork.GetRepository<ReminderLeaderWidgetVm>()
                .ExcuteStoredProcedure("sp_DUAN_REMINDER_LEADER_WIDGETS", parameters).ToList();


            response.Data = result;


        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    public BaseResponse<List<ReminderItemVm>> GetTopbarAsync(GetAllRequest param)
    {

        BaseResponse<List<ReminderItemVm>> response = new BaseResponse<List<ReminderItemVm>>();
        try
        {

            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
            var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);
            var isLeader = LaCeoCV;
            var parameters = new[]
            {

                  new SqlParameter("@iUserId",
                    me.Id),
                   new SqlParameter("@iIsLanhDao",isLeader)

            };

            var result = _unitOfWork.GetRepository<ReminderItemVm>()
                .ExcuteStoredProcedure("sp_DUAN_REMINDER_TOPBAR", parameters).ToList();


            response.Data = result;


        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    public BaseResponse<bool> TogglePinAsync(PostQuanLyCongViecGetAllRequest param)
    {

        BaseResponse<bool> response = new BaseResponse<bool>();
        try
        {

            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
            var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);

            var parameters = new[]
            {

                  new SqlParameter("@iUserId",
                    me.Id),
                 new SqlParameter("@iCongViecId", param.CongViecId)

            };

            // 10/12/2026: trước gọi nhầm sp_DUAN_REMINDER_TOPBAR (@iCongViecId rơi vào @iIsLanhDao → lỗi đổi kiểu) — thủ tục ghim đúng là sp_DUAN_REMINDER_PIN_TOGGLE
            var result = _unitOfWork.GetRepository<PinToggleResult>()
                .ExcuteStoredProcedure("sp_DUAN_REMINDER_PIN_TOGGLE", parameters).ToList();


            response.Data = result.FirstOrDefault()?.IsPinned ?? false; ;


        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    public BaseResponse<bool> MarkReadAsync(PostQuanLyCongViecGetAllRequest param)
    {

        BaseResponse<bool> response = new BaseResponse<bool>();
        try
        {

            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
            var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);

            var parameters = new[]
            {

                  new SqlParameter("@iUserId",
                    me.Id),
                new SqlParameter("@iCongViecId", param.CongViecId)

            };

            var result = _unitOfWork.GetRepository<PinToggleResult>()
                .ExcuteStoredProcedure("sp_DUAN_REMINDER_MARK_READ", parameters).ToList();


            response.Data = true;


        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    public BaseResponse<bool> SnoozeAsync(PostQuanLyCongViecGetAllRequest param)
    {

        BaseResponse<bool> response = new BaseResponse<bool>();
        try
        {

            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
            var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);

            var parameters = new[]
            {

                  new SqlParameter("@iUserId",
                    me.Id),
                  new SqlParameter("@iCongViecId", param.CongViecId),
                new SqlParameter("@iLoaiNhac", string.IsNullOrWhiteSpace(param.LoaiNhac) ? (object)DBNull.Value : param.LoaiNhac),
                new SqlParameter("@iSoPhut", param.SoPhut)


        };

            var result = _unitOfWork.GetRepository<PinToggleResult>()
                .ExcuteStoredProcedure("sp_DUAN_REMINDER_SNOOZE", parameters).ToList();


            response.Data = true;


        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    // Chạy trên một bản dịch vụ riêng vì một kết nối dữ liệu không dùng được cho hai luồng
    private Task<T> ChayRieng<T>(Func<QUANLYCONGVIECService, T> goi)
    {
        var nha = _contextAccessor?.HttpContext?.RequestServices?.GetService(typeof(Microsoft.Extensions.DependencyInjection.IServiceScopeFactory)) as Microsoft.Extensions.DependencyInjection.IServiceScopeFactory;
        if (nha == null) return Task.FromResult(goi(this));
        return Task.Run(() =>
        {
            using var pham = nha.CreateScope();
            return pham.ServiceProvider.GetService(typeof(IQUANLYCONGVIECService)) is QUANLYCONGVIECService x ? goi(x) : throw new InvalidOperationException("Không mở được dịch vụ công việc.");
        });
    }

    public BaseResponse<ReminderAdvancedDashboardVm> GetAdvancedDashboardAsync(GetAllRequest param)
    {
        var response = new BaseResponse<ReminderAdvancedDashboardVm>();

        try
        {
            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
            var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);
            var isLeader = LaCeoCV;
            var parameters = new[]
            {

                  new SqlParameter("@iUserId",
                    me.Id),
                   new SqlParameter("@iIsLanhDao",isLeader)

            };
            // Bốn thủ tục không phụ thuộc nhau: chạy cùng lúc, mỗi thủ tục một kết nối riêng; phần của lãnh đạo chỉ tính cho lãnh đạo
            var goiBieuDo = ChayRieng(x => x.sp_DUAN_REMINDER_CHART_SUMMARY(param).Data);
            var goiLich = ChayRieng(x => x.sp_DUAN_REMINDER_HEATMAP(param).Data);
            var goiLanhDao = isLeader ? ChayRieng(x => x.sp_DUAN_REMINDER_LEADER_WIDGETS(param).Data) : null;
            var items = sp_DUAN_REMINDER_DASHBOARD_ADVANCED(param).Data;
            var chartItems = goiBieuDo.GetAwaiter().GetResult();
            var heatmapItems = goiLich.GetAwaiter().GetResult();
            var LeaderWidgets = goiLanhDao?.GetAwaiter().GetResult();
            var sumMary = new ReminderDashboardVm
            {
                TongCanNhac = items.Count,
                TongQuaHan = items.Count(x => x.LoaiNhac == "QuaHan"),
                TongHomNay = items.Count(x => x.LoaiNhac == "HomNay"),
                TongBaNgayToi = items.Count(x => x.LoaiNhac == "BaNgayToi"),
                TongChoDuyet = items.Count(x => x.LoaiNhac == "ChoDuyet"),
                TongLoiCanXuLy = items.Count(x => x.LoaiNhac == "CoLoi"),
                QuaHanItems = items.Where(x => x.LoaiNhac == "QuaHan").ToList(),
                HomNayItems = items.Where(x => x.LoaiNhac == "HomNay").ToList(),
                BaNgayToiItems = items.Where(x => x.LoaiNhac == "BaNgayToi").ToList(),
                ChoDuyetItems = items.Where(x => x.LoaiNhac == "ChoDuyet").ToList(),
                LoiItems = items.Where(x => x.LoaiNhac == "CoLoi").ToList(),
                TimelineItems = items.Take(30).ToList()
            };
            var result = new ReminderAdvancedDashboardVm
            {
                IsLeader = isLeader,
                AllItems = items,
                ChartItems = chartItems,
                HeatmapItems = heatmapItems,
                Summary = sumMary

            };
            if (isLeader)
            {
                result.LeaderWidgets = LeaderWidgets;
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

    public BaseResponse<List<ReminderItemVm>> GetLoginReminderAsync(GetAllRequest param)
    {

        BaseResponse<List<ReminderItemVm>> response = new BaseResponse<List<ReminderItemVm>>();
        try
        {

            var dashboard = GetAdvancedDashboardAsync(param).Data;

            var result = dashboard.Summary.QuaHanItems
                .Concat(dashboard.Summary.HomNayItems)
                .Concat(dashboard.Summary.ChoDuyetItems)
                .Concat(dashboard.Summary.LoiItems)
                .Take(10)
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

    #endregion


    #region Kanban giao viec update new QuanLyCongViecPro
    /// <summary>
    /// GetKanbanBoardAsync
    /// </summary>
    /// <param name="duAnId"></param>
    /// <param name="keyword"></param>
    /// <returns></returns>
    /// 

    public static string GetText(int? value)
    {
        if (!value.HasValue) return "";
        return value.Value switch
        {
            (int)TrangThaiCongViec.Moi => "Mới",
            (int)TrangThaiCongViec.DaGiao => "Đã giao",
            (int)TrangThaiCongViec.DangLam => "Đang làm",
            (int)TrangThaiCongViec.Test => "Test / Kiểm tra",
            (int)TrangThaiCongViec.ChoXacNhan => "Chờ xác nhận",
            (int)TrangThaiCongViec.HoanThanh => "Hoàn thành",
            (int)TrangThaiCongViec.Loi => "Lỗi / Trả lại",
            (int)TrangThaiCongViec.SuaLoi => "Sửa lỗi",
            _ => ""
        };
    }
    private List<KanbanColumnVm> BuildKanbanColumns()
    {
        return new List<KanbanColumnVm>
    {
        new() { TrangThaiId = 1, Title = "Mới", CssClass = "is-new", ColumnOrder = 1 },
        new() { TrangThaiId = 2, Title = "Đã giao", CssClass = "is-assigned", ColumnOrder = 2 },
        new() { TrangThaiId = 3, Title = "Đang làm", CssClass = "is-progress", ColumnOrder = 3 },
        new() { TrangThaiId = 4, Title = "Test / Kiểm tra", CssClass = "is-test", ColumnOrder = 4 },
        new() { TrangThaiId = 5, Title = "Chờ xác nhận", CssClass = "is-pending", ColumnOrder = 5 },
        new() { TrangThaiId = 6, Title = "Hoàn thành", CssClass = "is-done", ColumnOrder = 6 }
    };
    }
    private int NormalizeKanbanTrangThaiId(int kanbanTrangThaiId, int trangThaiId, string? trangThai)
    {
        if (kanbanTrangThaiId is >= 1 and <= 6)
            return kanbanTrangThaiId;

        if (kanbanTrangThaiId == 7 || kanbanTrangThaiId == 8 || kanbanTrangThaiId == 9)
            return 4;

        if (trangThaiId == 7 || trangThaiId == 8)
            return 4;

        if (string.Equals(trangThai?.Trim(), "Chờ test/kiểm tra", StringComparison.OrdinalIgnoreCase))
            return 4;

        return 3;
    }
    public BaseResponse<KanbanBoardVm> GetKanbanBoardAsync(PostKanban param)
    {
        var response = new BaseResponse<KanbanBoardVm>();

        try
        {
            param ??= new PostKanban();

            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name?.Trim();

            // Map LoaiHienThi int? -> string cho store mới
            // 1 = ALL, 2 = MAIN, 3 = DETAIL (bạn có thể chỉnh lại đúng rule project nếu khác)
            string loaiHienThi = param.LoaiHienThi switch
            {
                2 => "MAIN",
                3 => "DETAIL",
                _ => "ALL"
            };

            // Store mới dùng @AnHoanThanh:
            // - true  => chỉ lấy hoàn thành
            // - false/null => không ẩn hoàn thành, hoặc bạn có thể đổi logic nếu muốn
            // Nếu muốn giống logic cũ hơn, có thể truyền 1 khi IsCompleted == false để ẩn completed.
            var anHoanThanh = param.IsCompleted.HasValue && param.IsCompleted.Value == false;

            var parameters = new[]
            {
            new SqlParameter("@DuAnId", (object?)param.DuAnId ?? DBNull.Value),
            new SqlParameter("@Keyword", string.IsNullOrWhiteSpace(param.Keyword) ? DBNull.Value : param.Keyword.Trim()),
            new SqlParameter("@NguoiThucHienId", (object?)param.NguoiThucHienId ?? DBNull.Value),
            new SqlParameter("@NguoiKiemTraId", (object?)param.NguoiKiemTraId ?? DBNull.Value),
            new SqlParameter("@AssignTo", (object?)param.AssignTo ?? DBNull.Value),
            new SqlParameter("@CongViecId", (object?)param.CongViecId ?? DBNull.Value),
            new SqlParameter("@TrangThaiId", (object?)param.TrangThaiId ?? DBNull.Value),
            new SqlParameter("@LoaiHienThi", (object?)loaiHienThi ?? DBNull.Value),
            new SqlParameter("@ChiViecCuaToi", DBNull.Value), // nếu sau này model có thì truyền vào đây
            new SqlParameter("@AnHoanThanh", anHoanThanh),
            new SqlParameter("@TakePerColumn", param.TakePerColumn is > 0 and <= 1000 ? param.TakePerColumn.Value : 200), // 02/12/2026: FE Kanban gửi 50 + «Xem thêm»
            new SqlParameter("@Nam", param.Nam),
            new SqlParameter("@CurrentUserName", (object?)userName ?? DBNull.Value)
        };

            var items = _unitOfWork
                .GetRepository<KanbanTaskCardVm>()
                .ExcuteStoredProcedure("sp_QCVPRO_KanbanBoard", parameters)
                ?.ToList() ?? new List<KanbanTaskCardVm>();

            foreach (var item in items)
            {
                item.ItemType = NormalizeItemType(item.ItemType);
                item.TrangThai = item.TrangThai?.Trim();
                item.TenDuAn = item.TenDuAn?.Trim();
                item.TenCongViec = item.TenCongViec?.Trim();
                item.TenCongViecCon = item.TenCongViecCon?.Trim();
                item.GiaiDoan = item.GiaiDoan?.Trim();
                item.NguoiThucHien = item.NguoiThucHien?.Trim();
                item.NguoiKiemTra = item.NguoiKiemTra?.Trim();

                // store mới đang trả AssignToName, nếu VM của bạn là AssignName thì map lại
                item.AssignName = item.AssignName?.Trim();

                item.NguoiXuLyLoi = item.NguoiXuLyLoi?.Trim();
                item.NguoiFix = item.NguoiFix?.Trim();
                item.NguoiTest = item.NguoiTest?.Trim();
                item.TinhChatTienDo = item.TinhChatTienDo?.Trim();

                item.KanbanTrangThaiId = NormalizeKanbanTrangThaiId(
                    item?.KanbanTrangThaiId ?? 0,
                    item?.TrangThaiId ?? 1,
                    item?.TrangThai
                );

                if (!item.ColumnOrder.HasValue || item.ColumnOrder.Value <= 0)
                {
                    item.ColumnOrder = GetDefaultColumnOrder6(item.KanbanTrangThaiId);
                }
            }

            var columns = new List<KanbanColumnVm>
        {
            new() { TrangThaiId = 1, Title = "Mới", CssClass = "is-new", ColumnOrder = 1, Cards = new List<KanbanTaskCardVm>() },
            new() { TrangThaiId = 2, Title = "Đã giao", CssClass = "is-assigned", ColumnOrder = 2, Cards = new List<KanbanTaskCardVm>() },
            new() { TrangThaiId = 3, Title = "Đang làm", CssClass = "is-progress", ColumnOrder = 3, Cards = new List<KanbanTaskCardVm>() },
            new() { TrangThaiId = 4, Title = "Test / Kiểm tra", CssClass = "is-test", ColumnOrder = 4, Cards = new List<KanbanTaskCardVm>() },
            new() { TrangThaiId = 5, Title = "Lỗi / Sửa", CssClass = "is-fix", ColumnOrder = 5, Cards = new List<KanbanTaskCardVm>() },
            new() { TrangThaiId = 6, Title = "Hoàn thành", CssClass = "is-done", ColumnOrder = 6, Cards = new List<KanbanTaskCardVm>() }
        };

            foreach (var col in columns.OrderBy(x => x.ColumnOrder))
            {
                col.Cards = items
                    .Where(x => x.KanbanTrangThaiId == col.TrangThaiId)
                    .OrderByDescending(x => x.DuKienTuNgay ?? DateTime.MaxValue)
                    .OrderByDescending(x => x.DuKienDenNgay ?? DateTime.MaxValue)
                    .ThenByDescending(x => x.NgayKetThucHienThi ?? DateTime.MaxValue)
                    .ThenByDescending(x => x.NgayBatDauHienThi ?? DateTime.MaxValue)
                    .ThenBy(x => x.ColumnOrder ?? 999)
                    .ThenBy(x => x.TenDuAn ?? string.Empty)
                    .ThenBy(x => x.TenCongViec ?? string.Empty)
                    .ThenBy(x => x.TenCongViecCon ?? string.Empty)
                    .ToList();
            }

            // Giữ behavior cũ: nếu IsCompleted = true chỉ hiện cột hoàn thành
            // nếu IsCompleted = false thì ẩn cột hoàn thành
            if (param.IsCompleted.HasValue)
            {
                if (param.IsCompleted.Value)
                {
                    columns = columns
                        .Where(x => x.TrangThaiId == 6)
                        .OrderBy(x => x.ColumnOrder)
                        .ToList();
                }
                else
                {
                    columns = columns
                        .Where(x => x.TrangThaiId != 6)
                        .OrderBy(x => x.ColumnOrder)
                        .ToList();
                }
            }

            response.Data = new KanbanBoardVm
            {
                DuAnId = param.DuAnId,
                Keyword = param.Keyword,
                CongViecId = param.CongViecId,
                Columns = columns.OrderBy(x => x.ColumnOrder).ToList(),
                ShowDone = param.IsCompleted ?? false
            };

            response.Error = false;
            response.Message = "Lấy dữ liệu thành công.";
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
            response.Data = new KanbanBoardVm
            {
                DuAnId = param?.DuAnId,
                Keyword = param?.Keyword,
                CongViecId = param?.CongViecId,
                Columns = new List<KanbanColumnVm>()
            };
        }

        return response;
    }

    private static int GetDefaultColumnOrder6(int? kanbanTrangThaiId)
    {
        return kanbanTrangThaiId switch
        {
            1 => 1, // Mới
            2 => 2, // Đã giao
            3 => 3, // Đang làm
            4 => 4, // Test / Kiểm tra
            5 => 5, // Lỗi / Sửa
            6 => 6, // Hoàn thành
            _ => 999
        };
    }

    private static string NormalizeItemType(string itemType)
    {
        if (string.IsNullOrWhiteSpace(itemType))
            return string.Empty;

        switch (itemType.Trim().ToUpperInvariant())
        {
            case "MAIN":
                return "MAIN";
            case "DETAIL":
                return "DETAIL";
            case "TEST":
                return "TEST";
            case "FIX_ERROR":
                return "FIX_ERROR";
            default:
                return itemType.Trim().ToUpperInvariant();
        }
    }

    private int GetDefaultColumnOrder(int kanbanTrangThaiId)
    {
        return kanbanTrangThaiId switch
        {
            1 => 1,
            2 => 2,
            3 => 3,
            4 => 4,
            5 => 5,
            6 => 6,
            7 => 4,
            8 => 4,
            9 => 4,
            _ => 99
        };
    }

    public BaseResponse<bool> MoveStatusMain(PostKanban param)
    {
        var response = new BaseResponse<bool>();
        try
        {
            var entity = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>().Find(x => x.Id == param.Id);
            if (entity == null)
            {
                response.Error = true;
                response.Message = "Không tìm thấy công việc.";
                return response;
            }

            if (param.TrangThaiId != 5 && param.TrangThaiId != 6 && param.AssignTo == null)
            {
                response.Error = true;
                response.Message = "Các trạng thái trung gian bắt buộc phải có người phân công.";
                return response;
            }

            entity.TrangThaiId = param != null && param.TrangThaiId.HasValue ? param.TrangThaiId.Value : 1;

            if (param.AssignTo.HasValue)
                entity.AssignTo = param.AssignTo;

            if (string.Equals(param.Mode, "checker", StringComparison.OrdinalIgnoreCase) && param.AssignTo.HasValue)
                entity.NguoiKiemTraId = param.AssignTo;

            if (param.TrangThaiId == 6)
                entity.NgayHoanThanh = DateTime.Now;
            _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Update(entity);
            _unitOfWork.Commit();

            response.Data = true;
            response.Message = "Cập nhật trạng thái thành công.";
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }

    public BaseResponse<bool> DuyetViecChiTietAsync(GetByIdRequest param)
    {
        var response = new BaseResponse<bool>();
        response.Data = false;

        try
        {
            if (param.Id == null)
            {
                response.Error = true;
                response.Message = "Không tìm thấy công việc !";
                return response;
            }
            var entity = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC_CHITIET>().Find(x => x.Id == param.Id);
            if (entity == null)
            {
                response.Error = true;
                response.Message = "Không tìm thấy công việc !";
                return response;
            }
            if (entity.TrangThaiId == 6)
            {
                response.Error = true;
                response.Message = "Việc đã hoàn thành !";
                return response;
            }

            // 10/12/2026: trước đây không kiểm người gọi (ai cũng duyệt hoàn thành được việc chi tiết bất kỳ). Nay: ceo/admin · lãnh đạo công việc
            // (sp_CheckIsLanhDaoCongViec — người duyệt / quản lý / uỷ quyền) · người thực hiện hoặc người được chuyển xử lý của việc chính.
            {
                var nguoiDuyet = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "";
                var viecChinh = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>().Find(x => x.Id == entity.CongViecId);
                var toi = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == nguoiDuyet && !x.IsDeleted);
                var duoc = global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.LaQuanTriHoacCeo(_contextAccessor?.HttpContext) || CheckIsLanhDaoCongViec(entity.CongViecId)
                    || (toi != null && viecChinh != null && (viecChinh.NguoiThucHienId == toi.Id || viecChinh.AssignTo == toi.Id));
                if (!duoc)
                {
                    response.Error = true;
                    response.Message = "Bạn không có quyền duyệt việc chi tiết này (chỉ người thực hiện / người được chuyển xử lý việc chính, người duyệt hoặc quản lý).";
                    return response;
                }
            }

            var testfix = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC_LOI>().Find(x => x.ChiTietCongViecId == param.Id && !x.IsDeleted);
            if (testfix != null)
            {
                if (testfix.TrangThaiId.HasValue && testfix.TrangThaiId.Value != true)
                {
                    response.Error = true;
                    response.Message = "Cần xác nhận kết quả test/fix!";
                    return response;
                }
            }
            entity.TrangThaiId = 6;
            entity.NguoiSua = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "";
            entity.NgayHoanThanh = DateTime.Now;
            _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_CHITIET>().Update(entity);
            _unitOfWork.Commit();

            response.Data = true;
            response.Message = "Phê duyệt thành công!";
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }

    public BaseResponse<bool> XoaViecChiTietAsync(GetByIdRequest param)
    {
        var response = new BaseResponse<bool>();
        response.Data = false;

        try
        {


            if (param.Id == null)
            {
                response.Error = true;
                response.Message = "Không tìm thấy công việc chi tiết !";
                return response;
            }

            var entity = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC_CHITIET>().Find(x => x.Id == param.Id);
            if (entity == null)
            {
                response.Error = true;
                response.Message = "Không tìm thấy công việc chi tiết !";
                return response;
            }
            if (entity.TrangThaiId == 6)
            {
                response.Error = true;
                response.Message = "Việc đã hoàn thành !";
                return response;
            }

            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;

            var parameters = new[]
            {
                new SqlParameter("@iUserName", userName),
                new SqlParameter("@iChiTietCongViecId", (object?)param.Id ?? DBNull.Value)
            };

            var items = _unitOfWork.GetRepository<CheckKanban>()
                .ExcuteStoredProcedure("sp_KiemTraXoaViecChiTiet", parameters)
                .FirstOrDefault();
            if (items == null || !items.isXacNhan.HasValue || items.isXacNhan.HasValue && !items.isXacNhan.Value)
            {
                response.Error = true;
                response.Message = "Không có quyền xóa việc chi tiết này !";
                return response;
            }

            entity.NguoiXoa = userName;
            entity.NgayXoa = DateTime.Now;
            entity.IsDeleted = true;
            _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_CHITIET>().Update(entity);
            _unitOfWork.Commit();

            response.Data = true;
            response.Message = "Xóa việc chi tiết thành công!";
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }

    public BaseResponse<bool> KetThucCongViecAsync(GetByIdRequest param)
    {
        var response = new BaseResponse<bool>();
        response.Data = false;

        try
        {


            if (param.Id == null)
            {
                response.Error = true;
                response.Message = "Không tìm thấy công việc!";
                return response;
            }

            var entity = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>().Find(x => x.Id == param.Id);
            if (entity == null)
            {
                response.Error = true;
                response.Message = "Không tìm thấy công việc!";
                return response;
            }
            if (entity.TrangThaiId == 6)
            {
                response.Error = true;
                response.Message = "Việc đã hoàn thành !";
                return response;
            }
            var isupdatengay = CheckIsLanhDaoCongViec(entity.Id);
            if (isupdatengay)
            {
                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
                entity.NguoiXoa = userName;
                entity.NgayXoa = DateTime.Now;
                entity.TrangThaiId = 6;
                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Update(entity);
                _unitOfWork.Commit();

                response.Data = true;
                response.Message = "Kết thúc việc thành công!";
            }
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }


    public BaseResponse<bool> XoaViecChinhAsync(GetByIdRequest param)
    {
        var response = new BaseResponse<bool>();
        response.Data = false;

        try
        {


            if (param.Id == null)
            {
                response.Error = true;
                response.Message = "Không tìm thấy công việc!";
                return response;
            }

            var entity = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>().Find(x => x.Id == param.Id);
            if (entity == null)
            {
                response.Error = true;
                response.Message = "Không tìm thấy công việc!";
                return response;
            }
            if (entity.TrangThaiId == 6)
            {
                response.Error = true;
                response.Message = "Việc đã hoàn thành !";
                return response;
            }

            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;

            var parameters = new[]
            {
                new SqlParameter("@iUserName", userName),
                new SqlParameter("@iCongViecId", (object?)param.Id ?? DBNull.Value)
            };

            var items = _unitOfWork.GetRepository<CheckKanban>()
                .ExcuteStoredProcedure("sp_KiemTraXoaViecChinh", parameters)
                .FirstOrDefault();
            if (items == null || !items.isXacNhan.HasValue || items.isXacNhan.HasValue && !items.isXacNhan.Value)
            {
                response.Error = true;
                response.Message = "Không có quyền xóa việc này !";
                return response;
            }

            entity.NguoiXoa = userName;
            entity.NgayXoa = DateTime.Now;
            entity.IsDeleted = true;
            _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Update(entity);
            _unitOfWork.Commit();

            response.Data = true;
            response.Message = "Xóa việc thành công!";
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }

    public BaseResponse<bool> MoveStatusDetail(PostKanban param)
    {
        var response = new BaseResponse<bool>();

        try
        {
            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "";
            var currentUser = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
                .Find(x => x.UserName == userName);

            if (currentUser == null)
            {
                response.Error = true;
                response.Message = "Không xác định được người dùng hiện tại.";
                return response;
            }

            var chiTiet = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_CHITIET>()
                .Find(x => x.Id == param.Id && (x.IsDeleted == null || x.IsDeleted == false));

            if (chiTiet == null)
            {
                response.Error = true;
                response.Message = "Không tìm thấy công việc chi tiết.";
                return response;
            }

            var congViec = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>()
                .Find(x => x.Id == chiTiet.CongViecId && (x.IsDeleted == false || x.IsDeleted == null));

            if (congViec == null)
            {
                response.Error = true;
                response.Message = "Không tìm thấy công việc cha.";
                return response;
            }

            if (param.CongViecId.HasValue && congViec.Id != param.CongViecId.Value)
            {
                response.Error = true;
                response.Message = "Công việc cha không khớp.";
                return response;
            }

            var isCEO = LaCeoCV;
            var isTruongPhong = isCEO || CheckIsTruongPhong(currentUser, congViec);
            var isNguoiThucHien = congViec.NguoiThucHienId.HasValue && congViec.NguoiThucHienId.Value == currentUser.Id;
            var isNguoiKiemTra = congViec.NguoiKiemTraId.HasValue && congViec.NguoiKiemTraId.Value == currentUser.Id;

            var lastLoi = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI>()
                .GetAll()
                .Where(x => x.ChiTietCongViecId == chiTiet.Id && !x.IsDeleted)
                .OrderByDescending(x => x.NgaySua ?? x.NgayTao)
                .ThenByDescending(x => x.NgayTao)
                .FirstOrDefault();

            bool isNguoiXuLyLoi = false;
            if (lastLoi != null && !string.IsNullOrWhiteSpace(lastLoi.NguoiSua))
            {
                isNguoiXuLyLoi = string.Equals(lastLoi.NguoiSua, userName, StringComparison.OrdinalIgnoreCase);
            }

            var currentStatus = chiTiet.TrangThaiId;
            var targetStatus = param?.TrangThaiId ?? 1;

            var validate = ValidateMoveStatusDetail(
                currentStatus,
                targetStatus,
                isTruongPhong,
                isNguoiThucHien,
                isNguoiKiemTra,
                isNguoiXuLyLoi,
                param?.AssignTo,
                param?.Mode
            );

            if (!validate.Success)
            {
                response.Error = true;
                response.Message = validate.Message;
                return response;
            }

            chiTiet.TrangThaiId = targetStatus;
            chiTiet.NgaySua = DateTime.Now;
            chiTiet.NguoiSua = userName;

            if (targetStatus == 6)
            {
                chiTiet.NgayHoanThanh = DateTime.Now;
            }

            if (string.Equals(param.Mode, "checker", StringComparison.OrdinalIgnoreCase) && param.AssignTo.HasValue)
            {
                congViec.NguoiKiemTraId = param.AssignTo.Value;
                congViec.AssignTo = param.AssignTo.Value;
                congViec.NgaySua = DateTime.Now;
                congViec.NguoiSua = userName;
            }

            if (string.Equals(param.Mode, "fixer", StringComparison.OrdinalIgnoreCase) && param.AssignTo.HasValue)
            {
                congViec.AssignTo = param.AssignTo.Value;
                congViec.NgaySua = DateTime.Now;
                congViec.NguoiSua = userName;

                if (lastLoi != null)
                {
                    var fixer = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
                        .Find(x => x.Id == param.AssignTo.Value);

                    if (fixer != null)
                    {
                        lastLoi.NguoiSua = fixer.UserName;
                        lastLoi.NgaySua = DateTime.Now;
                    }
                }
            }

            if (param.AssignTo.HasValue && targetStatus != 5 && targetStatus != 6)
            {
                congViec.AssignTo = param.AssignTo.Value;
                congViec.NgaySua = DateTime.Now;
                congViec.NguoiSua = userName;
            }
            _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Update(congViec);
            _unitOfWork.Commit();

            _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_CHITIET>().Update(chiTiet);
            _unitOfWork.Commit();



            response.Data = true;
            response.Message = "Cập nhật trạng thái công việc chi tiết thành công.";
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    private bool CheckIsTruongPhong(ENTITIES.DBContent.TAIKHOAN currentUser, ENTITIES.DBContent.DUAN_QUANLYCONGVIEC congViec)
    {
        var nth = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
                  .Find(x => x.Id == congViec.NguoiThucHienId);
        if (LaCeoCV)
            return true;
        if (nth != null)
        {
            return nth.NguoiQuanLyId == currentUser.Id;
        }

        return currentUser.Id == congViec.NguoiThucHienId;
    }
    private (bool Success, string Message) ValidateMoveStatusDetail(
    int currentStatus,
    int targetStatus,
    bool isTruongPhong,
    bool isNguoiThucHien,
    bool isNguoiKiemTra,
    bool isNguoiXuLyLoi,
    Guid? assignTo,
    string? mode)
    {
        if (currentStatus == targetStatus)
            return (false, "Trạng thái không thay đổi.");

        if (currentStatus == 3 && targetStatus == 4)
        {
            if (!isNguoiThucHien && !isTruongPhong)
                return (false, "Chỉ Người thực hiện hoặc Trưởng phòng được chuyển Đang làm -> Test.");

            if (!assignTo.HasValue)
                return (false, "Chuyển sang Test bắt buộc phải chọn Người kiểm tra.");

            return (true, "");
        }

        if (currentStatus == 3 && targetStatus == 5)
        {
            if (!isNguoiThucHien && !isTruongPhong)
                return (false, "Chỉ Người thực hiện hoặc Trưởng phòng được chuyển Đang làm -> Chờ xác nhận.");

            return (true, "");
        }

        if (currentStatus == 3 && targetStatus == 6)
        {
            if (!isTruongPhong)
                return (false, "Chỉ Trưởng phòng được chuyển Đang làm -> Hoàn thành.");

            return (true, "");
        }

        if (currentStatus == 4 && targetStatus == 5)
        {
            if (!isNguoiKiemTra && !isTruongPhong)
                return (false, "Chỉ Người kiểm tra hoặc Trưởng phòng được chuyển Test -> Chờ xác nhận.");

            return (true, "");
        }

        if (currentStatus == 4 && targetStatus == 6)
        {
            if (!isTruongPhong)
                return (false, "Chỉ Trưởng phòng được chuyển Test -> Hoàn thành.");

            return (true, "");
        }

        if (currentStatus == 4 && targetStatus == 7)
        {
            if (!isNguoiKiemTra && !isTruongPhong)
                return (false, "Chỉ Người kiểm tra hoặc Trưởng phòng được chuyển Test -> Lỗi / Trả lại.");

            if (!assignTo.HasValue)
                return (false, "Chuyển sang Lỗi / Trả lại bắt buộc phải chọn Người xử lý lỗi.");

            return (true, "");
        }

        if (currentStatus == 7 && targetStatus == 8)
        {
            if (!isNguoiXuLyLoi && !isTruongPhong)
                return (false, "Chỉ Người xử lý lỗi hoặc Trưởng phòng được chuyển Lỗi -> Sửa lỗi.");

            return (true, "");
        }

        if (currentStatus == 7 && targetStatus == 6)
        {
            if (!isTruongPhong)
                return (false, "Chỉ Trưởng phòng được chuyển Lỗi -> Hoàn thành.");

            return (true, "");
        }

        if (currentStatus == 8 && targetStatus == 4)
        {
            if (!isNguoiXuLyLoi && !isTruongPhong)
                return (false, "Chỉ Người xử lý lỗi hoặc Trưởng phòng được chuyển Sửa lỗi -> Test.");

            if (!assignTo.HasValue)
                return (false, "Chuyển Sửa lỗi -> Test bắt buộc phải chọn lại Người kiểm tra.");

            return (true, "");
        }

        if (currentStatus == 5 && targetStatus == 6)
        {
            if (!isTruongPhong)
                return (false, "Chỉ Trưởng phòng được chuyển Chờ xác nhận -> Hoàn thành.");

            return (true, "");
        }

        return (false, "Luồng chuyển trạng thái không hợp lệ.");
    }

    #region GetCongViecForEditAsync
    /// <summary>
    /// GetCongViecForEditAsync
    /// </summary>
    /// <param name="id"></param>
    /// <returns></returns>
    /// 
    public BaseResponse<PostQuanLyCongViecRequest> GetCongViecForEditAsync(GetByIdRequest param)
    {

        BaseResponse<PostQuanLyCongViecRequest> response = new BaseResponse<PostQuanLyCongViecRequest>();
        try
        {

            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
            var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);
            var isLeader = LaCeoCV;
            var parameters = new[]
            {


                    new SqlParameter("@Id", (object?)param.Id ?? DBNull.Value),
            };

            var result = _unitOfWork.GetRepository<PostQuanLyCongViecRequest>()
              .ExcuteStoredProcedure("sp_QCVPRO_GetCongViecById", parameters)?.FirstOrDefault() ?? new PostQuanLyCongViecRequest();

            response.Data = result;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    #endregion

    #region PassTest
    public BaseResponse<bool> PassTest(PassTestRequest param)
    {

        BaseResponse<bool> response = new BaseResponse<bool>();
        response.Data = false;
        try
        {

            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
            var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);
            if (param == null || param.LoiId == Guid.Empty)
            {
                response.Message = "Không tồn tại thông tin sửa lỗi!";
                return response;
            }

            var loi = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI>().Find(x => x.Id == param.LoiId);
            if (loi == null)
            {
                response.Message = "Không tồn tại thông tin sửa lỗi!";
                return response;
            }

            var cvct = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_CHITIET>().Find(x => x.Id == param.ChiTietCongViecId);
            if (cvct == null)
            {
                response.Message = "Không tồn tại công việc chi tiết!";
                return response;
            }

            var checkquyen = loi.NguoiKiemTraId == me.Id || CheckIsLanhDaoCongViec(loi.CongViecId);
            if (!checkquyen)
            {
                response.Message = "Không có thẩm quyền thực hiện!";
                return response;
            }


            loi.TrangThaiXuLyId = 6;
            loi.KetQuaDanhGia = param.GhiChu;
            loi.NgayDuyet = param?.NgayDuyet ?? DateTime.Now;


            loi.NguoiDuyetId = me.Id;
            loi.NgayHoanTat = param?.NgayTest ?? DateTime.Now;
            loi.IsCoLoi = false;
            loi.NguoiSua = userName;
            _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI>().Update(loi);
            _unitOfWork.Commit();


            cvct.NgayHoanThanh = DateTime.Now;
            cvct.TrangThaiId = 6;
            cvct.NgaySua = DateTime.Now;
            cvct.NguoiSua = userName;
            _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_CHITIET>().Update(cvct);
            _unitOfWork.Commit();

            var parameters = new[]
           {
                new SqlParameter("@UserName", userName),

                new SqlParameter("@CongViecId", (object?)param.CongViecId ?? DBNull.Value),
            };

            var result = _unitOfWork.GetRepository<ModelXacNhan>()
              .ExcuteStoredProcedure("sp_UpdateTrangThaiCongViec", parameters)?.FirstOrDefault() ?? new ModelXacNhan();



            response.Data = true;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    #endregion
    public BaseResponse<bool> TraLoiTest(GetByIdRequest param)
    {

        BaseResponse<bool> response = new BaseResponse<bool>();
        try
        {

            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
            var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);

            var parameters = new[]
            {
                new SqlParameter("@NguoiTra", userName),
                new SqlParameter("@Id", (object?)param.Id ?? DBNull.Value),
            };

            var result = _unitOfWork.GetRepository<ModelXacNhan>()
              .ExcuteStoredProcedure("sp_QCV_Loi_TraLoiTest", parameters)?.FirstOrDefault() ?? new ModelXacNhan();

            response.Data = true;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }


    /// <summary>
    /// GetLuanChuyenTreeAsync
    /// </summary>
    /// <param name="congViecId"></param>
    /// <returns></returns>
    public BaseResponse<LuanChuyenTreeVm> GetLuanChuyenTreeAsync(Guid congViecId)
    {

        BaseResponse<LuanChuyenTreeVm> response = new BaseResponse<LuanChuyenTreeVm>();
        try
        {

            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
            var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);
            var isLeader = LaCeoCV;
            var parameters = new[]
            {

                  new SqlParameter("@CongViecId",
                    congViecId),
            };

            var flat = _unitOfWork.GetRepository<LuanChuyenNodeVm>()
              .ExcuteStoredProcedure("sp_QCVPRO_GetTreeLuanChuyen", parameters).ToList();

            var dict = flat.ToDictionary(x => x.NodeId, x => x);
            var roots = new List<LuanChuyenNodeVm>();

            foreach (var node in flat)
            {
                if (node.ParentNodeId.HasValue && dict.TryGetValue(node.ParentNodeId.Value, out var parent))
                    parent.Children.Add(node);
                else
                    roots.Add(node);
            }

            void SortChildren(LuanChuyenNodeVm node)
            {
                node.Children = node.Children.OrderBy(x => x.StartTime).ThenBy(x => x.SortOrder).ToList();
                foreach (var child in node.Children) SortChildren(child);
            }

            foreach (var root in roots) SortChildren(root);

            response.Data = new LuanChuyenTreeVm
            {
                CongViecId = congViecId,
                Roots = roots.OrderBy(x => x.StartTime).ThenBy(x => x.SortOrder).ToList(),
                MaxStartTime = flat.Count == 0 ? null : flat.Max(x => x.StartTime)
            };

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }


    /// <summary>
    /// GetChiTietAsync
    /// </summary>
    /// <param name="congViecId"></param>
    /// <returns></returns>
    public BaseResponse<List<MODELQuanLiCongViecChiTiet>> GetChiTietAsync(Guid congViecId)
    {

        BaseResponse<List<MODELQuanLiCongViecChiTiet>> response = new BaseResponse<List<MODELQuanLiCongViecChiTiet>>();
        try
        {

            var parameters = new[]
           {

                  new SqlParameter("@CongViecId",
                    congViecId),
            };

            var result = _unitOfWork.GetRepository<MODELQuanLiCongViecChiTiet>()
              .ExcuteStoredProcedure("sp_QCVPRO_GetChiTietByCongViec", parameters).ToList();


            response.Data = result;


        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    /// <summary>
    /// 
    /// </summary>
    /// <param name="chiTietCongViecId"></param>
    /// <returns></returns>
    public BaseResponse<List<MODELQuanLyCongViec_Loi>> GetLoiAsync(Guid chiTietCongViecId)
    {

        BaseResponse<List<MODELQuanLyCongViec_Loi>> response = new BaseResponse<List<MODELQuanLyCongViec_Loi>>();
        try
        {

            var parameters = new[]
           {

                  new SqlParameter("@ChiTietCongViecId",
                    chiTietCongViecId),
            };

            var result = _unitOfWork.GetRepository<MODELQuanLyCongViec_Loi>()
              .ExcuteStoredProcedure("sp_QCVPRO_GetLoiByChiTiet", parameters).ToList();


            response.Data = result;


        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }


    /// <summary>
    /// GetPhanHoiAsync
    /// </summary>
    /// <param name="chiTietCongViecId"></param>
    /// <returns></returns>
    public BaseResponse<List<MODELQuanLyCongViec_Loi>> GetPhanHoiAsync(Guid chiTietCongViecId)
    {

        BaseResponse<List<MODELQuanLyCongViec_Loi>> response = new BaseResponse<List<MODELQuanLyCongViec_Loi>>();
        try
        {

            var parameters = new[]
           {

                  new SqlParameter("@LienKetId",
                    chiTietCongViecId),
            };

            var result = _unitOfWork.GetRepository<MODELQuanLyCongViec_Loi>()
              .ExcuteStoredProcedure("sp_QCVPRO_GetPhanHoiByCongViec", parameters).ToList();


            response.Data = result;


        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }


    #region SaveCongViecAsync
    /// <summary>
    /// SaveCongViecAsync
    /// </summary>
    /// <param name="request"></param>
    /// <returns></returns>
    /// 


    public BaseResponse<string> SaveCongViecAsync(PostQuanLyCongViecRequest request)
    {
        var response = new BaseResponse<string> { Data = "" };

        try
        {
            if (request == null)
            {
                response.Data = "Dữ liệu gửi lên không hợp lệ.";
                return response;
            }

            var now = DateTime.Now;
            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;

            if (string.IsNullOrWhiteSpace(userName))
            {
                response.Data = "Không xác định được người dùng hiện tại.";
                return response;
            }

            var congViecRepo = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>();
            var taiKhoanRepo = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>();
            var uyQuyenRepo = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN_NGUOIQUANLY>();
            var configRepo = _unitOfWork.GetRepository<ENTITIES.DBContent.SYS_CONFIG>();

            var me = taiKhoanRepo.Find(x =>
                x.UserName == userName &&
                (x.IsDeleted == null || x.IsDeleted == false));

            if (me == null)
            {
                response.Data = "Không tìm thấy thông tin tài khoản hiện tại.";
                return response;
            }

            var isCeo = LaCeoCV;

            var config = configRepo.GetAll().FirstOrDefault();
            var soNgayNhapViecToiDa = config?.NgayNhapViecToiDa ?? 2;

            bool IsManagerOrDelegateOf(Guid? targetUserId)
            {
                if (!targetUserId.HasValue || targetUserId == Guid.Empty)
                    return false;

                var isDirectManager = taiKhoanRepo.GetAll().Any(x =>
                    x.Id == targetUserId.Value &&
                    x.NguoiQuanLyId == me.Id &&
                    (x.IsDeleted == null || x.IsDeleted == false));

                if (isDirectManager)
                    return true;

                var isDelegateManager = uyQuyenRepo.GetAll().Any(x =>
                    x.TaiKhoanId == targetUserId.Value &&
                    x.NguoiQuanLyId == me.Id &&
                    (x.IsDeleted == null || x.IsDeleted == false));

                return isDelegateManager;
            }

            bool IsValidBackDate(
                DateTime? inputDate,
                int trangThaiId,
                bool isXacNhan,
                Guid? nguoiThucHienId)
            {
                if (!inputDate.HasValue)
                    return false; // không có ngày để cập nhật thì coi như không update

                // Đã hoàn thành thì không cho cập nhật ngày
                if (trangThaiId == 6)
                    return false;

                var isNguoiThucHien = nguoiThucHienId.HasValue && nguoiThucHienId == me.Id;
                var isManagerLike = isCeo || IsManagerOrDelegateOf(nguoiThucHienId);

                // CASE 1: TrangThaiId = 0 hoặc IsXacNhan = false
                if (trangThaiId == 0 || isXacNhan == false)
                {
                    if (!(isNguoiThucHien || isManagerLike))
                        return false;
                }
                // CASE 2: TrangThaiId <> 0 và TrangThaiId <> 6
                else
                {
                    if (!isManagerLike)
                        return false;
                }

                // Kiểm tra ngày không được lùi quá số ngày cấu hình
                return inputDate.Value.Date >= DateTime.Today.AddDays(-soNgayNhapViecToiDa);
            }

            var finalNguoiThucHienId = request.NguoiThucHienId ?? me.Id;
            var finalNguoiKiemTraId = request.NguoiKiemTraId ?? me.NguoiQuanLyId;
            var finalAssignTo = request.AssignTo ?? me.NguoiQuanLyId;

            if (string.IsNullOrWhiteSpace(request.TenCongViec))
            {
                response.Data = "Tên công việc không được để trống.";
                return response;
            }

            if (request.DuAnId == null || request.DuAnId == Guid.Empty)
            {
                response.Data = "Dự án không hợp lệ.";
                return response;
            }

            if (request.DuKienTuNgay.HasValue &&
                request.DuKienDenNgay.HasValue &&
                request.DuKienDenNgay.Value < request.DuKienTuNgay.Value)
            {
                response.Data = "Ngày dự kiến đến phải lớn hơn hoặc bằng ngày dự kiến từ.";
                return response;
            }

            if (request.ThucTeTuNgay.HasValue &&
                request.ThucTeDenNgay.HasValue &&
                request.ThucTeDenNgay.Value < request.ThucTeTuNgay.Value)
            {
                response.Data = "Ngày thực tế đến phải lớn hơn hoặc bằng ngày thực tế từ.";
                return response;
            }

            var isAddNew = request.Id == Guid.Empty;

            if (isAddNew)
            {
                var existed = congViecRepo.Find(x =>
                    x.TenCongViec == request.TenCongViec &&
                    x.DuAnId == request.DuAnId &&
                    x.NguoiThucHienId == finalNguoiThucHienId &&
                    (x.IsDeleted == null || x.IsDeleted == false));

                if (existed != null)
                {
                    response.Message = "Đã tồn tại công việc này.";
                    return response;
                }

                var add = _mapper.Map<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>(request);
                add.Id = Guid.NewGuid();

                add.NguoiThucHienId = finalNguoiThucHienId;
                add.NguoiKiemTraId = finalNguoiKiemTraId;
                add.AssignTo = finalAssignTo;

                add.TrangThaiId = request.TrangThaiId >= 0 ? request.TrangThaiId : 1;

                if (add.TrangThaiId == 0)
                {
                    add.IsXacNhan = request.IsXacNhan;
                }

                // ====== Ngày dự kiến ======
                // Thêm mới: dùng rule mới.
                // Nếu được phép + hợp lệ ngày thì nhận theo request, ngược lại gán mặc định.
                if (IsValidBackDate(request.DuKienTuNgay, add.TrangThaiId, add.IsXacNhan, add.NguoiThucHienId))
                {
                    add.DuKienTuNgay = request.DuKienTuNgay;
                }
                else
                {
                    add.DuKienTuNgay = now;
                }

                if (IsValidBackDate(request.DuKienDenNgay, add.TrangThaiId, add.IsXacNhan, add.NguoiThucHienId))
                {
                    add.DuKienDenNgay = request.DuKienDenNgay;
                }
                else
                {
                    add.DuKienDenNgay = add.DuKienTuNgay.Value.AddDays(5);
                }

                if (add.DuKienDenNgay < add.DuKienTuNgay)
                {
                    add.DuKienDenNgay = add.DuKienTuNgay.Value.AddDays(5);
                }

                // ====== Ngày thực tế ======
                add.ThucTeTuNgay = request.ThucTeTuNgay ?? add.DuKienTuNgay;
                add.ThucTeDenNgay = request.ThucTeDenNgay ?? add.DuKienDenNgay;

                if (add.ThucTeTuNgay.HasValue &&
                    add.ThucTeDenNgay.HasValue &&
                    add.ThucTeDenNgay < add.ThucTeTuNgay)
                {
                    response.Data = "Ngày thực tế đến phải lớn hơn hoặc bằng ngày thực tế từ.";
                    return response;
                }

                // ====== Giờ công ======
                add.GioCongDuKien = (request.GioCongDuKien.HasValue && request.GioCongDuKien > 0)
                    ? request.GioCongDuKien
                    : 1;

                // ====== Tiến độ ======
                if (request.TienDo.HasValue)
                {
                    add.TienDo = request.TienDo > 1 ? request.TienDo / 100 : request.TienDo;
                }

                add.NguoiTao = userName;
                add.NgayTao = now;
                add.NguoiSua = userName;
                add.NgaySua = now;

                congViecRepo.Add(add);
                _unitOfWork.Commit();


                response.Data = "Thêm mới công việc thành công.";
                return response;
            }
            else
            {
                var entity = congViecRepo.Find(x =>
                    x.Id == request.Id &&
                    (x.IsDeleted == null || x.IsDeleted == false));

                if (entity == null)
                {
                    response.Data = "Không tồn tại công việc.";
                    return response;
                }

                if (entity.TrangThaiId == 6)
                {
                    response.Data = "Công việc đã hoàn thành, không thể cập nhật.";
                    return response;
                }

                var oldNguoiThucHienId = entity.NguoiThucHienId;

                var isManagerLike =
                    isCeo ||
                    IsManagerOrDelegateOf(oldNguoiThucHienId) ||
                    IsManagerOrDelegateOf(finalNguoiThucHienId);

                var isOwnerRelated =
                    entity.NguoiTao == userName ||
                    entity.NguoiSua == userName ||
                    entity.NguoiThucHienId == me.Id ||
                    entity.NguoiKiemTraId == me.Id ||
                    entity.AssignTo == me.Id;

                if (!isManagerLike && !isOwnerRelated)
                {
                    response.Data = "Bạn không có quyền cập nhật công việc này.";
                    return response;
                }



                // ====== Update thông tin cơ bản ======
                entity.TenCongViec = request.TenCongViec;
                entity.GiaiDoanId = request.GiaiDoanId;
                entity.CongViecGiaiDoanId = request.CongViecGiaiDoanId;
                entity.CongViecLienQuanId = request.CongViecLienQuanId;
                entity.GhiChu = request.GhiChu;
                entity.KetQuaCongViec = request.KetQuaCongViec;
                entity.HuongDanSuDungNhanh = request.HuongDanSuDungNhanh;
                entity.ThoiGianTest = request.ThoiGianTest;
                entity.TongThoiGianThucHien = request.TongThoiGianThucHien;

                // ====== Update người thực hiện / kiểm tra / giao việc ======
                entity.NguoiThucHienId = finalNguoiThucHienId;
                entity.NguoiKiemTraId = finalNguoiKiemTraId;
                entity.AssignTo = finalAssignTo;

                // ====== Update tiến độ ======
                if (request.TienDo.HasValue)
                {
                    entity.TienDo = request.TienDo > 1 ? request.TienDo / 100 : request.TienDo;
                }
                var dknbd = entity.DuKienTuNgay;
                var dknkt = entity.DuKienDenNgay;
                var ttnbd = entity.ThucTeTuNgay;
                var ttnkt = entity.ThucTeDenNgay;

                var isupdatengay = CheckIsLanhDaoCongViec(entity.Id) || !entity.IsXacNhan || entity.TrangThaiId != 6;

                if (!isupdatengay)
                {
                    entity.DuKienTuNgay = dknbd;
                    entity.DuKienDenNgay = dknkt;
                    entity.ThucTeTuNgay = ttnbd;
                    entity.ThucTeDenNgay = ttnkt;
                }
                else
                {
                    entity.DuKienTuNgay = request.DuKienTuNgay;
                    entity.DuKienDenNgay = request.DuKienDenNgay;
                    entity.ThucTeTuNgay = request.DuKienTuNgay;
                    entity.ThucTeDenNgay = request.ThucTeDenNgay;
                }
                // ====== Update ngày dự kiến theo rule mới ======
                // true thì cập nhật, false thì bỏ qua


                // ====== Update giờ công dự kiến ======
                if (!request.GioCongDuKien.HasValue || request.GioCongDuKien <= 0)
                {
                    if (!entity.GioCongDuKien.HasValue || entity.GioCongDuKien <= 0)
                    {
                        entity.GioCongDuKien = 1;
                    }
                }
                else
                {
                    // giữ theo logic cũ: manager-like hoặc việc còn rất sớm thì được sửa
                    if (isManagerLike || entity.TrangThaiId == 0 || (entity.IsXacNhan) == false)
                    {
                        entity.GioCongDuKien = request.GioCongDuKien;
                    }
                }

                // ====== Update ngày thực tế ======
                entity.ThucTeTuNgay = request.ThucTeTuNgay ?? entity.ThucTeTuNgay ?? entity.DuKienTuNgay;
                entity.ThucTeDenNgay = request.ThucTeDenNgay ?? entity.ThucTeDenNgay ?? entity.DuKienDenNgay;

                if (entity.ThucTeTuNgay.HasValue &&
                    entity.ThucTeDenNgay.HasValue &&
                    entity.ThucTeDenNgay < entity.ThucTeTuNgay)
                {
                    response.Message = "Ngày thực tế kết thúc phải lớn hơn hoặc bằng ngày thực tế bắt đầu.";
                    return response;
                }

                entity.NguoiSua = userName;
                entity.NgaySua = now;

                congViecRepo.Update(entity);
                _unitOfWork.Commit();


                response.Data = "Cập nhật công việc thành công.";
                return response;
            }
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
            return response;
        }
    }
    #endregion


    //public BaseResponse<bool> SaveCongViecAsync(PostQuanLyCongViecRequest request)
    //{
    //    var response = new BaseResponse<bool>();
    //    try
    //    {
    //        var id = request.Id;
    //        response.Data = false;
    //        var now = DateTime.Now;

    //        var entity = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Find(x => x.Id == id);

    //        if (id == Guid.Empty)
    //        {
    //            var check = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Find(x => x.TenCongViec == request.TenCongViec
    //            && x.DuAnId == request.DuAnId && x.NguoiThucHienId == request.NguoiThucHienId);
    //            if (check != null)
    //            {
    //                response.Message = "Đã tồn tại công việc này !";
    //                return response;
    //            }

    //            var add = _mapper.Map<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>(request);
    //            add.Id = Guid.NewGuid();
    //            var nguoiThucHien = request.NguoiThucHienId;
    //            var nguoiKiemTra = request.NguoiKiemTraId;
    //            var assignTo = request.AssignTo;


    //            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
    //            var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);
    //            if (nguoiThucHien == null)
    //            {
    //                add.NguoiThucHienId = me.Id;
    //            }
    //            if (nguoiKiemTra == null)
    //            {

    //                add.NguoiKiemTraId = me.NguoiQuanLyId;
    //            }
    //            if (assignTo == null)
    //            {

    //                add.AssignTo = me.NguoiQuanLyId;
    //            }
    //            add.TrangThaiId = 1;


    //            add.TienDo /= 100;
    //            if (request.DuKienTuNgay.HasValue)
    //            {
    //                DateTime today = DateTime.Today;
    //                DateTime d2 = request.DuKienTuNgay.Value.Date;
    //                var cf = _unitOfWork.GetRepository<ENTITIES.DBContent.SYS_CONFIG>()
    //                           .GetAll()
    //                           .FirstOrDefault();
    //                var songaytoida = cf?.NgayNhapViecToiDa ?? 2;
    //                if (d2 < today.AddDays(-songaytoida))
    //                {
    //                    add.DuKienTuNgay = request.DuKienTuNgay;
    //                }

    //            }
    //            else
    //            {
    //                add.DuKienTuNgay = DateTime.Now;
    //            }
    //            if (request.DuKienDenNgay.HasValue)
    //            {
    //                DateTime today = DateTime.Today;
    //                DateTime d2 = request.DuKienDenNgay.Value.Date;
    //                var cf = _unitOfWork.GetRepository<ENTITIES.DBContent.SYS_CONFIG>()
    //                           .GetAll()
    //                           .FirstOrDefault();
    //                var songaytoida = cf?.NgayNhapViecToiDa ?? 2;
    //                if (d2 < today.AddDays(-songaytoida))
    //                {
    //                    add.DuKienDenNgay = request.DuKienDenNgay;
    //                }

    //            }
    //            else
    //            {
    //                add.DuKienDenNgay = add.DuKienTuNgay.Value.AddDays(5);

    //            }
    //            if (request.GioCongDuKien == null || request.GioCongDuKien <= 0)
    //            {
    //                add.GioCongDuKien = 1;
    //            }


    //            //
    //            if (!request.ThucTeTuNgay.HasValue)
    //            {
    //                add.ThucTeTuNgay = add.DuKienTuNgay;
    //            }
    //            if (!request.ThucTeDenNgay.HasValue)
    //            {
    //                add.ThucTeDenNgay = add.DuKienDenNgay;
    //            }

    //            add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
    //            add.NgayTao = DateTime.Now;
    //            add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
    //            add.NgaySua = DateTime.Now;

    //            _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Add(add);
    //            _unitOfWork.Commit();
    //            response.Data = true;
    //        }
    //        else if (entity != null && entity.TrangThaiId != 6)
    //        {
    //            var check = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Find(x => x.TenCongViec == request.TenCongViec
    //            && x.DuAnId == request.DuAnId && x.NguoiThucHienId == request.NguoiThucHienId);
    //            if (check != null)
    //            {
    //                response.Message = "Đã tồn tại công việc này !";
    //                return response;
    //            }


    //            var nguoiThucHien = request.NguoiThucHienId;
    //            var nguoiKiemTra = request.NguoiKiemTraId;
    //            var assignTo = request.AssignTo;


    //            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
    //            var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);
    //            var tp = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.Id == entity.NguoiThucHienId);
    //            if (nguoiThucHien == null)
    //            {
    //                entity.NguoiThucHienId = me.Id;
    //            }
    //            if (nguoiKiemTra == null)
    //            {

    //                entity.NguoiKiemTraId = me.NguoiQuanLyId;
    //            }
    //            if (assignTo == null)
    //            {

    //                entity.AssignTo = me.NguoiQuanLyId;
    //            }


    //            if (request.DuKienTuNgay.HasValue)
    //            {
    //                if (entity.TrangThaiId != 1 && entity.TrangThaiId != 0)
    //                {
    //                    if (request.DuKienTuNgay.Value < entity.DuKienTuNgay.Value && userName != "ceo" && me.Id != tp.NguoiQuanLyId)
    //                    {
    //                        entity.DuKienTuNgay = request.DuKienTuNgay;
    //                    }
    //                    else
    //                    {
    //                        entity.DuKienTuNgay = request.DuKienTuNgay;
    //                    }
    //                }
    //            }
    //            else
    //            {
    //                entity.DuKienTuNgay = DateTime.Now;
    //            }

    //            if (request.DuKienDenNgay.HasValue)
    //            {
    //                if (entity.TrangThaiId != 1 && entity.TrangThaiId != 0)
    //                {
    //                    if (request.DuKienDenNgay.Value > entity.DuKienDenNgay.Value && userName != "ceo" && me.Id != tp.NguoiQuanLyId)
    //                    {
    //                        entity.DuKienDenNgay = request.DuKienDenNgay;
    //                    }
    //                    else
    //                    {
    //                        entity.DuKienDenNgay = request.DuKienDenNgay;
    //                    }
    //                }
    //            }
    //            else
    //            {
    //                entity.DuKienDenNgay = DateTime.Now;
    //            }


    //            if (request.GioCongDuKien == null || request.GioCongDuKien <= 0)
    //            {
    //                entity.GioCongDuKien = 1;
    //            }
    //            else
    //            {
    //                if (userName == "ceo" || me.Id == tp.NguoiQuanLyId)
    //                {
    //                    entity.GioCongDuKien = request.GioCongDuKien;
    //                }
    //                else if (entity.TrangThaiId == 0)
    //                {
    //                    entity.GioCongDuKien = request.GioCongDuKien;
    //                }
    //            }


    //            //
    //            if (!request.ThucTeTuNgay.HasValue)
    //            {
    //                entity.ThucTeTuNgay = entity.DuKienTuNgay;
    //            }
    //            if (!request.ThucTeDenNgay.HasValue)
    //            {
    //                entity.ThucTeDenNgay = entity.DuKienDenNgay;
    //            }


    //            entity.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
    //            entity.NgaySua = DateTime.Now;

    //            _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Update(entity);
    //            _unitOfWork.Commit();
    //            response.Data = true;
    //        }
    //        else
    //        {
    //            response.Message = "Không tồn tại công việc";
    //        }

    //    }
    //    catch (Exception ex)
    //    {
    //        response.Error = true;
    //        response.Message = ex.Message;
    //    }

    //    return response;
    //}

    /// <summary>
    /// SaveChiTietAsync
    /// </summary>
    /// <param name="request"></param>
    /// <returns></returns>
    public BaseResponse<bool> SaveChiTietAsync(PostQuanLiCongViec_ChiTietRequest request)
    {
        var response = new BaseResponse<bool>();
        response.Data = false;
        try
        {

            response.Error = true;
            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
            var check = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>()
                .Find(x => x.Id == request.CongViecId && x.IsDeleted != true);
            if (check == null || string.IsNullOrWhiteSpace(userName))
            {
                response.Message = "Không tìm thấy việc chính hoặc phiên đăng nhập đã hết hạn.";
                return response;
            }
            if (string.IsNullOrWhiteSpace(request.TenCongViecCon))
            {
                response.Message = "Vui lòng nhập tên việc con.";
                return response;
            }
            request.TenCongViecCon = request.TenCongViecCon.Trim();
            var children = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_CHITIET>();
            if (request.Id != Guid.Empty)
            {
                var entity = children.Find(x => x.Id == request.Id && x.CongViecId == check.Id && x.IsDeleted != true);
                if (entity == null || entity.TrangThaiId == 6)
                {
                    response.Message = "Việc con không thuộc việc chính, đã bị xóa hoặc đã hoàn thành.";
                    return response;
                }
                if (userName != entity.NguoiTao && !CheckIsLanhDaoCongViec(entity.CongViecId))
                {
                    response.Message = "Bạn không có quyền sửa việc con này.";
                    return response;
                }
                if (children.Find(x => x.Id != entity.Id && x.CongViecId == check.Id && x.IsDeleted != true
                    && x.NguoiTao == entity.NguoiTao && x.TenCongViecCon == request.TenCongViecCon) != null)
                {
                    response.Message = "Đã tồn tại việc con cùng tên.";
                    return response;
                }
                entity.Weight = request.Weight;
                entity.TenCongViecCon = request.TenCongViecCon;
                entity.NgayHoanThanh = request?.NgayHoanThanh ?? DateTime.Now;
                entity.IsOT = request.IsOT;
                entity.SoGioCong = request.SoGioCong;
                entity.Priority = request.Priority;
                entity.LyDoOT = request.LyDoOT;
                entity.NgaySua = DateTime.Now;
                entity.NguoiSua = userName;
                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_CHITIET>().Update(entity);
                _unitOfWork.Commit();
                response.Data = true;
            }
            else
            {
                var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);
                if (me == null || (me.Id != check.NguoiThucHienId && !CheckIsLanhDaoCongViec(check.Id)))
                {
                    response.Message = "Chỉ người thực hiện hoặc người quản lý việc chính được thêm việc con.";
                    return response;
                }
                if (children.Find(x => x.CongViecId == check.Id && x.IsDeleted != true
                    && x.NguoiTao == userName && x.TenCongViecCon == request.TenCongViecCon) != null)
                {
                    response.Message = "Đã tồn tại việc con cùng tên.";
                    return response;
                }
                var add = _mapper.Map<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_CHITIET>(request);
                if (add.LAT.HasValue) add.LAT = Math.Round(add.LAT.Value, 8);
                if (add.LON.HasValue) add.LON = Math.Round(add.LON.Value, 8);
                add.Id = Guid.NewGuid();
                add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgayTao = DateTime.Now;
                add.Weight = request.Weight ?? 1;
                add.ReturnCount = request.ReturnCount ?? 0;
                add.TrangThaiId = 3;
                add.IsActived = true;
                add.IsDeleted = false;
                add.Priority = request.Priority ?? 1;
                add.TenCongViecCon = request.TenCongViecCon;
                add.BlockedFlag = request.BlockedFlag ?? false;
                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_CHITIET>().Add(add);
                _unitOfWork.Commit();
                response.Data = true;
            }
            response.Error = false;
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }



    /// <summary>
    /// SaveKetQuaTest
    /// </summary>
    /// <param name="request"></param>
    /// <returns></returns>
    public BaseResponse<bool> SaveKetQuaTest(PostQuanLyCongViec_LoiRequest request)
    {
        var response = new BaseResponse<bool>();
        response.Data = false;
        try
        {

            if (request.CongViecId == null)
            {
                response.Message = "Không tồn tại công việc chính !";

                return response;
            }

            var cv = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Find(x => x.Id == request.CongViecId);
            if (cv == null)
            {
                response.Message = "Công việc không tồn tại";
                return response;
            }

            var cvct = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_CHITIET>().Find(x => x.Id == request.ChiTietCongViecId);
            if (cvct == null)
            {
                response.Message = "Công việc chi tiết không tồn tại";
                return response;
            }

            var entity = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI>().Find(x => x.Id == request.Id);
            if (entity == null)
            {
                response.Message = "Không tồn tại nội dung test này";
                return response;
            }

            var now = DateTime.Now;
            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
            var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);
            var isupdate = CheckIsLanhDaoCongViec(request.CongViecId) || (userName == cvct.NguoiTao);
            if (!isupdate)
            {
                response.Message = "Không có quyền thêm mới";
                return response;
            }
            _mapper.Map(request, entity);


            entity.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
            entity.NgaySua = DateTime.Now;

            _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI>().Update(entity);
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


    #region GuiTest
    public BaseResponse<bool> GuiTest(PostChuyenNguoiTestRequest request)
    {
        var response = new BaseResponse<bool>();
        response.Data = false;
        try
        {

            if (request.CongViecId == null)
            {
                response.Message = "Không tồn tại công việc chính !";

                return response;
            }
            var checkcv = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Find(x => x.Id == request.CongViecId);
            if (checkcv == null)
            {
                response.Message = "Không tồn tại công việc chính !";
                return response;
            }
            var checkcvct = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_CHITIET>().Find(x => x.Id == request.ChiTietCongViecId);
            if (checkcvct == null)
            {
                response.Message = "Không tồn tại công việc chi tiết !";
                return response;
            }
            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
            var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);
            var isupdate = CheckIsLanhDaoCongViec(request.CongViecId) || (userName == checkcvct.NguoiTao) || (me.Id == checkcv.NguoiThucHienId);
            if (isupdate)
            {
                var nth = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.Id == request.NguoiKiemTraId);
                var add = new ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI();
                add.Id = Guid.NewGuid();
                add.NguoiTao = nth.UserName;
                add.NgayTao = DateTime.Now;
                add.MoTa = request.MoTa;
                add.TenGoi = request.TenGoi;
                add.IsDeleted = false;
                add.IsCoLoi = false;
                add.IsOT = false;

                add.ChiTietCongViecId = checkcvct.Id;
                add.CongViecId = checkcv.Id;
                add.NgayChuyenTest = request?.NgayChuyenTest ?? DateTime.Now;
                add.YeuCauTest = request?.YeuCauTest ?? "Chuyển người kiểm tra";


                add.LanXuLy = 1;
                add.IsCoLoi = false;
                add.IsOT = false;
                add.TrangThaiXuLyId = 4;

                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI>().Add(add);
                _unitOfWork.Commit();
                response.Data = true;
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

    #region GiaoViec

    public BaseResponse<bool> GiaoViec(GiaoViecRequest param)
    {

        BaseResponse<bool> response = new BaseResponse<bool>();
        response.Data = false;
        try
        {

            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
            var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);
            if (param == null || param.CongViecId == Guid.Empty)
            {
                response.Message = "Không tồn tại thông tin công việc!";
                return response;
            }



            var cv = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Find(x => x.Id == param.CongViecId);
            if (cv == null)
            {
                response.Message = "Không tồn tại công việc!";
                return response;
            }

            var checkquyen = CheckIsLanhDaoCongViec(cv.Id);
            if (!checkquyen)
            {
                response.Message = "Không có thẩm quyền thực hiện!";
                return response;
            }


            var parameters = new[]
           {
                new SqlParameter("@UserName", userName),
                new SqlParameter("@CongViecId", (object?)param.CongViecId ?? DBNull.Value),
                new SqlParameter("@NguoiThucHienId", (object?)param.NguoiThucHienId ?? DBNull.Value),
                new SqlParameter("@NguoiKiemTraId", (object?)param.NguoiKiemTraId ?? DBNull.Value),
                new SqlParameter("@AssignTo", (object?)param.AssignTo ?? DBNull.Value),
                new SqlParameter("@DuKienTuNgay",
                    param.DuKienTuNgay.HasValue ? param.DuKienTuNgay : DBNull.Value),
                new SqlParameter("@DuKienDenNgay",
                    param.DuKienDenNgay.HasValue ? param.DuKienDenNgay : DBNull.Value),
                new SqlParameter("@GioCongDuKien",
                    param.GioCongDuKien.HasValue ? param.GioCongDuKien.Value : 0),
                new SqlParameter("@GhiChu", param.GhiChu),
            };

            var result = _unitOfWork.GetRepository<ModelXacNhan>()
              .ExcuteStoredProcedure("sp_QCVPRO_GiaoViec", parameters)?.FirstOrDefault() ?? new ModelXacNhan();


            response.Data = result.Status;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    #endregion

    #region BatDauCongViec

    public BaseResponse<bool> BatDauCongViec(BatDauCongViecRequest param)
    {

        BaseResponse<bool> response = new BaseResponse<bool>();
        response.Data = false;
        try
        {

            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
            var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);
            if (param == null || param.CongViecId == Guid.Empty)
            {
                response.Message = "Không tồn tại thông tin công việc!";
                return response;
            }



            var cv = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Find(x => x.Id == param.CongViecId);
            if (cv == null)
            {
                response.Message = "Không tồn tại công việc!";
                return response;
            }

            var checkquyen = cv.NguoiThucHienId == me.Id || CheckIsLanhDaoCongViec(cv.Id);
            if (!checkquyen)
            {
                response.Message = "Không có thẩm quyền thực hiện!";
                return response;
            }


            var parameters = new[]
           {
                new SqlParameter("@UserName", userName),
                new SqlParameter("@CongViecId", (object?)param.CongViecId ?? DBNull.Value),
                 new SqlParameter("@ThucTeTuNgay",
                    param.ThucTeTuNgay.HasValue ? param.ThucTeTuNgay : DBNull.Value),
                new SqlParameter("@GhiChu", param.GhiChu),
            };

            var result = _unitOfWork.GetRepository<ModelXacNhan>()
              .ExcuteStoredProcedure("sp_QCVPRO_BatDauCongViec", parameters)?.FirstOrDefault() ?? new ModelXacNhan();


            response.Data = result.Status;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    #endregion



    #region MoLaiCongViec
    public BaseResponse<string> MoLaiCongViec(PostMoLaiCongViec param)
    {

        BaseResponse<string> response = new BaseResponse<string>();
        response.Data = "";
        try
        {

            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
            var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);


            var parameters = new[]
           {
                new SqlParameter("@UserName", userName),
                new SqlParameter("@ItemType", param.ItemType),
                new SqlParameter("@Id", (object?)param.Id ?? DBNull.Value),

            };

            var result = _unitOfWork.GetRepository<ModelXacNhan>()
              .ExcuteStoredProcedure("sp_QCV_ReopenCongViec", parameters)?.FirstOrDefault() ?? new ModelXacNhan();


            response.Data = result.Message;


        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    #endregion

    #region MoveStatusLoi
    public BaseResponse<string> MoveStatusLoi(MoveStatusLoiRequest request)
    {

        BaseResponse<string> response = new BaseResponse<string>();
        response.Data = "";
        try
        {

            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
            var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);


            var parameters = new[]
           {

            new SqlParameter("@LoiId", (object?)request.LoiId ?? DBNull.Value),
                 new SqlParameter("@CongViecId", (object?)request.CongViecId ?? DBNull.Value),
                  new SqlParameter("@ChiTietCongViecId", (object?)request.ChiTietCongViecId ?? DBNull.Value),
                new SqlParameter("@TrangThaiId", request.TrangThaiId),
                new SqlParameter("@AssignTo", (object?)request.AssignTo ?? DBNull.Value),
                new SqlParameter("@Mode", request.Mode),
                new SqlParameter("@ItemType", request.ItemType),
                new SqlParameter("@NguoiSua", userName),

            };

            var result = _unitOfWork.GetRepository<ModelXacNhan>()
              .ExcuteStoredProcedure("sp_QCV_MoveStatusLoi", parameters)?.FirstOrDefault() ?? new ModelXacNhan();


            response.Data = result.Message;


        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    #endregion
    #region MoveStatus
    public BaseResponse<string> MoveStatus(PostMoveStatus param)
    {

        BaseResponse<string> response = new BaseResponse<string>();
        response.Data = "";
        try
        {

            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
            var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);


            var parameters = new[]
           {
                new SqlParameter("@Id", (object?)param.Id ?? DBNull.Value),
                new SqlParameter("@TrangThaiId", param.TrangThaiId),
                new SqlParameter("@AssignTo", (object?)param.AssignTo ?? DBNull.Value),
                new SqlParameter("@Mode", param.Mode),
                new SqlParameter("@ItemType", param.ItemType),
                new SqlParameter("@NguoiSua", userName),

            };

            var result = _unitOfWork.GetRepository<ModelXacNhan>()
              .ExcuteStoredProcedure("sp_QCV_MoveStatus", parameters)?.FirstOrDefault() ?? new ModelXacNhan();


            response.Data = result.Message;


        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    #endregion


    #region Kiem tra GuiLaiTest va CapNhatFix
    private QcvQuyenFixTestDto KiemTraQuyenFixTest(Guid loiId)
    {

        try
        {

            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
            var parameters = new[]
           {
                new SqlParameter("@iUserName", userName),
                new SqlParameter("@iLoiId", loiId),

            };

            var result = _unitOfWork.GetRepository<QcvQuyenFixTestDto>()
              .ExcuteStoredProcedure("sp_QCV_KiemTraQuyenXuLyFixVaTest", parameters)?.FirstOrDefault() ?? new QcvQuyenFixTestDto { Message = "Không đọc được dữ liệu quyền." };

            return result;
        }
        catch
        {

        }

        return new QcvQuyenFixTestDto
        {
            CoQuyenFix = false,
            CoQuyenGuiLaiTest = false,
            Message = "Không kiểm tra được quyền."
        };
    }
    public BaseResponse<string> CapNhatFix(PostCapNhatFixRequest request)
    {

        BaseResponse<string> response = new BaseResponse<string>();
        response.Data = "";
        try
        {

            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
            var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);
            if (request == null || request.Id == Guid.Empty)
            {
                response.Data = "Không tồn tại thông tin công việc!";
                return response;
            }


            var permission = KiemTraQuyenFixTest(request.Id);


            if (!permission.CoQuyenFix)
            {
                response.Data = "Bạn không có quyền cập nhật fix!";
                return response;
            }

            var parameters = new[]
            {
                new SqlParameter("@Id",
                    request.Id),
                new SqlParameter("@NoiDungFix", request.NoiDungFix),
                new SqlParameter("@SoGioFix", request.SoGioFix),
                 new SqlParameter("@NguoiSua", userName),
                 new SqlParameter("@NgayFix",
                    request.NgayFix.HasValue ? request.NgayFix.Value :DateTime.Now)
            };

            var result = _unitOfWork.GetRepository<ModelXacNhan>()
              .ExcuteStoredProcedure("sp_QCV_Loi_CapNhatFix", parameters)?.FirstOrDefault() ?? new ModelXacNhan { Message = "Không đọc được dữ liệu quyền." };


            response.Data = result.Message;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }


    public BaseResponse<FixInfoDto> GetFixInfo(GetByIdRequest request)
    {

        BaseResponse<FixInfoDto> response = new BaseResponse<FixInfoDto>();
        var data = new FixInfoDto()
        {
            NoiDungFix = "",
            SoGioFix = 0
        };
        try
        {


            var loi = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI>().Find(x => x.Id == request.Id);
            if (loi != null)
            {
                data.NoiDungFix = loi.MoTa;
                data.SoGioFix = loi?.SoGioFix ?? 0;
            }

            response.Data = data;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }


    public BaseResponse<string> GuiLaiTest(GetByIdRequest request)
    {

        BaseResponse<string> response = new BaseResponse<string>();
        response.Data = "";
        try
        {

            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
            var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);
            if (request == null || request.Id == Guid.Empty)
            {
                response.Data = "Không tồn tại thông tin công việc!";
                return response;
            }
            var id = request.Id.HasValue ? request.Id.Value : Guid.Empty;

            var permission = KiemTraQuyenFixTest(id);


            if (!permission.CoQuyenGuiLaiTest)
            {
                response.Data = "Bạn không có quyền gửi lại test!";
                return response;
            }

            var parameters = new[]
            {
                new SqlParameter("@Id",
                    request.Id),
                 new SqlParameter("@NguoiGui", userName)
            };

            var result = _unitOfWork.GetRepository<ModelXacNhan>()
              .ExcuteStoredProcedure("sp_QCV_Loi_GuiLaiTest", parameters)?.FirstOrDefault() ?? new ModelXacNhan { Message = "Không đọc được dữ liệu quyền." };


            response.Data = result.Message;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    #endregion

    #region HoanThanhViecChinh
    public BaseResponse<string> HoanThanhViecChinh(GetByIdRequest param)
    {

        BaseResponse<string> response = new BaseResponse<string>();
        response.Data = "";
        try
        {

            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
            var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);
            if (param == null || param.Id == Guid.Empty)
            {
                response.Data = "Không tồn tại thông tin công việc!";
                return response;
            }



            var cv = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Find(x => x.Id == param.Id);
            if (cv == null)
            {
                response.Data = "Không tồn tại công việc!";
                return response;
            }

            var checkquyen = CheckIsLanhDaoCongViec(cv.Id);
            if (!checkquyen)
            {
                response.Data = "Không có thẩm quyền thực hiện!";
                return response;
            }


            var parameters = new[]
           {
                new SqlParameter("@UserName", userName),
                new SqlParameter("@Id", (object?)param.Id ?? DBNull.Value),

            };

            var result = _unitOfWork.GetRepository<ModelXacNhan>()
              .ExcuteStoredProcedure("sp_HoanThanhViecChinh", parameters)?.FirstOrDefault() ?? new ModelXacNhan();


            response.Data = result.Message;

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    #endregion
    public BaseResponse<bool> SaveChuyenNguoiTest(PostChuyenNguoiTestRequest request)
    {
        var response = new BaseResponse<bool>();
        response.Data = false;
        try
        {

            if (request.CongViecId == null)
            {
                response.Message = "Không tồn tại công việc chính !";

                return response;
            }
            var checkcv = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Find(x => x.Id == request.CongViecId);
            if (checkcv == null)
            {
                response.Message = "Không tồn tại công việc chính !";
                return response;
            }
            var checkcvct = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_CHITIET>().Find(x => x.Id == request.ChiTietCongViecId);
            if (checkcvct == null)
            {
                response.Message = "Không tồn tại công việc chi tiết !";
                return response;
            }
            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
            var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);
            var isupdate = CheckIsLanhDaoCongViec(request.CongViecId) || (userName == checkcvct.NguoiTao) || (me.Id == checkcv.NguoiThucHienId);
            if (isupdate)
            {
                var nth = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.Id == request.NguoiKiemTraId);
                var add = new ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI();
                add.Id = Guid.NewGuid();
                add.NguoiTao = nth.UserName;
                add.NgayTao = DateTime.Now;
                add.MoTa = request.MoTa;
                add.TenGoi = request.TenGoi;
                add.IsDeleted = false;
                add.IsCoLoi = false;
                add.IsOT = false;

                add.ChiTietCongViecId = checkcvct.Id;
                add.CongViecId = checkcv.Id;
                add.NgayChuyenTest = DateTime.Now;
                add.YeuCauTest = "Chuyển người kiểm tra";


                add.LanXuLy = 1;
                add.IsCoLoi = false;
                add.IsOT = false;
                add.TrangThaiXuLyId = 4;

                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI>().Add(add);
                _unitOfWork.Commit();
                response.Data = true;
            }




        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    /// <summary>
    /// SaveBaoCaoTestLoi
    /// </summary>
    /// <param name="request"></param>
    /// <returns></returns>
    public BaseResponse<bool> SaveBaoCaoTestLoi(PostQuanLyCongViec_LoiRequest request)
    {
        var response = new BaseResponse<bool>();
        response.Data = false;
        try
        {
            if (request.CongViecId == Guid.Empty)
            {
                response.Message = "Công việc không tồn tại";
                return response;
            }

            var cv = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Find(x => x.Id == request.CongViecId);
            if (cv == null)
            {
                response.Message = "Công việc không tồn tại";
                return response;
            }

            var cvct = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_CHITIET>().Find(x => x.Id == request.ChiTietCongViecId);
            if (cvct == null)
            {
                response.Message = "Công việc chi tiết không tồn tại";
                return response;
            }
            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
            var isupdate = CheckIsLanhDaoCongViec(request.CongViecId) || (userName == cvct.NguoiTao);
            if (!isupdate)
            {
                response.Message = "Không có quyền thêm mới";
                return response;
            }


            var now = DateTime.Now;

            var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);
            var add = _mapper.Map<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI>(request);
            add.Id = Guid.NewGuid();
            add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
            add.NgayTao = DateTime.Now;
            add.TrangThaiXuLyId = request.TrangThaiXuLyId.HasValue ? request.TrangThaiXuLyId.Value : 1;
            add.LoaiKetQuaId = request.LoaiKetQuaId.HasValue ? request.LoaiKetQuaId.Value : 1;
            add.LanXuLy = 1;
            add.IsDeleted = false;
            _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI>().Add(add);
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


    /// <summary>
    /// SaveLoiAsync
    /// </summary>
    /// <param name="request"></param>
    /// <returns></returns>
    public BaseResponse<Guid> SaveLoiAsync(PostQuanLyCongViec_LoiRequest request)
    {
        var response = new BaseResponse<Guid>();
        try
        {
            var id = request.Id == Guid.Empty ? Guid.NewGuid() : request.Id;
            var now = DateTime.Now;

            var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI>().Find(x => x.Id == id);
            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
            var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);
            if (update is not null)
            {

                _mapper.Map(request, update);

                update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                update.NgaySua = DateTime.Now;


                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI>().Update(update);
                _unitOfWork.Commit();

                response.Data = id;
            }
            else
            {
                var add = _mapper.Map<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI>(request);
                add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name;
                add.NgayTao = DateTime.Now;
                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_LOI>().Add(add);
                _unitOfWork.Commit();
                response.Data = add.Id;
            }
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }


    /// <summary>
    /// SavePhanHoiAsync
    /// </summary>
    /// <param name="request"></param>
    /// <returns></returns>
    public BaseResponse<Guid> SavePhanHoiAsync(PostPhanHoiRequest request)
    {
        var response = new BaseResponse<Guid>();
        try
        {
            var id = request.Id == Guid.Empty ? Guid.NewGuid() : request.Id;
            var now = DateTime.Now;

            var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_PHANHOI>().Find(x => x.Id == id);
            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
            var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);
            if (update is not null)
            {

                // 05/12/2026: chỉ người gửi được sửa (trước đây ai biết Id cũng ghi đè và nhận luôn là người gửi)
                if (me == null || update.NguoiGuiId != me.Id) throw new Exception("Bạn chỉ được sửa bình luận của chính mình.");
                _mapper.Map(request, update);
                update.NoiDungHtml = REPONSITORY.DUAN.PHANHOI.PhanHoiHtml.LamSach(update.NoiDungHtml);   // chặn stored XSS

                update.NguoiGuiId = me.Id;
                update.NgayGui = DateTime.Now;


                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_PHANHOI>().Update(update);
                _unitOfWork.Commit();

                response.Data = id;
            }
            else
            {
                var add = _mapper.Map<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_PHANHOI>(request);
                if (me == null) throw new Exception("Không xác định được người gửi.");
                add.NoiDungHtml = REPONSITORY.DUAN.PHANHOI.PhanHoiHtml.LamSach(add.NoiDungHtml);   // 05/12/2026: chặn stored XSS
                add.NguoiGuiId = me.Id;
                add.NgayGui = DateTime.Now;
                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_PHANHOI>().Add(add);
                _unitOfWork.Commit();
                response.Data = add.Id;
            }
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    /// <summary>
    /// MoveTaskStatusAsync
    /// </summary>
    /// <param name="congViecId"></param>
    /// <param name="trangThaiId"></param>
    /// <param name="assignTo"></param>
    /// <returns></returns>
    public BaseResponse<bool> MoveTaskStatusAsync(Guid congViecId, int trangThaiId, Guid? assignTo)
    {
        var response = new BaseResponse<bool>();
        response.Data = false;
        try
        {


            var id = congViecId == Guid.Empty ? Guid.NewGuid() : congViecId;


            var now = DateTime.Now;

            var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Find(x => x.Id == id && x.IsDeleted);
            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
            var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);


            if (update is not null)
            {



                DateTime? thucTeTuNgay = null;
                DateTime? thucTeDenNgay = null;
                bool? isXacNhan = null;

                if (trangThaiId == 3)
                    thucTeTuNgay = DateTime.Now;

                if (trangThaiId == 5)
                    isXacNhan = false;

                if (trangThaiId == 6)
                {
                    thucTeDenNgay = DateTime.Now;
                    isXacNhan = true;
                }


                update.TrangThaiId = trangThaiId;
                update.AssignTo = assignTo;
                update.ThucTeTuNgay = thucTeTuNgay;
                update.ThucTeDenNgay = thucTeDenNgay;
                update.NgaySua = DateTime.Now;
                update.NguoiSua = userName;
                update.IsXacNhan = isXacNhan.HasValue ? isXacNhan.Value : false;

                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Update(update);
                _unitOfWork.Commit();

                response.Data = true;
            }

        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;

        }

        return response;
    }


    /// <summary>
    /// ApproveTaskAsync
    /// </summary>
    /// <param name="congViecId"></param>
    /// <param name="approved"></param>
    /// <param name="isCEO"></param>
    /// <param name="isTruongPhong"></param>
    /// <returns></returns>
    /// <exception cref="UnauthorizedAccessException"></exception>
    public BaseResponse<bool> ApproveTaskAsync(Guid congViecId, bool approved, bool isCEO, bool isTruongPhong)
    {
        var response = new BaseResponse<bool>();
        response.Data = false;
        if (!isCEO && !isTruongPhong)
            throw new UnauthorizedAccessException("Bạn không có quyền duyệt việc.");

        try
        {


            var id = congViecId == Guid.Empty ? Guid.NewGuid() : congViecId;


            var now = DateTime.Now;

            var update = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Find(x => x.Id == id && x.IsDeleted);
            var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
            var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);


            if (update is not null)
            {

                update.IsXacNhan = approved;
                update.TrangThaiId = approved ? 6 : 7;
                update.NgaySua = DateTime.Now;
                update.NguoiSua = userName;
                update.NgayHoanThanh = (update.IsXacNhan ? DateTime.Now : update.NgayHoanThanh);



                _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Update(update);
                _unitOfWork.Commit();

                response.Data = true;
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


    #region Dashboard cv
    public BaseResponse<PhanViecDashboardDto> GetDashboardPhanViec(GetPhanViecDashboardRequest request)
    {
        var response = new BaseResponse<PhanViecDashboardDto>();

        try
        {
            var userName = _contextAccessor.HttpContext?.User?.Identity?.Name;
            if (string.IsNullOrWhiteSpace(userName))
                throw new Exception("Không xác định được tài khoản đăng nhập.");

            var me = _unitOfWork.GetRepository<TAIKHOAN>()
                .Find(x => x.UserName == userName && !x.IsDeleted);

            if (me == null)
                throw new Exception("Không tồn tại dữ liệu tài khoản.");

            var parameters = new[]
            {
            new SqlParameter("@iUserNameId", SqlDbType.UniqueIdentifier) { Value = me.Id },
            new SqlParameter("@iTuNgay", SqlDbType.Date)
            {
                Value = request.TuNgay.HasValue ? request.TuNgay.Value.Date : DBNull.Value
            },
            new SqlParameter("@iDenNgay", SqlDbType.Date)
            {
                Value = request.DenNgay.HasValue ? request.DenNgay.Value.Date : DBNull.Value
            }
        };

            var raw = _unitOfWork.GetRepository<PhanViecDashboardRawDto>()
                .ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_GetDashboard", parameters)
                .FirstOrDefault();

            if (raw == null)
            {
                response.Data = new PhanViecDashboardDto();
                return response;
            }

            response.Data = new PhanViecDashboardDto
            {
                Summary = DeserializeOrDefault(raw.SummaryJson, new PhanViecDashboardSummaryDto()),
                AllPeople = DeserializeOrDefault(raw.AllPeopleJson, new List<PhanViecPersonChartDto>()),
                MyDepartmentPeople = DeserializeOrDefault(raw.MyDepartmentPeopleJson, new List<PhanViecPersonChartDto>()),
                Departments = DeserializeOrDefault(raw.DepartmentsJson, new List<PhanViecDepartmentChartDto>()),
                Projects = DeserializeOrDefault(raw.ProjectsJson, new List<PhanViecProjectChartDto>()),
                AllTimeline = DeserializeOrDefault(raw.AllTimelineJson, new List<PhanViecTimelineChartDto>()),
                MyTimeline = DeserializeOrDefault(raw.MyTimelineJson, new List<PhanViecTimelineChartDto>())
            };
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }

    private static T DeserializeOrDefault<T>(string? json, T fallback)
    {
        if (string.IsNullOrWhiteSpace(json)) return fallback;
        return JsonConvert.DeserializeObject<T>(json) ?? fallback;
    }



    #endregion

    #region Thong tin ve du an khi tao viec
    /* ============================================================================
   3. SERVICE/API - DÙNG UNIT OF WORK HIỆN CÓ
   ============================================================================ */
    /* Bổ sung vào interface service:
    BaseResponse<MODELProjectHoverPreview> GetProjectHoverPreview(GetProjectHoverPreviewRequest request);
    */
    public BaseResponse<MODELProjectHoverPreview> GetProjectHoverPreview(GetProjectHoverPreviewRequest request)
    {
        var response = new BaseResponse<MODELProjectHoverPreview>();
        try
        {
            if (request == null || request.DuAnId == Guid.Empty)
                throw new Exception("Dự án không hợp lệ.");

            var userName = _contextAccessor.HttpContext?.User?.Identity?.Name;
            if (string.IsNullOrWhiteSpace(userName))
                throw new UnauthorizedAccessException("Không xác định được tài khoản đăng nhập.");

            var me = _unitOfWork.GetRepository<TAIKHOAN>()
                .Find(x => x.UserName == userName && !x.IsDeleted && x.IsActived);
            if (me == null)
                throw new UnauthorizedAccessException("Tài khoản không tồn tại hoặc đã ngừng hoạt động.");

            var parameters = new[]
            {
            new SqlParameter("@iDuAnId", request.DuAnId),
            new SqlParameter("@iUserNameId", me.Id)
        };

            var data = _unitOfWork.GetRepository<MODELProjectHoverPreview>()
                .ExcuteStoredProcedure("sp_DUAN_QUANLYDUAN_GetHoverPreview", parameters)
                .FirstOrDefault();

            if (data == null)
            {
                response.Error = true;
                response.Message = "Không tìm thấy dự án hoặc bạn không có quyền xem.";
                return response;
            }

            response.Data = data;
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }


    #endregion

    #region lich su thao tac cong viec
    public BaseResponse<List<MODELQuanLyCongViecTimeline>> GetLichSuTongHop(
    GetLichSuTongHopRequest request)
    {
        var response = new BaseResponse<List<MODELQuanLyCongViecTimeline>>
        {
            Data = new List<MODELQuanLyCongViecTimeline>()
        };

        try
        {
            if (request == null || request.CongViecId == Guid.Empty)
                throw new Exception("Công việc không hợp lệ.");

            var userName = _contextAccessor.HttpContext?.User?.Identity?.Name;

            if (string.IsNullOrWhiteSpace(userName))
                throw new UnauthorizedAccessException(
                    "Không xác định được tài khoản đăng nhập.");

            var me = _unitOfWork.GetRepository<TAIKHOAN>()
                .Find(x =>
                    x.UserName == userName
                    && !x.IsDeleted
                    && x.IsActived);

            if (me == null)
                throw new UnauthorizedAccessException(
                    "Tài khoản không tồn tại hoặc đã ngừng hoạt động.");

            var parameters = new[]
            {
            new SqlParameter(
                "@iCongViecId",
                SqlDbType.UniqueIdentifier)
            {
                Value = request.CongViecId
            }
        };

            var data = _unitOfWork
                .GetRepository<MODELQuanLyCongViecTimeline>()
                .ExcuteStoredProcedure(
                    "sp_DUAN_QUANLYCONGVIEC_GetLichSuTongHop",
                    parameters)
                .ToList();

            response.Data = data;

            if (data.Count == 0)
                response.Message = "Công việc chưa có dữ liệu lịch sử.";
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    #endregion

    #region Loc cong viec theo du an
    public BaseResponse<GetListPagingResponse> GetListDuAnThamGia(GetDuAnThamGiaRequest request)
    {
        var response = new BaseResponse<GetListPagingResponse>();
        try
        {
            request ??= new GetDuAnThamGiaRequest();
            var userName = _contextAccessor.HttpContext?.User?.Identity?.Name;
            if (string.IsNullOrWhiteSpace(userName)) throw new Exception("Không xác định được tài khoản đăng nhập.");
            var me = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == userName && !x.IsDeleted);
            if (me == null) throw new Exception("Không tồn tại dữ liệu tài khoản.");

            request.PageIndex = Math.Max(0, request.PageIndex);
            request.RowPerPage = request.RowPerPage <= 0 ? 20 : Math.Min(request.RowPerPage, 100);
            request.VaiTro = NormalizeVaiTroDuAn(request.VaiTro);
            var iTotalRow = new SqlParameter("@oTotalRow", SqlDbType.BigInt) { Direction = ParameterDirection.Output };
            var parameters = new[]
            {
            new SqlParameter("@iUserId", me.Id),
            new SqlParameter("@iVaiTro", SqlDbType.VarChar, 20) { Value = request.VaiTro },
            new SqlParameter("@iTextSearch", SqlDbType.NVarChar, 500)
            {
                Value = string.IsNullOrWhiteSpace(request.TextSearch) ? DBNull.Value : request.TextSearch.Trim()
            },
            new SqlParameter("@iPageIndex", request.PageIndex),
            new SqlParameter("@iRowsPerPage", request.RowPerPage),
            iTotalRow
        };

            var result = _unitOfWork.GetRepository<DuAnThamGiaDto>()
                .ExcuteStoredProcedure("sp_DUAN_GetListDuAnThamGia_Paging", parameters)
                .ToList();
            response.Data = new GetListPagingResponse
            {
                PageIndex = request.PageIndex,
                Data = result,
                TotalRow = iTotalRow.Value == DBNull.Value ? 0 : Convert.ToInt32(iTotalRow.Value)
            };
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }

    public BaseResponse<DuAnChiTietDashboardDto> GetChiTietDuAnThamGia(GetByIdRequest request)
    {
        var response = new BaseResponse<DuAnChiTietDashboardDto>();

        try
        {
            if (request.Id == Guid.Empty) throw new Exception("Dự án không hợp lệ.");
            var userName = _contextAccessor.HttpContext?.User?.Identity?.Name;
            if (string.IsNullOrWhiteSpace(userName)) throw new Exception("Không xác định được tài khoản đăng nhập.");
            var me = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == userName && !x.IsDeleted);
            if (me == null) throw new Exception("Không tồn tại dữ liệu tài khoản.");

            // Helper hiện tại ánh xạ một result set/lần gọi nên dùng hai store riêng.
            var workParameters = new[]
            {
            new SqlParameter("@iDuAnId", request.Id),
            new SqlParameter("@iUserId", me.Id)
        };
            var works = _unitOfWork.GetRepository<CongViecDuAnDto>()
                .ExcuteStoredProcedure("sp_DUAN_GetCongViecTheoDuAnThamGia", workParameters)
                .ToList();

            var peopleParameters = new[]
            {
            new SqlParameter("@iDuAnId", request.Id),
            new SqlParameter("@iUserId", me.Id)
        };
            var people = _unitOfWork.GetRepository<NhanSuDuAnDto>()
                .ExcuteStoredProcedure("sp_DUAN_GetNhanSuTheoDuAnThamGia", peopleParameters)
                .ToList();

            response.Data = new DuAnChiTietDashboardDto { CongViec = works, NhanSu = people };
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }

    private static string NormalizeVaiTroDuAn(string? value)
    {
        value = (value ?? "all").Trim().ToLowerInvariant();
        return value is "performer" or "reviewer" or "assignto" ? value : "all";
    }
    #endregion



    #region Nhac viec dashboard
    private static DateTime _nhacViecThuLai = DateTime.MinValue;
    public BaseResponse<List<MODELNhacViecDuKien>> GetNhacViecDuKien(GetNhacViecDuKienRequest request)
    {
        var response = new BaseResponse<List<MODELNhacViecDuKien>>();
        try
        {
            var me = GetNguoiDungNhacViec();
            // Giờ Việt Nam không đổi theo mùa; không phụ thuộc bộ múi giờ của máy chủ
            var today = DateTime.UtcNow.AddHours(7).Date;
            int nam = request.Nam ?? today.Year, thang = request.Thang ?? today.Month;
            if (nam < 2000 || nam > 2100 || thang < 1 || thang > 12) throw new ArgumentException("Tháng không hợp lệ.");
            var first = new DateTime(nam, thang, 1);
            var last = first.AddMonths(1).AddDays(-1);
            var weekEnd = today.AddDays(6);
            if (weekEnd > last) last = weekEnd;
            List<MODELNhacViecDuKien> result;
            // Thủ tục vừa lỗi thì mười phút sau mới thử lại, khỏi chờ lỗi ở mỗi lần mở
            if (DateTime.UtcNow < _nhacViecThuLai) result = NhacViecTuBang(me.Id, first, last);
            else try
            {
                result = _unitOfWork.GetRepository<MODELNhacViecDuKien>()
                    .ExcuteStoredProcedure("sp_DUAN_NHACVIEC_CuaToi", new[] {
                    new SqlParameter("@NguoiDungId", me.Id),
                    new SqlParameter("@TuNgay", SqlDbType.Date) { Value = first },
                    new SqlParameter("@DenNgay", SqlDbType.Date) { Value = last }
                    }).ToList();
            }
            catch (Exception)
            {
                // Cơ sở dữ liệu chưa có thủ tục hoặc thủ tục trả cột khác mẫu: đọc thẳng bảng để người dùng vẫn xem được
                _nhacViecThuLai = DateTime.UtcNow.AddMinutes(10);
                result = NhacViecTuBang(me.Id, first, last);
            }
            response.Data = result;
        }
        catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
        return response;
    }
    /// <summary>Việc của một người có hạn dự kiến trong khoảng ngày và chưa hoàn thành</summary>
    private List<MODELNhacViecDuKien> NhacViecTuBang(Guid userId, DateTime tu, DateTime den)
    {
        var het = den.Date.AddDays(1); var xong = (int)TrangThaiCongViec.HoanThanh;
        var viec = _unitOfWork.GetRepository<DUAN_QUANLYCONGVIEC>().GetAll(x => !x.IsDeleted && x.TrangThaiId != xong && x.DuKienDenNgay >= tu && x.DuKienDenNgay < het
            && (x.NguoiThucHienId == userId || x.NguoiKiemTraId == userId || x.AssignTo == userId)).ToList();
        if (viec.Count == 0) return new();
        var duAnId = viec.Select(x => x.DuAnId).Distinct().ToList(); var ids = viec.Select(x => x.Id).ToList();
        var duAn = _unitOfWork.GetRepository<DUAN_QUANLYDUAN>().GetAll(x => duAnId.Contains(x.Id)).ToList().ToDictionary(x => x.Id, x => x.TenDuAn);
        var daXem = _unitOfWork.GetRepository<DUAN_NHACVIEC_DAXEM>().GetAll(x => x.NguoiDungId == userId && ids.Contains(x.CongViecId)).ToList().Select(x => (x.CongViecId, x.NgayDuKien)).ToHashSet();
        return viec.OrderBy(x => x.DuKienDenNgay).Select(x => new MODELNhacViecDuKien
        {
            Id = x.Id, TenCongViec = x.TenCongViec, DuAn = duAn.GetValueOrDefault(x.DuAnId), DuKienDenNgay = x.DuKienDenNgay!.Value, TrangThaiId = x.TrangThaiId, TienDo = x.TienDo ?? 0,
            DaXem = daXem.Contains((x.Id, DateOnly.FromDateTime(x.DuKienDenNgay.Value)))
        }).ToList();
    }

    public BaseResponse<bool> DanhDauNhacViecDaXem(GetByIdRequest param)
    {
        var response = new BaseResponse<bool>();
        try
        {
            if (param.Id == Guid.Empty) throw new ArgumentException("Thiếu mã công việc.");
            var me = GetNguoiDungNhacViec();
            var result = _unitOfWork.GetRepository<MODELNhacViecDaXemResult>()
                .ExcuteStoredProcedure("sp_DUAN_NHACVIEC_DanhDauDaXem", new[] {
                new SqlParameter("@NguoiDungId", me.Id),
                new SqlParameter("@CongViecId", param.Id)
                }).ToList();
            response.Data = result.Count == 1 && result[0].Success;
        }
        catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
        return response;
    }
    private TAIKHOAN GetNguoiDungNhacViec()
    {
        var name = _contextAccessor.HttpContext?.User?.Identity?.Name;
        if (string.IsNullOrWhiteSpace(name)) throw new UnauthorizedAccessException("Chưa đăng nhập.");
        return _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == name && !x.IsDeleted)
            ?? throw new UnauthorizedAccessException("Không tìm thấy tài khoản.");
    }

    #endregion

    #region quản lý file cho du an
    public BaseResponse<GetListPagingResponse> GetTepCongViecDuAn(GetTepCongViecDuAnRequest request)
    {
        var response = new BaseResponse<GetListPagingResponse>();
        try
        {
            if (request == null || request.DuAnId == Guid.Empty)
                throw new Exception("DuAnId không hợp lệ.");
            var userName = _contextAccessor.HttpContext?.User?.Identity?.Name;
            if (string.IsNullOrWhiteSpace(userName))
                throw new Exception("Không xác định được tài khoản đăng nhập.");
            var me = _unitOfWork.GetRepository<TAIKHOAN>()
                .Find(x => x.UserName == userName && !x.IsDeleted);
            if (me == null)
                throw new Exception("Không tồn tại dữ liệu tài khoản.");
            var pageIndex = Math.Max(0, request.PageIndex);
            var pageSize = Math.Clamp(request.RowPerPage, 1, 100);
            var totalRow = new SqlParameter("@oTotalRow", SqlDbType.BigInt)
            {
                Direction = ParameterDirection.Output
            };
            var parameters = new[]
            {
            new SqlParameter("@iDuAnId", SqlDbType.UniqueIdentifier) { Value = request.DuAnId },
            new SqlParameter("@iUserId", SqlDbType.UniqueIdentifier) { Value = me.Id },
            new SqlParameter("@iPageIndex", SqlDbType.Int) { Value = pageIndex },
            new SqlParameter("@iRowsPerPage", SqlDbType.Int) { Value = pageSize },
            totalRow
        };
            var files = _unitOfWork.GetRepository<MODELTepCongViecDuAn>()
                .ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_GetTepCongViecDuAn_Paging", parameters)
                .ToList();
            response.Data = new GetListPagingResponse
            {
                PageIndex = pageIndex,
                Data = files,
                TotalRow = totalRow.Value == null || totalRow.Value == DBNull.Value
                    ? 0 : Convert.ToInt32(totalRow.Value)
            };
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }
    public BaseResponse<TepDuAnTreeResponse> GetTepCongViecDuAnTree(
     GetTepCongViecDuAnRequest request)
    {
        var response = new BaseResponse<TepDuAnTreeResponse>();

        try
        {
            if (request == null || request.DuAnId == Guid.Empty)
                throw new Exception("DuAnId không hợp lệ.");

            const int batchSize = 100;

            var files = new List<MODELTepCongViecDuAn>();

            long? expectedTotalRows = null;
            var pageIndex = 0;

            // 1. Lấy toàn bộ các trang bằng service hiện có.
            // Giữ nguyên logic phân quyền và lấy tệp trong service cũ.
            while (true)
            {
                var pagingResponse = GetTepCongViecDuAn(
                    new GetTepCongViecDuAnRequest
                    {
                        DuAnId = request.DuAnId,
                        PageIndex = pageIndex,
                        RowPerPage = batchSize
                    });

                if (pagingResponse == null)
                    throw new Exception("Không nhận được phản hồi tải tệp.");

                if (pagingResponse.Error)
                {
                    throw new Exception(
                        string.IsNullOrWhiteSpace(pagingResponse.Message)
                            ? "Không thể tải tệp đính kèm dự án."
                            : pagingResponse.Message);
                }

                var paging = pagingResponse.Data;

                if (paging == null)
                    throw new Exception("Dữ liệu phân trang không hợp lệ.");

                var totalRows = Convert.ToInt64(paging.TotalRow);

                if (totalRows < 0)
                    throw new Exception("Tổng số dòng phân trang không hợp lệ.");

                if (expectedTotalRows.HasValue &&
                    expectedTotalRows.Value != totalRows)
                {
                    throw new Exception(
                        "Dữ liệu đã thay đổi trong lúc tải. Vui lòng tải lại.");
                }

                expectedTotalRows ??= totalRows;

                var batch = paging.Data == null
                    ? new List<MODELTepCongViecDuAn>()
                    : JsonConvert.DeserializeObject<List<MODELTepCongViecDuAn>>(
                        JsonConvert.SerializeObject(paging.Data))
                      ?? new List<MODELTepCongViecDuAn>();

                files.AddRange(batch);

                // TotalRow là tổng bản ghi mà SP sử dụng để phân trang.
                // Một bản ghi công việc có thể trả về nhiều tệp.
                var totalPages = totalRows / batchSize
                    + (totalRows % batchSize == 0 ? 0 : 1);

                if ((long)pageIndex + 1 >= totalPages)
                    break;

                // Không dừng theo batch.Count:
                // một trang công việc có thể không có tệp.
                pageIndex = checked(pageIndex + 1);
            }

            // 2. Xác định các công việc có tệp được phép xem.
            var taskIds = files
                .Select(x => x.CongViecId)
                .Where(x => x != Guid.Empty)
                .Distinct()
                .ToList();

            var treeNodes = new List<TepDuAnTreeNode>();

            // 3. Lấy cây giai đoạn, danh mục, công việc và tổ tiên.
            if (taskIds.Count > 0)
            {
                var parameters = new[]
                {
                new SqlParameter(
                    "@iDuAnId",
                    SqlDbType.UniqueIdentifier)
                {
                    Value = request.DuAnId
                },

                new SqlParameter(
                    "@iCongViecIdsJson",
                    SqlDbType.NVarChar,
                    -1)
                {
                    Value = JsonConvert.SerializeObject(taskIds)
                }
            };

                treeNodes = _unitOfWork
                    .GetRepository<TepDuAnTreeNode>()
                    .ExcuteStoredProcedure(
                        "sp_DUAN_TepDinhKem_TreeMetadata",
                        parameters)
                    .ToList();
            }

            // 4. Trả toàn bộ tệp và cây cho view.
            response.Data = new TepDuAnTreeResponse
            {
                Files = files,
                TreeNodes = treeNodes
            };
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    #endregion

    #region Dashboard công việc cá nhân
    public BaseResponse<CongViecCaNhanViewModel> GetCongViecCaNhanViewModel()
    {
        var response = new BaseResponse<CongViecCaNhanViewModel>();
        try
        {
            var userName = _contextAccessor.HttpContext?.User?.Identity?.Name;
            if (string.IsNullOrWhiteSpace(userName))
                throw new Exception("Không xác định được tài khoản đăng nhập.");

            var me = _unitOfWork.GetRepository<TAIKHOAN>()
                .Find(x => x.UserName == userName && !x.IsDeleted);
            if (me == null)
                throw new Exception("Không tồn tại dữ liệu tài khoản.");

            var parameters = new[]
            {
            new SqlParameter("@iUserId", SqlDbType.UniqueIdentifier)
            {
                Value = me.Id
            }
        };
            var accounts = _unitOfWork.GetRepository<PersonalAccount>()
                .ExcuteStoredProcedure(
                    "sp_DUAN_CaNhan_GetNhanSuDuocQuanLy",
                    parameters
                )
                .ToList()
                .GroupBy(x => x.Id)
                .Select(x => x.First())
                .ToList();

            if (!accounts.Any(x => x.Id == me.Id))
                throw new Exception("Danh sách nhân sự không có tài khoản đăng nhập.");

            response.Data = new CongViecCaNhanViewModel
            {
                TaiKhoanId = me.Id,
                NhanSu = accounts
                    .OrderByDescending(x => x.Id == me.Id)
                    .ThenBy(x => x.HoTen)
                    .ToList()
            };
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }

    public BaseResponse<PersonalDashboardData> GetCongViecCaNhanDashboard(
        PersonalDashboardRequest request)
    {
        var response = new BaseResponse<PersonalDashboardData>();
        try
        {
            if (request == null)
                throw new Exception("Dữ liệu lọc không hợp lệ.");

            var userName = _contextAccessor.HttpContext?.User?.Identity?.Name;
            if (string.IsNullOrWhiteSpace(userName))
                throw new Exception("Không xác định được tài khoản đăng nhập.");

            var me = _unitOfWork.GetRepository<TAIKHOAN>()
                .Find(x => x.UserName == userName && !x.IsDeleted);
            if (me == null)
                throw new Exception("Không tồn tại dữ liệu tài khoản.");

            var today = GetNgayHienTaiVietNam();
            var selectedId = request.TaiKhoanId == Guid.Empty
                ? me.Id
                : request.TaiKhoanId;

            var quickFilter = string.IsNullOrWhiteSpace(request.QuickFilter)
                ? "all"
                : request.QuickFilter.Trim().ToLowerInvariant();

            if (!new[] { "all", "today", "week", "priority" }.Contains(quickFilter))
                throw new Exception("Bộ lọc nhanh không hợp lệ.");

            var from = request.TuNgay.Date;
            var to = request.DenNgay.Date;

            if (quickFilter == "today")
            {
                from = today;
                to = today;
            }
            else if (quickFilter == "week")
            {
                from = today.AddDays(-(((int)today.DayOfWeek + 6) % 7));
                to = from.AddDays(6);
            }

            var year = request.Nam == 0 ? today.Year : request.Nam;
            if (year < 2000 || year > today.Year)
                throw new Exception("Năm thống kê không hợp lệ.");

            if (from.Year < 2000 || from > to || to > from.AddYears(10))
                throw new Exception("Khoảng thời gian không hợp lệ; chọn tối đa 10 năm.");

            // Danh sách này phải được lọc quyền ngay trong stored procedure.
            var accountParameters = new[]
            {
            new SqlParameter("@iUserId", SqlDbType.UniqueIdentifier)
            {
                Value = me.Id
            }
        };
            var allowedAccounts = _unitOfWork.GetRepository<PersonalAccount>()
                .ExcuteStoredProcedure(
                    "sp_DUAN_CaNhan_GetNhanSuDuocQuanLy",
                    accountParameters
                )
                .ToList();

            var selected = allowedAccounts.FirstOrDefault(x => x.Id == selectedId);
            if (selected == null)
                throw new Exception("Bạn không có quyền theo dõi nhân sự này.");

            var taskParameters = new[]
            {
            new SqlParameter("@iUserId", SqlDbType.UniqueIdentifier)
            {
                Value = me.Id
            },
            new SqlParameter("@iTaiKhoanId", SqlDbType.UniqueIdentifier)
            {
                Value = selectedId
            }
        };
            var taskRows = _unitOfWork.GetRepository<PersonalTaskRow>()
                .ExcuteStoredProcedure(
                    "sp_DUAN_CaNhan_GetCongViec",
                    taskParameters
                )
                .ToList();

            // SQL trả AssignToIdsJson; không dùng tên nhân sự để xác định vai trò.
            var all = taskRows
                .GroupBy(x => x.Id)
                .Select(x =>
                {
                    var row = x.First();
                    row.AssignToIds = string.IsNullOrWhiteSpace(row.AssignToIdsJson)
                        ? new List<Guid>()
                        : JsonConvert.DeserializeObject<List<Guid>>(
                            row.AssignToIdsJson
                        ) ?? new List<Guid>();
                    return (PersonalTask)row;
                })
                .ToList();

            foreach (var task in all)
            {
                task.Roles = new List<string>();
                if (task.NguoiThucHienId == selectedId)
                    task.Roles.Add("execute");
                if (task.NguoiKiemTraId == selectedId)
                    task.Roles.Add("review");
                if (task.AssignToIds.Contains(selectedId))
                    task.Roles.Add("assign");

                task.IsRelated = task.Roles.Count > 0;
                task.IsLate = task.DuKienDenNgay.HasValue &&
                    (task.TrangThaiId == 6
                        ? task.ThucTeDenNgay.HasValue &&
                            task.ThucTeDenNgay.Value.Date > task.DuKienDenNgay.Value.Date
                        : today > task.DuKienDenNgay.Value.Date);

                task.StatusKey = task.TrangThaiId == 6
                    ? "done"
                    : task.IsChoDuyetHoanThanh
                        ? "completion"
                        : task.IsChoDuyetMoi
                            ? "approval"
                            : task.IsMoiDangKy ? "new" : "open";

                task.KanbanKey = task.TrangThaiId == 6
                    ? "done"
                    : task.IsChoDuyetHoanThanh || task.IsChoDuyetMoi
                        ? "approval"
                        : new[] { 3, 4, 7, 8 }.Contains(task.TrangThaiId)
                            ? "doing"
                            : "todo";
            }

            var relevant = all
                .Where(x => x.IsRelated)
                .Where(x => CongViecNamTrongKhoang(x, from, to, quickFilter))
                .Where(x => quickFilter != "priority" || x.IsImportant || x.IsUrgent)
                .ToList();

            var relevantIds = relevant.Select(x => x.Id).ToHashSet();
            var parentIds = relevant
                .Where(x => x.ParentId.HasValue)
                .Select(x => x.ParentId.Value)
                .ToHashSet();

            var contexts = all
                .Where(x => parentIds.Contains(x.Id) && !relevantIds.Contains(x.Id))
                .ToList();

            foreach (var context in contexts)
                context.IsRelated = false;

            var rows = relevant.Concat(contexts).ToList();
            var main = relevant.Where(x => !x.ParentId.HasValue).ToList();

            var projectParameters = new[]
            {
            new SqlParameter("@iUserId", SqlDbType.UniqueIdentifier)
            {
                Value = me.Id
            },
            new SqlParameter("@iTaiKhoanId", SqlDbType.UniqueIdentifier)
            {
                Value = selectedId
            }
        };
            var projectRows = _unitOfWork.GetRepository<PersonalProjectRow>()
                .ExcuteStoredProcedure(
                    "sp_DUAN_CaNhan_GetDuAnThamGia",
                    projectParameters
                )
                .ToList();

            var projects = projectRows
                .GroupBy(x => x.Id)
                .Select(group =>
                {
                    var project = new PersonalProject
                    {
                        Id = group.Key,
                        TenDuAn = group.First().TenDuAn
                    };
                    if (group.Any(x => x.LaNguoiThucHien))
                        project.Roles.Add("execute");
                    if (group.Any(x => x.LaNguoiKiemTra))
                        project.Roles.Add("review");
                    if (group.Any(x => x.LaAssignTo))
                        project.Roles.Add("assign");
                    return project;
                })
                .ToList();

            var hoursParameters = new[]
            {
            new SqlParameter("@iUserId", SqlDbType.UniqueIdentifier)
            {
                Value = me.Id
            },
            new SqlParameter("@iTaiKhoanId", SqlDbType.UniqueIdentifier)
            {
                Value = selectedId
            },
            new SqlParameter("@iNam", SqlDbType.Int)
            {
                Value = year
            },
            new SqlParameter("@iThangDen", SqlDbType.Int)
            {
                Value = year == today.Year ? today.Month : 12
            }
        };
            var monthlyRows = _unitOfWork.GetRepository<PersonalMonthlyHours>()
                .ExcuteStoredProcedure(
                    "sp_DUAN_CaNhan_GetGioCongTheoNam",
                    hoursParameters
                )
                .ToList();

            var lastMonth = year == today.Year ? today.Month : 12;
            var annualHours = Enumerable.Range(1, lastMonth)
                .Select(month => new PersonalMonthlyHours
                {
                    Thang = month,
                    SoGioCong = monthlyRows
                        .Where(x => x.Thang == month)
                        .Sum(x => x.SoGioCong),
                    SoGioOT = monthlyRows
                        .Where(x => x.Thang == month)
                        .Sum(x => x.SoGioOT),
                    SoGioCongOTWeekend = monthlyRows
                        .Where(x => x.Thang == month)
                        .Sum(x => x.SoGioCongOTWeekend)
                })
                .ToList();

            // Stored procedure quyết định phạm vi được phép so sánh.
            var comparisonScope = new SqlParameter(
                "@oComparisonScope",
                SqlDbType.NVarChar,
                250
            )
            {
                Direction = ParameterDirection.Output
            };
            var rankingParameters = new[]
            {
            new SqlParameter("@iUserId", SqlDbType.UniqueIdentifier)
            {
                Value = me.Id
            },
            new SqlParameter("@iTaiKhoanId", SqlDbType.UniqueIdentifier)
            {
                Value = selectedId
            },
            new SqlParameter("@iTuNgay", SqlDbType.Date)
            {
                Value = from
            },
            new SqlParameter("@iDenNgay", SqlDbType.Date)
            {
                Value = to
            },
            new SqlParameter("@iQuickFilter", SqlDbType.VarChar, 20)
            {
                Value = quickFilter
            },
            comparisonScope
        };
            var rankings = _unitOfWork.GetRepository<PersonalRanking>()
                .ExcuteStoredProcedure(
                    "sp_DUAN_CaNhan_GetXepHang",
                    rankingParameters
                )
                .ToList();

            response.Data = new PersonalDashboardData
            {
                TaiKhoanId = selectedId,
                HoTen = selected.HoTen,
                AnnualYear = year,
                Tasks = rows,
                Projects = projects,
                AnnualHours = annualHours,
                Rankings = rankings,
                ComparisonScope = comparisonScope.Value == null ||
                    comparisonScope.Value == DBNull.Value
                        ? string.Empty
                        : Convert.ToString(comparisonScope.Value) ?? string.Empty,
                Summary = new PersonalSummary
                {
                    MainTasks = main.Count,
                    ExecutedMainTasks = main.Count(x => x.Roles.Contains("execute")),
                    DetailTasks = relevant.Count(x => x.ParentId.HasValue),
                    ExecutedDetailTasks = relevant.Count(x =>
                        x.ParentId.HasValue && x.Roles.Contains("execute")),
                    Projects = projects.Count,
                    DoneOnTime = main.Count(x =>
                        x.TrangThaiId == 6 &&
                        x.DuKienDenNgay.HasValue &&
                        x.ThucTeDenNgay.HasValue &&
                        !x.IsLate),
                    DoneLate = main.Count(x => x.TrangThaiId == 6 && x.IsLate),
                    OpenOnTime = main.Count(x =>
                        x.TrangThaiId != 6 &&
                        x.DuKienDenNgay.HasValue &&
                        !x.IsLate),
                    OpenLate = main.Count(x => x.TrangThaiId != 6 && x.IsLate),
                    NewTasks = main.Count(x => x.IsMoiDangKy),
                    PendingNew = main.Count(x => x.IsChoDuyetMoi),
                    PendingCompletion = main.Count(x => x.IsChoDuyetHoanThanh)
                }
            };
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }
        return response;
    }

    private static bool CongViecNamTrongKhoang(
        PersonalTask task,
        DateTime from,
        DateTime to,
        string quickFilter)
    {
        var start = (task.DuKienTuNgay ?? task.DuKienDenNgay ?? task.NgayTao)?.Date;
        var end = (task.DuKienDenNgay ?? task.DuKienTuNgay ?? task.NgayTao)?.Date;

        var overlaps = start.HasValue &&
            end.HasValue &&
            start.Value <= to &&
            end.Value >= from;

        if (quickFilter == "today" || quickFilter == "week")
            return task.TrangThaiId != 6 && overlaps;

        var completedInRange = task.TrangThaiId == 6 &&
            task.ThucTeDenNgay.HasValue &&
            task.ThucTeDenNgay.Value.Date >= from &&
            task.ThucTeDenNgay.Value.Date <= to;

        return overlaps || completedInRange;
    }

    private static DateTime GetNgayHienTaiVietNam()
    {
        TimeZoneInfo timeZone;
        try
        {
            timeZone = TimeZoneInfo.FindSystemTimeZoneById("Asia/Ho_Chi_Minh");
        }
        catch (TimeZoneNotFoundException)
        {
            timeZone = TimeZoneInfo.FindSystemTimeZoneById("SE Asia Standard Time");
        }
        return TimeZoneInfo.ConvertTimeFromUtc(DateTime.UtcNow, timeZone).Date;
    }
    public BaseResponse<GetListPagingResponse> GetListNhanSuChamCong(GetListNhanSuChamCongRequest request)
    {
        var response = new BaseResponse<GetListPagingResponse>();

        try
        {
            if (request == null)
                throw new Exception("Không nhận được bộ lọc chấm công.");

            var userName = _contextAccessor.HttpContext?.User?.Identity?.Name;

            if (string.IsNullOrWhiteSpace(userName))
                throw new Exception("Không xác định được tài khoản đăng nhập.");

            var me = _unitOfWork.GetRepository<TAIKHOAN>()
                .Find(x => x.UserName == userName && !x.IsDeleted);

            if (me == null)
                throw new Exception("Không tồn tại tài khoản đăng nhập.");

            if (request.Page < 1)
                throw new Exception("Trang không hợp lệ.");

            if (request.PageSize < 1 || request.PageSize > 100)
                throw new Exception("Số dòng mỗi trang phải từ 1 đến 100.");

            var pageIndex = request.Page - 1;

            if ((long)pageIndex * request.PageSize > int.MaxValue)
                throw new Exception("Chỉ số phân trang vượt giới hạn.");

            var tuNgay = request.TuNgay?.Date;
            var denNgay = request.DenNgay?.Date;

            if (tuNgay.HasValue &&
                denNgay.HasValue &&
                tuNgay.Value > denNgay.Value)
            {
                throw new Exception(
                    "Từ ngày phải nhỏ hơn hoặc bằng đến ngày.");
            }

            var textSearch = request.TextSearch?.Trim() ?? "";

            if (textSearch.Length > 4000)
                throw new Exception("Từ khóa tối đa 4.000 ký tự.");

            var totalRow = new SqlParameter("@oTotalRow", SqlDbType.BigInt)
            {
                Direction = ParameterDirection.Output
            };

            var parameters = new[]
            {
            new SqlParameter("@iTuNgay", SqlDbType.Date)
            {
                Value = (object?)tuNgay ?? DBNull.Value
            },

            new SqlParameter("@iDenNgay", SqlDbType.Date)
            {
                Value = (object?)denNgay ?? DBNull.Value
            },

            new SqlParameter("@iDonViId", SqlDbType.UniqueIdentifier)
            {
                Value = request.DonViId.HasValue &&
                        request.DonViId.Value != Guid.Empty
                    ? (object)request.DonViId.Value
                    : DBNull.Value
            },

            new SqlParameter("@iPhongBanId", SqlDbType.UniqueIdentifier)
            {
                Value = request.PhongBanId.HasValue &&
                        request.PhongBanId.Value != Guid.Empty
                    ? (object)request.PhongBanId.Value
                    : DBNull.Value
            },

            new SqlParameter("@iTextSearch", SqlDbType.NVarChar, 4000)
            {
                Value = textSearch
            },

            new SqlParameter("@iPageIndex", SqlDbType.Int)
            {
                Value = pageIndex
            },

            new SqlParameter("@iRowsPerPage", SqlDbType.Int)
            {
                Value = request.PageSize
            },

            totalRow
        };

            var data = _unitOfWork
                .GetRepository<MODELChamCongNhanSu>()
                .ExcuteStoredProcedure(
                    "sp_CHAMCONG_GetListNhanSu",
                    parameters)
                .ToList();

            response.Data = new GetListPagingResponse
            {
                PageIndex = pageIndex,
                Data = data,
                TotalRow = totalRow.Value == null ||
                           totalRow.Value == DBNull.Value
                    ? 0
                    : checked(Convert.ToInt32(totalRow.Value))
            };
        }
        catch (Exception ex)
        {
            response.Error = true;
            response.Message = ex.Message;
        }

        return response;
    }
    #endregion

    // ===== Phase 9 (30/11/2026): duyệt giờ công theo tuần =====
    private Guid MeId()
    {
        var userName = _contextAccessor.HttpContext?.User?.Identity?.Name;
        if (string.IsNullOrWhiteSpace(userName)) throw new Exception("Không xác định được tài khoản đăng nhập.");
        var me = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == userName && !x.IsDeleted);
        if (me == null) throw new Exception("Không tồn tại dữ liệu tài khoản.");
        return me.Id;
    }
    public BaseResponse<List<MODELGioCongDong>> GioCongGetList(GioCongGetListRequest request)
    {
        var response = new BaseResponse<List<MODELGioCongDong>>();
        try
        {
            if (request.DenNgay < request.TuNgay) throw new Exception("Kỳ không hợp lệ.");
            if ((request.DenNgay - request.TuNgay).TotalDays > 400) throw new Exception("Kỳ tối đa 400 ngày.");
            var parameters = new[]
            {
                new SqlParameter("@iUserNameId", MeId()),
                new SqlParameter("@iTuNgay", request.TuNgay),
                new SqlParameter("@iDenNgay", request.DenNgay),
                new SqlParameter("@iDuAnId", (object?)request.DuAnId ?? DBNull.Value),
                new SqlParameter("@iTrangThai", (object?)request.TrangThai ?? DBNull.Value),
                new SqlParameter("@iCuaToi", request.CuaToi)
            };
            response.Data = _unitOfWork.GetRepository<MODELGioCongDong>().ExcuteStoredProcedure("sp_DUAN_GIOCONG_GetList", parameters).ToList();
        }
        catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
        return response;
    }
    public BaseResponse<MODELGioCongDuyetKetQua> GioCongDuyet(GioCongDuyetRequest request)
    {
        var response = new BaseResponse<MODELGioCongDuyetKetQua>();
        try
        {
            if (string.IsNullOrWhiteSpace(request.Ids)) throw new Exception("Chưa chọn dòng giờ công.");
            var parameters = new[]
            {
                new SqlParameter("@iUserNameId", MeId()),
                new SqlParameter("@iIds", SqlDbType.NVarChar, -1) { Value = request.Ids },
                new SqlParameter("@iDuyet", SqlDbType.TinyInt) { Value = request.Duyet },
                new SqlParameter("@iLyDo", SqlDbType.NVarChar, 500) { Value = string.IsNullOrWhiteSpace(request.LyDo) ? DBNull.Value : request.LyDo.Trim() }
            };
            response.Data = _unitOfWork.GetRepository<MODELGioCongDuyetKetQua>().ExcuteStoredProcedure("sp_DUAN_GIOCONG_Duyet", parameters).FirstOrDefault() ?? new MODELGioCongDuyetKetQua();
        }
        catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
        return response;
    }

    /* 03/12/2026 — Khi công việc được CHUYỂN XỬ LÝ (AssignTo) đến một người: ghi lời nhắc vào DUAN_THONGBAO_NHACVIEC (LoaiNhac GIAOVIEC).
       Người nhận đang online thấy ngay (BE đẩy SignalR Action GIAOVIEC → khung Nhắc việc đọc lại); chưa online thì thấy khi đăng nhập.
       Thẻ nhắc mô tả: ai chuyển, tên việc, dự án, hạn, trạng thái, ghi chú; nút «Xử lý ngay» mở thẳng popup xử lý (Url ?moViec=Id).
       Mỗi (việc, người nhận) chỉ giữ 1 lời nhắc chưa xử lý — chuyển lại thì cập nhật, không nhân bản. Không nhắc khi tự chuyển cho chính mình. */
    private void NhacGiaoViec(ENTITIES.DBContent.DUAN_QUANLYCONGVIEC cv, Guid nguoiNhanId)
    {
        try
        {
            var ten = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "";
            var gui = _unitOfWork.GetRepository<TAIKHOAN>().Find(x => x.UserName == ten);
            if (cv == null || cv.Id == Guid.Empty || (gui != null && gui.Id == nguoiNhanId)) return;
            var tenGui = gui == null ? ten : ((gui.HoLot ?? "") + " " + (gui.Ten ?? "")).Trim();
            var da = cv.DuAnId != Guid.Empty ? _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYDUAN>().Find(x => x.Id == cv.DuAnId) : null;
            string[] tt = { "", "Mới", "Đã phân công", "Đang thực hiện", "Chờ duyệt", "Trả lại / lỗi", "Hoàn thành" };
            var ghiChu = System.Text.RegularExpressions.Regex.Replace(cv.GhiChu ?? "", "<[^>]+>", " ");
            ghiChu = System.Text.RegularExpressions.Regex.Replace(System.Net.WebUtility.HtmlDecode(ghiChu), @"\s+", " ").Trim();
            if (ghiChu.Length > 180) ghiChu = ghiChu[..180] + "…";
            var moTa = string.Join(" · ", new[] {
                da != null ? "Dự án: " + (string.IsNullOrWhiteSpace(da.MaDuAn) ? da.TenDuAn : da.MaDuAn + " — " + da.TenDuAn) : null,
                cv.DuKienDenNgay.HasValue ? "Hạn: " + cv.DuKienDenNgay.Value.ToString("dd/MM/yyyy") + (cv.DuKienDenNgay.Value.Date < DateTime.Today ? " (đã quá hạn)" : "") : "Chưa có hạn",
                cv.TrangThaiId > 0 && cv.TrangThaiId < tt.Length ? "Trạng thái: " + tt[cv.TrangThaiId] : null,
                string.IsNullOrWhiteSpace(ghiChu) ? null : ghiChu }.Where(x => !string.IsNullOrWhiteSpace(x)));
            var tieuDe = (tenGui + " chuyển cho bạn: " + (cv.TenCongViec ?? "")).Trim();
            if (tieuDe.Length > 480) tieuDe = tieuDe[..480];
            var nd = JsonConvert.SerializeObject(new { Nd = moTa, Kieu = "MOTLAN" });
            var url = "/QuanLyCongViec/Index?module=phanViec&moViec=" + cv.Id;
            var repo = _unitOfWork.GetRepository<DUAN_THONGBAO_NHACVIEC>();
            var cu = repo.Find(x => x.CongViecId == cv.Id && x.UserId == nguoiNhanId && x.LoaiNhac == "GIAOVIEC" && !x.DaAn);
            var luc = DateTime.Now;
            if (cu != null) { cu.TieuDe = tieuDe; cu.NoiDung = nd; cu.Url = url; cu.DaDoc = false; cu.NgayNhac = luc; cu.NguoiTao = ten; cu.NgayTao = luc; repo.Update(cu); }
            else repo.Add(new DUAN_THONGBAO_NHACVIEC { Id = Guid.NewGuid(), CongViecId = cv.Id, UserId = nguoiNhanId, LoaiNhac = "GIAOVIEC", TieuDe = tieuDe, NoiDung = nd, Url = url,
                MucDo = cv.DuKienDenNgay.HasValue && cv.DuKienDenNgay.Value.Date <= DateTime.Today ? "bad" : "warn", DaDoc = false, DaAn = false, NgayNhac = luc, NguoiTao = ten, NgayTao = luc });
        }
        catch { /* lời nhắc lỗi không được làm hỏng việc lưu công việc */ }
    }
}
