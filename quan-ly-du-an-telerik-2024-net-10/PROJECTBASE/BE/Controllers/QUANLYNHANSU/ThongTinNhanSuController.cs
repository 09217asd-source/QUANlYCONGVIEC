using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.HETHONG.TAIKHOAN.Requests;
using MODELS.QUANLYNHANSU.PAYROLL.Dtos;
using MODELS.QUANLYNHANSU.PAYROLL.Requests;
using MODELS.QUANLYNHANSU.THONGTINNHANSU.Requests;
using MODELS.THONGKE.THONGKESOGIOCONG.Requests;
using REPONSITORY.HETHONG;
using REPONSITORY.HETHONG.TAIKHOAN;
using REPONSITORY.QUANLYNHANSU.THONGTINNHANSU;

namespace BE.Controllers.QUANLYNHANSU
{
    [Route("api/[controller]")]
    [ApiController]
    public partial class ThongTinNhanSuController : BaseController<ThongTinNhanSuController>
    {
        IThongTinNhanSuService _service;
        private readonly INotificationHub _notificationHub;
        private readonly ITAIKHOANService _taiKhoanService;
        public ThongTinNhanSuController(IThongTinNhanSuService service, INotificationHub notificationHub, ITAIKHOANService taiKhoanService)
        {
            _service = service;
            _notificationHub = notificationHub;
            _taiKhoanService = taiKhoanService;
        }

        // Quyền trên chức năng Bảng lương (payrollcontroller)
        private bool CoQuyen(string controller, Func<MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen, bool> dieuKien)
        {
            var claim = User.Claims.FirstOrDefault(c => c.Type == System.IdentityModel.Tokens.Jwt.JwtRegisteredClaimNames.Name)?.Value;
            if (!Guid.TryParse(claim, out var userId)) return false;
            var quyen = _taiKhoanService.GetPhanQuyen(new GetPhanQuyenRequest { UserId = userId });
            return !quyen.Error && quyen.Data != null && quyen.Data.Any(x => string.Equals(x.ControllerName, controller, StringComparison.OrdinalIgnoreCase) && dieuKien(x));
        }

        private void KiemTraQuyenLuong(Func<MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen, bool> dieuKien)
        {
            if (!CoQuyen("payrollcontroller", dieuKien))
                throw new Exception("Bạn không có quyền thực hiện thao tác này trên bảng lương.");
        }

