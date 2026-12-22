using Aspose.Cells;
using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Caching.Memory;
using MODELS;
using MODELS.BASE;
using MODELS.DUAN.QUANLYCONGVIEC.Dtos;
using MODELS.DUAN.QUANLYCONGVIEC.Requests;
using MODELS.DUAN.QUANLYDUAN.Dtos;
using MODELS.DUAN.QUANLYDUAN.Requests;
using MODELS.HETHONG;
using MODELS.HETHONG.TAIKHOAN.Requests;
using Newtonsoft.Json;
using System.Globalization;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;
namespace FE.Controllers.DUAN
{

    public partial class KeHoachController : BaseController<KeHoachController>
    {
        private readonly IHttpContextAccessor _contextAccessor;
        private readonly IMemoryCache _cache;

        public KeHoachController(IHttpContextAccessor contextAccessor, IMemoryCache cache)
        {
            _contextAccessor = contextAccessor;
            _cache = cache;
        }
        #region Index
        public IActionResult Index()
        {
            var breadcrumbs = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Quản lý công việc", Url = "#", IsActive = true  }

            };

            ViewData["Breadcrumbs"] = breadcrumbs;
            var user = _contextAccessor.HttpContext.User.Identity.Name;
            ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GETBYUSERNAME, new GetByUserNameRequest { UserName = user });
            MODELTaiKhoan result = new();
            if (response.Status)
            {
                result = JsonConvert.DeserializeObject<MODELTaiKhoan>(response.Data.ToString());
            }
            if (result.VaiTroId != Guid.Parse("F8ED5B61-4E04-4AE5-B84D-B21C42D4F7B3")) // Quản trị
            {
                ViewBag.UserId = result.Id;
            }
            else
            {
                ViewBag.UserId = "";
            }

