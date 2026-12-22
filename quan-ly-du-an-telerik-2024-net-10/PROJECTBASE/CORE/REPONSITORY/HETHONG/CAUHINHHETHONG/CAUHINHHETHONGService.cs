using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using MODELS;
using MODELS.HETHONG.CAUHINHHETHONG.Dtos;
using MODELS.HETHONG.CAUHINHHETHONG.Requests;
using MODELS.HETHONG.HUONGDAN;

namespace REPONSITORY.HETHONG.CAUHINHHETHONG
{
    [RegisterClassAsTransient]
    public class CAUHINHHETHONGService : ICAUHINHHETHONGService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;
        private IWebHostEnvironment _webHostEnvironment;

        public CAUHINHHETHONGService(
            IHttpContextAccessor contextAccessor,
            IUnitOfWork unitOfWork,
            IMapper mapper,
            IWebHostEnvironment webHostEnvironment
        )
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
            _webHostEnvironment = webHostEnvironment;
        }

        //GET BY POST (INSERT/UPDATE)
        public BaseResponse<PostCauHinhHeThongRequest> GetByPost()
        {
            var response = new BaseResponse<PostCauHinhHeThongRequest>();
            try
            {
                var result = new PostCauHinhHeThongRequest();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.SYS_CONFIG>().GetAll().FirstOrDefault();
                if (data == null)
                {
                    throw new Exception("Không tìm thấy dữ liệu");
                }
                else
                {
                    result = _mapper.Map<PostCauHinhHeThongRequest>(data);
                    result.IsEdit = true;
                    // 04/12/2026 bảo mật: KHÔNG trả mật khẩu email máy chủ thư ra ngoài (trang / API) — để trống = giữ nguyên khi lưu
                    result.Password = null;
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
        public BaseResponse<MODELCauHinhHeThong> Update(PostCauHinhHeThongRequest request)
        {
            var response = new BaseResponse<MODELCauHinhHeThong>();
            try
            {
                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.SYS_CONFIG>().GetAll().FirstOrDefault();
                if (update != null)
                {
                    var userName = _contextAccessor.HttpContext.User.Identity.Name;
                    if (userName != "ceo")
                    {
                        request.NgayNhapViecToiDa = update.NgayNhapViecToiDa;
                    }
                    // 04/12/2026 bảo mật: mật khẩu email không hiển thị nên ô để trống = giữ mật khẩu đang lưu
                    if (string.IsNullOrWhiteSpace(request.Password)) request.Password = update.Password;
                    _mapper.Map(request, update);

                    _unitOfWork.GetRepository<ENTITIES.DBContent.SYS_CONFIG>().Update(update);
                    _unitOfWork.Commit();

                    response.Data = _mapper.Map<MODELCauHinhHeThong>(update);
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

        // ===================== TÀI LIỆU HƯỚNG DẪN SỬ DỤNG =====================
        // Dữ liệu ở HETHONG_HUONGDAN (+ _PHIENBAN), toàn bộ logic phiên bản nằm trong SP sp_HETHONG_HuongDan_*.
        // Quyền ghi (chỉ admin/ceo) kiểm tra ở controller.
        private static object Gt(object? v) => v ?? DBNull.Value;
        private string NguoiDung() => _contextAccessor.HttpContext?.User?.Identity?.Name ?? "system";

        public BaseResponse<List<MODELHuongDan>> HuongDanGetList(PostHuongDanGetListRequest request)
        {
            var response = new BaseResponse<List<MODELHuongDan>>();
            try
            {
                var p = new[] { new SqlParameter("@DaXoa", request?.DaXoa ?? false), new SqlParameter("@CoNoiDung", request?.CoNoiDung ?? true) };
                response.Data = _unitOfWork.GetRepository<MODELHuongDan>().ExcuteStoredProcedure("sp_HETHONG_HuongDan_GetList", p).ToList();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<MODELHuongDan> HuongDanGetByMa(PostHuongDanMaRequest request)
        {
            var response = new BaseResponse<MODELHuongDan>();
            try
            {
                var p = new[] { new SqlParameter("@Ma", request.Ma ?? "") };
                response.Data = _unitOfWork.GetRepository<MODELHuongDan>().ExcuteStoredProcedure("sp_HETHONG_HuongDan_GetByMa", p).FirstOrDefault()
                    ?? throw new Exception("Không tìm thấy tài liệu.");
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<MODELHuongDan> HuongDanSave(PostHuongDanSaveRequest r)
        {
            var response = new BaseResponse<MODELHuongDan>();
            try
            {
                var p = new[]
                {
                    new SqlParameter("@MaCu", Gt(r.MaCu)), new SqlParameter("@Ma", r.Ma), new SqlParameter("@TieuDe", r.TieuDe),
                    new SqlParameter("@Nhom", Gt(r.Nhom)), new SqlParameter("@ViTri", Gt(r.ViTri)), new SqlParameter("@TuKhoa", Gt(r.TuKhoa)),
                    new SqlParameter("@MoTa", Gt(r.MoTa)), new SqlParameter("@ThuTu", r.ThuTu), new SqlParameter("@NoiDung", Gt(r.NoiDung)),
                    new SqlParameter("@GhiChu", Gt(r.GhiChu)), new SqlParameter("@ThayDoiLon", r.ThayDoiLon), new SqlParameter("@NguoiSua", NguoiDung())
                };
                response.Data = _unitOfWork.GetRepository<MODELHuongDan>().ExcuteStoredProcedure("sp_HETHONG_HuongDan_Save", p).FirstOrDefault();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<MODELHuongDan> HuongDanDelete(PostHuongDanMaRequest request)
        {
            var response = new BaseResponse<MODELHuongDan>();
            try
            {
                var p = new[] { new SqlParameter("@Ma", request.Ma ?? ""), new SqlParameter("@NguoiXoa", NguoiDung()) };
                response.Data = _unitOfWork.GetRepository<MODELHuongDan>().ExcuteStoredProcedure("sp_HETHONG_HuongDan_Delete", p).FirstOrDefault();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<MODELHuongDan> HuongDanKhoiPhuc(PostHuongDanKhoiPhucRequest request)
        {
            var response = new BaseResponse<MODELHuongDan>();
            try
            {
                var p = new[] { new SqlParameter("@Ma", request.Ma ?? ""), new SqlParameter("@PhienBanId", Gt(request.PhienBanId)), new SqlParameter("@NguoiSua", NguoiDung()) };
                response.Data = _unitOfWork.GetRepository<MODELHuongDan>().ExcuteStoredProcedure("sp_HETHONG_HuongDan_KhoiPhuc", p).FirstOrDefault();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }

        public BaseResponse<List<MODELHuongDanPhienBan>> HuongDanPhienBan(PostHuongDanMaRequest request)
        {
            var response = new BaseResponse<List<MODELHuongDanPhienBan>>();
            try
            {
                var p = new[] { new SqlParameter("@Ma", request.Ma ?? ""), new SqlParameter("@Id", Gt(request.Id)) };
                response.Data = _unitOfWork.GetRepository<MODELHuongDanPhienBan>().ExcuteStoredProcedure("sp_HETHONG_HuongDan_PhienBan", p).ToList();
            }
            catch (Exception ex) { response.Error = true; response.Message = ex.Message; }
            return response;
        }
    }
}
