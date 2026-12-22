using FE.Constants;
using FE.Helpers;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Diagnostics;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.DANHMUC.DANGKYLICHCONGTAC_THANHPHAN.Dtos;
using MODELS.DANHMUC.DANGKYLICHCONGTAC_THANHPHAN.Requests;
using MODELS.DUAN.QUANLYCONGVIEC.Dtos;
using MODELS.DUAN.QUANLYCONGVIEC.Requests;
using MODELS.HETHONG;
using MODELS.HETHONG.TAIKHOAN.Dtos;
using MODELS.HETHONG.TAIKHOAN.Requests;
using MODELS.THONGKE.HOME.Dtos;
using MODELS.THONGKE.HOME.Requests;
using MODELS.THONGKE.QUANLICONGVIEC.Requests;
using MODELS.THONGKE.THONGKESOGIOCONG.Dtos;
using MODELS.THONGKE.THONGKESOGIOCONG.Requests;
using Newtonsoft.Json;
using System.Collections.Concurrent;
using System.Security.Cryptography;
using System.Text;
namespace FE.Controllers
{
    public partial class HomeController : BaseController<HomeController>
    {
        ICacheService _cacheService;
        private static readonly HttpClient _documentHttpClient = new HttpClient
        {
            Timeout = TimeSpan.FromMinutes(5)
        };
        private static readonly ConcurrentDictionary<string, SemaphoreSlim> _documentPreviewLocks = new();
        // Bộ xử lý riêng cho file đính kèm của Quản lý công việc.
        // Không dùng chung khóa/cache với StreamPdf hiện tại để tránh ảnh hưởng
        // các màn hình đang sử dụng trình đọc tài liệu cũ.
        private static readonly ConcurrentDictionary<string, SemaphoreSlim> _qlcvDocumentPreviewLocks = new();
        private readonly IHttpContextAccessor _contextAccessor;
        public HomeController(IHttpContextAccessor contextAccessor)
        {
            _cacheService = new InMemoryCache();
            _contextAccessor = contextAccessor;
        }
        public IActionResult Index2()
        {
            try
            {
                ReminderAdvancedDashboardVm data = new ReminderAdvancedDashboardVm();
                ResponseData response = this.PostAPI(
                    URL_API.QUANLYCONGVIEC_GetAdvancedDashboardAsync,
                    new GetAllRequest()
                );
                if (response == null || !response.Status || response.Data == null)
                {
                    return Json(new
                    {
                        success = false,
                        message = response?.Message ?? "Không lấy được dữ liệu.",
                        data = new ReminderAdvancedDashboardVm()
                    });
                }
                string cacheInfo = InfoHienHanh(_cacheService.Get<string>(User.Identity.Name + "_info"));   // 06/12: làm thay → người được làm thay
                var userId = Guid.Empty;
                if (!string.IsNullOrEmpty(cacheInfo))
                {
                    var taiKhoan = JsonConvert.DeserializeObject<MODELTaiKhoan>(cacheInfo);
                    userId = taiKhoan.Id;
                }
                ViewBag.UserId = userId;
                data = JsonConvert.DeserializeObject<ReminderAdvancedDashboardVm>(response.Data.ToString())
                       ?? new ReminderAdvancedDashboardVm();
                return View("~/Views/NghiepVu/XuLyCongViec/Index.cshtml", data);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }
        public IActionResult Index(Guid? Id)
        {

            try
            {
                var user = _contextAccessor.HttpContext.User.Identity.Name;
                // 12/12/2026 tối — chủ dự án: «Ban Giám đốc thì bỏ menu Trang chủ (Home/Index)» (áp cả ceo / admin) + trang «Tổng quan» bỏ tab không quan trọng.
                //   Ban Giám đốc = có Xem «Tổng quan Ban Giám đốc» (XemTongQuanBgd, như /Home/LaBanGiamDocApi) và có Xem «Tổng quan» (home_dieuhanhcontroller);
                //   mở trang chủ không tab / tab Home · Dự án của tôi · Công của tôi → chuyển /?tab=dieuhanh (logo, nút Home, link sâu cũ đều về Tổng quan).
                //   Người khác giữ nguyên mọi tab.
                bool bgdTq = XemTongQuanBgd() && GetPhanQuyen("home_dieuhanhcontroller")?.IsXem == true;
                if (bgdTq)
                {
                    var tab = (Request.Query["tab"].ToString() ?? "").Trim().ToLowerInvariant();
                    if (tab.Length == 0 || tab == "home" || tab == "dact" || tab == "congtoi")
                    {
                        var q = Request.Query.Where(x => !string.Equals(x.Key, "tab", StringComparison.OrdinalIgnoreCase) && !string.Equals(x.Key, "db", StringComparison.OrdinalIgnoreCase))
                            .Select(x => Uri.EscapeDataString(x.Key) + "=" + Uri.EscapeDataString(x.Value.ToString()));
                        return Redirect("/?" + string.Join("&", new[] { "tab=dieuhanh" }.Concat(q)));
                    }
                }
                ViewBag.BgdTongQuan = bgdTq;
                // Gọi cùng lúc, có sẵn từ lúc đăng nhập thì dùng luôn
                var goiBangTin = LayTruoc(URL_API.QUANLYCONGVIEC_GetAdvancedDashboardAsync, new GetAllRequest());
                var goiNguoi = LayTruoc(URL_API.TAIKHOAN_GETBYUSERNAME, new GetByUserNameRequest { UserName = user });
                // Quyền, menu nằm trong bộ nhớ đệm cho thanh trên và menu trái
                GetPhanQuyen();
                ViewBag.ChucNangChinh = ChucNangChinh();
                // Thông tin người dùng có từ lúc đăng nhập, không chờ hỏi lại
                var result = goiNguoi.IsCompletedSuccessfully && goiNguoi.Result.Status && goiNguoi.Result.Data != null ? JsonConvert.DeserializeObject<MODELTaiKhoan>(goiNguoi.Result.Data.ToString()) : null;
                if (result == null && _cacheService.Get<string>(GetUserName() + "_info") is string thongTin)
                {
                    result = JsonConvert.DeserializeObject<MODELTaiKhoan>(thongTin);
                    if (!string.IsNullOrWhiteSpace(result?.AnhDaiDien)) result.AnhDaiDien = "/" + result.AnhDaiDien.TrimStart('~', '/');
                }
                if (result == null)
                {
                    ResponseData responseUser = goiNguoi.GetAwaiter().GetResult();
                    result = responseUser.Status ? JsonConvert.DeserializeObject<MODELTaiKhoan>(responseUser.Data.ToString()) : new MODELTaiKhoan();
                }

                ViewBag.userme = result?.UserName;
                ViewBag.Hoten = result?.HoVaTen;
                ViewBag.PhongBan = result?.PhongBan;
                ViewBag.TenChucVu = result?.VaiTro;
                ViewBag.AnhDaiDien = result?.AnhDaiDien;
                ViewBag.UserId = result?.Id;
                ViewBag.PhongBanId = result?.PhongBanId;

                // Bảng nhắc việc tính lâu: xong rồi thì vẽ luôn, chưa xong thì mở trang trước, trang tự lấy sau (BangTin)
                ReminderAdvancedDashboardVm data = goiBangTin.IsCompleted ? DocBangTin(goiBangTin.GetAwaiter().GetResult()) : null;
                if (data == null)
                {
                    if (!goiBangTin.IsCompleted) GiuLai(URL_API.QUANLYCONGVIEC_GetAdvancedDashboardAsync, goiBangTin);
                    data = new ReminderAdvancedDashboardVm { IsLeader = CeoHoacCo("xulycongviec_goclanhdaocontroller") };   // 12/12/2026 P1-1
                    ViewBag.BangTinSau = true;
                }
                return View("~/Views/NghiepVu/XuLyCongViec/Index.cshtml", data);
                // return View(obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }
        private static ReminderAdvancedDashboardVm DocBangTin(ResponseData r) =>
            r == null || !r.Status || r.Data == null ? null : JsonConvert.DeserializeObject<ReminderAdvancedDashboardVm>(r.Data.ToString());

        /// <summary>Phần nhắc việc của trang chủ, lấy sau khi trang đã mở</summary>
        [HttpGet]
        public async Task<IActionResult> BangTin()
        {
            var r = await LayTruoc(URL_API.QUANLYCONGVIEC_GetAdvancedDashboardAsync, new GetAllRequest());
            var data = DocBangTin(r);
            if (data == null) return StatusCode(502);
            ViewBag.ChiPhan = true;
            return PartialView("~/Views/NghiepVu/XuLyCongViec/Index.cshtml", data);
        }

        /// <summary>Cây đơn vị, phòng ban cho các khối trang chủ: một lệnh thay cho mỗi khối tự hỏi từng đơn vị; giữ 10 phút</summary>
        [HttpGet]
        public async Task<IActionResult> CayDonVi()
        {
            var khoa = GetUserName() + "_caydonvi";
            var luu = _cacheService.Get<string>(khoa);
            if (luu != null) return Content(luu, "application/json");
            var r = await PostAPIAsync(URL_API.DONVI_GETALLFORCOMBOBOX, new GetAllRequest());
            if (!r.Status || r.Data == null) return StatusCode(502);
            var donVi = JsonConvert.DeserializeObject<List<MODELCombobox>>(r.Data.ToString()) ?? new();
            var goi = donVi.Select(x => Guid.TryParse(x.Value, out var id) ? PostAPIAsync(URL_API.PHONGBAN_GETALLFORCOMBOBOX_DONVI, new MODELS.DANHMUC.PHUONGXA.Requests.GetAllPhongBanRequest { DonViId = id }) : null).ToList();
            var du = true; var ds = new List<object>();
            for (var i = 0; i < donVi.Count; i++)
            {
                var k = goi[i] == null ? null : await goi[i];
                var phong = k != null && k.Status && k.Data != null ? JsonConvert.DeserializeObject<List<MODELCombobox>>(k.Data.ToString()) : null;
                if (phong == null) du = false;
                ds.Add(new { donVi[i].Value, donVi[i].Text, PhongBan = phong?.Select(x => new { x.Value, x.Text }) });
            }
            var json = JsonConvert.SerializeObject(ds);
            if (du) _cacheService.Set(khoa, json, 10);
            return Content(json, "application/json");
        }

        // Ô tổ ong trên trang chủ: mỗi nhóm việc trỏ đến màn hình đầu tiên mà người dùng có trên menu và có quyền xem
        private static readonly (string Ten, string Icon, string[] ManHinh)[] NhomChucNang =
        {
            ("Dự án", "fa-project-diagram", new[] { "theodoiduan", "quanlyduan", "cayduan" }),
            ("Công việc", "fa-tasks", new[] { "quanlycongviec", "trangthaicongviec", "quanlycongviecpro" }),
            ("Kế hoạch", "fa-stream", new[] { "kehoach", "kehoachchiphi", "tiendoduan" }),
            ("Lịch công tác", "fa-calendar-alt", new[] { "dangkylichcongtac", "dangkylichcongtac_thanhphan" }),
            ("Hồ sơ", "fa-folder-open", new[] { "hosoduan", "cayhosoduan", "hosokythuat", "hosomau" }),
            ("Chấm công", "fa-fingerprint", new[] { "chamcongtaihientruong", "quanlychamcong", "dulieuchamcong", "bangchamcongtheogio" }),
            ("Nghỉ phép", "fa-umbrella-beach", new[] { "nghiphep", "lamviectainha" }),
            ("Nhân sự", "fa-users", new[] { "dashboardnhansu", "thongtinnhansu" }),
            ("Tài chính", "fa-chart-line", new[] { "dashboardtaichinh", "quanlythu", "quanlychi" }),
            // 2 phân hệ mới là module ĐỘC LẬP (controller riêng ketoan/hoadondientu) — tile trỏ thẳng, theo quyền xem của chính controller đó
            ("Kế toán", "fa-calculator", new[] { "ketoan" }),
            ("Tạm ứng", "fa-hand-holding-usd", new[] { "quanlytamung", "quanlythanhtoantamung", "quanlydenghithanhtoan" }),
            ("Tài sản", "fa-boxes", new[] { "thongtintaisan", "taisandangquanly", "taisancanxuly" }),
            ("Thống kê", "fa-chart-pie", new[] { "thongkesogiocong", "thongkebaocaocongviec", "thongkebaocaocongvieccanhan", "thongkeviec", "thongkeduan", "thongkesogiocongtheoduan" })
        };
        private List<(string Ten, string Icon, string Url, string ManHinh)> ChucNangChinh()
        {
            var ketQua = new List<(string Ten, string Icon, string Url, string ManHinh)>();
            var menu = DocBoNhoDem<MODELMenu>("_menu").Where(x => x.IsShowMenu && !string.IsNullOrWhiteSpace(x.Controller)).ToList();
            var duocXem = DocBoNhoDem<MODELPhanQuyen>("_role").Where(x => x.IsXem && x.ControllerName != null)
                .Select(x => x.ControllerName.Trim().ToLower()).ToHashSet();
            // Mục menu trỏ đến màn hình không còn trong hệ thống thì bỏ qua
            var tonTai = HttpContext.RequestServices.GetRequiredService<Microsoft.AspNetCore.Mvc.Infrastructure.IActionDescriptorCollectionProvider>().ActionDescriptors.Items
                .OfType<Microsoft.AspNetCore.Mvc.Controllers.ControllerActionDescriptor>().Select(x => (x.ControllerName + "/" + x.ActionName).ToLower()).ToHashSet();
            menu = menu.Where(x => !string.IsNullOrWhiteSpace(x.Action) && duocXem.Contains(x.Controller.Trim().ToLower() + "controller") && tonTai.Contains(FE.Controllers.TenControllerMoi.Doi(x.Controller).Trim().ToLower() + "/" + x.Action.Trim().ToLower())).ToList();
            foreach (var nhom in NhomChucNang)
            {
                var muc = nhom.ManHinh.Select(ten => menu.Where(x => x.Controller.Trim().Equals(ten, StringComparison.OrdinalIgnoreCase)).OrderByDescending(x => x.Action.Trim().Equals("Index", StringComparison.OrdinalIgnoreCase)).FirstOrDefault()).FirstOrDefault(x => x != null);
                var url = muc == null ? null : Url.Action(muc.Action.Trim(), FE.Controllers.TenControllerMoi.Doi(muc.Controller));
                if (!string.IsNullOrEmpty(url)) ketQua.Add((nhom.Ten, nhom.Icon, url, muc!.TenGoi?.Trim() ?? nhom.Ten));
            }
            return ketQua;
        }
        private List<M> DocBoNhoDem<M>(string ten) where M : class
        {
            var luu = _cacheService.Get<string>(User.Identity?.Name + ten);
            return string.IsNullOrEmpty(luu) ? new List<M>()
                : (JsonConvert.DeserializeObject<List<M>>(luu) ?? new List<M>()).Where(x => x != null).ToList();
        }
        public IActionResult GetListCapDuoi([DataSourceRequest] DataSourceRequest request, GetListPagingRequest param)
        {
            try
            {
                var result = new List<MODELThongKeSoGioCong>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();
                ResponseData response = this.PostAPI(URL_API.THONGKEBAOCAOCONGVIECCAPDUOI, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELThongKeSoGioCong>>(dataResult.Data.ToString());
                    dataSourceResult = result.ToDataSourceResult(request);
                    dataSourceResult.Total = dataResult.TotalRow;
                    dataSourceResult.Data = result;
                }
                else
                {
                    throw new Exception(response.Message);
                }
                return Json(dataSourceResult);
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult
                {
                    Errors = "Lỗi tải danh sách: " + ex.Message
                });
            }
        }
        [HttpPost]
        [ValidateAntiForgeryToken]
        public IActionResult ThongKeCongViecCaNhan([FromBody] PostThongKeCongViecCaNhanRequest? param)
        {
            try
            {
                // DEBUG nhanh: xem có bind được không  sp_ThongKe_SoGioCongNhanVien
                // (có thể bỏ sau khi ổn)
                if (param == null)
                {
                    return BadRequest(new
                    {
                        Errors = "Param bị null (ModelBinding không đọc được JSON body). Hãy kiểm tra [FromBody], Content-Type, và token."
                    });
                }
                var request = this.PostAPI(URL_API.THONGKEBAOCAOCONGVIECCANHANNEW, param);
                if (request.Status)
                {
                    var thongKeModel = JsonConvert.DeserializeObject<MODELThongKeSoGioCong>(
                        request.Data?.ToString() ?? "{}"
                    ) ?? new MODELThongKeSoGioCong();
                    return Json(thongKeModel);
                }
                return BadRequest(new { Errors = request.Message ?? "API trả về lỗi." });
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult
                {
                    Errors = "Không xuất được dữ liệu! " + ex.Message
                });
            }
        }
        #region Danh mục chung
        // 12/12/2026: màn «Danh mục dùng chung» chuyển sang FE/Controllers/DANHMUC/DanhMucDungChungController (chủ dự án).
        // Đường dẫn cũ /Home/DanhMuc giữ để link/ghim cũ vẫn mở được — chuyển hướng, giữ ?ma=
        public IActionResult DanhMuc() => Redirect("/DanhMucDungChung" + Request.QueryString.Value);
        #endregion

        public IActionResult NoPermission()
        {
            return View("~/Views/Shared/NoPermission.cshtml");
        }
        public IActionResult Error()
        {
            var exceptionFeature = HttpContext.Features.Get<IExceptionHandlerFeature>();
            return View("~/Views/Shared/Error.cshtml", exceptionFeature.Error.Message);
        }
        [HttpPost]
        [DisableRequestSizeLimit]
        [RequestFormLimits(ValueLengthLimit = int.MaxValue, MultipartBodyLengthLimit = long.MaxValue)]
        public IActionResult UploadFile(IFormCollection data)
        {
            try
            {
                var multiForm = new System.Net.Http.MultipartFormDataContent();
                // add API method parameters
                foreach (var file in data.Files)
                {
                    multiForm.Add(new StreamContent(file.OpenReadStream()), "files", file.FileName);
                }
                multiForm.Add(new StringContent(data["FolderName"]), "FolderName");
                ResponseData response = this.PostFormDataAPI(URL_API.UPLOADFILE, multiForm);
                if (!response.Status)
                {
                    return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
                }
                return Json(new { IsSuccess = true, Message = "", Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi upload file: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }
        [HttpPost]
        [DisableRequestSizeLimit]
        [RequestFormLimits(ValueLengthLimit = int.MaxValue, MultipartBodyLengthLimit = int.MaxValue)]
        public async Task<ActionResult> Upload_File_Save(IEnumerable<IFormFile> uploadFileBase, string folderName)
        {
            try
            {
                var multiForm = new System.Net.Http.MultipartFormDataContent();
                if (uploadFileBase == null) throw new Exception("Không nhận được tệp đính kèm");
                // add API method parameters
                foreach (var file in uploadFileBase)
                {
                    multiForm.Add(new StreamContent(file.OpenReadStream()), "files", file.FileName);
                }
                multiForm.Add(new StringContent(folderName), "FolderName");
                ResponseData response = this.PostFormDataAPI(URL_API.UPLOADFILE, multiForm);
                if (!response.Status)
                {
                    return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
                }
                return Json(new { IsSuccess = true, Message = "", Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi remove file: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }
        public ActionResult Upload_File_Remove(List<string> fileNames, string folderName)
        {
            if (fileNames != null)
            {
                this.PostAPI(URL_API.UPLOADFILE_REMOVE, new MODELUploadFile { Files = fileNames, FolderName = folderName });
            }
            return Content("");
        }
        // 06/12/2026: đọc tệp trên máy chủ BE — chuẩn hoá đường dẫn + mã hoá từng đoạn + thử dạng Unicode NFC/NFD + trả 404 thật khi không có (xem HomeController.DocTep.cs)
        public Task<IActionResult> Download(string filePath, CancellationToken huy) => TaiTepBE(filePath, huy);
        // Khung xem tệp SmartBee: BE chuyển Word, Excel sang PDF, FE chỉ dẫn luồng. Các màn đọc tệp có sẵn không dùng hàm này
        [HttpGet]
        public Task<IActionResult> XemTep(string file, CancellationToken huy)
        {
            // 06/12/2026: chuẩn hoá như /Home/Download — link đầy đủ tới máy chủ tệp, «~/», «\», «/» đầu thừa trước đây BE báo «không hợp lệ»
            var duong = DuongTepBE(file);
            if (duong == null) return Task.FromResult<IActionResult>(new ContentResult { StatusCode = 400, Content = "Đường dẫn tệp không hợp lệ.", ContentType = "text/plain; charset=utf-8" });
            return LuongBE(URL_API.UPLOADFILE_XEMPDF + "?file=" + Uri.EscapeDataString(duong), null, huy);
        }
        public IActionResult ShowPopupDocumentReader(string documentUrl)
        {
            if (string.IsNullOrWhiteSpace(documentUrl))
            {
                // file mặc định nếu không có URL
                documentUrl = "/files/empty.pdf";
            }
            string beAddress = new ConfigurationBuilder().AddJsonFile("appsettings.json").Build().GetSection("BEFileUrl").Value.ToString();
            var docViewerUrl = GetDocviewerUrl();
            // 06/12/2026: DocviewerUrl trỏ «localhost»/127.x chỉ mở được ngay trên máy chủ — trình duyệt người dùng ở máy khác gọi về chính máy họ → khung trống.
            // Khi đó trả 503 + lời báo để trình xem chung hiện «Tải về» thay vì khung trắng. Tên tệp có dấu cách/«&»/«#» nay được mã hoá.
            if (Uri.TryCreate(docViewerUrl, UriKind.Absolute, out var dv) && dv.IsLoopback && !(HttpContext.Connection.RemoteIpAddress is { } ip && System.Net.IPAddress.IsLoopback(ip)))
                return new ContentResult { StatusCode = 503, Content = "Định dạng cũ này chưa xem trực tuyến được trên máy chủ — hãy tải tệp về để mở.", ContentType = "text/plain; charset=utf-8" };
            string fullPath = docViewerUrl + Uri.EscapeDataString(documentUrl) + "&host=" + beAddress;
            ViewBag.Src = fullPath;
            return PartialView("~/Views/Home/PopupDocumnetReader.cshtml");
        }
        public IActionResult ShowPartialUploadFileInGrid(List<MODELTepDinhKem> obj, string[]? fileValidate, bool isMultiple = true)
        {
            ViewBag.IsMultiple = isMultiple;
            ViewBag.FileValidate = fileValidate ?? MODELS.COMMON.CommonConst._fileValid;
            return PartialView("~/Views/Shared/Components/UploadFileInGrid.cshtml", obj);
        }
        public ActionResult ShowPopupRecoder(MODELRecorder obj)
        {
            ViewBag.Domain = FE.Helpers.Common.TepTrinhDuyet(Request).TrimEnd('/');   // 12/12/2026: tệp qua FE (sau đăng nhập)
            return PartialView("~/Views/Home/PopupRecorder.cshtml", obj);
        }
        public ActionResult ShowPopupScanQRCode()
        {
            return PartialView("~/Views/Home/PopupScanQRCode.cshtml");
        }
        #region Trình đọc file riêng cho Quản lý công việc
        [HttpGet]
        public async Task<IActionResult> OpenQuanLyCongViecFile(string fileUrl, CancellationToken cancellationToken)
        {
            try
            {
                var relativePath = GetQuanLyCongViecFilePath(fileUrl);
                var source = await GetQuanLyCongViecFileAsync(relativePath, cancellationToken);
                Response.Headers["Content-Disposition"] =
                    $"inline; filename=\"{EscapeQuanLyCongViecHeaderFileName(source.FileName)}\"";
                Response.Headers["X-Content-Type-Options"] = "nosniff";
                Response.Headers["Cache-Control"] = "private,max-age=300";
                return File(source.Content, source.ContentType, enableRangeProcessing: true);
            }
            catch (InvalidOperationException ex)
            {
                return BadRequest(ex.Message);
            }
            catch (FileNotFoundException ex)
            {
                return NotFound(ex.Message);
            }
            catch (HttpRequestException ex)
            {
                return StatusCode(StatusCodes.Status502BadGateway,
                    "Không tải được tài liệu từ máy chủ lưu trữ: " + ex.Message);
            }
        }
        [HttpGet]
        public async Task<IActionResult> DownloadQuanLyCongViecFile(string fileUrl, CancellationToken cancellationToken)
        {
            try
            {
                var relativePath = GetQuanLyCongViecFilePath(fileUrl);
                var source = await GetQuanLyCongViecFileAsync(relativePath, cancellationToken);
                return File(source.Content, source.ContentType, source.FileName);
            }
            catch (InvalidOperationException ex)
            {
                return BadRequest(ex.Message);
            }
            catch (FileNotFoundException ex)
            {
                return NotFound(ex.Message);
            }
            catch (HttpRequestException ex)
            {
                return StatusCode(StatusCodes.Status502BadGateway,
                    "Không tải được tài liệu từ máy chủ lưu trữ: " + ex.Message);
            }
        }
        [HttpGet]
        public async Task<IActionResult> StreamQuanLyCongViecPdf(
            string fileUrl,
            CancellationToken cancellationToken)
        {
            if (string.IsNullOrWhiteSpace(fileUrl))
                return BadRequest("Đường dẫn tài liệu không hợp lệ.");
            string relativePath;
            try
            {
                // fileUrl có thể là /Home/Download?filePath=... hoặc URL filePath trực tiếp.
                relativePath = GetQuanLyCongViecFilePath(fileUrl);
            }
            catch (Exception ex)
            {
                return BadRequest(ex.Message);
            }
            var extension = Path.GetExtension(relativePath).ToLowerInvariant();
            var supportedExtensions = new HashSet<string>(StringComparer.OrdinalIgnoreCase)
            {
                ".pdf", ".doc", ".docx", ".odt", ".xls", ".xlsx", ".csv"
            };
            if (!supportedExtensions.Contains(extension))
                return BadRequest("Định dạng tài liệu chưa được hỗ trợ đọc trực tiếp.");
            var webRoot = Path.GetFullPath(Path.Combine(Directory.GetCurrentDirectory(), "wwwroot"));
            var cacheRoot = Path.Combine(webRoot, "viewer-cache", "quan-ly-cong-viec");
            Directory.CreateDirectory(cacheRoot);
            var cacheKey = CreateQuanLyCongViecPreviewHash(relativePath);
            var previewPath = Path.Combine(cacheRoot, cacheKey + ".pdf");
            var gate = _qlcvDocumentPreviewLocks.GetOrAdd(cacheKey, _ => new SemaphoreSlim(1, 1));
            await gate.WaitAsync(cancellationToken);
            try
            {
                if (!System.IO.File.Exists(previewPath) || new FileInfo(previewPath).Length == 0)
                {
                    var source = await ResolveQuanLyCongViecFileAsync(
                        relativePath,
                        extension,
                        webRoot,
                        cancellationToken);
                    try
                    {
                        // Chỉ dùng lại bộ chuyển đổi Aspose; luồng URL/cache hoàn toàn độc lập.
                        ConvertDocumentToPdf(source.Path, previewPath, extension);
                    }
                    finally
                    {
                        if (source.IsTemporary)
                            TryDeleteQuanLyCongViecFile(source.Path);
                    }
                }
            }
            catch (OperationCanceledException)
            {
                return StatusCode(499, "Yêu cầu đọc tài liệu đã bị hủy.");
            }
            catch (FileNotFoundException ex)
            {
                return NotFound(ex.Message);
            }
            catch (HttpRequestException ex)
            {
                TryDeleteQuanLyCongViecFile(previewPath);
                return StatusCode(502, "Không tải được tài liệu từ máy chủ file: " + ex.Message);
            }
            catch (Exception ex)
            {
                TryDeleteQuanLyCongViecFile(previewPath);
                return BadRequest("Lỗi khi xử lý tài liệu: " + ex.Message);
            }
            finally
            {
                gate.Release();
                _qlcvDocumentPreviewLocks.TryRemove(cacheKey, out _);
            }
            Response.Headers["Content-Disposition"] = "inline; filename=\"" + cacheKey + ".pdf\"";
            Response.Headers["Cache-Control"] = "private,max-age=3600";
            return PhysicalFile(
                previewPath,
                "application/pdf",
                enableRangeProcessing: true);
        }
        private static string GetQuanLyCongViecFilePath(string fileUrl)
        {
            if (string.IsNullOrWhiteSpace(fileUrl))
                throw new InvalidOperationException("Đường dẫn tài liệu không hợp lệ.");
            var value = UnwrapQuanLyCongViecDownloadUrl(
                fileUrl.Trim().Trim('"', '\''));
            // Xóa escape do Markdown sinh ra trước khi đổi dấu phân cách thư mục.
            value = value
                .Replace(@"\(", "(")
                .Replace(@"\)", ")")
                .Replace(@"\[", "[")
                .Replace(@"\]", "]")
                .Replace(@"\_", "_");
            // Nếu nhận URL tuyệt đối, chỉ lấy path nhưng vẫn giữ percent-encoding.
            if (Uri.TryCreate(value, UriKind.Absolute, out var absoluteUri))
            {
                if (!absoluteUri.Scheme.Equals(Uri.UriSchemeHttp, StringComparison.OrdinalIgnoreCase) &&
                    !absoluteUri.Scheme.Equals(Uri.UriSchemeHttps, StringComparison.OrdinalIgnoreCase))
                    throw new InvalidOperationException("Giao thức đường dẫn tài liệu không hợp lệ.");
                value = absoluteUri.GetComponents(UriComponents.Path, UriFormat.UriEscaped);
            }
            var queryIndex = value.IndexOf('?');
            if (queryIndex >= 0)
                value = value.Substring(0, queryIndex);
            var fragmentIndex = value.IndexOf('#');
            if (fragmentIndex >= 0)
                value = value.Substring(0, fragmentIndex);
            try
            {
                // Model binder đã gỡ encoding của query string; dòng này chỉ gỡ
                // lớp percent-encoding còn nằm trong chính tên file.
                value = Uri.UnescapeDataString(value);
            }
            catch (UriFormatException)
            {
                throw new InvalidOperationException("Đường dẫn chứa mã phần trăm không hợp lệ.");
            }
            value = value.Replace('\\', '/').Trim();
            while (value.Contains("//"))
                value = value.Replace("//", "/");
            // Chỉ chấp nhận một segment có tên chính xác là Files.
            // Không dùng IndexOf("Files/") vì có thể nhận nhầm MyFiles/...
            var allSegments = value.Split('/', StringSplitOptions.RemoveEmptyEntries);
            var filesIndex = Array.FindIndex(allSegments, segment =>
                segment.Equals("Files", StringComparison.OrdinalIgnoreCase));
            if (filesIndex < 0)
                throw new InvalidOperationException("Tài liệu phải nằm trong thư mục Files.");
            var segments = allSegments.Skip(filesIndex).ToArray();
            if (segments.Length < 2 ||
                segments.Any(segment =>
                    string.IsNullOrWhiteSpace(segment) ||
                    segment == "." ||
                    segment == ".." ||
                    segment.IndexOfAny(Path.GetInvalidFileNameChars()) >= 0))
                throw new InvalidOperationException("Đường dẫn tài liệu không được phép.");
            return string.Join("/", segments);
        }
        private static string UnwrapQuanLyCongViecDownloadUrl(string value)
        {
            // Phòng trường hợp View truyền nguyên URL:
            // /Home/Download?filePath=https://.../Files/...
            for (var index = 0; index < 3 && !string.IsNullOrWhiteSpace(value); index++)
            {
                Uri wrapperUri;
                if (!Uri.TryCreate(value, UriKind.Absolute, out wrapperUri))
                {
                    if (!value.StartsWith("/", StringComparison.Ordinal) ||
                        !Uri.TryCreate("https://local.invalid" + value, UriKind.Absolute, out wrapperUri))
                        break;
                }
                if (!wrapperUri.AbsolutePath.TrimEnd('/').Equals(
                        "/Home/Download",
                        StringComparison.OrdinalIgnoreCase))
                    break;
                string innerUrl = null;
                foreach (var item in wrapperUri.Query.TrimStart('?').Split('&', StringSplitOptions.RemoveEmptyEntries))
                {
                    var pair = item.Split(new[] { '=' }, 2);
                    var key = System.Net.WebUtility.UrlDecode(pair[0]);
                    if (!string.Equals(key, "filePath", StringComparison.OrdinalIgnoreCase))
                        continue;
                    innerUrl = pair.Length > 1
                        ? System.Net.WebUtility.UrlDecode(pair[1])
                        : string.Empty;
                    break;
                }
                if (string.IsNullOrWhiteSpace(innerUrl) || string.Equals(innerUrl, value, StringComparison.Ordinal))
                    break;
                value = innerUrl;
            }
            return value;
        }
        private async Task<QuanLyCongViecResolvedFile> ResolveQuanLyCongViecFileAsync(
            string relativePath,
            string extension,
            string webRoot,
            CancellationToken cancellationToken)
        {
            webRoot = Path.GetFullPath(webRoot);
            var physicalPath = Path.GetFullPath(Path.Combine(
                webRoot,
                relativePath.Replace('/', Path.DirectorySeparatorChar)));
            var relativeCheck = Path.GetRelativePath(webRoot, physicalPath);
            if (relativeCheck == ".." ||
                relativeCheck.StartsWith(".." + Path.DirectorySeparatorChar, StringComparison.Ordinal))
                throw new UnauthorizedAccessException("Đường dẫn tài liệu nằm ngoài thư mục cho phép.");
            if (System.IO.File.Exists(physicalPath))
                return new QuanLyCongViecResolvedFile(physicalPath, false);
            var temporaryPath = Path.Combine(
                Path.GetTempPath(),
                "qlcv_" + Guid.NewGuid().ToString("N") + extension);
            try
            {
                cancellationToken.ThrowIfCancellationRequested();
                var source = await GetQuanLyCongViecFileAsync(relativePath, cancellationToken);
                await System.IO.File.WriteAllBytesAsync(
                    temporaryPath,
                    source.Content,
                    cancellationToken);
                return new QuanLyCongViecResolvedFile(temporaryPath, true);
            }
            catch
            {
                TryDeleteQuanLyCongViecFile(temporaryPath);
                throw;
            }
        }
        private async Task<QuanLyCongViecFileData> GetQuanLyCongViecFileAsync(
            string relativePath,
            CancellationToken cancellationToken)
        {
            var configuration = new ConfigurationBuilder()
                .SetBasePath(Directory.GetCurrentDirectory())
                .AddJsonFile("appsettings.json", optional: false)
                .AddJsonFile(
                    "appsettings." + Environment.GetEnvironmentVariable("ASPNETCORE_ENVIRONMENT") + ".json",
                    optional: true)
                .Build();
            var beFileUrl = configuration["BEFileUrl"];
            if (!Uri.TryCreate(beFileUrl, UriKind.Absolute, out var baseUri) ||
                (baseUri.Scheme != Uri.UriSchemeHttp && baseUri.Scheme != Uri.UriSchemeHttps))
                throw new InvalidOperationException("Cấu hình BEFileUrl không hợp lệ.");
            var escapedPath = string.Join("/", relativePath
                .Split('/', StringSplitOptions.RemoveEmptyEntries)
                .Select(Uri.EscapeDataString));
            var sourceUri = new Uri(baseUri.ToString().TrimEnd('/') + "/" + escapedPath);
            using var yeuCauTep = TaoYeuCauTepBE(sourceUri);   // 12/12/2026: BE /Files/… sau đăng nhập → kèm mã đăng nhập
            using var response = await _documentHttpClient.SendAsync(yeuCauTep, HttpCompletionOption.ResponseHeadersRead, cancellationToken);
            if (response.StatusCode == System.Net.HttpStatusCode.NotFound)
                throw new FileNotFoundException("Không tìm thấy tài liệu trên máy chủ lưu trữ.");
            response.EnsureSuccessStatusCode();
            var maxFileSizeMb = configuration.GetValue<int?>("DocumentViewer:MaxFileSizeMb") ?? 80;
            var maxBytes = Math.Max(1, maxFileSizeMb) * 1024L * 1024L;
            if (response.Content.Headers.ContentLength.HasValue &&
                response.Content.Headers.ContentLength.Value > maxBytes)
                throw new InvalidOperationException($"Tài liệu vượt quá {maxFileSizeMb} MB.");
            var content = await response.Content.ReadAsByteArrayAsync(cancellationToken);
            if (content.Length == 0)
                throw new FileNotFoundException("Tài liệu không có nội dung.");
            if (content.LongLength > maxBytes)
                throw new InvalidOperationException($"Tài liệu vượt quá {maxFileSizeMb} MB.");
            var fileName = Path.GetFileName(relativePath);
            var contentType = GetQuanLyCongViecContentType(
                Path.GetExtension(fileName),
                response.Content.Headers.ContentType?.ToString());
            return new QuanLyCongViecFileData(content, contentType, fileName);
        }
        private static string GetQuanLyCongViecContentType(string extension, string serverContentType)
        {
            if (!string.IsNullOrWhiteSpace(serverContentType) &&
                !serverContentType.Equals("application/octet-stream", StringComparison.OrdinalIgnoreCase))
                return serverContentType;
            return extension?.ToLowerInvariant() switch
            {
                ".pdf" => "application/pdf",
                ".jpg" or ".jpeg" => "image/jpeg",
                ".png" => "image/png",
                ".gif" => "image/gif",
                ".bmp" => "image/bmp",
                ".webp" => "image/webp",
                ".txt" or ".md" or ".rtf" => "text/plain; charset=utf-8",
                ".json" => "application/json; charset=utf-8",
                ".xml" => "application/xml; charset=utf-8",
                ".mp4" => "video/mp4",
                ".webm" => "video/webm",
                ".mp3" => "audio/mpeg",
                ".wav" => "audio/wav",
                ".ogg" => "audio/ogg",
                _ => "application/octet-stream"
            };
        }
        private static string EscapeQuanLyCongViecHeaderFileName(string value)
        {
            return (value ?? "document")
                .Replace("\\", "_")
                .Replace("\"", "_")
                .Replace("\r", string.Empty)
                .Replace("\n", string.Empty);
        }
        private static string CreateQuanLyCongViecPreviewHash(string value)
        {
            using var sha = SHA256.Create();
            var bytes = sha.ComputeHash(Encoding.UTF8.GetBytes("quanlycongviec:" + value));
            return BitConverter.ToString(bytes).Replace("-", string.Empty).ToLowerInvariant();
        }
        private static void TryDeleteQuanLyCongViecFile(string path)
        {
            try
            {
                if (System.IO.File.Exists(path))
                    System.IO.File.Delete(path);
            }
            catch
            {
                // Không làm hỏng response chỉ vì không xóa được file tạm.
            }
        }
        private sealed class QuanLyCongViecResolvedFile
        {
            public QuanLyCongViecResolvedFile(string path, bool isTemporary)
            {
                Path = path;
                IsTemporary = isTemporary;
            }
            public string Path { get; }
            public bool IsTemporary { get; }
        }
        private sealed class QuanLyCongViecFileData
        {
            public QuanLyCongViecFileData(byte[] content, string contentType, string fileName)
            {
                Content = content;
                ContentType = contentType;
                FileName = fileName;
            }
            public byte[] Content { get; }
            public string ContentType { get; }
            public string FileName { get; }
        }
        #endregion
        [HttpGet]
        public async Task<IActionResult> StreamPdf(string file, CancellationToken cancellationToken)
        {
            if (string.IsNullOrWhiteSpace(file))
                return BadRequest("Đường dẫn tài liệu không hợp lệ.");
            string relativePath;
            try
            {
                relativePath = GetSafeDocumentRelativePath(file);
            }
            catch (Exception ex)
            {
                return BadRequest(ex.Message);
            }
            var extension = Path.GetExtension(relativePath).ToLowerInvariant();
            var supportedExtensions = new HashSet<string>(StringComparer.OrdinalIgnoreCase)
            {
                ".pdf", ".doc", ".docx", ".odt", ".xls", ".xlsx", ".csv"
            };
            if (!supportedExtensions.Contains(extension))
                return BadRequest("Định dạng tài liệu chưa được hỗ trợ đọc bằng Kendo PDFViewer.");
            var webRoot = Path.GetFullPath(Path.Combine(Directory.GetCurrentDirectory(), "wwwroot"));
            var cacheRoot = Path.Combine(webRoot, "viewer-cache");
            Directory.CreateDirectory(cacheRoot);
            var cacheKey = CreateDocumentPreviewHash(relativePath);
            var previewPath = Path.Combine(cacheRoot, cacheKey + ".pdf");
            var gate = _documentPreviewLocks.GetOrAdd(cacheKey, _ => new SemaphoreSlim(1, 1));
            await gate.WaitAsync(cancellationToken);
            try
            {
                if (!System.IO.File.Exists(previewPath) || new FileInfo(previewPath).Length == 0)
                {
                    var source = await ResolveDocumentSourceAsync(
                        relativePath,
                        extension,
                        webRoot,
                        cancellationToken);
                    try
                    {
                        ConvertDocumentToPdf(source.Path, previewPath, extension);
                    }
                    finally
                    {
                        if (source.IsTemporary)
                            TryDeleteDocumentFile(source.Path);
                    }
                }
            }
            catch (OperationCanceledException)
            {
                return StatusCode(499, "Yêu cầu đọc tài liệu đã bị hủy.");
            }
            catch (FileNotFoundException ex)
            {
                return NotFound(ex.Message);
            }
            catch (Exception ex)
            {
                TryDeleteDocumentFile(previewPath);
                return BadRequest("Lỗi khi xử lý tài liệu: " + ex.Message);
            }
            finally
            {
                gate.Release();
                _documentPreviewLocks.TryRemove(cacheKey, out _);
            }
            Response.Headers["Content-Disposition"] =
                "inline; filename=\"" + cacheKey + ".pdf\"";
            Response.Headers["Cache-Control"] = "private,max-age=3600";
            return PhysicalFile(
                previewPath,
                "application/pdf",
                enableRangeProcessing: true);
        }
        private async Task<ResolvedDocumentFile> ResolveDocumentSourceAsync(
            string relativePath,
            string extension,
            string webRoot,
            CancellationToken cancellationToken)
        {
            var physicalPath = Path.GetFullPath(
                Path.Combine(
                    webRoot,
                    relativePath.Replace('/', Path.DirectorySeparatorChar)));
            if (!physicalPath.StartsWith(
                    webRoot + Path.DirectorySeparatorChar,
                    StringComparison.OrdinalIgnoreCase))
                throw new UnauthorizedAccessException("Đường dẫn tài liệu nằm ngoài thư mục cho phép.");
            if (System.IO.File.Exists(physicalPath))
                return new ResolvedDocumentFile(physicalPath, false);
            var configuration = new ConfigurationBuilder()
                .SetBasePath(Directory.GetCurrentDirectory())
                .AddJsonFile("appsettings.json", optional: false)
                .AddJsonFile(
                    "appsettings." + Environment.GetEnvironmentVariable("ASPNETCORE_ENVIRONMENT") + ".json",
                    optional: true)
                .Build();
            var beFileUrl = configuration["BEFileUrl"];
            if (string.IsNullOrWhiteSpace(beFileUrl))
                throw new FileNotFoundException("Không tìm thấy tài liệu và chưa cấu hình BEFileUrl.");
            var baseUri = new Uri(beFileUrl.TrimEnd('/') + "/");
            var sourceUri = new Uri(baseUri, relativePath.Replace("\\", "/"));
            if (!string.Equals(
                    sourceUri.Host,
                    baseUri.Host,
                    StringComparison.OrdinalIgnoreCase))
                throw new UnauthorizedAccessException("Máy chủ tài liệu không hợp lệ.");
            var maxFileSizeMb = configuration.GetValue<int?>(
                "DocumentViewer:MaxFileSizeMb") ?? 80;
            var maxBytes = Math.Max(1, maxFileSizeMb) * 1024L * 1024L;
            var temporaryPath = Path.Combine(
                Path.GetTempPath(),
                "qlcv_" + Guid.NewGuid().ToString("N") + extension);
            using var yeuCauTep = TaoYeuCauTepBE(sourceUri);   // 12/12/2026: BE /Files/… sau đăng nhập → kèm mã đăng nhập
            using var response = await _documentHttpClient.SendAsync(yeuCauTep, HttpCompletionOption.ResponseHeadersRead, cancellationToken);
            response.EnsureSuccessStatusCode();
            if (response.Content.Headers.ContentLength.HasValue &&
                response.Content.Headers.ContentLength.Value > maxBytes)
                throw new InvalidOperationException(
                    "Tài liệu vượt quá " + maxFileSizeMb + " MB.");
            await using var input = await response.Content.ReadAsStreamAsync();
            await using var output = new FileStream(
                temporaryPath,
                FileMode.CreateNew,
                FileAccess.Write,
                FileShare.None,
                81920,
                true);
            var buffer = new byte[81920];
            long total = 0;
            int read;
            while ((read = await input.ReadAsync(
                buffer,
                0,
                buffer.Length,
                cancellationToken)) > 0)
            {
                total += read;
                if (total > maxBytes)
                {
                    output.Close();
                    TryDeleteDocumentFile(temporaryPath);
                    throw new InvalidOperationException(
                        "Tài liệu vượt quá " + maxFileSizeMb + " MB.");
                }
                await output.WriteAsync(
                    buffer,
                    0,
                    read,
                    cancellationToken);
            }
            return new ResolvedDocumentFile(temporaryPath, true);
        }
        private static void ConvertDocumentToPdf(
            string sourcePath,
            string previewPath,
            string extension)
        {
            if (extension.Equals(".pdf", StringComparison.OrdinalIgnoreCase))
            {
                System.IO.File.Copy(sourcePath, previewPath, true);
                return;
            }
            if (new[] { ".doc", ".docx", ".odt" }.Contains(extension))
            {
                var document = new Aspose.Words.Document(sourcePath);
                document.Save(
                    previewPath,
                    Aspose.Words.SaveFormat.Pdf);
                return;
            }
            if (new[] { ".xls", ".xlsx", ".csv" }.Contains(extension))
            {
                var workbook = new Aspose.Cells.Workbook(sourcePath);
                foreach (Aspose.Cells.Worksheet sheet in workbook.Worksheets)
                {
                    sheet.PageSetup.FitToPagesWide = 1;
                    sheet.PageSetup.FitToPagesTall = 0;
                }
                workbook.Save(
                    previewPath,
                    new Aspose.Cells.PdfSaveOptions
                    {
                        AllColumnsInOnePagePerSheet = true
                    });
                return;
            }
            throw new NotSupportedException(
                "Định dạng tài liệu chưa được hỗ trợ.");
        }
        private static string GetSafeDocumentRelativePath(string file)
        {
            file = Uri.UnescapeDataString(file.Trim());
            if (Uri.TryCreate(file, UriKind.Absolute, out var absoluteUri))
                file = absoluteUri.AbsolutePath;
            var queryIndex = file.IndexOf('?');
            if (queryIndex >= 0)
                file = file.Substring(0, queryIndex);
            file = file.Replace("\\", "/").TrimStart('/');
            if (string.IsNullOrWhiteSpace(file) ||
                file.Split('/').Any(x => x == ".."))
                throw new InvalidOperationException(
                    "Đường dẫn tài liệu không hợp lệ.");
            return file;
        }
        private static string CreateDocumentPreviewHash(string value)
        {
            using var sha = SHA256.Create();
            var bytes = sha.ComputeHash(
                Encoding.UTF8.GetBytes(value.ToLowerInvariant()));
            return BitConverter
                .ToString(bytes)
                .Replace("-", string.Empty)
                .ToLowerInvariant();
        }
        private static void TryDeleteDocumentFile(string path)
        {
            try
            {
                if (System.IO.File.Exists(path))
                    System.IO.File.Delete(path);
            }
            catch
            {
            }
        }
        private sealed class ResolvedDocumentFile
        {
            public ResolvedDocumentFile(
                string path,
                bool isTemporary)
            {
                Path = path;
                IsTemporary = isTemporary;
            }
            public string Path { get; }
            public bool IsTemporary { get; }
        }
        public IActionResult ViewDocument(string file)
        {
            if (string.IsNullOrWhiteSpace(file))
                file = "info/empty.pdf";
            ViewBag.FileName = Path.GetFileName(
                GetSafeDocumentRelativePath(file));
            ViewBag.Src = Url.Action(
                nameof(StreamPdf),
                "Home",
                new { file });
            return PartialView(
                "~/Views/Home/ViewDocument.cshtml");
        }
        #region temp ViewDocument
        // Controller
        //public IActionResult ViewDocumentbk(string fileName)
        //{
        //    if (string.IsNullOrWhiteSpace(fileName))
        //        fileName = "info/empty.pdf";
        //    fileName = fileName.Replace("..", "").TrimStart('/', '\\');
        //    string physicalPath = Path.Combine(_env.WebRootPath, fileName.Replace("/", "\\"));
        //    var tenfile = Path.GetFileName(physicalPath);
        //    if (!System.IO.File.Exists(physicalPath))
        //    {
        //        fileName = "info/empty.pdf";
        //        fileName = fileName.Replace("..", "").TrimStart('/', '\\');
        //        physicalPath = Path.Combine(_env.WebRootPath, fileName.Replace("/", "\\"));
        //    }
        //    string extension = Path.GetExtension(physicalPath).ToLowerInvariant();
        //    string htmlContent = string.Empty;
        //    string virtualPath = "/" + fileName.Replace("\\", "/"); // dùng cho src trong thẻ <img> <iframe>...
        //    switch (extension)
        //    {
        //        case ".doc":
        //        case ".docx":
        //            var wordDoc = new Aspose.Words.Document(physicalPath);
        //            var wordOptions = new Aspose.Words.Saving.HtmlSaveOptions
        //            {
        //                ExportImagesAsBase64 = true,
        //                ExportFontResources = true,
        //                ExportHeadersFootersMode = Aspose.Words.Saving.ExportHeadersFootersMode.FirstPageHeaderFooterPerSection,
        //                PrettyFormat = true
        //            };
        //            using (var ms = new MemoryStream())
        //            {
        //                wordDoc.Save(ms, wordOptions);
        //                ms.Position = 0;
        //                using var reader = new StreamReader(ms);
        //                htmlContent = reader.ReadToEnd();
        //            }
        //            break;
        //        case ".xls":
        //        case ".xlsx":
        //            var workbook = new Aspose.Cells.Workbook(physicalPath);
        //            var excelOptions = new Aspose.Cells.HtmlSaveOptions
        //            {
        //                ExportImagesAsBase64 = true,
        //                ExportActiveWorksheetOnly = true,
        //                PresentationPreference = true
        //            };
        //            using (var ms = new MemoryStream())
        //            {
        //                workbook.Save(ms, excelOptions);
        //                ms.Position = 0;
        //                using var reader = new StreamReader(ms);
        //                htmlContent = reader.ReadToEnd();
        //            }
        //            break;
        //        case ".ppt":
        //        case ".pptx":
        //            var presentation = new Aspose.Slides.Presentation(physicalPath);
        //            var slidesOptions = new Aspose.Slides.Export.HtmlOptions
        //            {
        //                HtmlFormatter = Aspose.Slides.Export.HtmlFormatter.CreateDocumentFormatter("", false),
        //                SlideImageFormat = new Aspose.Slides.Export.SlideImageFormat
        //                {
        //                }
        //            };
        //            using (var stream = new MemoryStream())
        //            {
        //                presentation.Save(stream, Aspose.Slides.Export.SaveFormat.Html, slidesOptions);
        //                stream.Position = 0;
        //                using var reader = new StreamReader(stream);
        //                htmlContent = reader.ReadToEnd();
        //            }
        //            break;
        //        case ".pdf":
        //            var pdf = new Aspose.Pdf.Document(physicalPath);
        //            using (var stream = new MemoryStream())
        //            {
        //                var options = new Aspose.Pdf.HtmlSaveOptions
        //                {
        //                    PartsEmbeddingMode = Aspose.Pdf.HtmlSaveOptions.PartsEmbeddingModes.EmbedAllIntoHtml,
        //                    RasterImagesSavingMode = Aspose.Pdf.HtmlSaveOptions.RasterImagesSavingModes.AsEmbeddedPartsOfPngPageBackground,
        //                    CompressSvgGraphicsIfAny = true,
        //                    FontSavingMode = Aspose.Pdf.HtmlSaveOptions.FontSavingModes.AlwaysSaveAsWOFF
        //                };
        //                pdf.Save(stream, options);
        //                stream.Position = 0;
        //                using var reader = new StreamReader(stream);
        //                htmlContent = reader.ReadToEnd();
        //            }
        //            break;
        //        case ".jpg":
        //        case ".jpeg":
        //        case ".png":
        //        case ".gif":
        //        case ".bmp":
        //            htmlContent = $"<img src='{virtualPath}' style='max-width:100%; height:auto;' />";
        //            break;
        //        case ".mp4":
        //        case ".mov":
        //        case ".avi":
        //        case ".mkv":
        //            htmlContent = $"<video width='100%' height='auto' controls><source src='{virtualPath}' type='video/mp4'>Trình duyệt không hỗ trợ video.</video>";
        //            break;
        //        case ".mp3":
        //        case ".wav":
        //            htmlContent = $"<audio controls><source src='{virtualPath}' type='audio/mpeg'>Trình duyệt không hỗ trợ audio.</audio>";
        //            break;
        //        case ".txt":
        //        case ".csv":
        //            htmlContent = $"<iframe src='{virtualPath}' style='width:100%; height:600px; border:none;'></iframe>";
        //            break;
        //        case ".zip":
        //        case ".rar":
        //        case ".7z":
        //            htmlContent = $"<p><i class='fas fa-file-archive text-muted'></i> <a href='{virtualPath}' download>Tải xuống tệp nén</a></p>";
        //            break;
        //        default:
        //            htmlContent = $"<p>Định dạng <b>{extension}</b> chưa hỗ trợ xem trực tiếp. <a href='{virtualPath}' download>Tải xuống</a></p>";
        //            break;
        //    }
        //    try
        //    {
        //    }
        //    catch (Exception ex)
        //    {
        //        htmlContent = $"<div class='alert alert-danger'>Không thể hiển thị tệp: {ex.Message}</div>";
        //    }
        //    ViewBag.FileName = tenfile;
        //    ViewBag.HtmlContent = htmlContent;
        //    return PartialView("~/Views/Home/ViewDocument.cshtml");
        //}
        //public IActionResult ViewDocument(string fileName)
        //{
        //    if (string.IsNullOrWhiteSpace(fileName))
        //        fileName = "info/empty.pdf";
        //    fileName = fileName.Replace("..", "").TrimStart('/', '\\');
        //    string physicalPath = Path.Combine(_env.WebRootPath, fileName.Replace("/", "\\"));
        //    var fileOnly = Path.GetFileName(physicalPath);
        //    if (!System.IO.File.Exists(physicalPath))
        //    {
        //        fileName = "info/empty.pdf";
        //        fileName = fileName.Replace("..", "").TrimStart('/', '\\');
        //        physicalPath = Path.Combine(_env.WebRootPath, fileName.Replace("/", "\\"));
        //    }
        //    string htmlContent = string.Empty;
        //    List<string> htmlPages = new List<string>();
        //    using (var viewer = new GroupDocs.Viewer.Viewer(physicalPath))
        //    {
        //        // Chuẩn bị viewOptions mà không cần lambda trả về MemoryStream
        //        var viewOptions = GroupDocs.Viewer.Options.HtmlViewOptions.ForEmbeddedResources(
        //            pageNumber => new MemoryStream(),
        //            (pageNumber, stream) =>
        //            {
        //                using var reader = new StreamReader(stream);
        //                var content = reader.ReadToEnd();
        //                htmlPages.Add(content);
        //            });
        //        viewer.View(viewOptions);
        //    }
        //    ViewBag.FileName = fileOnly;
        //    ViewBag.HtmlContent = string.Join("<hr/>", htmlPages); ;
        //    return PartialView("~/Views/Home/ViewDocument.cshtml");
        //}
        //public IActionResult ViewDocument(string fileName)
        //{
        //    if (string.IsNullOrWhiteSpace(fileName))
        //        fileName = "info/empty.pdf";
        //    fileName = fileName.Replace("..", "").TrimStart('/', '\\');
        //    var physicalPath = Path.Combine(_env.WebRootPath, fileName.Replace("/", "\\"));
        //    if (!System.IO.File.Exists(physicalPath))
        //    {
        //        fileName = "info/empty.pdf";
        //        fileName = fileName.Replace("..", "").TrimStart('/', '\\');
        //        physicalPath = Path.Combine(_env.WebRootPath, fileName.Replace("/", "\\"));
        //    }
        //    var htmlPages = new List<string>();
        //    using (var viewer = new GroupDocs.Viewer.Viewer(physicalPath))
        //    {
        //        var htmlViewOptions = HtmlViewOptions.ForEmbeddedResources(
        //            pageNumber => new MemoryStream(),
        //            (pageNumber, stream) =>
        //            {
        //                stream.Position = 0;
        //                using var reader = new StreamReader(stream);
        //                htmlPages.Add(reader.ReadToEnd());
        //            });
        //        viewer.View(htmlViewOptions);
        //    }
        //    ViewBag.FileName = Path.GetFileName(physicalPath);
        //    ViewBag.HtmlContent = string.Join("<hr style='margin:20px 0;'/>", htmlPages);
        //    return PartialView("~/Views/Home/ViewDocument.cshtml");
        //}
        //public ActionResult LoadDocumentTemplate(string documentUrl, string documentMode, bool isDownLoad = true)
        //{
        //    string doc_name = documentUrl;
        //    if (string.IsNullOrWhiteSpace(doc_name))
        //    {
        //        return Forbid("Tên tài liệu không hợp lệ");
        //    }
        //    string raw_mode = documentMode;
        //    bool HTML_mode;
        //    if (raw_mode == "1")
        //    {
        //        HTML_mode = false;
        //    }
        //    else if (raw_mode == "2")
        //    {
        //        HTML_mode = true;
        //    }
        //    else
        //    {
        //        return BadRequest("Tham số 'documentMode' không hợp lệ.");
        //    }
        //    ViewBag.Filename = doc_name;
        //    ViewBag.Mode = HTML_mode;
        //    ViewBag.Download = isDownLoad;
        //    return PartialView("~/Views/Home/DocumentTemplate.cshtml");
        //}
        //public IActionResult ViewDocument(string fileName)
        //{
        //    if (string.IsNullOrWhiteSpace(fileName))
        //        fileName = "info/empty.pdf";
        //    fileName = fileName.Replace("..", "").TrimStart('/', '\\');
        //    string physicalPath = Path.Combine(_env.WebRootPath, fileName.Replace("/", "\\"));
        //    if (!System.IO.File.Exists(physicalPath))
        //    {
        //        fileName = "info/empty.pdf";
        //        fileName = fileName.Replace("..", "").TrimStart('/', '\\');
        //        physicalPath = Path.Combine(_env.WebRootPath, fileName.Replace("/", "\\"));
        //    }
        //    ViewBag.FileName = Path.GetFileName(physicalPath);
        //    ViewData["DocumnetUrl"] = physicalPath;
        //    ViewBag.Src = physicalPath;
        //    return PartialView("~/Views/Home/ViewDocument.cshtml");
        //}
        //public IActionResult ViewDocument(string fileName)
        //{
        //    if (string.IsNullOrWhiteSpace(fileName))
        //        fileName = "info/empty.pdf";
        //    fileName = fileName.Replace("..", "").TrimStart('/', '\\');
        //    string physicalPath = Path.Combine(_env.WebRootPath, fileName.Replace("/", "\\"));
        //    if (!System.IO.File.Exists(physicalPath))
        //    {
        //        fileName = "info/empty.pdf";
        //        fileName = fileName.Replace("..", "").TrimStart('/', '\\');
        //        physicalPath = Path.Combine(_env.WebRootPath, fileName.Replace("/", "\\"));
        //    }
        //    ViewBag.Src = physicalPath;
        //    //var outputDir = Path.Combine(_env.WebRootPath, "viewer-temp", Guid.NewGuid().ToString());
        //    //Directory.CreateDirectory(outputDir);
        //    //using (var viewer = new GroupDocs.Viewer.Viewer(physicalPath))
        //    //{
        //    //    var viewOptions = HtmlViewOptions.ForEmbeddedResources(outputDir);
        //    //    viewer.View(viewOptions);
        //    //}
        //    //ViewBag.FileName = Path.GetFileName(fileName);
        //    //ViewBag.Pages = Directory.GetFiles(outputDir, "*.html")
        //    //    .OrderBy(f => f)
        //    //    .Select(f => "/" + Path.GetRelativePath(_env.WebRootPath, f).Replace("\\", "/"))
        //    //    .ToList();
        //    return PartialView("~/Views/Home/ViewDocument.cshtml");
        //}
        //public IActionResult ViewDocument(string fileName)
        //{
        //    if (string.IsNullOrWhiteSpace(fileName))
        //        fileName = "info/empty.pdf";
        //    fileName = fileName.Replace("..", "").TrimStart('/', '\\');
        //    string physicalPath = Path.Combine(_env.WebRootPath, fileName.Replace("/", "\\"));
        //    string fileOnly = Path.GetFileName(physicalPath);
        //    if (!System.IO.File.Exists(physicalPath))
        //    {
        //        fileName = "info/empty.pdf";
        //        physicalPath = Path.Combine(_env.WebRootPath, fileName.Replace("/", "\\"));
        //    }
        //    var htmlPages = new List<string>();
        //    using (var viewer = new GroupDocs.Viewer.Viewer(physicalPath))
        //    {
        //        var htmlViewOptions = HtmlViewOptions.ForEmbeddedResources(
        //      pageNumber => new MemoryStream(),
        //      (pageNumber, stream) =>
        //      {
        //          stream.Position = 0;
        //          using var reader = new StreamReader(stream);
        //          htmlPages.Add(reader.ReadToEnd());
        //      });
        //        viewer.View(htmlViewOptions);
        //    }
        //    ViewBag.FileName = Path.GetFileName(physicalPath);
        //    ViewBag.HtmlPages = htmlPages;
        //    return PartialView("~/Views/Home/ViewDocument.cshtml");
        //}
        #endregion
        // Lịch công tác
        public IActionResult GetListLichCongTac(PostDangKyLichCongTac_ThanhPhanGetListPagingRequest request)
        {
            try
            {
                var currentUser = HttpContext.User.Identity.Name;
                request.PageIndex -= 1;
                request.TextSearch = request.TextSearch == null ? string.Empty : request.TextSearch.Trim();
                ResponseData response = this.PostAPI(URL_API.HOME_GET_LICH_CONG_TAC, request);
                var result = new List<MODELDangKyLichCongTac_ThanhPhan>();
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELDangKyLichCongTac_ThanhPhan>>(dataResult.Data.ToString());
                }
                else
                {
                    throw new Exception(response.Message);
                }
                ViewBag.PhanQuyenLichCongTac = GetPhanQuyen("DangKyLichCongTac_thanhPhanController");
                return PartialView("~/Views/Home/_ListLichCongTacPartial.cshtml", result);
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult
                {
                    Errors = "Lỗi tải danh sách: " + ex.Message
                });
            }
        }
        MODELPhanQuyen GetPhanQuyen(string controllerName)
        {
            List<MODELPhanQuyen> fullRole = new List<MODELPhanQuyen>();
            //Lấy cache
            string cacheMenu = _cacheService.Get<string>(GetUserName() + "_menu");
            string cacheRole = _cacheService.Get<string>(KhoaRoleHienHanh());
            string cacheGroupRole = _cacheService.Get<string>(GetUserName() + "_grouprole");
            if (string.IsNullOrEmpty(cacheRole))
            {
                ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GETPHANQUYEN, new { UserId = GetUserId() });
                if (response.Status)
                {
                    _cacheService.Set(KhoaRoleHienHanh(), response.Data.ToString(), PhutNhoQuyen());   // 06/12: uỷ quyền
                    fullRole = JsonConvert.DeserializeObject<List<MODELPhanQuyen>>(response.Data.ToString());
                }
            }
            else
            {
                fullRole = JsonConvert.DeserializeObject<List<MODELPhanQuyen>>(cacheRole);
            }
            if (string.IsNullOrEmpty(cacheMenu))
            {
                ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GETLISTMENU, new { UserId = GetUserId() });
                if (response.Status)
                {
                    _cacheService.Set(GetUserName() + "_menu", response.Data.ToString(), PhutNhoQuyen());   // 06/12: uỷ quyền
                }
            }
            if (string.IsNullOrEmpty(cacheGroupRole))
            {
                ResponseData response = this.PostAPI(URL_API.NHOMQUYEN_GETALL, new GetAllRequest());
                if (response.Status)
                {
                    _cacheService.Set(GetUserName() + "_grouprole", response.Data.ToString(), 60);
                }
            }
            MODELPhanQuyen result = fullRole.FirstOrDefault(x => x.ControllerName == controllerName.ToLower());
            result = result == null ? new MODELPhanQuyen { ControllerName = controllerName.ToLower() } : FE.Helpers.DocNho.BanRieng(result);
            return FE.Helpers.Common.ToanQuyenCeo(result, GetUserName());
        }
        // Chart Bug
        public IActionResult GetBugChartData(POSTBugChartRequest request)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.HOME_GET_BUG_CHART, request);
                var result = new List<MODELBugChart>();
                if (response.Status)
                {
                    result = JsonConvert.DeserializeObject<List<MODELBugChart>>(response.Data.ToString());
                }
                else
                {
                    throw new Exception(response.Message);
                }
                return Json(new { IsSuccess = true, Message = "", Data = result });
            }
            catch (Exception ex)
            {
                string message = "Lỗi lấy thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }
        // Trạng thái nhân viên
        public IActionResult GetListTrangThaiNhanVien([DataSourceRequest] DataSourceRequest request, GetListPagingRequest param)
        {
            try
            {
                var result = new List<MODELTrangThaiNhanVien>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();
                ResponseData response = this.PostAPI(URL_API.HOME_GET_LIST_TRANG_THAI_NHAN_VIEN, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    // Chấp nhận cả dạng phân trang {Data, TotalRow} lẫn mảng thẳng (một số nguồn trả mảng) → không còn lỗi "Cannot deserialize JSON array"
                    var tho = Newtonsoft.Json.Linq.JToken.Parse(response.Data.ToString());
                    long tong;
                    if (tho is Newtonsoft.Json.Linq.JArray mang) { result = mang.ToObject<List<MODELTrangThaiNhanVien>>() ?? new(); tong = result.Count; }
                    else { var dataResult = tho.ToObject<GetListPagingResponse>(); result = dataResult?.Data == null ? new() : JsonConvert.DeserializeObject<List<MODELTrangThaiNhanVien>>(dataResult.Data.ToString()) ?? new(); tong = dataResult?.TotalRow ?? result.Count; }
                    dataSourceResult = result.ToDataSourceResult(request);
                    dataSourceResult.Total = (int)tong;
                    dataSourceResult.Data = result;
                }
                else
                {
                    throw new Exception(response.Message);
                }
                return Json(dataSourceResult);
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult
                {
                    Errors = "Lỗi tải danh sách: " + ex.Message
                });
            }
        }
        #region Get danh sach tai khoan co cong viec theo khoang thoi gian
        public ActionResult ThongKeXuLy()
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.THONGKEXULY, new GetListQuanLyCongViecRequest());
                var result = new MODELThongKeXuLy()
                {
                    Chuaphancong = 0,
                    Chuaxuly = 0,
                    Dangchoduyet = 0,
                };
                if (response.Status)
                {
                    result = JsonConvert.DeserializeObject<MODELThongKeXuLy>(response.Data.ToString());
                }
                else
                {
                    throw new Exception(response.Message);
                }
                return Json(result);
            }
            catch (Exception ex)
            {
                string message = "Lỗi lấy thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }
        #endregion
        #region
        #endregion
        public IActionResult GetListSoGioCongNhanVienTuyChinh([DataSourceRequest] DataSourceRequest request, GetListGioCongNhanVienTuyChinhRequest param)
        {
            try
            {
                var result = new List<MODELSoGioCongNhanVienTuyChinh>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();
                ResponseData response = this.PostAPI(URL_API.HOME_GET_LIST_SO_GIO_CONG_NHAN_VIEN_TUY_CHINH, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELSoGioCongNhanVienTuyChinh>>(dataResult.Data.ToString());
                    dataSourceResult = result.ToDataSourceResult(request);
                    dataSourceResult.Total = dataResult.TotalRow;
                    dataSourceResult.Data = result;
                }
                else
                {
                    throw new Exception(response.Message);
                }
                return Json(dataSourceResult);
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult
                {
                    Errors = "Lỗi tải danh sách: " + ex.Message
                });
            }
        }
        #region Tài liệu hướng dẫn sử dụng phần mềm
        // Dữ liệu nằm trên DB: HETHONG_HUONGDAN (bản đang dùng) + HETHONG_HUONGDAN_PHIENBAN (mọi phiên bản vX.Y),
        // đọc/ghi qua BE api/cauhinhhethong/huongdan-* (SP sp_HETHONG_HuongDan_*; script: DOCUMENTS/HeThong/HuongDan_DB.sql).
        // Người dùng đọc trên trang /Home/HuongDan hoặc nút "Hướng dẫn"/F1 ở đầu mỗi trang; trợ lý AI tìm trong cùng dữ liệu.
        // Chỉ admin/ceo được thêm/sửa/xóa/khôi phục (kiểm tra cả ở FE lẫn BE); mọi tài khoản khác chỉ xem.
        public sealed class TaiLieuHuongDan
        {
            public string Ma { get; set; } = "";
            public string TieuDe { get; set; } = "";
            public string Nhom { get; set; } = "";
            public List<string> ViTri { get; set; } = new();
            public string TuKhoa { get; set; } = "";
            public string MoTa { get; set; } = "";
            public int ThuTu { get; set; } = 100;
            public string CapNhat { get; set; } = "";
            public string NguoiCapNhat { get; set; } = "";
            public string GhiChu { get; set; } = "";
            public string PhienBan { get; set; } = "";
            public string NoiDung { get; set; } = "";
        }