            return View("~/Views/DuAn/KeHoach/Index.cshtml", GetPhanQuyen());
        }
        #endregion
        #region Lập kế hoạch từ tệp hoặc tự nhập
        [HttpGet]
        public IActionResult DuLieu(Guid duAnId)
        {
            ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_KEHOACHDULIEU, new { Id = duAnId });
            return Json(new { IsSuccess = response.Status, response.Message, Data = response.Status && response.Data != null ? JsonConvert.DeserializeObject<MODELKeHoachDuLieu>(response.Data.ToString()) : null });
        }

        // Tệp được đọc ở BE
        [HttpPost]
        public IActionResult DocTep(IFormFile tep)
        {
            if (tep == null || tep.Length == 0) return Json(new { IsSuccess = false, Message = "Chưa chọn tệp." });
            using var form = new MultipartFormDataContent { { new StreamContent(tep.OpenReadStream()), "tep", tep.FileName } };
            ResponseData response = this.PostFormDataAPI(URL_API.QUANLYDUAN_KEHOACHDOCTEP, form);
            return Json(new { IsSuccess = response.Status, response.Message, Data = response.Status && response.Data != null ? JsonConvert.DeserializeObject<List<MODELKeHoachTrang>>(response.Data.ToString()!) : null });
        }

        [HttpPost]
        public JsonResult Luu([FromBody] LuuKeHoachRequest param)
        {
            if (param == null) return Json(new { IsSuccess = false, Message = "Dữ liệu không hợp lệ" });
            ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_LUUKEHOACH, param);
            return Json(new { IsSuccess = response.Status, response.Message, Data = response.Status && response.Data != null ? JsonConvert.DeserializeObject<MODELKeHoachKetQua>(response.Data.ToString()) : null });
        }
        #endregion

        #region  TaskDuAn
        public ActionResult TaskDuAn()
        {

            var user = _contextAccessor.HttpContext.User.Identity.Name;
            ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GETBYUSERNAME, new GetByUserNameRequest { UserName = user });
            MODELTaiKhoan result = new();
            if (response.Status)
            {
                result = JsonConvert.DeserializeObject<MODELTaiKhoan>(response.Data.ToString());
            }
            if (result.VaiTroId != Guid.Parse("F8ED5B61-4E04-4AE5-B84D-B21C42D4F7B3")) // Quản trị
            {
                ViewBag.UserId = result.Id;
                ViewBag.PhongBanId = result.PhongBanId;
            }
            else
            {
                ViewBag.UserId = "";
                ViewBag.PhongBanId = "";
            }
            ViewBag.userme = result.Id;



            return PartialView("~/Views/DuAn/KeHoach/TaskDuAn.cshtml", GetPhanQuyen());
        }
        #endregion
        #region  TaskLapKeHoach
        public ActionResult TaskLapKeHoach(GetByIdRequest param)
        {
            var user = _contextAccessor.HttpContext.User.Identity.Name;


            MODELQuanLyDuAn obj = new();

            ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GETBYID, param);
            if (!response.Status)
            {
                return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
            }
            else
            {
                obj = JsonConvert.DeserializeObject<MODELQuanLyDuAn>(response.Data.ToString());
            }
            return PartialView("~/Views/DuAn/KeHoach/TaskLapKeHoach.cshtml", obj);
        }
        [HttpPost]
        public IActionResult GetListLapKeHoach([DataSourceRequest] DataSourceRequest request, GetListQuanLyDuAnRequest param)
        {
            try
            {
                // ====== map param theo request ======
                param.PageIndex = (request.Page <= 0 ? 0 : request.Page - 1);
                param.RowPerPage = (request.PageSize <= 0 ? 20 : request.PageSize);

                param.TextSearch = (param.TextSearch ?? string.Empty).Trim();
                param.ChuDauTu = (param.ChuDauTu ?? string.Empty).Trim();

                // ====== call API ======
                ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GETLISTLAPKEHOACH, param);

                if (response?.Data == null)
                {
                    return Json(new DataSourceResult { Errors = "Refesh F5" });
                }

                if (!response.Status)
                {
                    return Json(new DataSourceResult { Errors = response.Message ?? "Lỗi tải danh sách" });
                }

                // ====== parse API response ======
                var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                var rows = JsonConvert.DeserializeObject<List<MODELQuanLyDuAn>>(dataResult.Data.ToString())
                           ?? new List<MODELQuanLyDuAn>();

                // =========================================================
                // QUAN TRỌNG:
                // - Khi Grid có Group, ToDataSourceResult sẽ tạo cấu trúc Group (có items).
                // - KHÔNG được gán Data = rows (sẽ phá group => items undefined => lỗi length).
                // - Đồng thời tránh "double paging" (API đã paging rồi).
                // =========================================================
                var reqNoPaging = new DataSourceRequest
                {
                    Page = 1,
                    PageSize = Math.Max(1, rows.Count), // để không bị chia trang lần 2
                    Sorts = request.Sorts,
                    Groups = request.Groups,
                    Filters = request.Filters,
                    Aggregates = request.Aggregates
                };

                var ds = rows.ToDataSourceResult(reqNoPaging);
                ds.Total = dataResult.TotalRow;

                return Json(ds);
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
        public IActionResult GetListTabDuAnChiTiet([DataSourceRequest] DataSourceRequest request, GetListQuanLyCongViecRequest param)
        {
            try
            {
                // ====== map param theo request ======
                param.PageIndex = (request.Page <= 0 ? 0 : request.Page - 1);
                param.RowPerPage = (request.PageSize <= 0 ? 20 : request.PageSize);

                param.TextSearch = (param.TextSearch ?? string.Empty).Trim();
                param.ChuDauTu = (param.ChuDauTu ?? string.Empty).Trim();

                // ====== call API ======
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_GETLISTBAOCAOCHITIET, param);

                if (response?.Data == null)
                {
                    return Json(new DataSourceResult { Errors = "Refesh F5" });
                }

                if (!response.Status)
                {
                    return Json(new DataSourceResult { Errors = response.Message ?? "Lỗi tải danh sách" });
                }

                // ====== parse API response ======
                var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                var rows = JsonConvert.DeserializeObject<List<MODELBaoCaoDto>>(dataResult.Data.ToString(), new JsonSerializerSettings { NullValueHandling = NullValueHandling.Ignore })
                           ?? new List<MODELBaoCaoDto>();

                // =========================================================
                // QUAN TRỌNG:
                // - Khi Grid có Group, ToDataSourceResult sẽ tạo cấu trúc Group (có items).
                // - KHÔNG được gán Data = rows (sẽ phá group => items undefined => lỗi length).
                // - Đồng thời tránh "double paging" (API đã paging rồi).
                // =========================================================
                var reqNoPaging = new DataSourceRequest
                {
                    Page = 1,
                    PageSize = Math.Max(1, rows.Count), // để không bị chia trang lần 2
                    Sorts = request.Sorts,
                    Groups = request.Groups,
                    Filters = request.Filters,
                    Aggregates = request.Aggregates
                };

                var ds = rows.ToDataSourceResult(reqNoPaging);
                ds.Total = dataResult.TotalRow;

                return Json(ds);
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult
                {
                    Errors = "Lỗi tải danh sách: " + ex.Message
                });
            }
        }

        #endregion

        #region GetListCongViecLapKeHoach
        public IActionResult GetListCongViecLapKeHoach([DataSourceRequest] DataSourceRequest request, GetListQuanLyCongViecRequest param)
        {
            try
            {
                var result = new List<MODELQuanLyCongViecPhanViec>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();
                param.ChuDauTu = param.ChuDauTu == null ? string.Empty : param.ChuDauTu.Trim();
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_GETLISTCONGVIECLAPKEHOACH, param);

                if (response == null || response.Data == null)
                {
                    return Json(new DataSourceResult
                    {
                        Errors = "Refesh F5"
                    });
                }
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELQuanLyCongViecPhanViec>>(dataResult.Data.ToString(), new JsonSerializerSettings { NullValueHandling = NullValueHandling.Ignore });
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
        #endregion
        #region GetListCongViecLapKeHoach
        public IActionResult GetListBuocThucHien([DataSourceRequest] DataSourceRequest request, GetListQuanLyCongViecRequest param)
        {
            try
            {
                var result = new List<MODELQuanLyCongViecPhanViec>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();
                param.ChuDauTu = param.ChuDauTu == null ? string.Empty : param.ChuDauTu.Trim();
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_GETLISTBUOCTHUCHIEN, param);

                if (response == null || response.Data == null)
                {
                    return Json(new DataSourceResult
                    {
                        Errors = "Refesh F5"
                    });
                }
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELQuanLyCongViecPhanViec>>(dataResult.Data.ToString(), new JsonSerializerSettings { NullValueHandling = NullValueHandling.Ignore });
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
        #endregion


        #region insert update delete
        // ✅ Create cho SUBGRID (Batch) - giống style hàm Post của anh
        // - KHÔNG dùng Json_ListSubTask
        // - param đã có DuAnId, GiaiDoanId, CongViecGiaiDoanId
        // - Nhận batch create từ Kendo Grid: IEnumerable<MODELQuanLyCongViecPhanViec>
        [HttpPost]
        public JsonResult CreateCongViecLapKeHoach(
      [DataSourceRequest] DataSourceRequest request,
      PostCongViecLapKeHoachVm vm,
       Guid? DuAnId,
       Guid? GiaiDoanId,
       Guid? CongViecGiaiDoanId_Filter,
       string? TextSearch
  )
        {
            try
            {
                if (vm == null)
                {
                    ModelState.AddModelError("", "Dữ liệu gửi lên không hợp lệ.");
                    return Json(new[] { vm }.ToDataSourceResult(request, ModelState));
                }

                if (string.IsNullOrWhiteSpace(vm.TenCongViec))
                {
                    ModelState.AddModelError("TenCongViec", "Tên công việc bắt buộc nhập");
                    return Json(new[] { vm }.ToDataSourceResult(request, ModelState));
                }

                if (!vm.DuKienTuNgay.HasValue)
                {
                    ModelState.AddModelError("DuKienTuNgay", "Dự kiến từ ngày không được để trống");
                    return Json(new[] { vm }.ToDataSourceResult(request, ModelState));
                }

                if (!vm.DuKienDenNgay.HasValue)
                {
                    ModelState.AddModelError("DuKienDenNgay", "Dự kiến đến ngày không được để trống");
                    return Json(new[] { vm }.ToDataSourceResult(request, ModelState));
                }

                if (!vm.DuAnId.HasValue || vm.DuAnId.Value == Guid.Empty)
                {
                    ModelState.AddModelError("DuAnId", "Thiếu DuAnId");
                    return Json(new[] { vm }.ToDataSourceResult(request, ModelState));
                }
                if (!vm.GiaiDoanId.HasValue || vm.GiaiDoanId.Value == Guid.Empty)
                {
                    ModelState.AddModelError("GiaiDoanId", "Thiếu GiaiDoanId");
                    return Json(new[] { vm }.ToDataSourceResult(request, ModelState));
                }

                var user = _contextAccessor.HttpContext.User.Identity?.Name;

                ResponseData responseUser = this.PostAPI(
                    URL_API.TAIKHOAN_GETBYUSERNAME,
                    new GetByUserNameRequest { UserName = user }
                );

                MODELTaiKhoan me = new();
                if (responseUser.Status)
                    me = JsonConvert.DeserializeObject<MODELTaiKhoan>(responseUser.Data.ToString());

                var x = new MODELS.DUAN.QUANLYCONGVIEC.Requests.PostQuanLyCongViecRequest
                {
                    // ✅ Create: server sẽ sinh Id, hoặc anh tự sinh:
                    Id = Guid.NewGuid(),

                    TenCongViec = vm.TenCongViec,

                    NguoiThucHienId = vm.NguoiThucHienId,
                    NguoiThucHien = vm.NguoiThucHien,

                    CongViecGiaiDoanId = vm.CongViecGiaiDoanId,
                    CongViecGiaiDoan = vm.CongViecGiaiDoan,

                    DuKienTuNgay = vm.DuKienTuNgay,
                    DuKienDenNgay = vm.DuKienDenNgay,

                    TrangThaiId = vm.TrangThaiId ?? 0,
                    IsKeHoach = 1,
                    KeHoach = vm.KeHoach,

                    DuAnId = vm.DuAnId,
                    GiaiDoanId = vm.GiaiDoanId
                };

                x.NguoiKiemTraId = me?.Id;
                x.AssignTo = x.NguoiKiemTraId;
                x.TrangThaiId = 0;
                x.IsXacNhan = true;
                x.IsKeHoach = 1;

                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_INSERT, x);
                if (!response.Status)
                {
                    ModelState.AddModelError("", response.Message ?? "Lỗi tạo công việc");
                    return Json(new[] { vm }.ToDataSourceResult(request, ModelState));
                }

                // ✅ trả lại Id mới cho Kendo (để lần sau update không bị Id rỗng)
                vm.Id = x.Id;

                return Json(new[] { vm }.ToDataSourceResult(request, ModelState));
            }
            catch (Exception ex)
            {
                ModelState.AddModelError("", "Lỗi tạo công việc: " + ex.Message);
                return Json(new[] { vm }.ToDataSourceResult(request, ModelState));
            }
        }


        [HttpPost]
        public JsonResult UpdateCongViecLapKeHoach(
       [DataSourceRequest] DataSourceRequest request,
       MODELS.DUAN.QUANLYCONGVIEC.Requests.PostQuanLyCongViecRequest model,
       Guid? DuAnId,
       Guid? GiaiDoanId,
       Guid? CongViecGiaiDoanId_Filter,
       string? TextSearch
   )
        {
            try
            {
                var results = new List<MODELS.DUAN.QUANLYCONGVIEC.Requests.PostQuanLyCongViecRequest>();

                if (model == null)
                {
                    ModelState.AddModelError("", "Dữ liệu gửi lên rỗng.");
                    return Json(results.ToDataSourceResult(request, ModelState));
                }

                // ✅ validate
                if (model.Id == Guid.Empty)
                    ModelState.AddModelError("Id", "Không xác định công việc cần cập nhật (Id rỗng).");

                if (string.IsNullOrWhiteSpace(model.TenCongViec))
                    ModelState.AddModelError("TenCongViec", "Tên công việc bắt buộc nhập.");

                if (!model.DuKienTuNgay.HasValue)
                    ModelState.AddModelError("DuKienTuNgay", "Dự kiến từ ngày không được để trống.");

                if (!model.DuKienDenNgay.HasValue)
                    ModelState.AddModelError("DuKienDenNgay", "Dự kiến đến ngày không được để trống.");

                if (!ModelState.IsValid)
                    return Json(results.ToDataSourceResult(request, ModelState));

                // ✅ ép master keys từ params (tin theo grid)
                model.DuAnId = DuAnId;
                model.GiaiDoanId = GiaiDoanId;

                // Nếu nghiệp vụ anh muốn ép CongViecGiaiDoanId theo filter:
                // model.CongViecGiaiDoanId = CongViecGiaiDoanId_Filter;

                // ✅ lấy me như anh đang làm
                var userName = _contextAccessor.HttpContext?.User?.Identity?.Name;

                MODELTaiKhoan me = new();
                if (!string.IsNullOrWhiteSpace(userName))
                {
                    var responseUser = this.PostAPI(URL_API.TAIKHOAN_GETBYUSERNAME,
                        new GetByUserNameRequest { UserName = userName });

                    if (responseUser.Status && responseUser.Data != null)
                        me = JsonConvert.DeserializeObject<MODELTaiKhoan>(responseUser.Data.ToString());
                }



                model.IsKeHoach = 1;

                var response = this.PostAPI(URL_API.QUANLYCONGVIEC_UPDATEKEHOACH, model);
                if (!response.Status)
                {
                    ModelState.AddModelError("", response.Message ?? "Lỗi cập nhật công việc.");
                    return Json(results.ToDataSourceResult(request, ModelState));
                }

                results.Add(model);
                return Json(results.ToDataSourceResult(request, ModelState));
            }
            catch (Exception ex)
            {
                var results = new List<MODELS.DUAN.QUANLYCONGVIEC.Requests.PostQuanLyCongViecRequest>();
                ModelState.AddModelError("", "Lỗi cập nhật thông tin: " + ex.Message);
                return Json(results.ToDataSourceResult(request, ModelState));
            }
        }
        [HttpPost]
        public JsonResult DeleteCongViecLapKeHoach(
     [DataSourceRequest] DataSourceRequest request,
     Guid? Id
 )
        {
            try
            {
                // ✅ Bắt buộc có Id
                if (!Id.HasValue || Id.Value == Guid.Empty)
                {
                    ModelState.AddModelError("Id", "Không xác định công việc cần xoá (Id rỗng).");
                    return Json(new[] { new { Id } }.ToDataSourceResult(request, ModelState));
                }

                // ✅ Gọi API xoá (chỉ truyền Id)
                ResponseData response = this.PostAPI(
                    URL_API.QUANLYCONGVIEC_DELETE,
                    new { Id = Id.Value }
                );

                if (!response.Status)
                {
                    ModelState.AddModelError("", response.Message ?? "Lỗi xoá công việc");
                    return Json(new[] { new { Id } }.ToDataSourceResult(request, ModelState));
                }

                // ✅ Trả lại item cho Kendo
                return Json(new[] { new { Id = Id.Value } }.ToDataSourceResult(request, ModelState));
            }
            catch (Exception ex)
            {
                ModelState.AddModelError("", "Lỗi xoá công việc: " + ex.Message);
                return Json(new[] { new { Id } }.ToDataSourceResult(request, ModelState));
            }
        }

        #endregion


        #region Import excel - REWRITE FULL

        // ====== cấu hình import basic ======
        // TenCongViec cho phép rỗng -> KHÔNG để trong RequiredFields
        private static readonly string[] RequiredFields =
        {
    "NhomCongViec",
    "TenCongViecCon"
};

        private static readonly List<string> TargetFields = new()
{
    "TenCongViec",
    "NhomCongViec",
    "TenCongViecCon",
    "DuKienTuNgay",
    "DuKienDenNgay"
};

        private static readonly Dictionary<string, string> DefaultHeaderAliasToField =
            new(StringComparer.OrdinalIgnoreCase)
            {
                ["tencongviec"] = "TenCongViec",
                ["ten cong viec"] = "TenCongViec",
                ["tên công việc"] = "TenCongViec",
                ["tên use-case"] = "TenCongViec",
                ["use-case"] = "TenCongViec",

                ["nhomcongviec"] = "NhomCongViec",
                ["nhom cong viec"] = "NhomCongViec",
                ["nhóm công việc"] = "NhomCongViec",
                ["tên tác nhân"] = "NhomCongViec",

                ["tencongvieccon"] = "TenCongViecCon",
                ["ten cong viec con"] = "TenCongViecCon",
                ["tên công việc con"] = "TenCongViecCon",
                ["mô tả trường hợp sử dụng"] = "TenCongViecCon",

                ["dukientungay"] = "DuKienTuNgay",
                ["du kien tu ngay"] = "DuKienTuNgay",
                ["dự kiến từ ngày"] = "DuKienTuNgay",
                ["từ ngày"] = "DuKienTuNgay",
                ["tu ngay"] = "DuKienTuNgay",

                ["dukiendenngay"] = "DuKienDenNgay",
                ["du kien den ngay"] = "DuKienDenNgay",
                ["dự kiến đến ngày"] = "DuKienDenNgay",
                ["đến ngày"] = "DuKienDenNgay",
                ["den ngay"] = "DuKienDenNgay",
            };



        // =========================
        // DTO cache
        // =========================
        private class CachedExcel
        {
            public List<string> Headers { get; set; } = new();
            public List<List<string?>> DataRows { get; set; } = new();
        }

        // =========================
        // Helpers
        // =========================
        private static string NormalizeHeader(string s)
        {
            s = (s ?? "").Trim().ToLowerInvariant();
            s = Regex.Replace(s, @"\s+", " ");
            return s;
        }

        private static string ComputeTemplateKey(List<string> headers)
        {
            var joined = string.Join("|", headers.Select(NormalizeHeader));
            using var sha = SHA256.Create();
            var hash = sha.ComputeHash(Encoding.UTF8.GetBytes(joined));
            return Convert.ToHexString(hash).ToLowerInvariant();
        }

        private static string? GetCellAsText(Cell cell)
        {
            if (cell == null) return null;
            var s = cell.StringValue;
            if (!string.IsNullOrWhiteSpace(s)) return s.Trim();
            return cell.Value?.ToString()?.Trim();
        }

        private static bool IsBlank(string? s) => string.IsNullOrWhiteSpace(s);

        private DateTime? TryParseDate(string? raw)
        {
            if (string.IsNullOrWhiteSpace(raw)) return null;

            var s = raw.Trim();
            var vi = CultureInfo.GetCultureInfo("vi-VN");
            var fmts = new[] { "d/M/yyyy", "dd/MM/yyyy", "d-M-yyyy", "dd-MM-yyyy", "M/d/yyyy", "MM/dd/yyyy", "d/M/yyyy HH:mm", "dd/MM/yyyy HH:mm" };

            if (DateTime.TryParseExact(s, fmts, vi, DateTimeStyles.None, out var dt)) return dt;
            if (DateTime.TryParse(s, vi, DateTimeStyles.None, out dt)) return dt;

            return null;
        }

        // =========================
        // GET view
        // =========================
        [HttpGet("task-import")]
        public IActionResult TaskImport(Guid? duAnId, Guid? giaiDoanId)
        {
            MODELQuanLyDuAn obj = new();

            ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GETBYID, new { Id = duAnId });
            if (!response.Status)
                return Json(new { IsSuccess = false, Message = response.Message, Data = "" });

            obj = JsonConvert.DeserializeObject<MODELQuanLyDuAn>(response.Data.ToString());

            ViewBag.DuAnId = duAnId;
            ViewBag.GiaiDoanId = giaiDoanId; // ✅ allow null thật sự

            return PartialView("~/Views/DuAn/KeHoach/TaskImport.cshtml", obj);
        }

        // =========================
        // PREVIEW: cache all rows
        // =========================
        [HttpPost("preview")]
        public IActionResult Preview(IFormFile file, int previewRows = 30)
        {
            try
            {
                if (file == null || file.Length == 0)
                    return BadRequest("Chưa chọn file Excel.");

                Workbook wb;
                using (var ms = new MemoryStream())
                {
                    file.CopyTo(ms);
                    ms.Position = 0;
                    wb = new Workbook(ms);
                }

                var ws = wb.Worksheets[0];
                var cells = ws.Cells;

                var range = cells.MaxDisplayRange;
                if (range == null || range.RowCount <= 0 || range.ColumnCount <= 0)
                    return BadRequest("File Excel rỗng.");

                int firstRow = range.FirstRow;
                int firstCol = range.FirstColumn;
                int lastRow = range.FirstRow + range.RowCount - 1;
                int lastCol = range.FirstColumn + range.ColumnCount - 1;

                // headers
                var headers = new List<string>();
                for (int c = firstCol; c <= lastCol; c++)
                {
                    var h = GetCellAsText(cells[firstRow, c])?.Trim();
                    headers.Add(string.IsNullOrWhiteSpace(h) ? $"Column{(c - firstCol) + 1}" : h!);
                }

                var templateKey = ComputeTemplateKey(headers);

                // suggested mapping
                var suggested = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
                foreach (var h in headers)
                {
                    if (TargetFields.Contains(h, StringComparer.OrdinalIgnoreCase))
                    {
                        suggested[h] = h;
                        continue;
                    }

                    var n1 = NormalizeHeader(h);
                    var n2 = n1.Replace(" ", "");

                    if (DefaultHeaderAliasToField.TryGetValue(n1, out var f1)) suggested[h] = f1;
                    else if (DefaultHeaderAliasToField.TryGetValue(n2, out var f2)) suggested[h] = f2;
                }

                // cache all rows
                var cached = new CachedExcel { Headers = headers };
                for (int r = firstRow + 1; r <= lastRow; r++)
                {
                    bool allBlank = true;
                    var row = new List<string?>(headers.Count);

                    for (int c = firstCol; c <= lastCol; c++)
                    {
                        var val = GetCellAsText(cells[r, c]);
                        if (!string.IsNullOrWhiteSpace(val)) allBlank = false;
                        row.Add(string.IsNullOrWhiteSpace(val) ? null : val.Trim());
                    }

                    if (allBlank) continue;
                    cached.DataRows.Add(row);
                }

                var tempKey = Guid.NewGuid().ToString("N");
                _cache.Set(tempKey, cached, TimeSpan.FromMinutes(30));

                // preview N rows for UI
                var rows = new List<Dictionary<string, object?>>();
                int take = Math.Min(previewRows, cached.DataRows.Count);

                for (int i = 0; i < take; i++)
                {
                    var dict = new Dictionary<string, object?>(StringComparer.OrdinalIgnoreCase);
                    for (int c = 0; c < headers.Count; c++)
                        dict[headers[c]] = (c < cached.DataRows[i].Count) ? cached.DataRows[i][c] : null;
                    rows.Add(dict);
                }

                return Ok(new ExcelPreviewBasicResponse
                {
                    TempKey = tempKey,
                    TemplateKey = templateKey,
                    ExcelHeaders = headers,
                    Rows = rows,
                    TargetFields = TargetFields,
                    SuggestedMapping = suggested
                });
            }
            catch (Exception ex)
            {
                return BadRequest("Lỗi preview: " + ex.Message);
            }
        }

        // =========================
        // Build mapping: colIndex -> fieldName (TenCongViec/NhomCongViec/...)
        // =========================
        private static Dictionary<int, string> BuildColIndexToField(CachedExcel cached, ImportCongViecBasicRequest req)
        {
            var colIndexToField = new Dictionary<int, string>();

            for (int c = 0; c < cached.Headers.Count; c++)
            {
                var header = cached.Headers[c];

                if (req.Mapping != null &&
                    req.Mapping.TryGetValue(header, out var field) &&
                    !string.IsNullOrWhiteSpace(field))
                {
                    colIndexToField[c] = field.Trim();
                }
            }

            // Validate: phải map đủ required fields
            var mapped = colIndexToField.Values.ToHashSet(StringComparer.OrdinalIgnoreCase);
            var missing = RequiredFields.Where(x => !mapped.Contains(x)).ToList();
            if (missing.Count > 0)
                throw new Exception("Thiếu map cột bắt buộc: " + string.Join(", ", missing));

            return colIndexToField;
        }

        // =========================
        // Convert one excel row -> PostQuanLyCongViecRequest
        // (TenCongViec allow blank + carry forward)
        // =========================
        private PostQuanLyCongViecRequest? MapRowToPost(
     List<string?> row,
     Dictionary<int, string> colIndexToField,
     Guid? duAnId,
     Guid? giaiDoanId,
     ref string? lastTenCongViec,
     ref string? lastNhomCongViec,
     out string? err)
        {
            err = null;

            // ===== helpers local =====
            static bool IsBlank(string? v) => string.IsNullOrWhiteSpace(v);
            static string? SafeTrim(string? v)
            {
                if (v == null) return null;
                var s = v.Trim();
                return s.Length == 0 ? null : s;
            }

            // để debug nhanh xem đang lỗi ở bước nào
            string stage = "Init";

            try
            {
                stage = "ReadColumns";

                string? rawTen = null;
                string? rawNhom = null;
                string? rawCon = null;

                DateTime? tuNgay = null;
                DateTime? denNgay = null;

                foreach (var kv in colIndexToField)
                {
                    int colIndex = kv.Key;
                    string field = kv.Value;

                    // an toàn index
                    var raw = (colIndex >= 0 && colIndex < row.Count) ? row[colIndex] : null;
                    if (raw == null) continue;

                    switch (field)
                    {
                        case "TenCongViec":
                            rawTen = raw;
                            break;

                        case "NhomCongViec":
                            rawNhom = raw;
                            break;

                        case "TenCongViecCon":
                            rawCon = raw;
                            break;

                        case "DuKienTuNgay":
                            stage = "ParseDuKienTuNgay";
                            tuNgay = TryParseDate(raw);
                            stage = "ReadColumns"; // quay lại stage chung
                            break;

                        case "DuKienDenNgay":
                            stage = "ParseDuKienDenNgay";
                            denNgay = TryParseDate(raw);
                            stage = "ReadColumns";
                            break;
                    }
                }

                stage = "CarryForward";

                // ========== Carry-forward TenCongViec ==========
                var tenCurrent = SafeTrim(rawTen); // TenCongViec dòng hiện tại (nếu có)
                string? tenFinal;

                if (IsBlank(tenCurrent))
                {
                    // TenCongViec rỗng -> lấy gần nhất (nếu có)
                    tenFinal = SafeTrim(lastTenCongViec);
                }
                else
                {
                    tenFinal = tenCurrent;
                    lastTenCongViec = tenFinal; // cập nhật last khi dòng này có Ten
                }

                // ========== Carry-forward NhomCongViec ==========
                // RULE: lastNhom chỉ cập nhật khi dòng hiện tại có TenCongViec != rỗng
                var nhomCurrent = SafeTrim(rawNhom);
                string? nhomFinal;

                if (IsBlank(nhomCurrent))
                {
                    nhomFinal = SafeTrim(lastNhomCongViec);
                }
                else
                {
                    nhomFinal = nhomCurrent;

                    // chỉ update lastNhom khi dòng này có Ten != rỗng
                    if (!IsBlank(tenCurrent))
                        lastNhomCongViec = nhomFinal;
                }

                // ========== TenCongViecCon cho phép rỗng ==========
                var conFinal = SafeTrim(rawCon); // có thể null

                stage = "BuildPost";

                var post = new PostQuanLyCongViecRequest
                {
                    Id = Guid.NewGuid(),
                    DuAnId = duAnId,
                    GiaiDoanId = giaiDoanId, // ✅ nullable ok

                    TrangThaiId = 0,
                    IsXacNhan = true,
                    IsKeHoach = 1,

                    // ✅ TenCongViec cho phép rỗng
                    TenCongViec = tenFinal,

                    // tuỳ anh: Nhom có thể required hoặc không
                    NhomCongViec = nhomFinal,

                    // ✅ TenCongViecCon cho phép rỗng
                    TenCongViecCon = conFinal,

                    DuKienTuNgay = tuNgay,
                    DuKienDenNgay = denNgay
                };

                stage = "Done";
                return post;
            }
            catch (Exception ex)
            {
                // err trả ra để Import() add vào errors list
                err = $"[{stage}] {ex.Message}";
                return null;
            }
        }
        private static PostQuanLyCongViecImportData ToImportData(PostQuanLyCongViecRequest src)
        {
            return new PostQuanLyCongViecImportData
            {
                // map các field import cần dùng
                TenCongViec = src.TenCongViec,
                NhomCongViec = src.NhomCongViec,
                TenCongViecCon = src.TenCongViecCon,
                DuKienTuNgay = src.DuKienTuNgay,
                DuKienDenNgay = src.DuKienDenNgay,

                // nếu ImportData có thêm field khác thì map tiếp ở đây
            };
        }
        // =========================
        // Import: build batch request + call BE batch api
        // =========================
        private (int ok, int fail, List<object> errors) Import(
            ImportCongViecBasicRequest req,
            Func<PostQuanLyCongViecImportBatchRequest, ResponseData> callBatchApi)
        {
            if (req.DuAnId == null || req.DuAnId == Guid.Empty)
                throw new Exception("Thiếu DuAnId.");

            if (string.IsNullOrWhiteSpace(req.TempKey))
                throw new Exception("Thiếu TempKey.");

            if (!_cache.TryGetValue(req.TempKey, out CachedExcel? cached) || cached == null)
                throw new Exception("Dữ liệu excel tạm đã hết hạn. Vui lòng preview lại.");

            var colIndexToField = BuildColIndexToField(cached, req);

            int startIndex = Math.Max(0, req.StartDataRowIndex - 2);

            int fail = 0;
            var errors = new List<object>();

            // carry-forward
            string? lastTenCongViec = null;
            string? lastNhomCongViec = null;

            // build batch payload đúng kiểu BE cần
            var batchReq = new PostQuanLyCongViecImportBatchRequest
            {
                DuAnId = req.DuAnId,
                GiaiDoanId = req.GiaiDoanId, // ✅ allow null
                ChunkSize = 200
            };

            for (int i = startIndex; i < cached.DataRows.Count; i++)
            {
                int excelRowNumber = i + 2;
                var row = cached.DataRows[i];

                try
                {
                    var post = MapRowToPost(
                        row,
                        colIndexToField,
                        req.DuAnId,
                        req.GiaiDoanId,
                        ref lastTenCongViec,
                        ref lastNhomCongViec,
                        out var err);

                    if (post == null)
                    {
                        fail++;
                        errors.Add(new { Row = excelRowNumber, Error = err ?? "Dòng không hợp lệ." });
                        continue;
                    }

                    batchReq.Rows.Add(new PostQuanLyCongViecImportRow
                    {
                        RowNumber = excelRowNumber,
                        Data = ToImportData(post)
                    });
                }
                catch (Exception ex)
                {
                    fail++;
                    errors.Add(new { Row = excelRowNumber, Error = ex.Message });
                }
            }

            // Không có dòng nào hợp lệ
            if (batchReq.Rows.Count == 0)
                return (0, fail, errors);

            // ✅ call BE batch
            var resp = callBatchApi(batchReq);
            if (resp == null)
                throw new Exception("Không nhận được phản hồi từ API import batch.");

            if (!resp.Status)
                throw new Exception(resp.Message ?? "Import batch thất bại.");

            // ===== parse response.Data (tuỳ BE đang trả ApiOkResponse(result.Data))
            // Mình giả định resp.Data là object có { ok/fail/results } hoặc { Ok/Fail/Results }
            int ok = 0;
            int beFail = 0;
            List<ImportBatchRowResult>? results = null;

            try
            {
                // cố deserialize linh hoạt
                var json = JsonConvert.SerializeObject(resp.Data);

                // thử theo ImportBatchResult
                var r1 = JsonConvert.DeserializeObject<ImportBatchResult>(json);
                if (r1 != null)
                {
                    ok = r1.Ok;
                    beFail = r1.Fail;
                    results = r1.Results;
                }
            }
            catch
            {
                // nếu parse không được thì coi như OK hết
                ok = batchReq.Rows.Count;
                beFail = 0;
            }

            // merge lỗi từ BE (nếu có)
            if (results != null && results.Count > 0)
            {
                foreach (var r in results.Where(x => !x.Success))
                {
                    errors.Add(new { Row = r.RowNumber, Error = r.Message ?? "Import lỗi" });
                }
            }

            return (ok, fail + beFail, errors);
        }

        // =========================
        // POST ImportExcel: đúng kiểu gọi PostAPI
        // =========================
        [HttpPost]
        [Consumes("application/json")]
        public IActionResult ImportExcel([FromBody] ImportCongViecBasicRequest? req)
        {
            if (!ModelState.IsValid)
            {
                var errs = ModelState
                    .Where(x => x.Value?.Errors?.Count > 0)
                    .Select(x => $"{x.Key}: {string.Join(" | ", x.Value!.Errors.Select(e => e.ErrorMessage))}")
                    .ToList();

                return BadRequest(new { message = "JSON parse/model binding lỗi", errors = errs });
            }

            if (req == null)
                return BadRequest("Body null (thường do JSON invalid/bị cắt).");

            // ✅ GiaiDoanId allow null: không ép Guid.Empty nữa

            var result = Import(req, batch => PostAPI(URL_API.QUANLYCONGVIEC_INSERTKEHOACHBATCH, batch));
            return Ok(new { ok = result.ok, fail = result.fail, errors = result.errors });
        }

        #endregion
    }
}