        // 10/12/2026: ~44 route GHI lương/phụ cấp/bảo hiểm/tạm ứng/ngày công để ActionType.NONE → ai đăng nhập cũng gọi được.
        // Chặn: cần quyền Thêm/Sửa/Xoá/Duyệt trên MỘT màn lương sẵn có (quyền hiệu lực: vai trò + nhóm + uỷ quyền).
        // Route ngày công (ngaylamviec-*) chấp nhận thêm quyền «Quản lý ngày công» (nhansungaylamvieccontroller).
        private static readonly string[] _MAN_LUONG = { "payrollcontroller", "hesoluongcontroller", "luong_tongthunhapcontroller", "payrollconfigcontroller",
            "payrollallowancecontroller", "pccomtruacontroller", "pckhaccontroller", "pcxangxecontroller", "nguoiduyetluongcontroller" };
        // 10/12/2026: route ĐỌC số lương từng người (bảng lương, phiếu, tạm ứng, lương CB, quá trình / tăng lương, tăng ca…) trước NONE.
        // Cần quyền Xem một màn lương sẵn có (chỉ gọi từ màn quản lý lương; màn cá nhân canhan-* không đụng).
        // 10/12/2026: get-by-post (hồ sơ đầy đủ: CCCD, ngân hàng, địa chỉ…) trước NONE và FE popup/ngăn kéo không kiểm → ai đăng nhập
        // cũng mở được hồ sơ bất kỳ qua /ThongTinNhanSu/ShowViewPopup?id=. Nay được xem khi: có Xem «Thông tin nhân sự» hoặc một màn lương;
        // hồ sơ của CHÍNH MÌNH (TAIKHOAN.NhanSuId); người quản lý chấm công dự án (fn_CL_CHAMNHANH_Quyen > 0) hoặc người chủ trì dự án
        // (fn_DUAN_LaChuTri) mà người đó đang thuộc nhân lực dự án (fn_CL_CHAMNHANH_NhanLuc) — giữ lối «Dự án của tôi» / sai sót thiếu TTNS.
        private void KiemTraXemHoSo(Guid nhanSuId)
        {
            var claim = User.Claims.FirstOrDefault(c => c.Type == System.IdentityModel.Tokens.Jwt.JwtRegisteredClaimNames.Name)?.Value;
            if (Guid.TryParse(claim, out var userId))
            {
                var quyen = _taiKhoanService.GetPhanQuyen(new GetPhanQuyenRequest { UserId = userId });
                if (!quyen.Error && quyen.Data != null && quyen.Data.Any(x => x.IsXem &&
                        (_MAN_LUONG.Contains((x.ControllerName ?? "").ToLowerInvariant()) || string.Equals(x.ControllerName, "thongtinnhansucontroller", StringComparison.OrdinalIgnoreCase))))
                    return;
            }
            var ten = (User?.Identity?.Name ?? "").Trim();
            if (ten.Length > 0 && nhanSuId != Guid.Empty)
            {
                var enc = HttpContext.RequestServices.GetRequiredService<ENCRYPT.IEncryptDecrypt>();
                var cfg = HttpContext.RequestServices.GetRequiredService<IConfiguration>();
                using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
                cn.Open();
                using var cmd = cn.CreateCommand();
                cmd.CommandText = @"
                    DECLARE @me UNIQUEIDENTIFIER = (SELECT TOP 1 NhanSuId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
                    DECLARE @hn DATE = CAST(GETDATE() AS DATE);
                    SELECT CASE WHEN @me = @id THEN 1
                        WHEN EXISTS (SELECT 1 FROM (SELECT DISTINCT q.DuAnId FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.NhanSuId = @me AND q.DuAnId IS NOT NULL
                                                    UNION SELECT d.Id FROM dbo.DUAN_QUANLYDUAN d WHERE dbo.fn_DUAN_LaChuTri(@u, d.Id) = 1) da
                                     WHERE (dbo.fn_CL_CHAMNHANH_Quyen(@u, da.DuAnId) > 0 OR dbo.fn_DUAN_LaChuTri(@u, da.DuAnId) = 1)
                                       AND EXISTS (SELECT 1 FROM dbo.fn_CL_CHAMNHANH_NhanLuc(da.DuAnId, @hn) n WHERE n.NhanSuId = @id)) THEN 1
                        ELSE 0 END;";
                cmd.Parameters.AddWithValue("@u", ten);
                cmd.Parameters.AddWithValue("@id", nhanSuId);
                cmd.CommandTimeout = 20;
                if (Convert.ToInt32(cmd.ExecuteScalar()) == 1) return;
            }
            throw new Exception("Bạn chưa được cấp quyền xem hồ sơ nhân sự này.");
        }

        private void KiemTraXemLuong()
        {
            var claim = User.Claims.FirstOrDefault(c => c.Type == System.IdentityModel.Tokens.Jwt.JwtRegisteredClaimNames.Name)?.Value;
            if (Guid.TryParse(claim, out var userId))
            {
                var quyen = _taiKhoanService.GetPhanQuyen(new GetPhanQuyenRequest { UserId = userId });
                if (!quyen.Error && quyen.Data != null && quyen.Data.Any(x => _MAN_LUONG.Contains((x.ControllerName ?? "").ToLowerInvariant()) && x.IsXem))
                    return;
            }
            throw new Exception("Bạn không có quyền xem dữ liệu lương.");
        }

        private void KiemTraGhiLuong(bool ngayCong = false)
        {
            var claim = User.Claims.FirstOrDefault(c => c.Type == System.IdentityModel.Tokens.Jwt.JwtRegisteredClaimNames.Name)?.Value;
            if (Guid.TryParse(claim, out var userId))
            {
                var quyen = _taiKhoanService.GetPhanQuyen(new GetPhanQuyenRequest { UserId = userId });
                if (!quyen.Error && quyen.Data != null && quyen.Data.Any(x =>
                        (_MAN_LUONG.Contains((x.ControllerName ?? "").ToLowerInvariant())
                         || (ngayCong && string.Equals(x.ControllerName, "nhansungaylamvieccontroller", StringComparison.OrdinalIgnoreCase)))
                        && (x.IsThem || x.IsCapNhat || x.IsXoa || x.IsDuyet)))
                    return;
            }
            throw new Exception("Bạn không có quyền thay đổi dữ liệu lương.");
        }

        #region Basic
        [HttpPost, Route("get-list")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetList(PostThongTinNhanSuGetListPagingRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetList(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetList"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-by-id")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetById(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetById(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetById"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-by-post")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetByPost(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                if (request.Id.HasValue && request.Id.Value != Guid.Empty) KiemTraXemHoSo(request.Id.Value); // 10/12/2026 (Id rỗng = mẫu thêm mới): trước NONE — xem KiemTraXemHoSo
                var result = _service.GetByPost(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetByPost"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("insert")]
        [AttributePermission(Action = ActionType.THEMMOI)]
        public IActionResult Insert(PostThongTinNhanSuRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.Insert(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    //SysLog 
                    LogInfo(HttpContext.User.Identity.Name + " / Insert", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi Insert"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("update")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult Update(PostThongTinNhanSuRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.Update(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    //SysLog 
                    LogInfo(HttpContext.User.Identity.Name + " / Update", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi Update"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("update-profile")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult UpdateProfile(PostThongTinNhanSuRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                // 07/12/2026: bịt lỗ hổng — route cũ ghi CẢ hồ sơ (kể cả lương) theo Id client gửi, chỉ cần đăng nhập.
                // Nay chỉ người có quyền Cập nhật màn Thông tin nhân sự dùng được; cá nhân tự sửa hồ sơ của mình qua «Hồ sơ của tôi» (hscn-*).
                if (!AttributePermission.CoQuyen(HttpContext, "thongtinnhansu", ActionType.CAPNHAT))
                    throw new Exception("Cập nhật hồ sơ của bạn tại «Hồ sơ của tôi» (menu tài khoản góc phải).");
                request.IsChangeProfile = true;
                var result = _service.Update(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    //SysLog 
                    LogInfo(HttpContext.User.Identity.Name + " / UpdateProfile", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi UpdateProfile"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("delete")]
        [AttributePermission(Action = ActionType.XOA)]
        public IActionResult Delete(DeleteRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.Delete(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    //SysLog 
                    LogInfo(HttpContext.User.Identity.Name + " / Delete", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi Delete"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("delete-list")]
        [AttributePermission(Action = ActionType.XOA)]
        public IActionResult DeleteList(DeleteListRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.DeleteList(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    //SysLog 
                    LogInfo(HttpContext.User.Identity.Name + " / DeleteList", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi DeleteList"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-all-combobox")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetAllForCombobox(GetAllRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetAllForCombobox(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetAllForCombobox"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-all-by-phong-ban-id")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetAllByPhongBanId(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetAllByPhongBanId(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetAllByPhongBanId"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("tao-nhanh-tai-khoan")]
        [AttributePermission(Action = ActionType.THEMMOI)]
        public IActionResult TaoNhanhTaiKhoan(PostTaoNhanhTaiKhoanRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.TaoNhanhTaiKhoan(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    //SysLog 
                    LogInfo(HttpContext.User.Identity.Name + " / TaoNhanhTaiKhoan", new Exception(Newtonsoft.Json.JsonConvert.SerializeObject(result.Data)));
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi TaoNhanhTaiKhoan"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("download-template")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult DowloadTemplateExcel()
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.DownloadTemplate();
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi DowloadTemplate"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("upload-data")]
        [Consumes("multipart/form-data")]
        [AttributePermission(Action = ActionType.THEMMOI)]
        public IActionResult ImportDataExcel([FromForm] PostImportNhanSuRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }

                var result = _service.ImportDataExcel(request);

                if (result.Error)
                {
                    return Ok(new ApiOkResponse(result.Data, false, 200, result.Message));
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data, true, 200, result.Message));
                }
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi ImportDataExcel"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        #endregion


        #region GetListPayroll
        [HttpPost, Route("get-list-payroll")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetListPayroll(PostPayrollGetListPagingRequest request)
        {
            try
            {
                KiemTraXemLuong(); // 10/12/2026: route đọc số lương từng người trước để NONE — ai đăng nhập cũng xem được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListPayroll(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListPayroll"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        #endregion


        #region Calculate
        [HttpPost, Route("calculate")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult Calculate(PayrollCalculateRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.Calculate(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi Calculate"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        #endregion

        #region CalculateAll
        [HttpPost, Route("calculateall")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult CalculateAll(PayrollCalculateRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var daKhoa = _service.SoDongLuongDaKhoa(request.Nam <= 0 ? DateTime.Now.Year : request.Nam, request.Thang <= 0 ? DateTime.Now.Month : request.Thang);
                if (daKhoa > 0)
                {
                    throw new Exception($"Tháng này đã chốt hoặc chi lương cho {daKhoa} người nên không tính lại toàn bộ. Hãy bỏ chốt, hoặc tính lại từng người chưa chốt.");
                }
                var result = _service.CalculateAll(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi CalculateAll"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        #endregion





        #region GetPayrollMonthModelById
        [HttpPost, Route("get-payroll-month-model-by-Id")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetPayrollMonthModelById(GetByIdRequest request)
        {
            try
            {
                KiemTraXemLuong(); // 10/12/2026: route đọc số lương từng người trước để NONE — ai đăng nhập cũng xem được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetPayrollMonthModelById(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetPayrollMonthModelById"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        #endregion

        #region Chi lương
        // Quyền: xem = IsXem, chốt/chi/bỏ = IsDuyet trên payrollcontroller
        [HttpPost, Route("payroll-chi-luong-list")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetListChiLuong(PostPayrollGetListPagingRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                KiemTraQuyenLuong(x => x.IsXem);
                var result = _service.GetListChiLuong(request);
                if (result.Error) throw new Exception(result.Message);
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListChiLuong"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("payroll-chi-luong")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult ChiLuong(ChiLuongRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                KiemTraQuyenLuong(x => x.IsDuyet);
                var result = _service.ChiLuong(request, CoQuyen("quanlychicontroller", x => x.IsDuyet));
                if (result.Error) throw new Exception(result.Message);
                // Chỉ báo "đã chi", không kèm số tiền: thông báo phát qua kênh chung
                foreach (var nguoiNhan in result.Data)
                {
                    _ = _notificationHub.SendMessage(new MODELS.BASE.MODELNotification
                    {
                        NguoiGui = HttpContext.User.Identity.Name,
                        NguoiNhan = nguoiNhan,
                        Message = $"Lương tháng {request.Thang}/{request.Nam} của bạn đã được chi. Mở Bảng lương cá nhân để xem chi tiết."
                    });
                }
                if (result.Data.Count > 0)
                {
                    _ = _notificationHub.SendMessage(new MODELS.BASE.MODELNotification { NguoiGui = "", NguoiNhan = "", Message = "", Action = "TAICHINH" });
                }
                return Ok(new ApiOkResponse(result.Data.Count));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi ChiLuong"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("payroll-ke-toan")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult KeToanLuong(LapPhieuLuongRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                KiemTraQuyenLuong(x => x.IsXem);
                var result = _service.KeToanLuong(request.Nam, request.Thang);
                if (result.Error) throw new Exception(result.Message);
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi KeToanLuong"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("payroll-lap-phieu")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult LapPhieuLuong(LapPhieuLuongRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                KiemTraQuyenLuong(x => x.IsDuyet);
                var result = _service.LapPhieuLuong(request, CoQuyen("quanlychicontroller", x => x.IsDuyet));
                if (result.Error) throw new Exception(result.Message);
                _ = _notificationHub.SendMessage(new MODELS.BASE.MODELNotification { NguoiGui = "", NguoiNhan = "", Message = "", Action = "TAICHINH" });
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi LapPhieuLuong"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        // Chi phí từng người chỉ trả về cho người được xem bảng lương
        [HttpPost, Route("tong-quan")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult TongQuanNhanSu()
        {
            try
            {
                var result = _service.TongQuanNhanSu(CoQuyen("payrollcontroller", x => x.IsDuyet || x.IsCapNhat));
                if (result.Error) throw new Exception(result.Message);
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi TongQuanNhanSu"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        // Người quản lý bảng lương xem tất cả; người khác chỉ thấy mình và người mình quản lý
        [HttpPost, Route("payroll-danh-gia")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult DanhGiaHieuSuat(LapPhieuLuongRequest request)
        {
            try
            {
                var tatCa = CoQuyen("payrollcontroller", x => x.IsDuyet || x.IsCapNhat);
                var claim = User.Claims.FirstOrDefault(c => c.Type == System.IdentityModel.Tokens.Jwt.JwtRegisteredClaimNames.Name)?.Value;
                if (!Guid.TryParse(claim, out var userId)) throw new Exception("Phiên làm việc đã hết hạn.");
                var result = _service.DanhGiaHieuSuat(request.Nam, request.Thang, tatCa, tatCa ? null : userId);
                if (result.Error) throw new Exception(result.Message);
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi DanhGiaHieuSuat"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("payroll-vinh-danh")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult VinhDanh(VinhDanhRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                KiemTraQuyenLuong(x => x.IsDuyet);
                _ = _notificationHub.SendMessage(new MODELS.BASE.MODELNotification
                {
                    NguoiGui = HttpContext.User.Identity.Name,
                    NguoiNhan = "ALL_USER",
                    Message = System.Net.WebUtility.HtmlEncode(request.NoiDung.Trim())
                });
                return Ok(new ApiOkResponse(true));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi VinhDanh"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        #endregion

        #region PayrollApprove
        [HttpPost, Route("payroll-approve")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult PayrollApprove(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                KiemTraQuyenLuong(x => x.IsDuyet);
                var result = _service.PayrollApprove(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi PayrollApprove"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        #endregion




        #region GetListConfig
        [HttpPost, Route("payroll-get-list-config")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetListConfig(PostPayrollGetListPagingRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListConfig(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListConfig"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        #endregion

        #region GetConfigById
        [HttpPost, Route("payroll-get-config-by-id")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetConfigById(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetConfigById(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetConfigById"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        #endregion



        #region SaveConfig
        [HttpPost, Route("payroll-save-config")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult SaveConfig(PostPayrollConfigRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.SaveConfig(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi SaveConfig"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        #endregion


        #region DeleteConfig
        [HttpPost, Route("payroll-delete-config")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult DeleteConfig(GetByIdRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.DeleteConfig(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi DeleteConfig"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        #endregion


        #region GetFactors
        [HttpPost, Route("payroll-get-factors")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetFactors(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetFactors(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetFactors"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        #endregion


        #region SaveFactor
        [HttpPost, Route("payroll-save-factor")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult SaveFactor(PayrollConfigFactorModel request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.SaveFactor(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi SaveFactor"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        #endregion

        #region SaveFactor
        [HttpPost, Route("payroll-delete-factor")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult DeleteFactor(GetByIdRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.DeleteFactor(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi DeleteFactor"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        #endregion


        #region KhoiTao
        [HttpPost, Route("payroll-khoitao")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult KhoiTao(KhoiTaoBacLuongRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.KhoiTao(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi DeleteFactor"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        #endregion


        #region NangBacDinhKy
        [HttpPost, Route("payroll-nang-cap-dinh-ky")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult NangBacDinhKy(NangBacLuongRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.NangBacDinhKy(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi NangBacDinhKy"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        #endregion

        #region CapNhat
        [HttpPost, Route("payroll-cap-nhat")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult CapNhat(CapNhatBacHeSoLuongRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.CapNhat(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi CapNhat"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        #endregion


        #region NangBacDinhKyAll
        [HttpPost, Route("payroll-nang-cap-all")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult NangBacDinhKyAll(NangBacLuongAllRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.NangBacDinhKyAll(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi NangBacDinhKyAll"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        #endregion


        #region Qua trinh luong





        [HttpPost, Route("bacluong-get-by-id")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult BacLuongById(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.BacLuongById(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi BacLuongById"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("bacluong-save")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult SaveBacLuong(PostBacLuongRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.SaveBacLuong(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi SaveBacLuong"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("bacluong-delete")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult DeleteBacLuong(GetByIdRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.DeleteBacLuong(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi DeleteBacLuong"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("bacluong-get-list")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetListBacLuong(PostBacLuongGetListPagingRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListBacLuong(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListBacLuong"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("bacluong-get-by-chucvu")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetDefaultBacLuongByChucVu(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetDefaultBacLuongByChucVu(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetDefaultBacLuongByChucVu"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }


        [HttpPost, Route("ngachluong-get-by-id")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult NgachLuongById(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.NgachLuongById(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi NgachLuongById"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("ngachluong-save")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult SaveNgachLuong(PostNgachLuongRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.SaveNgachLuong(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi SaveNgachLuong"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("ngachluong-delete")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult DeleteNgachLuong(GetByIdRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.DeleteBacLuong(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi DeleteBacLuong"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("ngachluong-get-list")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetListNgachLuong(PostNgachLuongGetListPagingRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListNgachLuong(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListNgachLuong"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }



        [HttpPost, Route("ngachluong-combobox")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetListNgachLuongCombobox(PostBacLuongRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListNgachLuongCombobox(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListNgachLuongCombobox"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("ngachluong-ngach-chuc-vu")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetListBacLuongByNgachAndChucVu(PostBacLuongRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListBacLuongByNgachAndChucVu(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListBacLuongByNgachAndChucVu"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }


        #endregion

        #region Payroll Allowance
        [HttpPost, Route("allowance-get-list")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetListAllowance(PostPayrollAllowanceGetListPagingRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListAllowance(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListAllowance"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("allowance-get-by-id")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetAllowanceById(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetAllowanceById(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetAllowanceById"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("allowance-get-by-post")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetAllowanceByPost(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetAllowanceByPost(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetAllowanceByPost"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("allowance-save")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult SaveAllowance(PostPayrollAllowanceRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.SaveAllowance(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi SaveAllowance"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }


        [HttpPost, Route("allowance-delete")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult DeleteAllowance(GetByIdRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.DeleteAllowance(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi DeleteAllowance"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("allowance-delete-list")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult DeleteAllowanceList(DeleteListRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.DeleteAllowanceList(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi DeleteAllowanceList"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("allowance-get-rates")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetAllowanceRates(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetAllowanceRates(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetAllowanceRates"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("allowance-save-rate")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult SaveAllowanceRate(PostPayrollAllowanceRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.SaveAllowanceRate(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi SaveAllowanceRate"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("allowance-delete-rate")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult DeleteAllowanceRate(GetByIdRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.DeleteAllowanceRate(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi DeleteAllowanceRate"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("allowance-get-combobox")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetAllowanceCombobox()
        {
            try
            {
                var result = _service.GetAllowanceCombobox();
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                return Ok(new ApiOkResponse(result.Data));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetAllowanceCombobox"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        #endregion


        #region com
        [HttpPost, Route("com-get-list")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetListPCComTrua(PostComTruaGetListPagingRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListPCComTrua(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListPCComTrua"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("com-get-by-id")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetPCComTruaById(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetPCComTruaById(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetPCComTruaById"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        [HttpPost, Route("com-save")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult SavePCComTrua(PostPCComTruaRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.SavePCComTrua(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi SavePCComTrua"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }


        [HttpPost, Route("com-delete")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult DeletePCComTrua(GetByIdRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.DeletePCComTrua(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi DeletePCComTrua"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        #endregion


        #region Doc hai
        [HttpPost, Route("dochai-get-list")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetListPCDocHai(PostDocHaiGetListPagingRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListPCDocHai(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListPCDocHai"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("dochai-get-by-id")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetPCDocHaiById(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetPCDocHaiById(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetPCDocHaiById"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        [HttpPost, Route("dochai-save")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult SavePCDocHai(PostPCDocHaiRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.SavePCDocHai(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi SavePCDocHai"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }


        [HttpPost, Route("dochai-delete")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult DeletePCDocHai(GetByIdRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.DeletePCDocHai(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi DeletePCDocHai"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("dochai-getphucap")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetPhuCapCombobox(GetAllRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetPhuCapCombobox();
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetPhuCapCombobox"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        #endregion


        #region Bao hiem
        [HttpPost, Route("baohiem-get-list")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetListInsuranceConfig(PostInsuranceConfigGetListPagingRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListInsuranceConfig(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListInsuranceConfig"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("baohiem-get-by-id")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetInsuranceConfigById(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetInsuranceConfigById(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetInsuranceConfigById"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        [HttpPost, Route("baohiem-save")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult SaveInsuranceConfig(PostInsuranceConfigRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.SaveInsuranceConfig(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi SaveInsuranceConfig"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }


        [HttpPost, Route("baohiem-delete")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult DeleteInsuranceConfig(GetByIdRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.DeleteInsuranceConfig(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi DeleteInsuranceConfig"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        #endregion


        #region qua trinh luong
        [HttpPost, Route("quatrinhluong-get-by-nhansuid")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetQuaTrinhLuongByNhanSuId(GetByIdRequest request)
        {
            try
            {
                KiemTraXemLuong(); // 10/12/2026: route đọc số lương từng người trước để NONE — ai đăng nhập cũng xem được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetQuaTrinhLuongByNhanSuId(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetQuaTrinhLuongByNhanSuId"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }



        [HttpPost, Route("quatrinhluong-get-qtl-by-id")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetQTLuongById(GetByIdRequest request)
        {
            try
            {
                KiemTraXemLuong(); // 10/12/2026: route đọc số lương từng người trước để NONE — ai đăng nhập cũng xem được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetQTLuongById(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetQTLuongById"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }


        [HttpPost, Route("quatrinhluong-get-default")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetDefault(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetDefault(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetDefault"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }



        [HttpPost, Route("quatrinhluong-get-list")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetListSalaryGradeHistory(PostSalaryGradeHistoryGetListPagingRequest request)
        {
            try
            {
                KiemTraXemLuong(); // 10/12/2026: route đọc số lương từng người trước để NONE — ai đăng nhập cũng xem được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListSalaryGradeHistory(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListSalaryGradeHistory"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("quatrinhluong-get-by-id")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetSalaryGradeHistoryById(GetByIdRequest request)
        {
            try
            {
                KiemTraXemLuong(); // 10/12/2026: route đọc số lương từng người trước để NONE — ai đăng nhập cũng xem được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetSalaryGradeHistoryById(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetSalaryGradeHistoryById"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        [HttpPost, Route("quatrinhluong-save")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult SaveSalaryGradeHistory(SalaryGradeHistoryModel request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.SaveSalaryGradeHistory(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi SaveSalaryGradeHistory"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }


        [HttpPost, Route("quatrinhluong-delete")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult DeleteSalaryGradeHistory(GetByIdRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.DeleteSalaryGradeHistory(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi DeleteSalaryGradeHistory"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }


        [HttpPost, Route("quatrinhluong-timeline")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetSalaryGradeTimeline(GetByIdRequest request)
        {
            try
            {
                KiemTraXemLuong(); // 10/12/2026: route đọc số lương từng người trước để NONE — ai đăng nhập cũng xem được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetSalaryGradeTimeline(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetSalaryGradeTimeline"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("quatrinhluong-sumary")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetSalaryGradeDashboardSummary(GetAllRequest request)
        {
            try
            {
                KiemTraXemLuong(); // 10/12/2026: route đọc số lương từng người trước để NONE — ai đăng nhập cũng xem được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetSalaryGradeDashboardSummary();
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetSalaryGradeDashboardSummary"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("quatrinhluong-ai-suggestion")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetSalaryGradeAISuggestions(PostPayrollGetListPagingRequest request)
        {
            try
            {
                KiemTraXemLuong(); // 10/12/2026: route đọc số lương từng người trước để NONE — ai đăng nhập cũng xem được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetSalaryGradeAISuggestions(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetSalaryGradeAISuggestions"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("quatrinhluong-salary-grade")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult ApproveSalaryGrade(ApproveSalaryGradeRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.ApproveSalaryGrade(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetSalaryGradeAISuggestions"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        #endregion


        #region Muc luong co so
        [HttpPost, Route("luongcoso-get-list")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetListMucLuongCoSo(PostMucLuongCoSoGetListPagingRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListMucLuongCoSo(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListMucLuongCoSo"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }



        [HttpPost, Route("luongcoso-get-by-id")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetMucLuongCoSoById(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetMucLuongCoSoById(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetMucLuongCoSoById"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("luongcoso-save")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult SaveMucLuongCoSo(PostMucLuongCoSoRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.SaveMucLuongCoSo(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi SaveMucLuongCoSo"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }


        [HttpPost, Route("luongcoso-delete")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult DeleteMucLuongCoSo(GetByIdRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.DeleteMucLuongCoSo(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi DeleteMucLuongCoSo"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        #endregion


        #region Ngay lam viec

        [HttpPost, Route("ngaylamviec-get-list")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetListThangCong(PostThangCongGetListPagingRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListThangCong(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListMucLuongCoSo"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("ngaylamviec-get-detail")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetDetailThangCong(PostThangCongDetailRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetDetailThangCong(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetDetailThangCong"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("ngaylamviec-generate-thang-cong")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GenerateThangCong(PostGenerateThangCongRequest request)
        {
            try
            {
                KiemTraGhiLuong(true); // 10/12/2026: route ghi lương trước để NONE
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GenerateThangCong(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetDetailThangCong"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("ngaylamviec-lock-thang-cong")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult LockThangCong(PostLockThangCongRequest request)
        {
            try
            {
                KiemTraGhiLuong(true); // 10/12/2026: route ghi lương trước để NONE
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.LockThangCong(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi LockThangCong"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("ngaylamviec-chinh-sach")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetChinhSachNgayCongCombobox(GetAllRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetChinhSachNgayCongCombobox();
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetChinhSachNgayCongCombobox"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }


        [HttpPost, Route("ngaylamviec-ngay-nghi-le")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetListNgayNghiLe(PostNgayNghiLeGetListPagingRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListNgayNghiLe(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi PostNgayNghiLeGetListPagingRequest"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }


        [HttpPost, Route("ngaylamviec-save-ngay-nghi-le")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult SaveNgayNghiLe(PostNgayNghiLeRequest request)
        {
            try
            {
                KiemTraGhiLuong(true); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.SaveNgayNghiLe(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi PostNgayNghiLeGetListPagingRequest"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }


        [HttpPost, Route("ngaylamviec-delete-ngay-nghi-le")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult DeleteNgayNghiLe(GetByIdRequest request)
        {
            try
            {
                KiemTraGhiLuong(true); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.DeleteNgayNghiLe(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi DeleteNgayNghiLe"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("ngaylamviec-get-ngay-nghi-le-by-id")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetNgayNghiLeById(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetNgayNghiLeById(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetNgayNghiLeById"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }




        [HttpPost, Route("ngaylamviec-getlist-nhansu-ngaylamviec")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetListNhanSuNgayLamViec(PostNhanSuNgayLamViecGetListRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListNhanSuNgayLamViec(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListNhanSuNgayLamViec"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("ngaylamviec-nhansu-byid")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetNhanSuNgayLamViecById(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetNhanSuNgayLamViecById(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetNhanSuNgayLamViecById"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("ngaylamviec-nhansu")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GenerateNhanSuNgayLamViec(PostGenerateNhanSuNgayLamViecRequest request)
        {
            try
            {
                KiemTraGhiLuong(true); // 10/12/2026: route ghi lương trước để NONE
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GenerateNhanSuNgayLamViec(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GenerateNhanSuNgayLamViec"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("ngaylamviec-nhansu-update")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult UpdateNhanSuNgayLamViec(PostUpdateNhanSuNgayLamViecRequest request)
        {
            try
            {
                KiemTraGhiLuong(true); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.UpdateNhanSuNgayLamViec(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi UpdateNhanSuNgayLamViec"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("ngaylamviec-nhansu-chot")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult ChotCongNhanSuNgayLamViec(GetByIdRequest request)
        {
            try
            {
                KiemTraGhiLuong(true); // 10/12/2026: route ghi lương trước để NONE
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.ChotCongNhanSuNgayLamViec(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi UpdateNhanSuNgayLamViec"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("ngaylamviec-nhansu-mokhoa")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult MoKhoaNhanSuNgayLamViec(PostMoKhoaNhanSuNgayLamViecRequest request)
        {
            try
            {
                KiemTraGhiLuong(true); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.MoKhoaNhanSuNgayLamViec(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi MoKhoaNhanSuNgayLamViec"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        #endregion

        #region Luong khoan
        [HttpPost, Route("luongkhoan-get-list")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetListLuongKhoan(PostLuongKhoanGetListPagingRequest request)
        {
            try
            {
                KiemTraXemLuong(); // 10/12/2026: route đọc số lương từng người trước để NONE — ai đăng nhập cũng xem được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListLuongKhoan(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListLuongKhoan"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("luongkhoan-tinhluong")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult TinhLuongKhoanThang(PostTinhLuongKhoanThangRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.TinhLuongKhoanThang(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi TinhLuongKhoanThang"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("luongkhoan-get-list-tangthem")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetListKhoanNgayNghiTangThem(PostKhoanNgayNghiTangThemGetListRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListKhoanNgayNghiTangThem(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListKhoanNgayNghiTangThem"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }


        [HttpPost, Route("luongkhoan-get-by-id")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetKhoanNgayNghiTangThemById(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetKhoanNgayNghiTangThemById(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetKhoanNgayNghiTangThemById"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("luongkhoan-tangthem-save")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult SaveKhoanNgayNghiTangThem(PostKhoanNgayNghiTangThemRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.SaveKhoanNgayNghiTangThem(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi SaveKhoanNgayNghiTangThem"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("luongkhoan-save")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult SaveLuongKhoan(PostLuongKhoanSaveRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.SaveLuongKhoan(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi SaveLuongKhoan"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("luongkhoan-tangthem-delete")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult DeleteKhoanNgayNghiTangThem(GetByIdRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.DeleteKhoanNgayNghiTangThem(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi DeleteKhoanNgayNghiTangThem"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        [HttpPost, Route("luongkhoan-nhansu")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetAllForComboboxLuongKhoan(GetAllRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetAllForComboboxLuongKhoan(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetAllForComboboxLuongKhoan"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        #endregion

        #region
        [HttpPost, Route("luong-tonghop")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetPayrollMonthlyTracking(PostPayrollTrackingRequest request)
        {
            try
            {
                KiemTraXemLuong(); // 10/12/2026: route đọc số lương từng người trước để NONE — ai đăng nhập cũng xem được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetPayrollMonthlyTracking(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetPayrollMonthlyTracking"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        #endregion

        #region bao hiem
        [HttpPost, Route("luong-baohiem")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetBaoHiemTrichNop(PostPayrollGetListPagingRequest request)
        {
            try
            {
                KiemTraXemLuong(); // 10/12/2026: route đọc số lương từng người trước để NONE — ai đăng nhập cũng xem được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetBaoHiemTrichNop(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetBaoHiemTrichNop"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        #endregion

        #region Tam ung
        [HttpPost, Route("tamung-getlist")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetListChiTamUng(PostChiTamUngGetListRequest request)
        {
            try
            {
                KiemTraXemLuong(); // 10/12/2026: route đọc số lương từng người trước để NONE — ai đăng nhập cũng xem được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListChiTamUng(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListChiTamUng"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("tamung-generate")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GenerateChiTamUng(PostChiTamUngGetListRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GenerateChiTamUng(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListChiTamUng"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }


        [HttpPost, Route("tamung-save")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult SaveChiTamUng(PostChiTamUngSaveRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.SaveChiTamUng(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi SaveChiTamUng"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("tamung-getid")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetChiTamUngById(GetByIdRequest request)
        {
            try
            {
                KiemTraXemLuong(); // 10/12/2026: route đọc số lương từng người trước để NONE — ai đăng nhập cũng xem được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetChiTamUngById(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetChiTamUngById"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("tamung-delete")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult DeleteChiTamUng(GetByIdRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.DeleteChiTamUng(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi DeleteChiTamUng"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        #endregion

        #region Cham cong
        [HttpPost, Route("chamcong-getlist")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult ThongKeSoGioCongNhanVien(GetListThongKeSoGioCongRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.ThongKeSoGioCongNhanVien(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetChiTamUngById"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        #endregion

        #region Tang ca thang
        [HttpPost, Route("tangcathang-getlist")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetListTangCa(PostTangCaGetListPagingRequest request)
        {
            try
            {
                KiemTraXemLuong(); // 10/12/2026: route đọc số lương từng người trước để NONE — ai đăng nhập cũng xem được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListTangCa(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListTangCa"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("tangcathang-calculate")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult CalculateTangCa(PostTangCaGetListPagingRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.CalculateTangCa(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi CalculateTangCa"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }


        [HttpPost, Route("tangcathang-approve")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult ApproveTangCa(GetByIdRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.ApproveTangCa(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi ApproveTangCa"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }



        [HttpPost, Route("tangcathang-delete")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult DeleteTangCa(GetByIdRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.DeleteTangCa(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi DeleteTangCa"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        #endregion


        #region Luong co ban
        [HttpPost, Route("luongcoban-getlist")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetListCauHinhLuongNhanSu(PostCauHinhLuongNhanSuGetListRequest request)
        {
            try
            {
                KiemTraXemLuong(); // 10/12/2026: route đọc số lương từng người trước để NONE — ai đăng nhập cũng xem được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetListCauHinhLuongNhanSu(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListCauHinhLuongNhanSu"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("luongcoban-update")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult UpdateCauHinhLuongNhanSu(PostCauHinhLuongNhanSuUpdateRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.UpdateCauHinhLuongNhanSu(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi UpdateCauHinhLuongNhanSu"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        #endregion


        #region Dashboard ca nhan
        [HttpPost, Route("canhan-dashboard")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetPersonalDashboard(PostLuongCaNhanGetListPagingRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetPersonalDashboard(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetPersonalDashboard"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("canhan-chart")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetPersonalDashboardChart(PostLuongCaNhanGetListPagingRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetPersonalDashboardChart(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetPersonalDashboardChart"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        #endregion

        #region Thang bang luong
        [HttpPost, Route("thangbangluong-sheet")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetSalaryScaleSheet(PostSalaryScaleRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetSalaryScaleSheet(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetSalaryScaleSheet"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("thangbangluong-save")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult SaveSalaryScaleVTVL(SalaryScaleVtvlModel request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.SaveSalaryScaleVTVL(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi SaveSalaryScaleVTVL"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("thangbangluong-delete")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult DeleteSalaryScaleVTVL(GetByIdRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.DeleteSalaryScaleVTVL(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi SaveSalaryScaleVTVL"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("thangbangluong-getbyid")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetSalaryScaleVTVLById(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetSalaryScaleVTVLById(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetSalaryScaleVTVLById"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        #endregion


        #region Qua trinh tang luong
        [HttpPost, Route("tangluong-getreport")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetReportQTTL(PostPayrollGetListPagingRequest request)
        {
            try
            {
                KiemTraXemLuong(); // 10/12/2026: route đọc số lương từng người trước để NONE — ai đăng nhập cũng xem được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetReportQTTL(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetReportQTTL"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("tangluong-getbyid")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetByIdQTTL(GetByIdRequest request)
        {
            try
            {
                KiemTraXemLuong(); // 10/12/2026: route đọc số lương từng người trước để NONE — ai đăng nhập cũng xem được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetByIdQTTL(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetByIdQTTL"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }


        [HttpPost, Route("tangluong-save")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult SaveQTTL(PostQuaTrinhBacLuongSaveRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.SaveQTTL(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi SaveQTTL"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }


        [HttpPost, Route("tangluong-delete")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult DeleteQTTL(GetByIdRequest request)
        {
            try
            {
                KiemTraGhiLuong(); // 10/12/2026: route ghi lương trước để NONE — ai đăng nhập cũng gọi được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.DeleteQTTL(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi SaveQTTL"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }


        [HttpPost, Route("tangluong-info")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetNhanSuLuongInfo(GetByIdRequest request)
        {
            try
            {
                KiemTraXemLuong(); // 10/12/2026: route đọc số lương từng người trước để NONE — ai đăng nhập cũng xem được
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetNhanSuLuongInfo(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetNhanSuLuongInfo"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        #endregion

        #region Cư trú, nhân thân & liên hệ
        [HttpPost, Route("get-data-tinh-trang-hon-nhan-for-combobox")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetDataTinhTrangHonNhanForCombobox(GetAllRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetDataTinhTrangHonNhanForCombobox(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetDataTinhTrangHonNhanForCombobox"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        #endregion

        #region Tổ chức, vị trí công việc & hợp đồng
        [HttpPost, Route("get-data-chuc-danh-for-combobox")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetDataChucDanhForCombobox(GetAllRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetDataChucDanhForCombobox(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetDataChucDanhForCombobox"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        #endregion

        #region TRÌNH ĐỘ HỌC VẤN & CHUYÊN MÔN
        [HttpPost, Route("get-data-nha-nuoc-for-combobox")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetDataQuanLyNhaNuocForCombobox(GetAllRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetDataQuanLyNhaNuocForCombobox(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetDataQuanLyNhaNuocForCombobox"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        [HttpPost, Route("get-data-trinh-do-for-combobox")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetDataTrinhDoChuyenMonForCombobox(GetAllRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(CommonFunc.GetModelStateAPI(ModelState));
                }
                var result = _service.GetDataTrinhDoChuyenMonForCombobox(request);
                if (result.Error)
                {
                    throw new Exception(result.Message);
                }
                else
                {
                    return Ok(new ApiOkResponse(result.Data));
                }
            }
            catch (Exception ex)
            {
                //SysLog             
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetDataTrinhDoChuyenMonForCombobox"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }
        #endregion
    }
}
