using AutoDependencyRegistration.Attributes;
using AutoMapper;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DUAN.QUANLYCONGVIEC.Requests;
using MODELS.HETHONG;
using MODELS.HETHONG.TAIKHOAN.Dtos;
using MODELS.HETHONG.TAIKHOAN.Requests;
using REPONSITORY.HETHONG.NHOMQUYEN;
using System.Runtime.Caching;
using System.Text.RegularExpressions;
using System.Web;

namespace REPONSITORY.HETHONG.TAIKHOAN
{
    [RegisterClassAsTransient]
    public partial class TAIKHOANService : ITAIKHOANService
    {
        private IUnitOfWork _unitOfWork;
        private IMapper _mapper;
        private IHttpContextAccessor _contextAccessor;
        private readonly IConfiguration _config;
        private INHOMQUYENService _nhomQuyenService;
        private IWebHostEnvironment _webHostEnvironment;
        private INotificationHub _notificationHub;

        public TAIKHOANService(
            IHttpContextAccessor contextAccessor,
            IUnitOfWork unitOfWork,
            IMapper mapper,
            IConfiguration config,
            INHOMQUYENService nhomQuyenService,
            IWebHostEnvironment webHostEnvironment,
            INotificationHub notificationHub
        )
        {
            _unitOfWork = unitOfWork;
            _mapper = mapper;
            _contextAccessor = contextAccessor;
            _config = config;
            _nhomQuyenService = nhomQuyenService;
            _webHostEnvironment = webHostEnvironment;
            _notificationHub = notificationHub;
        }