        /// <summary>Bỏ dấu tiếng Việt, chữ thường — để so khớp tìm kiếm và tạo mã tệp</summary>
        private static string BoDau(string s)
        {
            if (string.IsNullOrEmpty(s)) return "";
            var d = s.Normalize(NormalizationForm.FormD);
            var sb = new StringBuilder(d.Length);
            foreach (var c in d)
                if (System.Globalization.CharUnicodeInfo.GetUnicodeCategory(c) != System.Globalization.UnicodeCategory.NonSpacingMark) sb.Append(c);
            return sb.ToString().Normalize(NormalizationForm.FormC).Replace('đ', 'd').Replace('Đ', 'D').ToLowerInvariant();
        }

        private static string ChuanMa(string s)
        {
            var m = System.Text.RegularExpressions.Regex.Replace(BoDau(s ?? ""), "[^a-z0-9]+", "-").Trim('-');
            return m.Length > 80 ? m.Substring(0, 80).Trim('-') : m;
        }

        private static string DinhDang(DateTime? d) => d?.ToString("yyyy-MM-dd HH:mm") ?? "";
        private static TaiLieuHuongDan Doi(MODELS.HETHONG.HUONGDAN.MODELHuongDan m) => new TaiLieuHuongDan
        {
            Ma = m.Ma, TieuDe = m.TieuDe, Nhom = m.Nhom ?? "", TuKhoa = m.TuKhoa ?? "", MoTa = m.MoTa ?? "", ThuTu = m.ThuTu,
            ViTri = (m.ViTri ?? "").Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries).ToList(),
            CapNhat = DinhDang(m.NgayCapNhat), NguoiCapNhat = m.NguoiCapNhat ?? "", GhiChu = m.GhiChu ?? "", PhienBan = m.PhienBan ?? "", NoiDung = m.NoiDung ?? ""
        };

        /// <summary>Gọi BE, lỗi thì ném ra để action trả {Status=false, Message}</summary>
        private TData? GoiHuongDan<TData>(string url, object req)
        {
            ResponseData r = this.PostAPI(url, req);
            if (r == null || !r.Status) throw new Exception(r?.Message ?? "Không kết nối được máy chủ.");
            return r.Data == null ? default : JsonConvert.DeserializeObject<TData>(r.Data.ToString());
        }

        // Danh sách (kèm nội dung) được mọi trang hỏi tới (nút Hướng dẫn, tìm kiếm, AI) -> giữ tạm 60 giây; ghi thì xóa ngay
        private static (DateTime Luc, List<TaiLieuHuongDan> Ds)? _boNhoHuongDan;
        private static void XoaBoNhoHuongDan() => _boNhoHuongDan = null;
        private List<TaiLieuHuongDan> DocTatCaHuongDan()
        {
            var bn = _boNhoHuongDan;
            if (bn != null && (DateTime.Now - bn.Value.Luc).TotalSeconds < 60) return bn.Value.Ds;
            var ds = (GoiHuongDan<List<MODELS.HETHONG.HUONGDAN.MODELHuongDan>>(URL_API.HUONGDAN_GETLIST, new MODELS.HETHONG.HUONGDAN.PostHuongDanGetListRequest { CoNoiDung = true })
                      ?? new()).Select(Doi).ToList();
            _boNhoHuongDan = (DateTime.Now, ds);
            return ds;
        }

        /// <summary>vi_tri: "*" = mọi trang; "/Duong/Dan" = trang bắt đầu bằng đường dẫn đó; còn lại là tên controller</summary>
        private static bool KhopTrang(TaiLieuHuongDan t, string trang)
        {
            if (string.IsNullOrWhiteSpace(trang)) return false;
            var duongDan = trang.Split('?', '#')[0].Trim();
            var phan = duongDan.Trim('/').Split('/');
            var controller = phan.Length > 0 && phan[0] != "" ? phan[0] : "Home";
            foreach (var v in t.ViTri)
            {
                if (v == "*") return true;
                if (v.StartsWith("/"))
                {
                    if (v == "/" ? (duongDan == "/" || duongDan == "") : duongDan.StartsWith(v, StringComparison.OrdinalIgnoreCase)) return true;
                }
                else if (string.Equals(v, controller, StringComparison.OrdinalIgnoreCase)) return true;
            }
            return false;
        }

        /// <summary>Chỉ tài khoản admin và ceo được thêm/sửa/xóa/khôi phục; mọi tài khoản khác chỉ xem (BE kiểm tra lại)</summary>
        private bool DuocSuaHuongDan()
        {
            try
            {
                var u = GetUserName(); if (FE.Helpers.Common.LaToanQuyen(u) || FE.Helpers.Common.LaCeo(u)) return true;
                // Người được cấp quyền thêm/sửa/xóa ở chức năng Hướng dẫn (hoặc Cấu hình hệ thống) cũng được sửa tài liệu
                foreach (var c in new[] { "HuongDanController", "CauHinhHeThongController" })
                { var q = GetPhanQuyen(c); if (q.IsThem || q.IsCapNhat || q.IsXoa) return true; }
                return false;
            }
            catch { return false; }
        }
        private const string KHONG_QUYEN_HD = "Chỉ admin, ceo hoặc người được cấp quyền thêm/sửa/xóa Hướng dẫn được thay đổi tài liệu. Bạn chỉ có quyền xem.";

        private static object TomTat(TaiLieuHuongDan t) => new
        {
            t.Ma, t.TieuDe, t.Nhom, t.ViTri, t.TuKhoa, t.MoTa, t.ThuTu, t.CapNhat, t.NguoiCapNhat, t.GhiChu, t.PhienBan
        };

        /// <summary>Đoạn trích: chọn đoạn văn (khối giữa các dòng trống / gạch đầu dòng) khớp nhiều từ hỏi nhất, bỏ ký hiệu Markdown</summary>
        private static string DoanTrich(string noiDung, List<string> tu, int doDai = 320)
        {
            static string Sach(string x)
            {
                x = System.Text.RegularExpressions.Regex.Replace(x ?? "", @"!\[[^\]]*\]\([^)]*\)", " ");
                x = System.Text.RegularExpressions.Regex.Replace(x, @"\[([^\]]+)\]\([^)]*\)", "$1");
                x = System.Text.RegularExpressions.Regex.Replace(x, @"[#>*`_|]+", " ");
                return System.Text.RegularExpressions.Regex.Replace(x, @"\s+", " ").Trim();
            }
            var khoi = System.Text.RegularExpressions.Regex.Split((noiDung ?? "").Replace("\r\n", "\n"), @"\n\s*\n|\n(?=\s*(?:[-*+]|\d+[.)])\s)")
                .Select(Sach).Where(x => x.Length > 0).ToList();
            if (khoi.Count == 0) return "";
            int Diem(string k) { var kd = BoDau(k); return tu.Sum(x => kd.Contains(x) ? (x.Contains(' ') ? 3 : 1) : 0); }
            var tot = Enumerable.Range(0, khoi.Count).OrderByDescending(i => Diem(khoi[i])).ThenBy(i => i).First();
            var sb = new StringBuilder(khoi[tot]);
            for (var i = tot + 1; i < khoi.Count && sb.Length < doDai; i++) sb.Append(' ').Append(khoi[i]);
            var doan = sb.ToString();
            return (tot > 0 ? "… " : "") + (doan.Length > doDai ? doan.Substring(0, doDai).TrimEnd() + " …" : doan);
        }

        /// <summary>Trang quản lý & đọc tài liệu hướng dẫn</summary>
        [HttpGet]
        public IActionResult HuongDan(string? ma)
        {
            GetPhanQuyen();
            ViewBag.DuocSua = DuocSuaHuongDan();
            ViewBag.Ma = ma ?? "";
            ViewData["Breadcrumbs"] = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Tài liệu hướng dẫn", Url = "#", IsActive = true }
            };
            return View("~/Views/Home/HuongDan.cshtml");
        }

        /// <summary>Danh sách tài liệu; có trang thì chỉ lấy tài liệu gắn với trang đó</summary>
        [HttpGet]
        public IActionResult HuongDanDanhSach(string? trang)
        {
            try
            {
                var ds = DocTatCaHuongDan();
                if (!string.IsNullOrWhiteSpace(trang)) ds = ds.Where(x => KhopTrang(x, trang)).ToList();
                return Json(new { Status = true, DuocSua = DuocSuaHuongDan(), Data = ds.Select(TomTat) });
            }
            catch (Exception ex) { return Json(new { Status = false, Message = ex.Message }); }
        }

        [HttpGet]
        public IActionResult HuongDanChiTiet(string ma)
        {
            try
            {
                var m = GoiHuongDan<MODELS.HETHONG.HUONGDAN.MODELHuongDan>(URL_API.HUONGDAN_GETBYMA, new MODELS.HETHONG.HUONGDAN.PostHuongDanMaRequest { Ma = ChuanMa(ma) });
                if (m == null) return Json(new { Status = false, Message = "Không tìm thấy tài liệu." });
                return Json(new { Status = true, DuocSua = DuocSuaHuongDan(), Data = Doi(m) });
            }
            catch (Exception ex) { return Json(new { Status = false, Message = ex.Message }); }
        }

        /// <summary>Tìm tài liệu theo câu hỏi (dùng cho ô tìm kiếm và trợ lý AI); không phân biệt dấu</summary>
        [HttpGet]
        public IActionResult HuongDanTimKiem(string q, string? trang, int top = 3)
        {
            try
            {
                var boQua = new HashSet<string> { "la", "cua", "cho", "toi", "minh", "the", "nao", "lam", "sao", "cach", "gi", "o", "va", "de", "co", "khong", "duoc", "mot", "cac", "nhung", "nay", "do", "thi", "ve", "voi", "trong", "tren", "hay", "giup", "hoi", "muon" };
                var tu = System.Text.RegularExpressions.Regex.Split(BoDau(q ?? ""), "[^a-z0-9]+").Where(x => x.Length > 1 && !boQua.Contains(x)).Distinct().ToList();
                if (tu.Count == 0) return Json(new { Status = true, Data = Array.Empty<object>() });
                var cap = tu.Zip(tu.Skip(1), (a, b) => a + " " + b).ToList(); // cụm 2 từ ("bang luong", "cham cong") nặng điểm hơn
                var kq = DocTatCaHuongDan().Select(t =>
                {
                    var tieuDe = BoDau(t.TieuDe); var tuKhoa = BoDau(t.TuKhoa + " " + t.MoTa + " " + t.Nhom); var nd = BoDau(t.NoiDung);
                    double diem = 0;
                    // tiếng Việt một âm tiết rất dễ trùng ("lieu", "so", "cong") -> từ đơn nhẹ, cụm 2 âm tiết nặng
                    foreach (var x in tu) diem += (tieuDe.Contains(x) ? 3 : 0) + (tuKhoa.Contains(x) ? 2 : 0) + Math.Min(3, System.Text.RegularExpressions.Regex.Matches(nd, System.Text.RegularExpressions.Regex.Escape(x)).Count) * 0.3;
                    foreach (var x in cap) diem += (tieuDe.Contains(x) ? 8 : 0) + (tuKhoa.Contains(x) ? 6 : 0) + (nd.Contains(x) ? 4 : 0);
                    if (diem > 0 && KhopTrang(t, trang ?? "")) diem += 2;
                    return new { t, diem };
                }).Where(x => x.diem >= 3).OrderByDescending(x => x.diem).ToList();
                // bỏ tài liệu khớp yếu so với tài liệu khớp nhất (tránh "liên quan" lạc đề)
                var nguong = kq.Count > 0 ? Math.Max(3, kq[0].diem * 0.5) : 3;
                var ketQua = kq.Where(x => x.diem >= nguong).Take(Math.Clamp(top, 1, 10))
                  .Select(x => new { x.t.Ma, x.t.TieuDe, x.t.Nhom, Doan = DoanTrich(x.t.NoiDung, tu.Concat(cap).ToList()), Diem = Math.Round(x.diem, 1), Url = "/Home/HuongDan?ma=" + x.t.Ma });
                return Json(new { Status = true, Data = ketQua });
            }
            catch (Exception ex) { return Json(new { Status = false, Message = ex.Message }); }
        }

        /// <summary>Toàn bộ tài liệu dạng Markdown một tệp — để AI/công cụ bên ngoài đọc một lần</summary>
        [HttpGet]
        public IActionResult HuongDanAI(string? trang)
        {
            var ds = DocTatCaHuongDan();
            if (!string.IsNullOrWhiteSpace(trang)) ds = ds.Where(x => KhopTrang(x, trang)).ToList();
            var sb = new StringBuilder("# Tài liệu hướng dẫn sử dụng SmartBee\n\n");
            sb.Append("> Mỗi mục dưới đây là một tài liệu; \"Vị trí\" là trang/chức năng mà tài liệu gắn vào.\n\n");
            foreach (var t in ds)
            {
                sb.Append("\n---\n\n## ").Append(t.TieuDe).Append("\n\n");
                sb.Append("- Mã: ").Append(t.Ma).Append(" · Phiên bản: ").Append(t.PhienBan).Append(" · Nhóm: ").Append(t.Nhom).Append(" · Vị trí: ").Append(string.Join(", ", t.ViTri)).Append('\n');
                if (t.TuKhoa != "") sb.Append("- Từ khóa: ").Append(t.TuKhoa).Append('\n');
                sb.Append('\n').Append(System.Text.RegularExpressions.Regex.Replace(t.NoiDung, "(?m)^(#{1,4}) ", "$1## ")).Append('\n');
            }
            return Content(sb.ToString(), "text/markdown; charset=utf-8");
        }

        public sealed class LuuHuongDanRequest
        {
            public string? MaCu { get; set; }
            public string? Ma { get; set; }
            public string? TieuDe { get; set; }
            public string? Nhom { get; set; }
            public string? ViTri { get; set; }
            public string? TuKhoa { get; set; }
            public string? MoTa { get; set; }
            public int ThuTu { get; set; } = 100;
            public string? NoiDung { get; set; }
            public string? GhiChu { get; set; }
            public bool ThayDoiLon { get; set; }   // tick = tăng số hiệu chính (v1.3 -> v2.0)
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public IActionResult HuongDanLuu(LuuHuongDanRequest r)
        {
            try
            {
                if (!DuocSuaHuongDan()) return Json(new { Status = false, Message = KHONG_QUYEN_HD });
                if (string.IsNullOrWhiteSpace(r.TieuDe)) return Json(new { Status = false, Message = "Vui lòng nhập tiêu đề." });
                var ma = ChuanMa(string.IsNullOrWhiteSpace(r.Ma) ? r.TieuDe : r.Ma);
                if (ma == "") return Json(new { Status = false, Message = "Mã tài liệu không hợp lệ." });
                var m = GoiHuongDan<MODELS.HETHONG.HUONGDAN.MODELHuongDan>(URL_API.HUONGDAN_SAVE, new MODELS.HETHONG.HUONGDAN.PostHuongDanSaveRequest
                {
                    MaCu = string.IsNullOrWhiteSpace(r.MaCu) ? null : ChuanMa(r.MaCu), Ma = ma, TieuDe = r.TieuDe.Trim(), Nhom = r.Nhom?.Trim(),
                    ViTri = string.Join(", ", (r.ViTri ?? "").Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries)),
                    TuKhoa = r.TuKhoa?.Trim(), MoTa = r.MoTa?.Trim(), ThuTu = r.ThuTu, NoiDung = (r.NoiDung ?? "").Replace("\r\n", "\n"),
                    GhiChu = r.GhiChu?.Trim(), ThayDoiLon = r.ThayDoiLon
                });
                XoaBoNhoHuongDan();
                if (m == null) return Json(new { Status = false, Message = "Không lưu được tài liệu." });
                return Json(new { Status = true, KhongDoi = m.KhongDoi, Data = TomTat(Doi(m)) });
            }
            catch (Exception ex) { return Json(new { Status = false, Message = ex.Message }); }
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public IActionResult HuongDanXoa(string ma)
        {
            try
            {
                if (!DuocSuaHuongDan()) return Json(new { Status = false, Message = KHONG_QUYEN_HD });
                GoiHuongDan<MODELS.HETHONG.HUONGDAN.MODELHuongDan>(URL_API.HUONGDAN_DELETE, new MODELS.HETHONG.HUONGDAN.PostHuongDanMaRequest { Ma = ChuanMa(ma) });
                XoaBoNhoHuongDan();
                return Json(new { Status = true });
            }
            catch (Exception ex) { return Json(new { Status = false, Message = ex.Message }); }
        }

        // ===== Quản lý phiên bản (chỉ admin/ceo) =====
        /// <summary>Danh sách phiên bản của một tài liệu, mới nhất trước</summary>
        [HttpGet]
        public IActionResult HuongDanPhienBan(string ma)
        {
            try
            {
                if (!DuocSuaHuongDan()) return Json(new { Status = false, Message = KHONG_QUYEN_HD });
                var ds = GoiHuongDan<List<MODELS.HETHONG.HUONGDAN.MODELHuongDanPhienBan>>(URL_API.HUONGDAN_PHIENBAN, new MODELS.HETHONG.HUONGDAN.PostHuongDanMaRequest { Ma = ChuanMa(ma) }) ?? new();
                return Json(new
                {
                    Status = true,
                    Data = ds.Select(x => new { Id = x.Id.ToString(), SoHieu = x.PhienBan, x.HienTai, x.TieuDe, CapNhat = DinhDang(x.NgayTao), NguoiCapNhat = x.NguoiTao, x.GhiChu, x.LoaiThayDoi, ThayThe = "", x.SoKyTu })
                });
            }
            catch (Exception ex) { return Json(new { Status = false, Message = ex.Message }); }
        }

        /// <summary>Nội dung đầy đủ của một phiên bản (id = "hientai" là bản đang dùng)</summary>
        [HttpGet]
        public IActionResult HuongDanPhienBanXem(string ma, string id)
        {
            try
            {
                if (!DuocSuaHuongDan()) return Json(new { Status = false, Message = KHONG_QUYEN_HD });
                if (id == "hientai")
                {
                    var m = GoiHuongDan<MODELS.HETHONG.HUONGDAN.MODELHuongDan>(URL_API.HUONGDAN_GETBYMA, new MODELS.HETHONG.HUONGDAN.PostHuongDanMaRequest { Ma = ChuanMa(ma) });
                    return m == null ? Json(new { Status = false, Message = "Không tìm thấy tài liệu." }) : Json(new { Status = true, Data = Doi(m) });
                }
                if (!Guid.TryParse(id, out var pbId)) return Json(new { Status = false, Message = "Phiên bản không hợp lệ." });
                var v = (GoiHuongDan<List<MODELS.HETHONG.HUONGDAN.MODELHuongDanPhienBan>>(URL_API.HUONGDAN_PHIENBAN, new MODELS.HETHONG.HUONGDAN.PostHuongDanMaRequest { Ma = ChuanMa(ma), Id = pbId }) ?? new()).FirstOrDefault();
                if (v == null) return Json(new { Status = false, Message = "Không tìm thấy phiên bản." });
                return Json(new { Status = true, Data = new { v.Ma, v.TieuDe, v.Nhom, v.MoTa, NoiDung = v.NoiDung ?? "", CapNhat = DinhDang(v.NgayTao), NguoiCapNhat = v.NguoiTao, v.GhiChu, v.PhienBan } });
            }
            catch (Exception ex) { return Json(new { Status = false, Message = ex.Message }); }
        }

        /// <summary>Khôi phục: id rỗng = khôi phục tài liệu đã xóa; id = phiên bản cũ thành bản đang dùng (số hiệu mới)</summary>
        [HttpPost]
        [ValidateAntiForgeryToken]
        public IActionResult HuongDanKhoiPhuc(string ma, string? id)
        {
            try
            {
                if (!DuocSuaHuongDan()) return Json(new { Status = false, Message = KHONG_QUYEN_HD });
                Guid? pbId = Guid.TryParse(id, out var g) ? g : null;
                var m = GoiHuongDan<MODELS.HETHONG.HUONGDAN.MODELHuongDan>(URL_API.HUONGDAN_KHOIPHUC, new MODELS.HETHONG.HUONGDAN.PostHuongDanKhoiPhucRequest { Ma = ChuanMa(ma), PhienBanId = pbId });
                XoaBoNhoHuongDan();
                return m == null ? Json(new { Status = false, Message = "Không khôi phục được." }) : Json(new { Status = true, Data = TomTat(Doi(m)) });
            }
            catch (Exception ex) { return Json(new { Status = false, Message = ex.Message }); }
        }

        /// <summary>Tài liệu đã xóa — để khôi phục</summary>
        [HttpGet]
        public IActionResult HuongDanDaXoa()
        {
            try
            {
                if (!DuocSuaHuongDan()) return Json(new { Status = false, Message = KHONG_QUYEN_HD });
                var ds = GoiHuongDan<List<MODELS.HETHONG.HUONGDAN.MODELHuongDan>>(URL_API.HUONGDAN_GETLIST, new MODELS.HETHONG.HUONGDAN.PostHuongDanGetListRequest { DaXoa = true, CoNoiDung = false }) ?? new();
                return Json(new { Status = true, Data = ds.OrderByDescending(x => x.NgayXoa).Select(x => new { x.Ma, x.TieuDe, Id = "", XoaLuc = DinhDang(x.NgayXoa), x.SoPhienBan, SoHieu = x.PhienBan }) });
            }
            catch (Exception ex) { return Json(new { Status = false, Message = ex.Message }); }
        }
        #endregion
    }
}
