using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.HETHONG.HETHONGTHONGBAO.Requests;
using REPONSITORY.HETHONG;
using REPONSITORY.HETHONG.THONGBAO;

namespace BE.Controllers.HETHONG
{
    [Route("api/[controller]")]
    [ApiController]
    public class ThongBaoController : BaseController<ThongBaoController>
    {
        private readonly ITHONGBAOService _service;
        private readonly INotificationHub _notificationHub;
        public ThongBaoController(ITHONGBAOService service, INotificationHub notificationHub)
        {
            _service = service;
            _notificationHub = notificationHub;
        }
        [HttpPost, Route("get-list-paging")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetListPaging(GetListPagingRequest request)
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
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi GetListPaging"), ex);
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
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GetByPost(GetByIdRequest request)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    throw new Exception(MODELS.COMMON.CommonFunc.GetModelStateAPI(ModelState));
                }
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
        public IActionResult Insert(PostThongBaoRequest request)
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
                    if (result.Data.UserId.Count > 0)
                    {
                        foreach (var item in result.Data.UserId)
                        {
                            _notificationHub.SendMessage(new MODELNotification
                            {
                                NguoiGui = result.Data.NguoiTao,
                                NguoiNhan = item,
                                Message = "Bạn có một thông báo mới"

                            });
                        }
                    }
                    //SysLog 
                    LogInfo(HttpContext.User.Identity.Name + " / Insert", new Exception(TomTat(result.Data)));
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
        public IActionResult Update(PostThongBaoRequest request)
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
                    LogInfo(HttpContext.User.Identity.Name + " / Update", new Exception(TomTat(result.Data)));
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
                    LogInfo(HttpContext.User.Identity.Name + " / DeleteList", new Exception(TomTat(result.Data)));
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