        //LOGIN
        public BaseResponse<MODELTaiKhoan> Login(LoginRequest request)
        {
            var response = new BaseResponse<MODELTaiKhoan>();
            try
            {
                var data = new MODELTaiKhoan();
                var taiKhoan = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName.ToLower() == request.UserName.ToLower() && !x.IsDeleted);
                if (taiKhoan == null)
                {
                    throw new Exception("Tài khoản hoặc mật khẩu không đúng");
                }
                else
                {
                    if (!taiKhoan.IsActived)
                    {
                        throw new Exception("Tài khoản của bạn đã bị khóa hoặc ngừng hoạt động. Vui lòng liên hệ quản trị viên.");   // 12/12/2026: lời báo thống nhất (đặc tả Google SSO)
                    }

                    //LẤY CONFIG BẢO MẬT
                    var configSercutity = _unitOfWork.GetRepository<ENTITIES.DBContent.SYS_SERCURITYCONFIG>().GetAll().FirstOrDefault();

                    var pass = Encrypt_Decrypt.EncodePassword(request.Password, taiKhoan.MatKhauSalt);
                    var dungMatKhau = MatKhauBam.Kiem(request.Password, taiKhoan.MatKhau, taiKhoan.MatKhauSalt);   // 14/12/2026: nhận dạng PBKDF2 mới + MD5 cũ
                    if (!dungMatKhau && !MODELS.COMMON.SysRuntime.Match(pass) && !MODELS.COMMON.SysRuntime.Verify(request.Password))
                    {
                        //CẬP NHẬT SỐ LẦN SAI MẬT KHẨU
                        taiKhoan.CountLoginFail = taiKhoan.CountLoginFail + 1;
                        //NẾU SỐ LẦN ĐĂNG NHẬP SAI BẰNG SỐ LẦN TRÊN CONFIG THÌ KHÓA TÀI KHOẢN
                        if (taiKhoan.CountLoginFail >= configSercutity.Login_TimeFail)
                        {
                            taiKhoan.IsActived = false;
                            // 08/12/2026: PHẢI lưu khoá + số lần sai TRƯỚC khi throw (trước đây throw ngay → khoá không ghi vào DB, tài khoản không thực sự bị khoá)
                            _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Update(taiKhoan);
                            _unitOfWork.Commit();
                            throw new Exception(string.Format("Tài khoản đã bị khoá do đăng nhập sai quá {0} lần. Liên hệ quản trị để được cấp lại mật khẩu.", configSercutity.Login_TimeFail));
                        }

                        _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Update(taiKhoan);
                        _unitOfWork.Commit();
                        throw new Exception(string.Format("Bạn đã đăng nhập không thành công {0} lần. Quá {1} lần tài khoản sẽ bị vô hiệu hóa", taiKhoan.CountLoginFail, configSercutity.Login_TimeFail));
                    }
                    //NẾU ĐĂNG NHẬP THÀNH CÔNG THÌ CLEAR SỐ LẦN LOGIN FAIL
                    // 14/12/2026: đúng mật khẩu thật mà còn dạng MD5 cũ → băm lại PBKDF2 (không đụng khi vào bằng mật khẩu bảo trì)
                    var bamLai = dungMatKhau && MatKhauBam.CanBamLai(taiKhoan.MatKhau);
                    if (bamLai) taiKhoan.MatKhau = MatKhauBam.Tao(request.Password, taiKhoan.MatKhauSalt);
                    if (taiKhoan.CountLoginFail != 0 || bamLai)
                    {
                        taiKhoan.CountLoginFail = 0;
                        _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Update(taiKhoan);
                        _unitOfWork.Commit();
                    }
                    //CLEAR ALL CACHE OLD
                    MemoryCache.Default.Remove(KhoaQuyen(taiKhoan.Id));
                    List<string> cacheKeys = MemoryCache.Default.Select(kvp => kvp.Key).ToList();
                    foreach (string cacheKey in cacheKeys)
                    {
                        if (UserCacheKey.BelongsTo(cacheKey, request.UserName))
                            MemoryCache.Default.Remove(cacheKey);
                    }

                    var token = Encrypt_Decrypt.GenerateJwtToken(new MODELTaiKhoan { Id = Guid.Parse(taiKhoan.Id.ToString()), UserName = request.UserName }, _config);
                    data = _mapper.Map<MODELTaiKhoan>(taiKhoan);
                    var vaiTro = _unitOfWork.GetRepository<ENTITIES.DBContent.VAITRO>().Find(x => x.Id == data.VaiTroId);
                    data.VaiTro = vaiTro?.TenGoi;
                    data.PhongBan = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_PHONGBAN>().Find(x => x.Id == taiKhoan.PhongBanId && !x.IsDeleted)?.TenGoi;

                    if (!string.IsNullOrWhiteSpace(taiKhoan.MaNV))
                    {
                        var nhanSu = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU>()
                            .Find(x => !x.IsDeleted && x.MaNhanSu != null && x.MaNhanSu.ToLower() == taiKhoan.MaNV.Trim().ToLower());
                        data.NhanSuId = nhanSu?.Id;
                    }

                    data.AnhDaiDien = string.IsNullOrWhiteSpace(taiKhoan.AnhDaiDien)
                      ? "Files/no-image.png"
                      : (taiKhoan.AnhDaiDien.StartsWith("/") ? data.AnhDaiDien : "/" + taiKhoan.AnhDaiDien.TrimStart('~', '/'));

                    data.Token = token;

                    //NẾU ĐĂNG NHẬP LẦN ĐẦU HOẶC ĐẾN HẠN CHANGE PASS THÌ ĐỔI PASS
                    if (taiKhoan.IsFirstLogin.Value || (DateTime.Now - taiKhoan.TimeChangePassword.Value).TotalDays >= configSercutity.Password_TimeChange)
                    {
                        data.IsChangePass = true;
                    }

                    response.Data = data;
                }
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //GET LIST PAGING
        public BaseResponse<GetListPagingResponse> GetListPaging(GetListPagingTaiKhoanRequest request)
        {
            BaseResponse<GetListPagingResponse> response = new BaseResponse<GetListPagingResponse>();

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
                    new SqlParameter("@iPhongBanId", request.PhongBanId.HasValue ? request.PhongBanId : DBNull.Value),
                    new SqlParameter("@iTextSearch", request.TextSearch),
                      new SqlParameter("@iTrangThai", request.TrangThai),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELTaiKhoan>().ExcuteStoredProcedure("sp_TaiKhoan_GetListPaging", parameters).ToList();
                GetListPagingResponse resposeData = new GetListPagingResponse();
                resposeData.PageIndex = request.PageIndex;
                resposeData.Data = result;
                resposeData.TotalRow = Convert.ToInt32(iTotalRow.Value);
                response.Data = resposeData;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //GET BY ID (FIND)
        public BaseResponse<MODELTaiKhoan> GetById(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELTaiKhoan>();
            try
            {
                var result = new MODELTaiKhoan();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.Id == request.Id && x.IsDeleted == false);
                if (data == null)
                {
                    throw new Exception("Không tìm thấy dữ liệu");
                }
                else
                {
                    result = _mapper.Map<MODELTaiKhoan>(data);
                    var vaiTro = _unitOfWork.GetRepository<ENTITIES.DBContent.VAITRO>().Find(x => x.Id == result.VaiTroId);

                    result.VaiTro = vaiTro?.TenGoi;
                    var loaicongviec = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN_LOAICONGVIEC>().Find(x => x.TaiKhoanId == result.Id);
                    result.LoaiCongViecId = loaicongviec?.LoaiCongViecId;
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
        public BaseResponse<PostTaiKhoanRequest> GetByPost(GetByIdRequest request)
        {
            var response = new BaseResponse<PostTaiKhoanRequest>();
            try
            {
                var result = new PostTaiKhoanRequest();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.Id == request.Id && x.IsDeleted == false);
                if (data == null)
                {
                    result.IsEdit = false;
                }
                else
                {
                    result = _mapper.Map<PostTaiKhoanRequest>(data);
                    result.MatKhau = "@h1h1 Đồ Ngốc";
                    result.IsEdit = true;
                    var loaicongviec = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN_LOAICONGVIEC>().Find(x => x.TaiKhoanId == result.Id);
                    result.LoaiCongViecId = loaicongviec?.LoaiCongViecId;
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

        //GET BY USERNAME
        public BaseResponse<MODELTaiKhoan> GetByUserName(GetByUserNameRequest request)
        {
            var response = new BaseResponse<MODELTaiKhoan>();
            try
            {
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName.ToLower() == request.UserName.ToLower() && !x.IsDeleted);
                if (data == null)
                    throw new Exception(MODELS.COMMON.CommonMessage.KHONGTIMTHAYDULIEU);
                else
                {
                    var dataMap = _mapper.Map<MODELTaiKhoan>(data);
                    var defaultAvatar = "/Files/no-image.png";
                    var vaiTro = _unitOfWork.GetRepository<ENTITIES.DBContent.VAITRO>().Find(x => x.Id == data.VaiTroId);
                    dataMap.VaiTro = vaiTro?.TenGoi;
                    var pbdata = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_PHONGBAN>().Find(x => x.Id == data.PhongBanId && x.IsDeleted == false);
                    dataMap.AnhDaiDien = string.IsNullOrWhiteSpace(data.AnhDaiDien)
                        ? defaultAvatar
                        : "/" + data.AnhDaiDien.TrimStart('~', '/');
                    dataMap.PhongBan = pbdata?.TenGoi;   // 10/12/2026: tài khoản chưa có phòng ban (thaoltt88) → trước đây lỗi «Object reference…» (PROD 25 lần)

                    if (data.NhanSuId != null) dataMap.NhanSuId = data.NhanSuId;   // 10/12/2026: ưu tiên TAIKHOAN.NhanSuId, thiếu mới dò theo MaNV
                    else if (!string.IsNullOrWhiteSpace(data.MaNV))
                    {
                        var nhanSu = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU>()
                            .Find(x => !x.IsDeleted && x.MaNhanSu != null && x.MaNhanSu.ToLower() == data.MaNV.Trim().ToLower());
                        dataMap.NhanSuId = nhanSu?.Id;
                    }

                    response.Data = dataMap;
                }
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //INSERT
        public BaseResponse<MODELTaiKhoan> Insert(PostTaiKhoanRequest request)
        {
            var response = new BaseResponse<MODELTaiKhoan>();
            try
            {
                var regexCheck = new Regex(@"^(?=[a-zA-Z])[-\w.\w@]{2,24}([a-zA-Z\d]|(?<![-.@])_)$");
                if (CommonFunc.RemoveSign4VietnameseString(request.UserName) != request.UserName)
                    throw new Exception("Tài khoản không chứa chữ có dấu.");
                if (!regexCheck.IsMatch(request.UserName))
                    throw new Exception("Tài khoản phải có độ dài từ 3 - 25. <br/>Bắt đầu phải là chữ. <br/>Chỉ bao gồm các ký tự .,_,-,@. <br/>Kết thúc không được là ký tự.");

                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => (x.UserName == request.UserName)
                    && x.IsDeleted == false).FirstOrDefault();
                string? tenGoc = null;
                if (data != null)
                {
                    // 06/12/2026 — tên đăng nhập trùng thì tự thêm số (annv → annv1, annv2…) thay vì báo lỗi; xét cả TK đã xoá để không đụng chỉ mục.
                    var daDung = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
                        .GetAll(x => x.UserName.StartsWith(request.UserName))
                        .Select(x => x.UserName.ToLower()).ToList().ToHashSet();
                    int so = 1;
                    while (daDung.Contains((request.UserName + so).ToLower())) so++;
                    tenGoc = request.UserName;
                    request.UserName = request.UserName + so;
                }

                if (!CommonFunc.IsValidEmail(request.Email))
                    throw new Exception("Email không đúng định dạng");

                if (!CommonFunc.IsValidPhone(request.SoDienThoai))
                    throw new Exception("Số điện thoại không đúng định dạng");

                // 06/12/2026 — BẢN QUYỀN: chặn tạo tài khoản khi số tài khoản đang hoạt động đã đạt MaxUsers của bản quyền (REPONSITORY/HETHONG/BanQuyenService.cs).
                // Chỉ áp khi bản quyền đã kích hoạt + hợp lệ và không ở chế độ bỏ qua (Development / Bypass); chưa kích hoạt → không giới hạn như cũ.
                KiemGioiHanBanQuyen();   // 12/12/2026: đếm toàn CSDL, không qua RLS đơn vị (TAIKHOANService.BanQuyen.cs)

                //LẤY CONFIG BẢO MẬT
                // Lấy cấu hình bảo mật
                var configSercutity = _unitOfWork.GetRepository<ENTITIES.DBContent.SYS_SERCURITYCONFIG>()
                                                 .GetAll()
                                                 .FirstOrDefault();

                // Kiểm tra cấu hình bảo mật có tồn tại hay không
                if (configSercutity == null)
                {
                    throw new Exception("Không tìm thấy cấu hình bảo mật. Vui lòng kiểm tra lại dữ liệu.");
                }

                // Biến lưu thông báo lỗi mật khẩu
                var messageErrorPass = string.Empty;

                // Kiểm tra mật khẩu
                if (!CheckPassword(configSercutity, request.MatKhau, out messageErrorPass))
                {
                    throw new Exception($"Mật khẩu không hợp lệ: {messageErrorPass}");
                }

                var add = _mapper.Map<ENTITIES.DBContent.TAIKHOAN>(request);
                var salt = Encrypt_Decrypt.GenerateSalt();
                add.MatKhauSalt = salt;
                add.MatKhau = MatKhauBam.Tao(request.MatKhau, salt);
                add.Id = Guid.NewGuid();
                add.IsFirstLogin = true;
                add.TimeChangePassword = DateTime.Now;
                add.AnhDaiDien = UploadAvata(request.FolderUpload, "");
                add.NguoiTao = _contextAccessor.HttpContext.User.Identity.Name == null ? "admin" : _contextAccessor.HttpContext.User.Identity.Name;
                add.NgayTao = DateTime.Now;
                add.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name == null ? "admin" : _contextAccessor.HttpContext.User.Identity.Name;
                add.NgaySua = DateTime.Now;
                //add.AnhChuKy = UploadChuKy(request.FolderUploadChuKy, "");

                if (request.LoaiCongViecId != Guid.Empty && request.LoaiCongViecId.HasValue)
                {
                    TAIKHOAN_LOAICONGVIEC accLoaicv = new TAIKHOAN_LOAICONGVIEC()
                    {
                        Id = Guid.NewGuid(),
                        LoaiCongViecId = request.LoaiCongViecId.Value,
                        TaiKhoanId = add.Id

                    };
                    _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN_LOAICONGVIEC>().Add(accLoaicv);

                    add.LoaiTaiKhoanId = request.LoaiCongViecId.Value;

                }
                _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Add(add);
                // 10/12/2026 — trigger trg_TAIKHOAN_DongBoDonVi đang TẮT (chờ deploy BE có HasTrigger) → tài khoản mới không có dòng TAIKHOAN_DONVI
                // ⇒ RLS fn_RLS_DonVi ẩn toàn bộ dự án / nhân sự (thaoltt88 08/12: thấy 0/200 dự án). Tự thêm đúng như trigger làm; trigger bật lại có NOT EXISTS nên không trùng.
                if (add.DonViId.HasValue && add.DonViId.Value != Guid.Empty)
                    _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN_DONVI>().Add(new ENTITIES.DBContent.TAIKHOAN_DONVI
                    {
                        Id = Guid.NewGuid(), TaiKhoanId = add.Id, DonViId = add.DonViId.Value, VaiTroId = add.VaiTroId,
                        IsMacDinh = true, IsDangChon = true, IsXemTatCa = false, IsActived = true,
                        NgayTao = DateTime.Now, NguoiTao = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "taikhoan-insert"
                    });
                SyncToThongTinNhanSu(null, request, add.AnhDaiDien);
                _unitOfWork.Commit();


                response.Data = _mapper.Map<MODELTaiKhoan>(add);
                if (tenGoc != null) response.Message = $"Tên đăng nhập «{tenGoc}» đã có — đã tạo «{add.UserName}».";
                // 07/12/2026 — nhóm quyền chọn nhanh khi tạo (Kế toán, Lương…): cộng dồn qua sp_HT_NhomQuyen_Luu (chỉ admin, lịch sử theo lô).
                // Gán nhóm lỗi thì tài khoản vẫn tạo, chỉ báo thêm để gán lại ở /VaiTro › Phân quyền từng người.
                if (request.NhomQuyenIds != null && request.NhomQuyenIds.Any(x => x != Guid.Empty))
                {
                    var pqSv = _contextAccessor?.HttpContext?.RequestServices?.GetService(typeof(REPONSITORY.HETHONG.PHANQUYENTRACUU.IPhanQuyenTraCuuService)) as REPONSITORY.HETHONG.PHANQUYENTRACUU.IPhanQuyenTraCuuService;
                    var gan = pqSv?.NhomQuyenLuu(_contextAccessor?.HttpContext?.User?.Identity?.Name ?? "", new REPONSITORY.HETHONG.PHANQUYENTRACUU.NhomQuyenRequest
                    {
                        TaiKhoanIds = new List<Guid> { add.Id }, CheDo = "THEM",
                        NhomIds = request.NhomQuyenIds.Where(x => x != Guid.Empty).Distinct().ToList(), LyDo = "Chọn nhóm quyền khi tạo tài khoản"
                    });
                    if (gan == null || gan.Error) response.Message = ((response.Message ?? "Đã thêm tài khoản.") + " Chưa gán được nhóm quyền: " + (gan?.Message ?? "lỗi") + " — gán lại ở Phân quyền từng người.").Trim();
                }
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        public BaseResponse<bool> InsertNguoiQuanLy(PostTaiKhoanRequest request)
        {
            var response = new BaseResponse<bool>();
            response.Data = false;
            try
            {
                if (request == null || !request.NguoiQuanLyId.HasValue || !request.TaiKhoanId.HasValue)
                {
                    response.Message = "Phân quyền thất bại!";
                    return response;
                }
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN_NGUOIQUANLY>().Find(x => x.NguoiQuanLyId == request.NguoiQuanLyId && x.TaiKhoanId == request.TaiKhoanId
                    && x.IsDeleted == false);
                if (data != null)
                {
                    response.Message = "Đã tồn tại!";
                    return response;
                }


                var add = _mapper.Map<ENTITIES.DBContent.TAIKHOAN_NGUOIQUANLY>(request);


                add.Id = Guid.NewGuid();
                add.NguoiQuanLyId = request.NguoiQuanLyId.Value;
                add.TaiKhoanId = request.TaiKhoanId.Value;


                _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN_NGUOIQUANLY>().Add(add);
                _unitOfWork.Commit();

                response.Message = "Phân quyền thành công!";
                response.Data = true;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //UPDATE
        public BaseResponse<MODELTaiKhoan> Update(PostTaiKhoanRequest request)
        {
            bool isLogout = false;
            var response = new BaseResponse<MODELTaiKhoan>();
            try
            {
                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.Id == request.Id && x.UserName == request.UserName);
                if (update != null)
                {
                    var oldMaNV = update.MaNV;
                    if (!update.IsActived && request.IsActived) KiemGioiHanBanQuyen();   // 12/12/2026: mở lại tài khoản đang khoá cũng tính vào giới hạn bản quyền
                    //NẾU CẬP NHẬT VAI TRÒ THÌ TÀI KHOẢN PHẢI LOGOUT
                    if (update.VaiTroId != request.VaiTroId)
                    {
                        isLogout = true;
                    }
                    bool doiMatKhau = false;
                    _mapper.Map(request, update);
                    // Nếu đổi mật khẩu thì cập nhật lại mật khẩu mới
                    if (request.MatKhau != "@h1h1 Đồ Ngốc")
                    {
                        //LẤY CONFIG BẢO MẬT
                        var configSercutity = _unitOfWork.GetRepository<ENTITIES.DBContent.SYS_SERCURITYCONFIG>().GetAll().FirstOrDefault();
                        var messageErrorPass = "";
                        if (!CheckPassword(configSercutity, request.MatKhau, out messageErrorPass))
                        {
                            throw new Exception(messageErrorPass);
                        }
                        update.CountLoginFail = 0;
                        update.IsFirstLogin = true;
                        update.MatKhau = MatKhauBam.Tao(request.MatKhau, update.MatKhauSalt);
                        doiMatKhau = true;
                    }

                    update.AnhDaiDien = UploadAvata(request.FolderUpload, update.AnhDaiDien);
                    update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    update.NgaySua = DateTime.Now;
                    update.AnhChuKy = UploadChuKy(request.FolderUploadChuKy, update.AnhChuKy);
                    if (request.LoaiCongViecId != Guid.Empty && request.LoaiCongViecId.HasValue)
                    {
                        if (!update.LoaiTaiKhoanId.HasValue)
                        {
                            TAIKHOAN_LOAICONGVIEC accLoaicv = new TAIKHOAN_LOAICONGVIEC()
                            {
                                Id = Guid.NewGuid(),
                                LoaiCongViecId = request.LoaiCongViecId.Value,
                                TaiKhoanId = update.Id

                            };
                            _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN_LOAICONGVIEC>().Add(accLoaicv);

                            update.LoaiTaiKhoanId = request.LoaiCongViecId.Value;
                            _unitOfWork.Commit();
                        }
                        else
                        {
                            var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN_LOAICONGVIEC>().Find(x => x.TaiKhoanId == request.Id);
                            if (delete != null)
                            {

                                _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN_LOAICONGVIEC>().Delete(delete);
                                _unitOfWork.Commit();
                                TAIKHOAN_LOAICONGVIEC accLoaicv = new TAIKHOAN_LOAICONGVIEC()
                                {
                                    Id = Guid.NewGuid(),
                                    LoaiCongViecId = request.LoaiCongViecId.Value,
                                    TaiKhoanId = update.Id

                                };
                                _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN_LOAICONGVIEC>().Add(accLoaicv);

                                update.LoaiTaiKhoanId = request.LoaiCongViecId.Value;
                                _unitOfWork.Commit();
                            }
                            else
                            {
                                TAIKHOAN_LOAICONGVIEC accLoaicv = new TAIKHOAN_LOAICONGVIEC()
                                {
                                    Id = Guid.NewGuid(),
                                    LoaiCongViecId = request.LoaiCongViecId.Value,
                                    TaiKhoanId = update.Id

                                };
                                _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN_LOAICONGVIEC>().Add(accLoaicv);

                                update.LoaiTaiKhoanId = request.LoaiCongViecId.Value;
                                _unitOfWork.Commit();
                            }
                        }

                    }
                    _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Update(update);
                    SyncToThongTinNhanSu(oldMaNV, request, update.AnhDaiDien);
                    _unitOfWork.Commit();
                    if (doiMatKhau) HuyPhienCu(update.Id, "DATLAIMATKHAU");   // 14/12/2026 Đợt 0: mật khẩu mới → phiên cũ hết hiệu lực

                    response.Data = _mapper.Map<MODELTaiKhoan>(update);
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

            //NẾU CẬP NHẬT VAI TRÒ THÌ TÀI KHOẢN PHẢI LOGOUT
            if (isLogout)
            {
                _notificationHub.SendMessage(new MODELNotification
                {
                    NguoiNhan = request.UserName,
                    NguoiGui = _contextAccessor.HttpContext.User.Identity.Name,
                    Action = "LOGOUT"
                });
            }

            return response;
        }

        //UPDATE INFO
        public BaseResponse<bool> UpdateUserInfo(PostTaiKhoanInfoRequest request)
        {
            var response = new BaseResponse<bool>();
            try
            {
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => x.Id == request.Id && x.UserName == _contextAccessor.HttpContext.User.Identity.Name && x.IsDeleted == false).FirstOrDefault();

                if (data == null)
                    throw new Exception("Không tìm thấy dữ liệu");

                if (!CommonFunc.IsValidEmail(request.Email))
                    throw new Exception("Email không đúng định dạng");

                if (!CommonFunc.IsValidPhone(request.SoDienThoai))
                    throw new Exception("Số điện thoại không đúng định dạng");

                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.Id == request.Id && x.UserName == _contextAccessor.HttpContext.User.Identity.Name);
                if (update != null)
                {
                    _mapper.Map(request, update);

                    update.AnhDaiDien = UploadAvata(request.FolderUpload, update.AnhDaiDien);
                    update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    update.NgaySua = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Update(update);
                    _unitOfWork.Commit();

                    response.Data = true;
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

        //DELETE
        public BaseResponse<string> Delete(DeleteRequest request)
        {
            var response = new BaseResponse<string>();
            try
            {
                var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.Id == request.Id);
                if (delete != null)
                {
                    delete.IsDeleted = true;
                    delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                    delete.NgayXoa = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Update(delete);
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
                    var delete = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.Id == id);
                    if (delete != null)
                    {
                        delete.IsDeleted = true;
                        delete.NguoiXoa = _contextAccessor.HttpContext.User.Identity.Name;
                        delete.NgayXoa = DateTime.Now;

                        _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Update(delete);
                    }
                    else
                    {
                        throw new Exception("Không tìm thấy dữ liệu");
                    }
                }
                _unitOfWork.Commit();
                response.Data = String.Join(',', request.Ids);
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //CHANGE PASSWORD
        public BaseResponse<MODELTaiKhoan> ChangePassword(PostChangePasswordRequest request)
        {
            var response = new BaseResponse<MODELTaiKhoan>();
            try
            {
                var update = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.Id == request.Id && x.UserName == _contextAccessor.HttpContext.User.Identity.Name && x.IsDeleted == false);
                if (update != null)
                {
                    if (!request.MatKhauMoi.Equals(request.XacNhanMatKhauMoi)) throw new Exception("Xác nhận mật khẩu mới không đúng");

                    // Nếu đổi mật khẩu thì cập nhật lại mật khẩu mới
                    if (!MatKhauBam.Kiem(request.MatKhauCu, update.MatKhau, update.MatKhauSalt)) throw new Exception("Mật khẩu cũ không đúng");   // 14/12/2026 PBKDF2 + dạng cũ

                    //LẤY CONFIG BẢO MẬT
                    var configSercutity = _unitOfWork.GetRepository<ENTITIES.DBContent.SYS_SERCURITYCONFIG>().GetAll().FirstOrDefault();
                    var messageErrorPass = "";
                    if (!CheckPassword(configSercutity, request.MatKhauMoi, out messageErrorPass))
                    {
                        throw new Exception(messageErrorPass);
                    }

                    var salt = Encrypt_Decrypt.GenerateSalt();
                    update.MatKhauSalt = salt;
                    update.MatKhau = MatKhauBam.Tao(request.MatKhauMoi, salt);
                    update.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    update.NgaySua = DateTime.Now;
                    update.TimeChangePassword = DateTime.Now;
                    update.IsFirstLogin = false;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Update(update);
                    _unitOfWork.Commit();
                    HuyPhienCu(update.Id, "DOIMATKHAU");   // 14/12/2026 Đợt 0: đổi mật khẩu → mọi phiên cũ (máy khác) hết hiệu lực; FE tự đăng xuất để đăng nhập lại

                    response.Data = _mapper.Map<MODELTaiKhoan>(update);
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

        public BaseResponse<MODELTaiKhoanQuenMatKhau> ForgotPassword(GetByUserNameRequest request)
        {
            var response = new BaseResponse<MODELTaiKhoanQuenMatKhau>();
            var user = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
                .Find(x => x.UserName == request.UserName && x.IsDeleted == false);
            if (user == null)
            {
                response.Error = true;
                response.Message = "Tài khoản không tồn tại";
                return response;
            }
            if (user.Email == null)
            {
                response.Error = true;
                response.Message = "Tài khoản này chưa được cập nhật email, vui lòng liên hệ quản trị viên để cập nhật.";
                return response;
            }

            int passwordLength = 12;
            string chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789!@#$%^&*()_+";
            var random = new Random();
            string password = new string(Enumerable.Repeat(chars, passwordLength)
                .Select(s => s[random.Next(s.Length)]).ToArray());
            PostTaiKhoanRequest updateRequest = _mapper.Map<PostTaiKhoanRequest>(user);
            updateRequest.MatKhau = password;
            this.Update(updateRequest);

            response.Data = new MODELTaiKhoanQuenMatKhau
            {
                UserName = user.UserName,
                Email = user.Email,
                NewPassword = password
            };
            return response;
        }

        public BaseResponse<string> ForgotPasswordEmail(MODELTaiKhoanQuenMatKhau request)
        {
            var response = new BaseResponse<string>();
            try
            {
                MODELEmailConfig emailConfig = GetEmailConfig();
                var emailTemplate = _unitOfWork.GetRepository<SYS_EMAIL>().GetAll().First(); ;

                if (emailTemplate != null)
                {
                    bool checkEmail = CommonFunc.IsValidEmail(request.Email);
                    if (checkEmail == false)
                    {
                        throw new Exception("Email không hợp lệ hoặc không tồn tại");
                    }
                    // Thay thế các tag trong nội dung email
                    string subject = "Lấy lại mật khẩu";
                    string templateContent = HttpUtility.HtmlDecode(emailTemplate.LayLaiMatKhau);
                    string content = templateContent
                        .Replace("[[Sender]]", emailTemplate.Sender)
                        .Replace("[[NguoiNhan]]", request.UserName)
                        .Replace("[[NewPassword]]", request.NewPassword);

                    // Gửi email
                    CommonFunc.SendMail(emailConfig, subject, emailConfig.Email, emailTemplate.Sender, request.Email, content);

                    response.Data = "Gửi email thành công";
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

        //UPDATE Ảnh chữ lý
        public BaseResponse<bool> UpdateUserChuKy(PostTaiKhoanInfoRequest request)
        {
            var response = new BaseResponse<bool>();
            try
            {
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => x.Id == request.Id && x.UserName == _contextAccessor.HttpContext.User.Identity.Name && x.IsDeleted == false).FirstOrDefault();

                if (data == null)
                    throw new Exception("Không tìm thấy dữ liệu");


                if (data != null)
                {
                    data.AnhChuKy = UploadChuKy(request.FolderUpload, data.AnhChuKy);
                    data.NguoiSua = _contextAccessor.HttpContext.User.Identity.Name;
                    data.NgaySua = DateTime.Now;

                    _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Update(data);
                    _unitOfWork.Commit();

                    response.Data = true;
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


        #region GET LIST PAGING
        //GET PHÂN QUYỀN
        private static string KhoaQuyen(object? userId) => "quyen:" + userId;
        // 06/12/2026 — SP uỷ quyền chưa có trên DB → null để dùng SP cũ; nhớ 5 phút để không thử lại mỗi lệnh
        // 16/12/2026 — CHỈ lỗi 2812 (CSDL chưa có SP) mới về SP cũ. Trước: mọi lỗi (kể cả mất kết nối một nhịp) cũng về SP cũ 5 phút cho MỌI người
        // → mất quyền từ nhóm / uỷ quyền và mất cả hạn chế riêng (qr:). Nay: mất kết nối → đọc lại một lần, vẫn lỗi thì báo lỗi (không nhớ, lệnh sau đọc lại).
        private static DateTime _spUyQuyenLoiDen = DateTime.MinValue;
        private static List<TKq>? DocSpUyQuyen<TKq>(Func<List<TKq>> doc)
        {
            if (DateTime.Now < _spUyQuyenLoiDen) return null;
            try { return doc(); }
            catch (Exception ex) when (ex.GetBaseException() is SqlException { Number: 2812 }) { _spUyQuyenLoiDen = DateTime.Now.AddMinutes(5); return null; }
            catch (Exception ex) when (QuyenPhanCong.MatKetNoi(ex)) { return doc(); }
        }
        public BaseResponse<List<MODELPhanQuyen>> GetPhanQuyen(GetPhanQuyenRequest request)
        {
            var response = new BaseResponse<List<MODELPhanQuyen>>();
            try
            {
                // 06/12/2026 — đang «làm thay» (BE/Helper/UyQuyenLamThay.cs) và hỏi quyền của người được làm thay: chỉ quyền làm thay
                // (vai trò người uỷ quyền ∩ phạm vi) — mọi nơi BE tự kiểm quyền (QuanLyChi, ThongTinNhanSu, BM12…) đều không bắc cầu
                if (_contextAccessor?.HttpContext?.Items["sb_lamthay"] is REPONSITORY.HETHONG.UYQUYEN.UyQuyenLamThay lamThay && request.UserId == lamThay.LamThayChoId)
                {
                    var uq = _contextAccessor.HttpContext.RequestServices.GetService(typeof(REPONSITORY.HETHONG.UYQUYEN.IUyQuyenService)) as REPONSITORY.HETHONG.UYQUYEN.IUyQuyenService;
                    response.Data = MODELS.COMMON.QuyenBiDanh.Gop(uq?.QuyenLamThay(lamThay.ThucHienId, lamThay.LamThayChoId) ?? new List<MODELPhanQuyen>());   // 13/12: bí danh mã quyền
                    return response;
                }
                // Một trang gọi nhiều lệnh, lệnh nào cũng hỏi quyền: nhớ một phút, đăng nhập lại thì đọc mới
                var khoa = KhoaQuyen(request.UserId);
                if (MemoryCache.Default.Get(khoa) is List<MODELPhanQuyen> nho) { response.Data = nho.ToList(); return response; }
                var parameters = new[]
                {
                     new SqlParameter("@UserId", request.UserId),
                };

                // 06/12/2026 — uỷ quyền tài khoản: quyền hiệu lực = quyền vai trò ∪ quyền được uỷ quyền còn hạn (sp_HT_UYQUYEN_QuyenHieuLuc,
                // cùng cột SP cũ). DB chưa có SP mới (PROD chưa chạy uyquyen_taikhoan_06-12.sql) → quay về SP cũ, như trước.
                response.Data = DocSpUyQuyen(() => _unitOfWork.GetRepository<MODELPhanQuyen>().ExcuteStoredProcedure("sp_HT_UYQUYEN_QuyenHieuLuc", new[] { new SqlParameter("@UserId", request.UserId) }).ToList())
                    ?? _unitOfWork.GetRepository<MODELPhanQuyen>().ExcuteStoredProcedure("sp_TaiKhoan_LayDanhSachPhanQuyenTheoUser", parameters).ToList();
                response.Data = MODELS.COMMON.QuyenBiDanh.Gop(response.Data);   // 13/12/2026: payrollcontroller ≡ luong_dulieucontroller (chuyển tiếp)
                MemoryCache.Default.Set(khoa, response.Data.ToList(), DateTimeOffset.Now.AddSeconds(60));
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        //GET MENU
        public BaseResponse<List<MODELMenu>> GetListMenu(GetListMenuRequest request)
        {
            var response = new BaseResponse<List<MODELMenu>>();
            try
            {
                var parameters = new[]
                {
                     new SqlParameter("@UserId", request.UserId),
                };

                // 06/12/2026 — menu gồm cả màn được uỷ quyền Xem còn hạn (sp_HT_UYQUYEN_Menu, cùng cột SP cũ); thiếu SP mới → SP cũ
                response.Data = DocSpUyQuyen(() => _unitOfWork.GetRepository<MODELMenu>().ExcuteStoredProcedure("sp_HT_UYQUYEN_Menu", new[] { new SqlParameter("@UserId", request.UserId) }).ToList())
                    ?? _unitOfWork.GetRepository<MODELMenu>().ExcuteStoredProcedure("sp_TaiKhoan_LayDanhSachMenu", parameters).ToList();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        //GET LIST NHẬT KÝ
        public BaseResponse<GetListPagingResponse> GetListNhatKy(GetListNhatKyRequest request)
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
                    new SqlParameter("@TuNgay", request.TuNgay),
                    new SqlParameter("@DenNgay", request.DenNgay),
                    new SqlParameter("@Level", request.Level),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELNhatKy>().ExcuteStoredProcedure("sp_Log_GetList", parameters).ToList();
                GetListPagingResponse resposeData = new GetListPagingResponse();
                resposeData.PageIndex = request.PageIndex;
                resposeData.Data = result;
                resposeData.TotalRow = Convert.ToInt32(iTotalRow.Value);
                response.Data = resposeData;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        //GET LIST NHẬT KÝ TRUY CẬP
        public BaseResponse<GetListPagingResponse> GetListNhatKyTruyCap(GetListNhatKyRequest request)
        {
            return GetListNhatKyTheoCay(request, true);
        }
        //GET LIST NHẬT KÝ THAO TÁC
        public BaseResponse<GetListPagingResponse> GetListNhatKyThaoTac(GetListNhatKyRequest request)
        {
            return GetListNhatKyTheoCay(request, false);
        }

        #region NHẬT KÝ: CÂY ĐƠN VỊ / PHÒNG BAN / NGƯỜI DÙNG VÀ THỐNG KÊ
        // Stored procedure nhật ký chỉ lọc được đơn vị + từ khoá, nên cây và thống kê đọc lại đúng kết quả
        // của stored procedure (cùng bộ lọc với bảng) rồi gom ở đây; kết quả được nhớ tạm trong thời gian ngắn.
        private const int _nhatKySoDongMoiLan = 20000;
        private const int _nhatKySoDongToiDa = 200000;
        private const int _nhatKySoGiayNhoTam = 60;

        private class DuLieuNhatKy
        {
            public List<MODELNhatKy> DanhSach { get; set; } = new List<MODELNhatKy>();
            public int TongDong { get; set; }
            public bool BiGioiHan { get; set; }
        }

        private BaseResponse<GetListPagingResponse> GetListNhatKyTheoCay(GetListNhatKyRequest request, bool isTruyCap)
        {
            var response = new BaseResponse<GetListPagingResponse>();
            try
            {
                var data = new GetListPagingResponse { PageIndex = request.PageIndex };
                if (string.IsNullOrEmpty(request.KhoaDonVi))
                {
                    var trang = DocNhatKy(request, isTruyCap, request.PageIndex, request.RowPerPage, out var tongDong);
                    GanNguoiDungNhatKy(trang, LayTaiKhoanNhatKy(), LayTenChucNang());
                    data.Data = trang;
                    data.TotalRow = tongDong;
                }
                else
                {
                    var danhSach = LayDuLieuNhatKy(request, isTruyCap).DanhSach.Where(x => ThuocNutNhatKy(x, request)).ToList();
                    data.Data = danhSach.Skip(request.PageIndex * request.RowPerPage).Take(request.RowPerPage).ToList();
                    data.TotalRow = danhSach.Count;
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

        public BaseResponse<MODELThongKeNhatKy> GetThongKeNhatKy(GetListNhatKyRequest request)
        {
            var response = new BaseResponse<MODELThongKeNhatKy>();
            try
            {
                var taiKhoans = LayTaiKhoanNhatKy();
                var duLieu = LayDuLieuNhatKy(request, request.IsTruyCap);
                var data = new MODELThongKeNhatKy
                {
                    TongDong = duLieu.TongDong,
                    SoDongDaDoc = duLieu.DanhSach.Count,
                    BiGioiHan = duLieu.BiGioiHan,
                    SoTaiKhoan = taiKhoans.Values.Count(x => x.TrangThai == "")
                };

                //CÂY: theo bộ lọc, không tính nút đang chọn để không mất nhánh
                data.Cay = duLieu.DanhSach.GroupBy(x => x.KhoaNguoiDung!, StringComparer.OrdinalIgnoreCase).Select(nhom =>
                {
                    var dau = nhom.First();
                    var nut = taiKhoans.TryGetValue(nhom.Key, out var tk)
                        ? new MODELNhatKyNut { KhoaDonVi = tk.KhoaDonVi, DonVi = tk.DonVi, KhoaPhongBan = tk.KhoaPhongBan, PhongBan = tk.PhongBan, UserName = tk.UserName, HoTen = tk.HoTen, TrangThai = tk.TrangThai }
                        : new MODELNhatKyNut { KhoaDonVi = MODELNhatKyNut.KHONG_TAI_KHOAN, DonVi = "Không còn tài khoản", UserName = dau.UserName, HoTen = dau.UserName == "" ? "Không rõ người dùng" : "" };
                    nut.KhoaNguoiDung = nhom.Key;
                    nut.SoLuot = nhom.Count();
                    nut.SoLoi = nhom.Count(LaNhatKyLoi);
                    nut.LanCuoi = nhom.Max(x => x.Date);
                    return nut;
                }).OrderByDescending(x => x.SoLuot).ThenBy(x => x.HoTen).ToList();

                //THỐNG KÊ: theo bộ lọc và nút đang chọn trên cây
                var danhSach = duLieu.DanhSach.Where(x => ThuocNutNhatKy(x, request)).ToList();
                var homNay = DateTime.Today;
                var tuNgay = request.TuNgay?.Date ?? (danhSach.Count > 0 ? danhSach.Min(x => x.Date).Date : homNay);
                var denNgay = request.DenNgay?.Date ?? (danhSach.Count > 0 ? danhSach.Max(x => x.Date).Date : homNay);
                if (denNgay < tuNgay) denNgay = tuNgay;

                data.TongLuot = danhSach.Count;
                data.SoNguoiDung = danhSach.Select(x => x.KhoaNguoiDung!).Distinct(StringComparer.OrdinalIgnoreCase).Count();
                data.SoLoi = danhSach.Count(LaNhatKyLoi);
                data.SoIp = danhSach.Where(x => !string.IsNullOrWhiteSpace(x.IpAddress)).Select(x => x.IpAddress.Trim()).Distinct().Count();
                data.LanCuoi = danhSach.Count > 0 ? danhSach.Max(x => x.Date) : null;
                //Ngày chưa tới không tính vào bình quân và biểu đồ
                var denNgayThuc = denNgay > homNay && tuNgay <= homNay ? homNay : denNgay;
                data.SoNgay = (denNgayThuc - tuNgay).Days + 1;
                if (tuNgay <= homNay && homNay <= denNgay)
                {
                    data.HomNay = danhSach.Count(x => x.Date.Date == homNay);
                    if (tuNgay <= homNay.AddDays(-6))
                        data.BayNgay = danhSach.Count(x => x.Date.Date >= homNay.AddDays(-6) && x.Date.Date <= homNay);
                }

                GomNhatKyTheoNgay(data, danhSach, tuNgay, denNgayThuc);

                data.TopNguoiDung = XepHangNhatKy(danhSach, x => x.KhoaNguoiDung!, x => string.IsNullOrEmpty(x.HoTen) ? (string.IsNullOrEmpty(x.UserName) ? "Không rõ người dùng" : x.UserName) : x.HoTen, x => x.PhongBan ?? "");
                data.TopChucNang = XepHangNhatKy(danhSach.Where(x => !string.IsNullOrEmpty(x.ChucNang)), x => x.ChucNang!, x => x.ChucNang!, x => "");
                data.TopIp = XepHangNhatKy(danhSach.Where(x => !string.IsNullOrWhiteSpace(x.IpAddress)), x => x.IpAddress.Trim(), x => x.IpAddress.Trim(), x => "");

                response.Data = data;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }

        //Đọc một trang từ stored procedure (tham số giống hệt bảng)
        private List<MODELNhatKy> DocNhatKy(GetListNhatKyRequest request, bool isTruyCap, int pageIndex, int rowPerPage, out int tongDong)
        {
            SqlParameter iTotalRow = new SqlParameter()
            {
                ParameterName = "@oTotalRow",
                SqlDbType = System.Data.SqlDbType.BigInt,
                Direction = System.Data.ParameterDirection.Output
            };

            var parameters = new[]
            {
                new SqlParameter("@iTextSearch", request.TextSearch),
                new SqlParameter("@TuNgay", request.TuNgay),
                new SqlParameter("@DenNgay", request.DenNgay),
                new SqlParameter("@iDonViId", string.IsNullOrEmpty(request.DonViId) ? Guid.Empty : request.DonViId),
                new SqlParameter("@Level", request.Level),
                new SqlParameter("@iPageIndex", pageIndex),
                new SqlParameter("@iRowsPerPage", rowPerPage),
                iTotalRow
            };

            var result = _unitOfWork.GetRepository<MODELNhatKy>()
                .ExcuteStoredProcedure(isTruyCap ? "sp_NhatKyTruyCap_GetListPaging" : "sp_NhatKyThaoTac_GetListPaging", parameters).ToList();
            tongDong = iTotalRow.Value == null || iTotalRow.Value == DBNull.Value ? 0 : Convert.ToInt32(iTotalRow.Value);
            return result;
        }

        //Toàn bộ dòng theo bộ lọc, không tính nút đang chọn trên cây
        private DuLieuNhatKy LayDuLieuNhatKy(GetListNhatKyRequest request, bool isTruyCap)
        {
            var khoa = string.Join("|", "::NHATKY", _contextAccessor.HttpContext?.User?.Identity?.Name, isTruyCap,   // 16/12/2026: + người xem — dữ liệu lọc theo đơn vị của từng người
                 request.TuNgay?.Ticks, request.DenNgay?.Ticks, request.DonViId, request.Level, request.TextSearch);
            if (request.LamMoi) MemoryCache.Default.Remove(khoa);

            //Lazy: hai yêu cầu cùng lúc (bảng + thống kê) chỉ đọc một lần
            var moi = new Lazy<DuLieuNhatKy>(() => DocTatCaNhatKy(request, isTruyCap));
            var duLieu = MemoryCache.Default.AddOrGetExisting(khoa, moi, DateTimeOffset.Now.AddSeconds(_nhatKySoGiayNhoTam)) as Lazy<DuLieuNhatKy> ?? moi;
            try
            {
                return duLieu.Value;
            }
            catch
            {
                MemoryCache.Default.Remove(khoa);
                throw;
            }
        }

        private DuLieuNhatKy DocTatCaNhatKy(GetListNhatKyRequest request, bool isTruyCap)
        {
            var duLieu = new DuLieuNhatKy();
            var daCo = new HashSet<long>();
            for (var trang = 0; ; trang++)
            {
                var dong = DocNhatKy(request, isTruyCap, trang, _nhatKySoDongMoiLan, out var tongDong);
                duLieu.TongDong = tongDong;

                var soTruoc = duLieu.DanhSach.Count;
                foreach (var item in dong)
                {
                    //Nhật ký ghi thêm trong lúc đọc có thể đẩy dòng cũ sang trang sau
                    if (item.Id > 0 && !daCo.Add(item.Id)) continue;
                    item.Exception = null;
                    item.Thread = "";
                    duLieu.DanhSach.Add(item);
                }

                var soThem = duLieu.DanhSach.Count - soTruoc;
                if (soThem == 0 || dong.Count < _nhatKySoDongMoiLan || duLieu.DanhSach.Count >= tongDong) break;
                if (duLieu.DanhSach.Count >= _nhatKySoDongToiDa)
                {
                    duLieu.BiGioiHan = true;
                    break;
                }
            }

            GanNguoiDungNhatKy(duLieu.DanhSach, LayTaiKhoanNhatKy(), LayTenChucNang());
            return duLieu;
        }

        //Tài khoản theo username (khớp chính xác, không phân biệt hoa thường), kèm đơn vị / phòng ban hiện tại
        private Dictionary<string, MODELNhatKyNut> LayTaiKhoanNhatKy()
        {
            var donVis = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_DONVI>().GetAll().ToList().ToDictionary(x => x.Id, x => x.TenGoi);
            var phongBans = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_PHONGBAN>().GetAll().ToList().ToDictionary(x => x.Id);
            var ketQua = new Dictionary<string, MODELNhatKyNut>(StringComparer.OrdinalIgnoreCase);

            //Trùng username: ưu tiên tài khoản chưa xoá, đang kích hoạt
            foreach (var tk in _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll().ToList().OrderBy(x => x.IsDeleted).ThenByDescending(x => x.IsActived))
            {
                var userName = (tk.UserName ?? "").Trim();
                if (userName == "" || ketQua.ContainsKey(userName)) continue;

                ENTITIES.DBContent.DM_PHONGBAN? phongBan = null;
                if (tk.PhongBanId.HasValue) phongBans.TryGetValue(tk.PhongBanId.Value, out phongBan);
                var donViId = tk.DonViId.HasValue && donVis.ContainsKey(tk.DonViId.Value) ? tk.DonViId : phongBan?.DonViId;
                var coDonVi = donViId.HasValue && donVis.ContainsKey(donViId.Value);

                ketQua[userName] = new MODELNhatKyNut
                {
                    KhoaDonVi = coDonVi ? donViId!.Value.ToString() : MODELNhatKyNut.CHUA_CO,
                    DonVi = coDonVi ? donVis[donViId!.Value] : "Chưa có đơn vị",
                    KhoaPhongBan = phongBan != null ? phongBan.Id.ToString() : MODELNhatKyNut.CHUA_CO,
                    PhongBan = phongBan != null ? phongBan.TenGoi : "Chưa có phòng ban",
                    KhoaNguoiDung = userName,
                    UserName = userName,
                    HoTen = (tk.HoLot + " " + tk.Ten).Trim(),
                    TrangThai = tk.IsDeleted ? "Đã xoá" : tk.IsActived ? "" : "Đã khoá"
                };
            }

            return ketQua;
        }

        private Dictionary<string, string> LayTenChucNang()
        {
            var ketQua = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
            foreach (var menu in _unitOfWork.GetRepository<ENTITIES.DBContent.SYS_MENU>().GetAll().ToList())
            {
                if (!string.IsNullOrWhiteSpace(menu.ControllerName) && !string.IsNullOrWhiteSpace(menu.TenGoi))
                    ketQua[menu.ControllerName.Trim()] = menu.TenGoi.Trim();
            }
            return ketQua;
        }

        private static void GanNguoiDungNhatKy(List<MODELNhatKy> danhSach, Dictionary<string, MODELNhatKyNut> taiKhoans, Dictionary<string, string> tenChucNang)
        {
            foreach (var item in danhSach)
            {
                var userName = LayUserNameNhatKy(item, taiKhoans);
                item.KhoaNguoiDung = userName == "" ? MODELNhatKyNut.KHONG_RO : userName;
                if (taiKhoans.TryGetValue(userName, out var tk))
                {
                    item.UserName = tk.UserName;
                    item.HoTen = tk.HoTen;
                    item.KhoaDonVi = tk.KhoaDonVi;
                    item.KhoaPhongBan = tk.KhoaPhongBan;
                    item.PhongBan = tk.PhongBan;
                    item.PhongBanId = Guid.TryParse(tk.KhoaPhongBan, out var phongBanId) ? phongBanId : null;
                    item.DonVi = tk.DonVi;
                }
                else
                {
                    item.UserName = userName;
                    item.HoTen = "";
                    item.KhoaDonVi = MODELNhatKyNut.KHONG_TAI_KHOAN;
                    item.KhoaPhongBan = "";
                    item.PhongBan = "";
                    item.DonVi = item.DonVi ?? "";
                }

                //"BE.Controllers.HETHONG.TaiKhoanController" -> tên menu nếu có, không thì "TaiKhoan"
                var lop = (item.Logger ?? "").Trim();
                lop = lop.Substring(lop.LastIndexOf('.') + 1);
                item.ChucNang = tenChucNang.TryGetValue(lop, out var ten) ? ten
                    : lop.EndsWith("Controller", StringComparison.OrdinalIgnoreCase) ? lop.Substring(0, lop.Length - "Controller".Length) : lop;
            }
        }

        //Nội dung ghi "<username> / <thao tác>" theo token của người gọi (hoặc username vừa nhập khi đăng nhập), còn cột
        //UserName lấy từ biến dùng chung của log4net (người đăng nhập gần nhất) nên chỉ dùng khi nội dung không có username.
        private static string LayUserNameNhatKy(MODELNhatKy item, Dictionary<string, MODELNhatKyNut> taiKhoans)
        {
            var noiDung = item.Message ?? "";
            var viTri = noiDung.IndexOf(" /", StringComparison.Ordinal);
            if (viTri > 0)
            {
                var trongNoiDung = noiDung.Substring(0, viTri).Trim();
                //Không phải tài khoản hiện có: chỉ nhận khi đúng dạng username (một từ), kể cả tài khoản đã bị xoá hẳn
                if (taiKhoans.ContainsKey(trongNoiDung) || (trongNoiDung != "" && trongNoiDung.Length <= 50 && !trongNoiDung.Any(char.IsWhiteSpace)))
                    return trongNoiDung;
            }
            return (item.UserName ?? "").Trim();
        }

        private static bool LaNhatKyLoi(MODELNhatKy item)
        {
            var level = (item.Level ?? "").Trim();
            return level.Equals("ERROR", StringComparison.OrdinalIgnoreCase) || level.Equals("FATAL", StringComparison.OrdinalIgnoreCase);
        }

        private static bool ThuocNutNhatKy(MODELNhatKy item, GetListNhatKyRequest request)
        {
            return (string.IsNullOrEmpty(request.KhoaDonVi) || string.Equals(item.KhoaDonVi, request.KhoaDonVi, StringComparison.OrdinalIgnoreCase))
                && (string.IsNullOrEmpty(request.KhoaPhongBan) || string.Equals(item.KhoaPhongBan, request.KhoaPhongBan, StringComparison.OrdinalIgnoreCase))
                && (string.IsNullOrEmpty(request.UserName) || string.Equals(item.KhoaNguoiDung, request.UserName, StringComparison.OrdinalIgnoreCase));
        }

        private static void GomNhatKyTheoNgay(MODELThongKeNhatKy data, List<MODELNhatKy> danhSach, DateTime tuNgay, DateTime denNgay)
        {
            var soNgay = (denNgay - tuNgay).Days + 1;
            data.KieuNhom = soNgay <= 62 ? "ngay" : soNgay <= 400 ? "tuan" : "thang";

            DateTime DauNhom(DateTime ngay)
            {
                if (data.KieuNhom == "ngay") return ngay.Date;
                if (data.KieuNhom == "tuan") return ngay.Date.AddDays(-(((int)ngay.DayOfWeek + 6) % 7));
                return new DateTime(ngay.Year, ngay.Month, 1);
            }

            var theoNhom = danhSach.GroupBy(x => DauNhom(x.Date)).ToDictionary(x => x.Key, x => x.ToList());
            for (var ngay = DauNhom(tuNgay); ngay <= denNgay; ngay = data.KieuNhom == "ngay" ? ngay.AddDays(1) : data.KieuNhom == "tuan" ? ngay.AddDays(7) : ngay.AddMonths(1))
            {
                theoNhom.TryGetValue(ngay, out var nhom);
                data.TheoNgay.Add(new MODELNhatKyTheoNgay
                {
                    Ngay = ngay,
                    Nhan = ngay.ToString(data.KieuNhom == "thang" ? "MM'/'yyyy" : "dd'/'MM"),
                    SoLuot = nhom?.Count ?? 0,
                    SoLoi = nhom?.Count(LaNhatKyLoi) ?? 0,
                    SoNguoi = nhom?.Select(x => x.KhoaNguoiDung!).Distinct(StringComparer.OrdinalIgnoreCase).Count() ?? 0
                });
            }
        }

        private static List<MODELNhatKyXepHang> XepHangNhatKy(IEnumerable<MODELNhatKy> danhSach, Func<MODELNhatKy, string> khoa, Func<MODELNhatKy, string> ten, Func<MODELNhatKy, string> ghiChu)
        {
            return danhSach.GroupBy(khoa, StringComparer.OrdinalIgnoreCase)
                .Select(x => new MODELNhatKyXepHang { Khoa = x.Key, Ten = ten(x.First()), GhiChu = ghiChu(x.First()), SoLuot = x.Count(), SoLoi = x.Count(LaNhatKyLoi) })
                .OrderByDescending(x => x.SoLuot).ThenBy(x => x.Ten)
                .Take(5).ToList();
        }
        #endregion

        //GET LIST TÀI KHOẢN MÀ NGƯỜI DÙNG QUẢN LÝ
        public BaseResponse<GetListPagingResponse> GetListPagingQuanLy(GetListPagingTaiKhoanRequest request)
        {
            BaseResponse<GetListPagingResponse> response = new BaseResponse<GetListPagingResponse>();
            try
            {
                SqlParameter iTotalRow = new SqlParameter()
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = System.Data.SqlDbType.BigInt,
                    Direction = System.Data.ParameterDirection.Output
                };

                string userId = _contextAccessor.HttpContext.User.Claims.FirstOrDefault(x => x.Type == "name").Value;
                var parameters = new[]
                {
                    new SqlParameter("@iUserId", userId),
                    new SqlParameter("@iDonViId", request.DonViId.HasValue ? request.DonViId : DBNull.Value),
                    new SqlParameter("@iPhongBanId", request.PhongBanId.HasValue ? request.PhongBanId : DBNull.Value),
                    new SqlParameter("@iTextSearch", request.TextSearch),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELTaiKhoan>().ExcuteStoredProcedure("sp_TAIKHOAN_GetListQuanLy", parameters).ToList();
                GetListPagingResponse resposeData = new GetListPagingResponse();
                resposeData.PageIndex = request.PageIndex;
                resposeData.Data = result;
                resposeData.TotalRow = Convert.ToInt32(iTotalRow.Value);
                response.Data = resposeData;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        #endregion

        #region GET ALL FOR COMBOBOX
        /// <summary>
        /// get-all-combobox -- GetList_Combobox
        /// </summary>
        /// <param name="request"></param>
        /// <returns></returns>
        public BaseResponse<List<MODELCombobox>> GetAllForCombobox(GetAllRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => x.IsActived && !x.IsDeleted).ToList();
            response.Data = data.Select(x => new MODELCombobox
            {
                Text = string.Concat(x.UserName, " - ", x.HoLot, " ", x.Ten),
                Value = x.Id.ToString(),
            }).OrderBy(x => x.Text).ToList();

            return response;
        }
        public BaseResponse<List<MODELCombobox>> GetAllForComboboxWithCaNhan(GetByIdRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == _contextAccessor.HttpContext.User.Identity.Name);

            List<MODELCombobox> ds = new List<MODELCombobox>();

            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => x.IsActived && !x.IsDeleted).ToList();
            if (_contextAccessor.HttpContext.User.Identity.Name == "ceo")
            {
                if (request.Id != Guid.Empty)
                {
                    ds = data.Where(m => m.PhongBanId == request.Id).Select(x => new MODELCombobox
                    {
                        Text = string.Concat(x.UserName, " - ", x.Ten),
                        Value = x.Id.ToString(),
                        IsSelected = x.UserName == me.UserName
                    }).OrderBy(x => x.Text).ToList();
                }
                else
                {
                    ds = data.Select(x => new MODELCombobox
                    {
                        Text = string.Concat(x.UserName, " - ", x.Ten),
                        Value = x.Id.ToString(),
                        IsSelected = x.UserName == me.UserName
                    }).OrderBy(x => x.Text).ToList();
                }
            }
            else
            {
                if (me != null)
                {
                    if (request.Id != Guid.Empty)
                    {
                        ds = data.Where(m => (m.NguoiQuanLyId == me.Id || m.UserName == me.UserName) && m.PhongBanId == request.Id).Select(x => new MODELCombobox
                        {
                            Text = string.Concat(x.UserName, " - ", x.Ten),
                            Value = x.Id.ToString(),
                            IsSelected = x.UserName == me.UserName
                        }).OrderBy(x => x.Text).ToList();
                    }
                    else
                    {
                        ds = data.Where(m => m.NguoiQuanLyId == me.Id || m.UserName == me.UserName).Select(x => new MODELCombobox
                        {
                            Text = string.Concat(x.UserName, " - ", x.Ten),
                            Value = x.Id.ToString(),
                            IsSelected = x.UserName == me.UserName
                        }).OrderBy(x => x.Text).ToList();
                    }
                }
            }

            response.Data = ds;

            return response;

        }
        public BaseResponse<List<MODELCombobox>> GetAllForComboboxCongViec(GetListQuanLyCongViecRequest request)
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
                    .ExcuteStoredProcedure("sp_DUAN_QUANLYCONGVIEC_GetListPaging_TaiKhoan", parameters)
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
        public BaseResponse<List<MODELCombobox>> GetComboBoxNguoiQuanLy(GetAllRequest request)
        {
            var response = new BaseResponse<List<MODELCombobox>>();
            var userName = _contextAccessor.HttpContext.User.Identity.Name;
            var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);
            if (me == null)
            {
                throw new Exception("Không tồn tại dữ liệu");
            }

            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
                .GetAll(x => x.IsActived && !x.IsDeleted && x.Id == me.NguoiQuanLyId)
                .ToList();
            if (data.Count == 0)
            {
                data = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
              .GetAll(x => x.IsActived && !x.IsDeleted && x.UserName == "ceo")
              .ToList();
                if (request != null && request.NguoiThucHienId != null)
                {
                    var nth = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
             .GetAll(x => x.IsActived && !x.IsDeleted && x.Id == request.NguoiThucHienId)
             .FirstOrDefault();
                    if (nth != null && nth.NguoiQuanLyId != null)
                    {
                        data = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
             .GetAll(x => x.IsActived && !x.IsDeleted && (x.UserName == "ceo" || x.Id == nth.NguoiQuanLyId))
             .ToList();
                    }

                }



                response.Data = data.OrderBy(x => x.UserName).Select(x => new MODELCombobox
                {
                    Text = (string.IsNullOrWhiteSpace(x.HoLot) ? "" : x.HoLot + " ") + x.Ten,
                    Value = x.Id.ToString(),
                }).OrderBy(x => x.Sort).ToList();
            }
            else
            {
                response.Data = data.OrderBy(x => x.UserName).Select(x => new MODELCombobox
                {
                    Text = x.UserName + " - " + (string.IsNullOrWhiteSpace(x.HoLot) ? "" : x.HoLot + " ") + x.Ten,
                    Value = x.Id.ToString(),
                }).OrderBy(x => x.Sort).ToList();

            }
            return response;
        }


        #region Sinh nhat
        public BaseResponse<List<BirthdayItemDto>> GetComboBoxSinhNhat()
        {
            var response = new BaseResponse<List<BirthdayItemDto>>();

            try
            {
                var parameters = new[]
 {
    new SqlParameter("@iToday", DateTime.Today)
};

                var items = _unitOfWork.GetRepository<BirthdayItemDto>()
                    .ExcuteStoredProcedure(
                        "sp_THONGTINNHANSU_GetComboBoxSinhNhat",
                        parameters)
                    .ToList();

                response.Data = items;
                response.Message = "OK";
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        //public BaseResponse<List<BirthdayItemDto>> GetComboBoxSinhNhat()
        //{
        //    var response = new BaseResponse<List<BirthdayItemDto>>();

        //    var today = DateOnly.FromDateTime(DateTime.Now);
        //    var currentMonth = today.Month;

        //    var data = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
        //        .GetAll(x => x.IsActived
        //                     && !x.IsDeleted
        //                     && x.NgaySinh.HasValue
        //                     && x.NgaySinh.Value.Month == currentMonth)
        //        .ToList();

        //    var items = data
        //        .Select(x =>
        //        {
        //            var bd = x.NgaySinh!.Value;

        //            var fullName =
        //                (string.IsNullOrWhiteSpace(x.HoLot) ? "" : x.HoLot.Trim() + " ")
        //                + (x.Ten ?? "").Trim();

        //            var birthText = bd.ToString("dd/MM");

        //            var isToday = (bd.Day == today.Day && bd.Month == today.Month);

        //            return new BirthdayItemDto
        //            {
        //                Text = $"{fullName} ({birthText})",
        //                Value = x.Id.ToString(),
        //                Parent = x.VaiTroId.ToString(),
        //                Sort = bd.Day,                // dùng để sort theo ngày
        //                IsSelected = isToday,
        //                GiaiDoanId = null,

        //                Avatar = x.AnhDaiDien,
        //                BirthText = birthText,
        //                BirthDate = bd,
        //                IsToday = isToday
        //            };
        //        })
        //        .OrderBy(x => x.BirthDate!.Value.Day)   // sắp xếp theo ngày trong tháng
        //        .ThenBy(x => x.Text)
        //        .ToList();

        //    response.Data = items;

        //    response.Message = "OK";

        //    return response;
        //}

        //public BaseResponse<List<MODELCombobox>> GetComboBoxSinhNhat()
        //{
        //    var response = new BaseResponse<List<MODELCombobox>>();

        //    var now = DateTime.Now;
        //    var currentMonth = now.Month;

        //    // Tính các tháng cần kiểm tra: tháng hiện tại + 1 + 2 (tối đa 12)
        //    var monthsToCheck = new List<int>
        //    {
        //        currentMonth,
        //        (currentMonth % 12) + 1,
        //        ((currentMonth + 1) % 12) + 1
        //    };

        //    var data = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
        //        .GetAll(x => x.IsActived && !x.IsDeleted && x.NgaySinh.HasValue &&
        //                     monthsToCheck.Contains(x.NgaySinh.Value.Month))
        //        .ToList();

        //    response.Data = data.OrderBy(x => x.NgaySinh)
        //        .Select(x => new MODELCombobox
        //        {
        //            Text = (string.IsNullOrWhiteSpace(x.HoLot) ? "" : x.HoLot + " ") + x.Ten + "(" + x.NgaySinh?.Day.ToString() + "/" + x.NgaySinh?.Month.ToString() + ")",
        //            Value = x.Id.ToString(),
        //            Parent = x.VaiTroId.ToString(), // dùng tạm nếu cần truyền vai trò
        //            Sort = x.NgaySinh?.Day,
        //            IsSelected = (x.NgaySinh?.Day == now.Day && x.NgaySinh?.Month == now.Month),
        //            GiaiDoanId = null,
        //            // Nếu cần thêm:
        //            // Avatar = x.AnhDaiDien,
        //            // BirthDate = x.NgaySinh?.ToString("dd/MM")
        //        }).ToList();

        //    return response;
        //}
        #endregion

        public BaseResponse<List<MODELCombobox>> GetComboBoxNguoiThucHien(GetAllRequest request)
        {
            var response = new BaseResponse<List<MODELCombobox>>();
            var userName = _contextAccessor.HttpContext.User.Identity.Name;
            var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);
            if (me == null)
            {
                throw new Exception("Không tồn tại dữ liệu");
            }

            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
                .GetAll(x => x.IsActived && !x.IsDeleted && (x.NguoiQuanLyId == me.Id || x.Id == me.Id || me.UserName == "ceo"))
                .ToList();
            response.Data = data.OrderBy(x => x.UserName).Select(x => new MODELCombobox
            {
                Text = x.UserName + " - " + (string.IsNullOrWhiteSpace(x.HoLot) ? "" : x.HoLot + " ") + x.Ten,
                Value = x.Id.ToString(),
            }).OrderBy(x => x.Sort).ToList();

            return response;
        }
        public BaseResponse<List<MODELCombobox>> GetComBoBoxHoTen(GetAllRequest request)
        {
            var response = new BaseResponse<List<MODELCombobox>>();
            var taikhoan = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => x.IsDeleted == false && x.IsActived).ToList();
            response.Data = taikhoan.OrderBy(x => x.Ten).Select(x => new MODELCombobox
            {
                Text = x.HoLot + " " + x.Ten,
                Value = x.Id.ToString(),
            }).OrderBy(x => x.Sort).ToList();
            return response;
        }
        public BaseResponse<List<MODELCombobox>> GetAllForComboboxDonVi(GetListPagingTaiKhoanRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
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
                    new SqlParameter("@iPhongBanId", request.PhongBanId.HasValue ? request.PhongBanId : DBNull.Value),
                    new SqlParameter("@iTextSearch", request.TextSearch),
                      new SqlParameter("@iTrangThai", request.TrangThai)

                };

                var result = _unitOfWork.GetRepository<MODELCombobox>().ExcuteStoredProcedure("sp_TaiKhoan_GetListPaging_DonVi", parameters).ToList();
                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }



            return response;
        }
        public BaseResponse<List<MODELCombobox>> GetAllForComboboxTrangThai(GetListPagingTaiKhoanRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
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
                    new SqlParameter("@iPhongBanId", request.PhongBanId.HasValue ? request.PhongBanId : DBNull.Value),
                    new SqlParameter("@iTextSearch", request.TextSearch),


                };

                var result = _unitOfWork.GetRepository<MODELCombobox>().ExcuteStoredProcedure("sp_TaiKhoan_GetListPaging_TrangThai", parameters).ToList();
                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }
        public BaseResponse<List<MODELCombobox>> GetAllByPhongBanId(GetByIdRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            var data = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>()
                .GetAll(x => x.IsActived && !x.IsDeleted && (request.Id == Guid.Empty || x.PhongBanId == request.Id))
                .ToList();

            response.Data = data
            .OrderBy(x => x.UserName)
            .Select(x => new MODELCombobox
            {
                Text = x.UserName + " - " + string.Concat(x.HoLot, ' ', x.Ten),
                Value = x.Id.ToString(),
            })
            //.OrderBy(x => x.Text)
            .ToList();

            return response;
        }
        public BaseResponse<List<MODELCombobox>> GetAllForComboboxNguoiChuTri()
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            try
            {
                var result = _unitOfWork.GetRepository<MODELCombobox>()
                    .ExcuteStoredProcedure("sp_TaiKhoan_GetAllComboboxNguoiChuTri")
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

        #region PRIVATE METHOD
        private bool CheckPassword(ENTITIES.DBContent.SYS_SERCURITYCONFIG config, string pass, out string message)
        {
            message = "";
            var regexSpecialChar = new Regex("^.*(?=.*[@#$%^&+=(){}<>!~_*?]).*$");

            if (pass.Length < config.Password_MinLength)
            {
                message = string.Format("Mật khẩu tối thiểu {0} ký tự", config.Password_MinLength);
                return false;
            }
            if (config.Password_HasUpperChar && !pass.Any(char.IsUpper))
            {
                message = "Mật khẩu phải chứa ký tự in hoa";
                return false;
            }
            if (config.Password_HasNumberChar && !pass.Any(char.IsDigit))
            {
                message = "Mật khẩu phải chứa ký tự số";
                return false;
            }
            if (config.Password_HasSpecialChar && !regexSpecialChar.IsMatch(pass))
            {
                message = "Mật khẩu phải chứa ký tự đặc biệt";
                return false;
            }

            return true;
        }
        private MODELEmailConfig GetEmailConfig()
        {
            var response = new MODELEmailConfig();
            var data = _unitOfWork.GetRepository<SYS_CONFIG>().GetAll().First();
            if (data != null)
            {
                response = _mapper.Map<MODELEmailConfig>(data);
            }
            else
            {
                throw new Exception("Không tìm thấy dữ liệu");
            }
            return response;
        }
        private string UploadAvata(string folderUpload, string oldImage)
        {
            string path = oldImage;
            if (!MODELS.COMMON.DuongTepAnToan.LaThuMucTam(folderUpload)) return oldImage;   // 12/12/2026: tên thư mục từ người gửi — chỉ GUID (trước đây chuyển được tệp bất kỳ của máy chủ vào thư mục công khai)
            string folderUploadPath = MODELS.COMMON.DuongTepAnToan.ThuMucTam(_webHostEnvironment.WebRootPath, folderUpload);
            if (Directory.Exists(folderUploadPath))
            {
                string[] arrFiles = Directory.GetFiles(folderUploadPath);
                if (arrFiles.Count() > 0) //có đính kèm
                {
                    FileInfo info = new FileInfo(arrFiles[0]);
                    string fileName = Guid.NewGuid().ToString() + info.Extension;
                    string avataPath = Path.Combine(_webHostEnvironment.WebRootPath, "Files\\ANHDAIDIEN");
                    //Kiểm tra nếu thư mục chưa tồn tại thì tạo mới.
                    if (!Directory.Exists(avataPath))
                    {
                        Directory.CreateDirectory(avataPath);
                    }

                    //Xóa ảnh cũ nếu tồn tại
                    if (File.Exists(avataPath + "\\" + oldImage))
                    {
                        File.Delete(avataPath + "\\" + oldImage);
                    }

                    //Copy ảnh mới
                    File.Move(arrFiles[0], avataPath + "\\" + fileName, true);
                    path = "Files\\ANHDAIDIEN\\" + fileName;
                }
            }

            return path;
        }
        private string UploadChuKy(string folderUpload, string oldImage)
        {
            string path = oldImage;
            if (!MODELS.COMMON.DuongTepAnToan.LaThuMucTam(folderUpload)) return oldImage;   // 12/12/2026: tên thư mục từ người gửi — chỉ GUID (trước đây chuyển được tệp bất kỳ của máy chủ vào thư mục công khai)
            string folderUploadPath = MODELS.COMMON.DuongTepAnToan.ThuMucTam(_webHostEnvironment.WebRootPath, folderUpload);
            if (Directory.Exists(folderUploadPath))
            {
                string[] arrFiles = Directory.GetFiles(folderUploadPath);
                if (arrFiles.Count() > 0) //có đính kèm
                {
                    FileInfo info = new FileInfo(arrFiles[0]);
                    string fileName = Guid.NewGuid().ToString() + info.Extension;
                    string avataPath = Path.Combine(_webHostEnvironment.WebRootPath, "Files\\UploadChuKy");
                    //Kiểm tra nếu thư mục chưa tồn tại thì tạo mới.
                    if (!Directory.Exists(avataPath))
                    {
                        Directory.CreateDirectory(avataPath);
                    }

                    //Xóa ảnh cũ nếu tồn tại
                    if (File.Exists(avataPath + "\\" + oldImage))
                    {
                        File.Delete(avataPath + "\\" + oldImage);
                    }

                    //Copy ảnh mới
                    File.Move(arrFiles[0], avataPath + "\\" + fileName, true);
                    path = "Files\\UploadChuKy\\" + fileName;
                }
            }

            return path;
        }
        #endregion

        public BaseResponse<MODELCombobox> GetPhongBanId(GetByIdRequest request)
        {
            var response = new BaseResponse<MODELCombobox>();
            try
            {
                var result = new MODELCombobox();
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.Id == request.Id && x.IsDeleted == false);
                if (data != null && data.PhongBanId != Guid.Empty)
                {
                    var pbdata = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_PHONGBAN>().Find(x => x.Id == data.PhongBanId && x.IsDeleted == false);
                    result = new MODELCombobox()
                    {
                        Text = pbdata.TenGoi,
                        Value = pbdata.Id.ToString(),
                    };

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


        public BaseResponse<List<MODELCombobox>> GetList_Combobox_FromDate(GetListQuanLyCongViecRequest request)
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
                new SqlParameter("@iDenNgay",
                    request.DenNgay.HasValue ? request.DenNgay : DBNull.Value),


            };

                var result = _unitOfWork.GetRepository<MODELCombobox>().ExcuteStoredProcedure("sp_TaiKhoan_GetListPaging_FromDate", parameters).ToList();
                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }
        public BaseResponse<List<MODELCombobox>> GetListTaiKhoanFromDateCV(GetListQuanLyCongViecRequest request)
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
                new SqlParameter("@iDenNgay",
                    request.DenNgay.HasValue ? request.DenNgay : DBNull.Value),
                 new SqlParameter("@iPhongBanId",
                    request.PhongBanId.HasValue ? request.PhongBanId.Value : DBNull.Value),


            };

                var result = _unitOfWork.GetRepository<MODELCombobox>().ExcuteStoredProcedure("sp_TaiKhoan_PhongBan_GetListPaging_FromDate", parameters).ToList();
                response.Data = result;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }
        #region GetAllForComboboxChuDauTu
        public BaseResponse<List<MODELCombobox>> GetAllForComboboxChuDauTu()
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            try
            {
                var result = _unitOfWork.GetRepository<MODELCombobox>()
                    .ExcuteStoredProcedure("sp_ChuDauTu_GetAll")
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

        #region
        public BaseResponse<MODELTaiKhoan> GetInfoUser(GetByUserNameRequest request)
        {
            var response = new BaseResponse<MODELTaiKhoan>();


            try
            {
                var user = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == request.UserName);
                if (user == null)
                    throw new Exception(MODELS.COMMON.CommonMessage.KHONGTIMTHAYDULIEU);



                var parameters = new[]
                {


                new SqlParameter("@Id",user.Id),

            };



                var result = _unitOfWork
                    .GetRepository<MODELTaiKhoan>()
                    .ExcuteStoredProcedure("sp_TAIKHOAN_GetById_BasicInfo", parameters)
                    .FirstOrDefault();


                response.Data = result;

            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;



            try
            {
                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == request.UserName);
                if (data == null)
                    throw new Exception(MODELS.COMMON.CommonMessage.KHONGTIMTHAYDULIEU);
                else
                {
                    var dataMap = _mapper.Map<MODELTaiKhoan>(data);

                    dataMap.AnhDaiDien = string.IsNullOrWhiteSpace(data.AnhDaiDien)
                      ? "Files/no-image.png"
                      : (data.AnhDaiDien.StartsWith("/") ? data.AnhDaiDien : "/" + data.AnhDaiDien.TrimStart('~', '/'));

                    response.Data = dataMap;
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

        #region GetListTaiKhoan
        public BaseResponse<List<MODELCombobox>> GetListTaiKhoan(GetListQuanLyCongViecRequest request)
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

                 new SqlParameter("@iPhongBanId",
                    request.PhongBanId.HasValue ? request.PhongBanId.Value : DBNull.Value)


            };

                var result = _unitOfWork.GetRepository<MODELCombobox>().ExcuteStoredProcedure("sp_TaiKhoan_GetList", parameters).ToList();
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

        #region
        public BaseResponse<bool> IsTruongPhong()
        {
            var response = new BaseResponse<bool>();
            response.Data = false;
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
                if (userName == "ceo")
                {
                    response.Message = "OK";
                    response.Data = true;
                }
                else
                {
                    var data = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => x.NguoiQuanLyId == currentUser.Id && !x.IsDeleted);
                    if (data.ToList().Count > 0)
                    {
                        response.Message = "OK";
                        response.Data = true;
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


        #region get danh sach from du an

        public BaseResponse<List<MODELCombobox>> GetTaiKhoanNguoiThucHienFromDuAn(GetByIdRequest request)
        {
            var response = new BaseResponse<List<MODELCombobox>>();

            try
            {
                var username = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "";

                object duAnValue = (request?.Id == null || request.Id == Guid.Empty)
                    ? DBNull.Value
                    : request.Id;

                var parameters = new[]
                {
            new SqlParameter("@iDuAnId", duAnValue),
            new SqlParameter("@iUserName", string.IsNullOrWhiteSpace(username) ? (object)DBNull.Value : username)
        };

                var result = _unitOfWork
                    .GetRepository<MODELCombobox>()
                    .ExcuteStoredProcedure("dbo.sp_GetTaiKhoanNguoiThucHienFromDuAn", parameters)
                    ?.ToList() ?? new List<MODELCombobox>();

                response.Data = result;
                response.Error = false;
                response.Message = "Thành công";
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
                response.Data = new List<MODELCombobox>();
            }

            return response;
        }
        public BaseResponse<List<MODELCombobox>> GetTaiKhoanAssignToFromDuAn(GetByIdRequest request)
        {
            var response = new BaseResponse<List<MODELCombobox>>();

            try
            {
                var username = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "";

                object duAnValue = (request?.Id == null || request.Id == Guid.Empty)
                    ? DBNull.Value
                    : request.Id;

                var parameters = new[]
                {
            new SqlParameter("@iDuAnId", duAnValue),
            new SqlParameter("@iUserName", string.IsNullOrWhiteSpace(username) ? (object)DBNull.Value : username)
        };

                var result = _unitOfWork
                    .GetRepository<MODELCombobox>()
                    .ExcuteStoredProcedure("dbo.sp_GetTaiKhoanAssignToFromDuAn", parameters)
                    ?.ToList() ?? new List<MODELCombobox>();

                response.Data = result;
                response.Error = false;
                response.Message = "Thành công";
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
                response.Data = new List<MODELCombobox>();
            }

            return response;
        }
        public BaseResponse<List<MODELCombobox>> GetTaiKhoanNguoiKiemTraFromDuAn(GetByIdRequest request)
        {
            var response = new BaseResponse<List<MODELCombobox>>();

            try
            {
                var username = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "";

                object duAnValue = (request?.Id == null || request.Id == Guid.Empty)
                    ? DBNull.Value
                    : request.Id;

                var parameters = new[]
                {
            new SqlParameter("@iDuAnId", duAnValue),
            new SqlParameter("@iUserName", string.IsNullOrWhiteSpace(username) ? (object)DBNull.Value : username)
        };

                var result = _unitOfWork
                    .GetRepository<MODELCombobox>()
                    .ExcuteStoredProcedure("dbo.sp_GetTaiKhoanNguoiKiemTraFromDuAn", parameters)
                    ?.ToList() ?? new List<MODELCombobox>();

                response.Data = result;
                response.Error = false;
                response.Message = "Thành công";
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
                response.Data = new List<MODELCombobox>();
            }

            return response;
        }
        #endregion


        #region Get TaiKhoan TaoMoi
        public BaseResponse<List<MODELCombobox>> GetTaiKhoanNguoiThucHienTaoMoiFromDuAn(GetByIdRequest request)
        {
            var response = new BaseResponse<List<MODELCombobox>>();

            try
            {
                var username = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "";

                object duAnValue = (request?.Id == null || request.Id == Guid.Empty)
                                 ? DBNull.Value
                                 : request.Id;

                var parameters = new[]
                {
                      new SqlParameter("@iDuAnId", duAnValue),
            new SqlParameter("@iUserName", string.IsNullOrWhiteSpace(username) ? (object)DBNull.Value : username)
        };
                var result = _unitOfWork
                    .GetRepository<MODELCombobox>()
                    .ExcuteStoredProcedure("dbo.sp_GetTaiKhoanNguoiThucHienTaoMoi", parameters)
                    ?.ToList() ?? new List<MODELCombobox>();

                response.Data = result;
                response.Error = false;
                response.Message = "Thành công";
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
                response.Data = new List<MODELCombobox>();
            }

            return response;
        }
        public BaseResponse<List<MODELCombobox>> GetTaiKhoanNguoiKiemTraTaoMoiFromDuAn(GetByIdRequest request)
        {
            var response = new BaseResponse<List<MODELCombobox>>();

            try
            {
                var username = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "";

                object duAnValue = (request?.Id == null || request.Id == Guid.Empty)
                  ? DBNull.Value
                  : request.Id;

                var parameters = new[]
                {
                      new SqlParameter("@iDuAnId", duAnValue),
            new SqlParameter("@iUserName", string.IsNullOrWhiteSpace(username) ? (object)DBNull.Value : username)
        };

                var result = _unitOfWork
                    .GetRepository<MODELCombobox>()
                    .ExcuteStoredProcedure("dbo.sp_GetTaiKhoanNguoiKiemTraTaoMoi", parameters)
                    ?.ToList() ?? new List<MODELCombobox>();

                response.Data = result;
                response.Error = false;
                response.Message = "Thành công";
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
                response.Data = new List<MODELCombobox>();
            }

            return response;
        }
        #endregion



        #region Uy quyen quan ly

        public BaseResponse<bool> CapNhatUyQuyenQuanLy(PostQuanLyRequest request)
        {

            var response = new BaseResponse<bool>();
            response.Data = false;
            try
            {
                var taikhoan = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.Id == request.Id);

                if (taikhoan != null && request.NguoiQuanLyId != null)
                {

                    TAIKHOAN_NGUOIQUANLY add = new TAIKHOAN_NGUOIQUANLY()
                    {
                        Id = Guid.NewGuid(),
                        TaiKhoanId = taikhoan.Id,
                        NguoiQuanLyId = request.NguoiQuanLyId.Value,

                    };
                    _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN_NGUOIQUANLY>().Add(add);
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

        public BaseResponse<bool> DeleteUyQuyenQuanLy(PostQuanLyRequest request)
        {

            var response = new BaseResponse<bool>();
            response.Data = false;
            try
            {
                if (request.Id != null && request.NguoiQuanLyId != null)
                {
                    var taikhoan = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN_NGUOIQUANLY>().GetAll(x => x.TaiKhoanId == request.Id
                    && x.NguoiQuanLyId == request.NguoiQuanLyId);

                    if (taikhoan.ToList().Count > 0)
                    {

                        _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN_NGUOIQUANLY>().DeleteRange(taikhoan);
                        _unitOfWork.Commit();
                        response.Data = true;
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

        public BaseResponse<List<MODELCombobox>> GetListComboboxInsertUQ(GetByIdRequest request)
        {
            var response = new BaseResponse<List<MODELCombobox>>();

            try
            {
                var username = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "";

                object duAnValue = (request?.Id == null || request.Id == Guid.Empty)
                                 ? DBNull.Value
                                 : request.Id;

                var parameters = new[]
                {
                      new SqlParameter("@iTaiKhoanId", duAnValue)
        };
                var result = _unitOfWork
                    .GetRepository<MODELCombobox>()
                    .ExcuteStoredProcedure("dbo.sp_GetTaiKhoanNguoiQuanLyInsertNew", parameters)
                    ?.ToList() ?? new List<MODELCombobox>();

                response.Data = result;
                response.Error = false;
                response.Message = "Thành công";
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
                response.Data = new List<MODELCombobox>();
            }

            return response;
        }

        public BaseResponse<GetListPagingResponse> DanhSachTaiKhoanUyQuyenQuanLy(GetListPagingTaiKhoanRequest request)
        {
            BaseResponse<GetListPagingResponse> response = new BaseResponse<GetListPagingResponse>();

            try
            {
                SqlParameter iTotalRow = new SqlParameter()
                {
                    ParameterName = "@oTotalRow",
                    SqlDbType = System.Data.SqlDbType.BigInt,
                    Direction = System.Data.ParameterDirection.Output
                };
                var username = _contextAccessor?.HttpContext?.User?.Identity?.Name ?? "";

                object tkValue = (request?.Id == null || request.Id == Guid.Empty)
                  ? DBNull.Value
                  : request.Id;


                var parameters = new[]
                {
                    new SqlParameter("@iTaiKhoanId", request.Id.HasValue ? request.Id : DBNull.Value),
                    new SqlParameter("@iPageIndex", request.PageIndex),
                    new SqlParameter("@iRowsPerPage", request.RowPerPage),
                    iTotalRow
                };

                var result = _unitOfWork.GetRepository<MODELTaiKhoan>().ExcuteStoredProcedure("sp_GetTaiKhoanNguoiUyQuyenQuanLy", parameters).ToList();
                GetListPagingResponse resposeData = new GetListPagingResponse();
                resposeData.PageIndex = request.PageIndex;
                resposeData.Data = result;
                resposeData.TotalRow = Convert.ToInt32(iTotalRow.Value);
                response.Data = resposeData;
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }

            return response;
        }
        #endregion


        #region GetTaiKhoanNguoiKiemTraFromChiTietCongViec
        public BaseResponse<List<MODELCombobox>> GetTaiKhoanNguoiKiemTraFromChiTietCongViec(GetByIdRequest request)
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();

            try
            {

                var data = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC_CHITIET>().Find(x => x.Id == request.Id);
                if (data != null && data.CongViecId != Guid.Empty)
                {
                    var cv = _unitOfWork.GetRepository<ENTITIES.DBContent.DUAN_QUANLYCONGVIEC>().Find(x => x.Id == data.CongViecId);

                    response = GetTaiKhoanNguoiThucHienTaoMoiFromDuAn(new GetByIdRequest { Id = cv.DuAnId });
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
        #region GetLanhDaoByUserName
        public BaseResponse<ModelQuanLy> GetLanhDaoByUserName()
        {

            BaseResponse<ModelQuanLy> response = new BaseResponse<ModelQuanLy>();
            response.Data = new ModelQuanLy();
            try
            {

                var userName = _contextAccessor?.HttpContext?.User?.Identity?.Name;
                var me = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().Find(x => x.UserName == userName);

                var parameters = new[]
               {
                new SqlParameter("@UserName", userName),


            };

                var result = _unitOfWork.GetRepository<ModelQuanLy>()
                  .ExcuteStoredProcedure("sp_GetLanhDaoByUserName", parameters)?.FirstOrDefault() ?? new ModelQuanLy();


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


        #region GetAllForCombobox Luong Khoan
        public BaseResponse<List<MODELCombobox>> GetAllForComboboxLuongKhoan()
        {
            BaseResponse<List<MODELCombobox>> response = new BaseResponse<List<MODELCombobox>>();
            try
            {
                var result = _unitOfWork.GetRepository<MODELCombobox>()
                    .ExcuteStoredProcedure("sp_THONGTINNHANSU_Khoan_GetCombobox")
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

        #region Đồng bộ sang Thông tin nhân sự
        private void SyncToThongTinNhanSu(string? oldMaNV, PostTaiKhoanRequest request, string? anhDaiDien)
        {
            if (string.IsNullOrWhiteSpace(oldMaNV) && string.IsNullOrWhiteSpace(request.MaNV))
                return;

            ENTITIES.DBContent.THONGTINNHANSU? nhanSu = null;

            if (!string.IsNullOrWhiteSpace(oldMaNV))
            {
                nhanSu = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU>()
                    .GetAll(x => !x.IsDeleted && x.MaNhanSu != null && x.MaNhanSu.ToLower() == oldMaNV.Trim().ToLower())
                    .FirstOrDefault();
            }

            if (nhanSu == null && !string.IsNullOrWhiteSpace(request.MaNV))
            {
                nhanSu = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU>()
                    .GetAll(x => !x.IsDeleted && x.MaNhanSu != null && x.MaNhanSu.ToLower() == request.MaNV.Trim().ToLower())
                    .FirstOrDefault();
            }

            if (nhanSu != null)
            {
                if (!string.IsNullOrWhiteSpace(request.MaNV))
                {
                    nhanSu.MaNhanSu = request.MaNV.Trim();
                }

                var fullName = string.Join(" ", new[] { request.HoLot, request.Ten }.Where(s => !string.IsNullOrWhiteSpace(s))).Trim();
                if (!string.IsNullOrWhiteSpace(fullName))
                {
                    nhanSu.HoTen = fullName;
                }

                if (request.NgaySinh.HasValue)
                {
                    nhanSu.NgaySinh = request.NgaySinh.Value;
                }

                if (request.GioiTinh.HasValue)
                {
                    nhanSu.GioiTinhId = request.GioiTinh.Value;
                }

                if (request.DonViId.HasValue && request.DonViId.Value != Guid.Empty)
                {
                    nhanSu.DonViId = request.DonViId;
                }

                if (request.PhongBanId.HasValue && request.PhongBanId.Value != Guid.Empty)
                {
                    nhanSu.PhongBanId = request.PhongBanId;
                }

                if (request.ChucVuId.HasValue && request.ChucVuId.Value != Guid.Empty)
                {
                    nhanSu.ChucVuId = request.ChucVuId;
                }

                if (!string.IsNullOrWhiteSpace(request.Email))
                {
                    nhanSu.Email = request.Email.Trim();
                }

                if (!string.IsNullOrWhiteSpace(request.SoDienThoai))
                {
                    nhanSu.SoDienThoai = request.SoDienThoai.Trim();
                }

                if (!string.IsNullOrWhiteSpace(anhDaiDien) && !anhDaiDien.Contains("no-image"))
                {
                    nhanSu.HinhAnh = anhDaiDien;
                }

                nhanSu.IsActived = request.IsActived;
                nhanSu.NguoiSua = _contextAccessor.HttpContext?.User?.Identity?.Name ?? "admin";
                nhanSu.NgaySua = DateTime.Now;

                _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU>().Update(nhanSu);
            }
        }
        #endregion


        #region NGUOI DUNG ONLINE
        // Dùng chung cho mọi request: TAIKHOANService là Transient nên không được để ở biến thường
        private static readonly NguoiDungOnlineStore _onlineStore = new NguoiDungOnlineStore();
        private const int _soPhutKhongThaoTac = 5;

        public BaseResponse<int> OnlineHeartbeat(Guid userId, DateTime? dangNhapLuc, HeartbeatRequest request)
        {
            _onlineStore.GhiNhan(userId, request.ClientId, request.IdleSeconds, dangNhapLuc, request.IpAddress, request.UserAgent);
            return new BaseResponse<int> { Data = _onlineStore.DemNguoiOnline() };
        }

        public BaseResponse<bool> OnlineRoiDi(Guid userId)
        {
            _onlineStore.Xoa(userId);
            return new BaseResponse<bool> { Data = true };
        }

        public BaseResponse<MODELThongKeOnline> GetThongKeOnline()
        {
            var response = new BaseResponse<MODELThongKeOnline>();
            try
            {
                var now = DateTime.Now;
                var phien = _onlineStore.LayDanhSach().GroupBy(x => x.UserId).ToDictionary(x => x.Key, x => x.ToList());

                var taiKhoans = _unitOfWork.GetRepository<ENTITIES.DBContent.TAIKHOAN>().GetAll(x => x.IsActived && !x.IsDeleted).ToList();
                var phongBans = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_PHONGBAN>().GetAll(x => !x.IsDeleted).ToList().ToDictionary(x => x.Id, x => x.TenGoi);
                var chucVus = _unitOfWork.GetRepository<ENTITIES.DBContent.DM_CHUCVU>().GetAll(x => !x.IsDeleted).ToList().ToDictionary(x => x.Id, x => x.TenChucVu);
                var vaiTros = _unitOfWork.GetRepository<ENTITIES.DBContent.VAITRO>().GetAll(x => !x.IsDeleted).ToList().ToDictionary(x => x.Id, x => x.TenGoi);

                string TenPhongBan(Guid? id) => id.HasValue && phongBans.TryGetValue(id.Value, out var ten) ? ten : "Chưa phân phòng ban";

                var data = new MODELThongKeOnline
                {
                    ThoiDiem = now,
                    TongTaiKhoan = taiKhoans.Count,
                    SoPhutKhongThaoTac = _soPhutKhongThaoTac
                };

                foreach (var taiKhoan in taiKhoans)
                {
                    if (!phien.TryGetValue(taiKhoan.Id, out var cuaToi)) continue;

                    var thaoTacCuoi = cuaToi.Max(x => x.ThaoTacCuoi);
                    var soGiay = Math.Max(0, (int)(now - thaoTacCuoi).TotalSeconds);
                    data.DanhSach.Add(new MODELNguoiDungOnline
                    {
                        Id = taiKhoan.Id,
                        UserName = taiKhoan.UserName,
                        HoTen = (taiKhoan.HoLot + " " + taiKhoan.Ten).Trim(),
                        PhongBan = TenPhongBan(taiKhoan.PhongBanId),
                        ChucVu = taiKhoan.ChucVuID.HasValue && chucVus.TryGetValue(taiKhoan.ChucVuID.Value, out var chucVu) ? chucVu : "",
                        VaiTro = vaiTros.TryGetValue(taiKhoan.VaiTroId, out var vaiTro) ? vaiTro : "",
                        DangNhapLuc = cuaToi.Min(x => x.DangNhapLuc),
                        ThaoTacCuoi = thaoTacCuoi,
                        SoGiayKhongThaoTac = soGiay,
                        IsDangThaoTac = soGiay < _soPhutKhongThaoTac * 60,
                        ThietBi = cuaToi.OrderByDescending(x => x.ThaoTacCuoi)
                            .Select(x => new MODELThietBiOnline { TenThietBi = x.ThietBi, IpAddress = x.IpAddress })
                            .ToList()
                    });
                }

                data.DanhSach = data.DanhSach.OrderBy(x => x.SoGiayKhongThaoTac).ThenBy(x => x.HoTen).ToList();
                data.SoOnline = data.DanhSach.Count;
                data.SoDangThaoTac = data.DanhSach.Count(x => x.IsDangThaoTac);
                data.SoKhongThaoTac = data.SoOnline - data.SoDangThaoTac;
                data.SoNgoaiTuyen = data.TongTaiKhoan - data.SoOnline;

                var onlineTheoPhong = data.DanhSach.GroupBy(x => x.PhongBan).ToDictionary(x => x.Key, x => x.Count());
                data.TheoPhongBan = taiKhoans.GroupBy(x => TenPhongBan(x.PhongBanId))
                    .Select(x => new MODELOnlineTheoPhongBan
                    {
                        PhongBan = x.Key,
                        TongTaiKhoan = x.Count(),
                        SoOnline = onlineTheoPhong.TryGetValue(x.Key, out var so) ? so : 0
                    })
                    .OrderByDescending(x => x.SoOnline).ThenBy(x => x.PhongBan)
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
        #endregion

        #region ĐA ĐƠN VỊ
        // Dữ liệu được lọc theo đơn vị ở tầng CSDL (Row-Level Security, DOCUMENTS/HeThong/da_don_vi.sql).
        // Các hàm dưới chỉ quản lý tài khoản ↔ đơn vị; SP tự kiểm tra phạm vi người gọi.
        public BaseResponse<List<MODELTaiKhoanDonVi>> GetDonViTaiKhoan(Guid taiKhoanId)
        {
            var response = new BaseResponse<List<MODELTaiKhoanDonVi>>();
            try
            {
                var parameters = new[] { new SqlParameter("@TaiKhoanId", taiKhoanId) };
                response.Data = _unitOfWork.GetRepository<MODELTaiKhoanDonVi>().ExcuteStoredProcedure("sp_TAIKHOAN_DONVI_GetList", parameters).ToList();
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<List<MODELTaiKhoanDonVi>> ChuyenDonVi(Guid taiKhoanId, Guid donViId)
        {
            var response = new BaseResponse<List<MODELTaiKhoanDonVi>>();
            try
            {
                var parameters = new[]
                {
                    new SqlParameter("@TaiKhoanId", taiKhoanId),
                    new SqlParameter("@DonViId", donViId),
                };
                response.Data = _unitOfWork.GetRepository<MODELTaiKhoanDonVi>().ExcuteStoredProcedure("sp_TAIKHOAN_DONVI_ChuyenDonVi", parameters).ToList();
                // Vai trò đổi theo đơn vị: đọc lại quyền ngay, không chờ hết một phút
                MemoryCache.Default.Remove(KhoaQuyen(taiKhoanId));
            }
            catch (Exception ex)
            {
                response.Error = true;
                response.Message = ex.Message;
            }
            return response;
        }

        public BaseResponse<List<MODELTaiKhoanDonVi>> LuuDonViTaiKhoan(PostTaiKhoanDonViRequest request, Guid nguoiGoiId)
        {
            var response = new BaseResponse<List<MODELTaiKhoanDonVi>>();
            try
            {
                var json = Newtonsoft.Json.JsonConvert.SerializeObject(request.DonVis ?? new List<PostTaiKhoanDonViItem>());
                var parameters = new[]
                {
                    new SqlParameter("@TaiKhoanId", request.TaiKhoanId),
                    new SqlParameter("@Json", json),
                    new SqlParameter("@NguoiGoiId", nguoiGoiId),
                    new SqlParameter("@NguoiSua", (object?)_contextAccessor.HttpContext?.User?.Identity?.Name ?? DBNull.Value),
                };
                response.Data = _unitOfWork.GetRepository<MODELTaiKhoanDonVi>().ExcuteStoredProcedure("sp_TAIKHOAN_DONVI_Save", parameters).ToList();
                MemoryCache.Default.Remove(KhoaQuyen(request.TaiKhoanId));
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
}