        [HttpGet, Route("get-so-luong-thong-bao")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetSoLuongThongBao()
        {
            try
            {

                var result = _service.SoLuongThongBaoNguoiDung();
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

        #region Cảnh báo công việc, nhắc việc: mọi tài khoản gọi được, dữ liệu theo đúng người đăng nhập
        private IActionResult Tra<T>(string ten, Func<MODELS.BaseResponse<T>> goi, Func<T, object?>? ra = null)
        {
            try
            {
                var result = goi();
                if (result.Error) throw new Exception(result.Message);
                return Ok(new ApiOkResponse(ra == null ? result.Data : ra(result.Data)));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity.Name, "Lỗi " + ten), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        // Nhớ kết quả vài chục giây theo người dùng; nhiều lệnh cùng lúc chờ chung một lần tính. Khóa có tên người dùng nên đăng nhập lại là xóa
        private static readonly System.Runtime.Caching.MemoryCache _nho = System.Runtime.Caching.MemoryCache.Default;
        private string KhoaNho(string ten) => User.Identity?.Name + "_" + ten;
        private MODELS.BaseResponse<T> Nho<T>(string ten, int giay, Func<MODELS.BaseResponse<T>> goi)
        {
            var khoa = KhoaNho(ten); var moi = new Lazy<MODELS.BaseResponse<T>>(goi);
            var lay = _nho.AddOrGetExisting(khoa, moi, DateTimeOffset.Now.AddSeconds(giay)) as Lazy<MODELS.BaseResponse<T>> ?? moi;
            try { var kq = lay.Value; if (kq.Error) _nho.Remove(khoa); return kq; } catch { _nho.Remove(khoa); throw; }
        }
        private MODELS.BaseResponse<MODELS.HETHONG.HETHONGTHONGBAO.Dtos.MODELCanhBaoViec> CanhBaoNho(Func<string, bool> xem) => Nho("NHOCANHBAO", 180, () => _service.CanhBaoViec(xem));
        private void BoNho() { _nho.Remove(KhoaNho("NHOCANXEM")); _nho.Remove(KhoaNho("NHOCANHBAO")); }

        // Kênh SignalR gửi tới mọi máy nên chỉ mang tên người cần tải lại, không mang nội dung
        private object? Bao(List<string> nguoi, string ketQua)
        {
            foreach (var x in nguoi.Distinct()) _ = _notificationHub.SendMessage(new MODELNotification { Action = "NHACVIEC", NguoiNhan = "", NguoiGui = "", Message = x });
            return ketQua;
        }

        private HashSet<string> QuyenXem() => Guid.TryParse(User.Claims.FirstOrDefault(c => c.Type == System.IdentityModel.Tokens.Jwt.JwtRegisteredClaimNames.Name)?.Value, out var userId) ? QuyenXem(userId) : new HashSet<string>();

        private HashSet<string> QuyenXem(Guid userId)
        {
            var quyen = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
            {
                var pq = HttpContext.RequestServices.GetRequiredService<REPONSITORY.HETHONG.TAIKHOAN.ITAIKHOANService>().GetPhanQuyen(new MODELS.HETHONG.TAIKHOAN.Requests.GetPhanQuyenRequest { UserId = userId });
                if (!pq.Error && pq.Data != null) quyen.UnionWith(pq.Data.Where(x => x.IsXem && x.ControllerName != null).Select(x => x.ControllerName));
            }
            return quyen;
        }

        [HttpPost, Route("canh-bao-viec")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult CanhBaoViec() => Tra("CanhBaoViec", () => CanhBaoNho(QuyenXem().Contains));

        // Ngày nghỉ lễ, ai đăng nhập cũng xem
        [HttpPost, Route("ngay-le")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult NgayLe() => Tra("NgayLe", () => _service.NgayLe());

        // Tổng kết công việc đầu, cuối ngày, tuần, tháng
        [HttpPost, Route("tong-ket-viec")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult TongKetViec(MODELS.HETHONG.HETHONGTHONGBAO.Dtos.TongKetViecRequest request) => Tra("TongKetViec", () => _service.TongKetViec(request, QuyenXem().Contains));

        // Nhắn tin nội bộ: chỉ thành viên cuộc trò chuyện đọc được
        [HttpPost, Route("chat")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult Chat(MODELS.HETHONG.HETHONGTHONGBAO.Dtos.ChatRequest request) => Tra("Chat", () => _service.Chat(request), x => { Bao(x.Bao, ""); x.Bao = new(); return x; });

        // Ghi chú cá nhân: chỉ của người đăng nhập
        [HttpPost, Route("ghi-chu")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GhiChu() => Tra("GhiChu", () => _service.GhiChu());

        [HttpPost, Route("luu-ghi-chu")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult LuuGhiChu(MODELS.HETHONG.HETHONGTHONGBAO.Dtos.MODELGhiChu request) => Tra("LuuGhiChu", () => _service.LuuGhiChu(request));

        [HttpPost, Route("xoa-ghi-chu")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult XoaGhiChu(MODELS.GetByIdRequest request) => Tra("XoaGhiChu", () => _service.XoaGhiChu(request.Id ?? Guid.Empty));

        // Nhắc lịch của ghi chú; chọn Gmail thì gửi lịch vào Gmail của chính người dùng
        [HttpPost, Route("hen-ghi-chu")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult HenGhiChu(MODELS.HETHONG.HETHONGTHONGBAO.Dtos.HenGhiChuRequest request) => Tra("HenGhiChu", () => _service.HenGhiChu(request), x => { var loi = new[] { GuiThu(x) }.Concat(x.Them.Select(GuiThu)).Where(y => y != null).Distinct().ToList(); x.GhiChu.ThongBaoThu = loi.Count > 0 ? loi[0] : null; return x.GhiChu; });

        [HttpPost, Route("thu-ghi-chu")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult ThuGhiChu(MODELS.GetByIdRequest request) => Tra("ThuGhiChu", () => _service.ThuGhiChu(request.Id ?? Guid.Empty), x => GuiThu(x) ?? "Đã gửi ghi chú vào Gmail của bạn");

        [HttpPost, Route("gmail-cua-toi")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GmailCuaToi() => Tra("GmailCuaToi", () => _service.GmailCuaToi());

        // Lịch làm việc gộp Google Lịch (đọc qua địa chỉ iCal riêng người dùng đã lưu)
        [HttpPost, Route("lich-lam-viec")]
        [AttributePermission(Action = ActionType.NONE)]
        public async Task<IActionResult> LichLamViec(MODELS.HETHONG.HETHONGTHONGBAO.Dtos.LichLamViecRequest request)
        {
            var kq = _service.LichLamViec(request.Tu, request.Den, QuyenXem().Contains);
            if (!kq.Error)
            {
                try
                {
                    var url = _service.LinkLich(); kq.Data.CoGoogle = url != null;
                    if (url != null) kq.Data.Muc.AddRange(_service.DocLichGoogle(await DocIcs(url), request.Tu, request.Den));
                }
                catch (Exception ex)
                {
                    LogError(HttpContext.User.Identity?.Name + " / Lỗi đọc Google Lịch", ex);
                    kq.Data.LoiGoogle = "Chưa đọc được Google Lịch, hãy kiểm tra lại địa chỉ iCal.";
                }
                // Lịch người khác chia sẻ; Google Lịch của họ chỉ lấy khi họ cho phép
                if (request.Nguoi is { Count: > 0 })
                {
                    var cs = _service.LichDuocChiaSe(request.Tu, request.Den, request.Nguoi, QuyenXem().Contains);
                    if (!cs.Error) foreach (var (nguoi, muc) in cs.Data)
                    {
                        kq.Data.Muc.AddRange(muc);
                        try { if (nguoi.Google && _service.LinkLich(nguoi.Id) is string u) kq.Data.Muc.AddRange(REPONSITORY.HETHONG.THONGBAO.THONGBAOService.CheLich(_service.DocLichGoogle(await DocIcs(u), request.Tu, request.Den), nguoi)); }
                        catch (Exception ex) { LogError(HttpContext.User.Identity?.Name + " / Lỗi đọc Google Lịch được chia sẻ", ex); }
                    }
                }
            }
            return Tra("LichLamViec", () => kq);
        }

        [HttpPost, Route("ket-noi-lich")]
        [AttributePermission(Action = ActionType.NONE)]
        public async Task<IActionResult> KetNoiLich(MODELS.HETHONG.HETHONGTHONGBAO.Dtos.LichLamViecRequest request)
        {
            var loi = "";
            if (!string.IsNullOrWhiteSpace(request.Url) && request.Url.Trim().StartsWith("https://calendar.google.com/calendar/ical/"))
                try { if (!(await DocIcs(request.Url.Trim())).Contains("BEGIN:VCALENDAR")) loi = "Địa chỉ này không phải lịch."; } catch (Exception) { loi = "Không mở được địa chỉ này, hãy chép lại từ Google Lịch."; }
            return Tra("KetNoiLich", () => loi != "" ? new MODELS.BaseResponse<string> { Error = true, Message = loi } : _service.KetNoiLich(request.Url));
        }

        [HttpPost, Route("chia-se-lich")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult ChiaSeLich() => Tra("ChiaSeLich", () => _service.ChiaSeLich());

        [HttpPost, Route("luu-chia-se-lich")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult LuuChiaSeLich(MODELS.HETHONG.HETHONGTHONGBAO.Dtos.ChiaSeLichRequest request) => Tra("LuuChiaSeLich", () => _service.LuuChiaSeLich(request));

        [HttpPost, Route("drive-cua-toi")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult DriveCuaToi() => Tra("DriveCuaToi", () => _service.DriveCuaToi());

        [HttpPost, Route("luu-drive")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult LuuDrive(MODELS.HETHONG.HETHONGTHONGBAO.Dtos.MODELDrive request) => Tra("LuuDrive", () => _service.LuuDrive(request));

        // Chỉ gọi calendar.google.com, không theo chuyển hướng, tối đa 5 MB; nhớ 10 phút
        private static readonly HttpClient _google = new(new HttpClientHandler { AllowAutoRedirect = false }) { Timeout = TimeSpan.FromSeconds(12), MaxResponseContentBufferSize = 5_000_000 };
        private static readonly System.Collections.Concurrent.ConcurrentDictionary<string, (DateTime Luc, string Ics)> _ics = new();
        private static async Task<string> DocIcs(string url)
        {
            if (!Uri.TryCreate(url, UriKind.Absolute, out var u) || u.Scheme != "https" || u.Host != "calendar.google.com" || !u.AbsolutePath.StartsWith("/calendar/ical/")) throw new Exception("Địa chỉ lịch không hợp lệ.");
            if (_ics.TryGetValue(url, out var c) && c.Luc > DateTime.Now.AddMinutes(-10)) return c.Ics;
            using var r = await _google.GetAsync(u); r.EnsureSuccessStatusCode(); var t = await r.Content.ReadAsStringAsync();
            if (_ics.Count > 500) _ics.Clear(); _ics[url] = (DateTime.Now, t); return t;
        }

        // Trả lời nhắn khi chưa gửi được; gửi được thì trống
        private string? GuiThu(MODELS.HETHONG.HETHONGTHONGBAO.Dtos.MODELThuGhiChu x)
        {
            if (string.IsNullOrEmpty(x.Den)) return null;
            try
            {
                var ch = HttpContext.RequestServices.GetRequiredService<REPONSITORY.HETHONG.EMAIL.IEMAILService>().GetEmailConfig();
                if (ch.Error || ch.Data == null || string.IsNullOrWhiteSpace(ch.Data.Email) || string.IsNullOrWhiteSpace(ch.Data.Host)) return "Chưa cấu hình máy chủ thư nên chưa gửi được sang Gmail.";
                MODELS.COMMON.CommonFunc.SendMailLich(ch.Data, x.TieuDe, "SmartBee", x.Den, x.Html, x.Lich ?? "", x.CachThuc);
                return null;
            }
            catch (Exception ex)
            {
                LogError(HttpContext.User.Identity?.Name + " / Lỗi gửi lịch ghi chú", ex);
                return "Chưa gửi được sang Gmail, hãy thử lại sau.";
            }
        }

        [HttpPost, Route("nhac-cua-toi")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult NhacCuaToi() => Tra("NhacCuaToi", () => _service.NhacCuaToi(QuyenXem().Contains));

        // Bảng tin gộp: số lượng thông báo + nhắc việc/tin nhắn trong một lời gọi (client gọi 1 lần thay nhiều lần)
        [HttpPost, Route("bang-tin")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult BangTin() => Tra("BangTin", () => _service.BangTin(QuyenXem().Contains));

        // Nút gửi tin nhắn ở công việc, dự án, chi phí, xét duyệt
        [HttpPost, Route("doi-tuong-nhan")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult DoiTuongNhan(MODELS.HETHONG.HETHONGTHONGBAO.Dtos.DoiTuongNhanRequest request) => Tra("DoiTuongNhan", () => _service.DoiTuongNhan(request.Loai, request.Id, QuyenXem().Contains));

        [HttpPost, Route("gui-tin-nhan")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GuiTinNhan(MODELS.HETHONG.HETHONGTHONGBAO.Dtos.GuiTinNhanRequest request) => Tra("GuiTinNhan", () => _service.GuiTinNhan(request, QuyenXem().Contains, id => QuyenXem(id).Contains), x => Bao(x, $"Đã gửi {x.Count} người"));

        [HttpPost, Route("can-xem")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult CanXem() => Tra("CanXem", () => Nho("NHOCANXEM", 45, () => { Func<string, bool> xem = QuyenXem().Contains; var cb = CanhBaoNho(xem); return _service.CanXem(xem, cb.Error ? null : cb.Data); }));

        [HttpPost, Route("truy-cap")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult TruyCap(MODELS.HETHONG.HETHONGTHONGBAO.Dtos.TruyCapRequest request) => Tra("TruyCap", () => _service.ThongKeTruyCap(request?.Ky, QuyenXem().Contains));

        [HttpPost, Route("nhac-lich-su")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult NhacLichSu() => Tra("NhacLichSu", () => _service.NhacLichSu(QuyenXem().Contains));

        // Nhắc nhân viên dưới quyền; người xem được dashboard tài chính giao được nguy cơ cho bất kỳ ai
        [HttpPost, Route("gui-nhac")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GuiNhac(MODELS.HETHONG.HETHONGTHONGBAO.Dtos.GuiNhacRequest request) => Tra("GuiNhac", () => { BoNho(); var quyen = QuyenXem(); return _service.GuiNhac(request, quyen.Contains("dashboardtaichinhcontroller"), quyen.Contains); }, x => Bao(x, $"Đã nhắc {x.Count} người"));

        [HttpPost, Route("xu-ly-nhac")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult XuLyNhac(MODELS.HETHONG.HETHONGTHONGBAO.Dtos.XuLyNhacRequest request) => Tra("XuLyNhac", () => { BoNho(); return _service.XuLyNhac(request, QuyenXem().Contains); }, x => Bao(x, "Đã ghi nhận"));

        // Nguy cơ của báo cáo thông minh thành lời nhắc, chỉ cho người xem được dashboard tài chính
        [HttpPost, Route("nhac-tai-chinh")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult NhacTaiChinh() => Tra("NhacTaiChinh", () =>
        {
            var quyen = QuyenXem();
            if (!quyen.Contains("dashboardtaichinhcontroller")) return new MODELS.BaseResponse<int>();
            var bc = HttpContext.RequestServices.GetRequiredService<REPONSITORY.TAICHINH.QUANLYCHI.IQUANLYCHIService>().BaoCaoThongMinh(quyen.Contains, true);
            return bc.Error ? new MODELS.BaseResponse<int> { Error = true, Message = bc.Message } : _service.NhacTaiChinh(bc.Data.NhanDinh);
        });
        #endregion
    }
}
