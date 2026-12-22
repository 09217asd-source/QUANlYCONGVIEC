using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DUAN.QUANLYCONGVIEC.Requests;
using MODELS.DUAN.QUANLYDUAN.Dtos;
using MODELS.DUAN.QUANLYDUAN.Requests;
using MODELS.DUAN.QUANLYDUAN_BAOCAOHOANTHANHHOPDONG.Requests;
using MODELS.DUAN.QUANLYDUAN_BAOCAOKIEMTHU.Requests;
using MODELS.DUAN.QUANLYDUAN_BBKIEMPHANMEMNOIBOTRUOCKHICAIDAT.Requests;
using MODELS.DUAN.QUANLYDUAN_BIENBANBANGIAOMANGUON.Requests;
using MODELS.DUAN.QUANLYDUAN_BIENBANNGHIEMTHU.Requests;
using MODELS.DUAN.QUANLYDUAN_BIENBANNGHIEMTHUCAIDAT.Requests;
using MODELS.DUAN.QUANLYDUAN_BIENBANXACNHANHDSD.Requests;
using MODELS.DUAN.QUANLYDUAN_CVDENGHITRIENKHAIKIEMTHU.Requests;
using MODELS.DUAN.QUANLYDUAN_KEHOACHTRIENKHAITAPHUAN.Requests;
using MODELS.DUAN.QUANLYDUAN_KEHOACHVANHANHTHUNGHIEM.Requests;
using MODELS.DUAN.QUANLYDUAN_KEHOACHXAYDUNG.Requests;
using MODELS.DUAN.QUANLYDUAN_KICHBANVANHANHTHUNGHIEM.Requests;
using MODELS.DUAN.QUANLYDUAN_VATTUTHIETBIPHANMEM.Requests;
using MODELS.DUAN.TRANGTHAICONGVIEC.Dtos;
using MODELS.DUAN.TRANGTHAICONGVIEC.Request;
using MODELS.HETHONG;
using MODELS.HETHONG.TAIKHOAN.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.DUAN
{
    public partial class QuanLyDuAnController : BaseController<QuanLyDuAnController>
    {
        private readonly IHttpContextAccessor _contextAccessor;
        public QuanLyDuAnController(IHttpContextAccessor contextAccessor)
        {
            _contextAccessor = contextAccessor;

        }
        public IActionResult Index(Guid? id)
        {
            var breadcrumbs = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Quản lý dự án", Url = "#", IsActive = true  }

            };

            ViewData["Breadcrumbs"] = breadcrumbs;
            var tabs = new List<MODELS.HETHONG.TAB.Tab>
            {
                new MODELS.HETHONG.TAB.Tab { Id = "QuanLyDuAn", Name = "Quản lý dự án", ControllerName = "QuanLyDuAn" ,ActionName="IndexTab"},


                new MODELS.HETHONG.TAB.Tab { Id = "ThongKeKetQuaCongViecDuan", Name = "Kết quả", ControllerName = "ThongKeKetQuaCongViecDuan" ,ActionName="IndexTab" },
                new MODELS.HETHONG.TAB.Tab { Id = "ThongKeKetQuaCongViecDuan", Name = "Chi tiết", ControllerName = "ThongKeKetQuaCongViecDuan" ,ActionName="IndexTabCT" },



            };

            ViewData["tabs"] = tabs;
            ViewBag.GiaiDoanId = id ?? Guid.Empty;
            // Các tab mang từ Theo dõi dự án (Sơ đồ, Hồ sơ, Hồ sơ mẫu, Chi phí): cùng điều kiện quyền như TheoDoiDuAn
            ViewBag.XemChiPhi = GetPhanQuyen("dashboardtaichinhcontroller").IsXem
                || (GetPhanQuyen("quanlychicontroller").IsXem && GetPhanQuyen("quanlythucontroller").IsXem && GetPhanQuyen("payrollcontroller").IsXem);
            ViewBag.XemViec = GetPhanQuyen("quanlycongvieccontroller").IsXem;
            // 07/12/2026: dự án người đăng nhập CHỦ TRÌ → danh sách hiện nút Sửa / Xoá / Phân công trên đúng dòng đó (BE ChuTriQuyen kiểm lại)
            try { ViewBag.ChuTri = JsonConvert.SerializeObject(ChuTriDuocSua().Select(x => x.ToString().ToLowerInvariant())); } catch { ViewBag.ChuTri = "[]"; }
            // 08/12/2026 (A2): được VÀO danh sách theo vai trò = chủ trì ∪ quản lý chấm công (BE co-vao-ds-chutri) → gate tab Danh sách mở cho cả người chỉ quản lý chấm công
            try { var _vds = this.PostAPI(FE.Constants.URL_API.QUANLYDUAN_COVAODSCHUTRI, new { }); ViewBag.VaoDsChuTri = _vds.Status && string.Equals(Convert.ToString(_vds.Data), "true", StringComparison.OrdinalIgnoreCase); } catch { ViewBag.VaoDsChuTri = false; }

            // 09/12 tối: TOÀN QUYỀN dự án = CEO / admin HOẶC đủ Thêm∧Sửa∧Xoá màn (BE HasFullProjectControl kiểm lại)
            var _pq = GetPhanQuyen();
            try { var _u = GetUserName(); ViewBag.ToanQuyenDA = FE.Helpers.Common.LaToanQuyen(_u) || CeoHoacCo("duan_moiduancontroller") || (_pq.IsThem && _pq.IsCapNhat && _pq.IsXoa); } catch { ViewBag.ToanQuyenDA = false; }
            // 10/12: dự án được sửa theo vai trò (chủ trì ∪ quản lý chấm công) + Kế toán có quyền Sửa màn → chỉ sửa nhóm hợp đồng / tài chính (BE ChiGhiHopDong kiểm lại)
            ViewBag.SuaDuoc = "[]";
            if (ViewBag.ToanQuyenDA != true)
                try { var _sd = this.PostAPI(FE.Constants.URL_API.QUANLYDUAN_SUADUOCCUATOI, new { }); if (_sd.Status && _sd.Data != null) ViewBag.SuaDuoc = JsonConvert.SerializeObject(JsonConvert.DeserializeObject<List<Guid>>(JsonConvert.SerializeObject(_sd.Data))!.Select(x => x.ToString().ToLowerInvariant())); } catch { ViewBag.SuaDuoc = "[]"; }
            ViewBag.ChiHopDong = ViewBag.ToanQuyenDA != true && ViewBag.XemChiPhi == true && _pq.IsCapNhat;
            return View("~/Views/DuAn/QuanLyDuAn/Index.cshtml", _pq);
        }

        public IActionResult ProjectPartialView(Guid? id)
        {
            ViewBag.GiaiDoanId = id ?? Guid.Empty;
            ResponseData responseVTCV = this.PostAPI(URL_API.LOAICONGVIEC_GETALLFORCOMBOBOX, new GetAllRequest());
            var columnsVitricongviec = JsonConvert.DeserializeObject<List<MODELCombobox>>(responseVTCV.Data.ToString());
            ViewBag.columnsVitricongviec = columnsVitricongviec;


            var responseGiocongvtvl = this.PostAPI(URL_API.QUANLYDUAN_GETGIOCONGTHEOVITRIVIECLAM, new PostGioCongDuAnRequest());
            var resultGiocongvtvl = DocDsGioCong(responseGiocongvtvl);   // [04/12] API lỗi / không trả mảng → danh sách trống, trang vẫn mở
            ViewBag.listGioCongTheoVitriCongviec = resultGiocongvtvl;
            return PartialView("~/Views/DuAn/QuanLyDuAn/ProjectPartialView.cshtml", GetPhanQuyen());
        }
        [HttpPost]
        public IActionResult GetDashboardNhanSu(GetProjectWorkforceDashboardRequest param)
        {
            try
            {
                var user = _contextAccessor.HttpContext.User.Identity.Name;
                ResponseData responseUser = this.PostAPI(URL_API.TAIKHOAN_GETBYUSERNAME, new GetByUserNameRequest { UserName = user });
                MODELTaiKhoan resultUser = new();
                if (responseUser.Status)
                {
                    resultUser = JsonConvert.DeserializeObject<MODELTaiKhoan>(responseUser.Data.ToString());
                }
                if (resultUser != null)
                {
                    param.CurrentUserId = resultUser.Id;
                }
                else
                {
                    param.CurrentUserId = new Guid();
                }

                param.TextSearch = param.TextSearch?.Trim();

                ResponseData response = PostAPI(URL_API.QUANLYDUAN_GET_DASHBOARD_NHANSU, param);
                if (!response.Status) throw new Exception(response.Message);

                var data = JsonConvert.DeserializeObject<List<MODELProjectWorkforceDashboard>>(
                    Convert.ToString(response.Data) ?? "[]") ?? new List<MODELProjectWorkforceDashboard>();
                return Json(new { success = true, data });
            }
            catch (Exception ex)
            {
                return Json(new { success = false, message = "Lỗi tải thống kê nhân sự: " + ex.Message });
            }
        }

        public IActionResult GetTask([DataSourceRequest] DataSourceRequest request, GetByIdRequest param)
        {
            try
            {
                var result = new List<MODELCongViecDuAn>();
                param ??= new GetByIdRequest();

                ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GETLIST_CONGVIEC_DUAN_FROM_BUOC, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    result = JsonConvert.DeserializeObject<List<MODELCongViecDuAn>>(response.Data.ToString());
                    dataSourceResult = result.ToDataSourceResult(request);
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


        public ActionResult GetTaskStatuses([DataSourceRequest] DataSourceRequest request, GetByIdRequest param)
        {
            try
            {
                var result = new List<MODELTrangThaiBuoc>();
                ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GETLIST_BUOC, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    result = JsonConvert.DeserializeObject<List<MODELTrangThaiBuoc>>(response.Data.ToString());
                    dataSourceResult = result.ToDataSourceResult(request);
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
        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, GetListQuanLyDuAnRequest param)
        {
            try
            {
                var result = new List<MODELQuanLyDuAn>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELQuanLyDuAn>>(dataResult.Data.ToString());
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


        #region Thong ke Tong
        public IActionResult Tong()
        {
            var result = new List<MODELQuanLyDuAn>();
            GetListQuanLyDuAnRequest param = new GetListQuanLyDuAnRequest();
            ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GETLIST, param);

            if (response.Status)
            {
                var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                result = JsonConvert.DeserializeObject<List<MODELQuanLyDuAn>>(dataResult.Data.ToString());
                return Json(dataResult.TotalRow);
            }

            return Json(0);
        }
        #endregion


        #region thong ke cay du an
        public ActionResult FolderDuAn()
        {
            try
            {

                return PartialView("~/Views/DuAn/QuanLyDuAn/FolderDuAn.cshtml");
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }
        [HttpPost]
        public ActionResult GetListFolderDuAn(GetListQuanLyDuAnRequest param)
        {

            var response = this.PostAPI(URL_API.QUANLYDUAN_GETLIST_FOLLDER_DUAN, param);
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
        [HttpPost]
        public ActionResult GetListFolderGroup(GetListQuanLyDuAnRequest param)
        {
            ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GETLIST_FOLLDER_GROUP, param);

            if (response == null || response.Data == null)
            {
                return Json(new List<MODELCombobox>());
            }

            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
        [HttpPost]
        public ActionResult GetListFolderCongViec(GetListQuanLyDuAnRequest param)
        {
            ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GETLIST_FOLLDER_CONGVIEC, param);

            if (response == null || response.Data == null)
            {
                return Json(new List<MODELCombobox>());
            }

            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
        [HttpPost]
        public ActionResult GetListFolderFile(GetListQuanLyDuAnRequest param)
        {
            ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GETLIST_FOLLDER_FILE, param);

            if (response == null || response.Data == null)
            {
                return Json(new List<MODELCombobox>());
            }

            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
        #endregion

        public ActionResult PopupCongViec(Guid id)
        {
            try
            {
                MODELQuanLyDuAn obj = new();

                if (id != null)
                {
                    ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GETBYID, new { Id = id });

                    if (response.Status)
                    {
                        obj = JsonConvert.DeserializeObject<MODELQuanLyDuAn>(response.Data.ToString());
                    }
                }
                var config = FE.Helpers.Common.CauHinhGoc;
                ViewBag.HostBE = FE.Helpers.Common.TepTrinhDuyet(Request);   // 12/12/2026: tệp qua FE (sau đăng nhập)
                return PartialView("~/Views/DuAn/QuanLyDuAn/PopupCongViec.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        public ActionResult ShowViewPopup(Guid id)
        {
            try
            {
                PostQuanLyDuAnRequest obj = new();

                if (id != null)
                {
                    ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GETBYID, new { Id = id });

                    if (response.Status)
                    {
                        obj = JsonConvert.DeserializeObject<PostQuanLyDuAnRequest>(response.Data.ToString());
                    }
                }

                // 06/12/2026: popup Xem có nút «Sửa dự án» cho người có quyền cập nhật (trước đây Xem là ngõ cụt — người dùng tưởng không lưu được)
                try { ViewBag.CoSuaDuAn = QuyenTheoDuAn(FE.Helpers.Common.ToanQuyenCeo(GetPhanQuyen(), GetUserName()), id)?.IsCapNhat == true; } catch { ViewBag.CoSuaDuAn = false; }   // 07/12: + người chủ trì dự án
                // 06/12/2026: «Mô tả tiến độ (Leader)» — chỉ người chủ trì và ceo được cập nhật (BE HoatDongService.KiemChuTri chặn lại lần nữa)
                try { ViewBag.LaChuTri = string.Equals(GetUserName(), "ceo", StringComparison.OrdinalIgnoreCase) || (obj?.NguoiChuTriId != null && string.Equals(obj.NguoiChuTriId.ToString(), GetUserId(), StringComparison.OrdinalIgnoreCase)); } catch { ViewBag.LaChuTri = false; }
                // 06/12/2026: tab «Công việc» popup Xem (sb-duan-xem.js) lọc «Việc của tôi» theo tài khoản đang đăng nhập
                try { ViewBag.UserXem = GetUserName(); } catch { ViewBag.UserXem = ""; }
                ViewBag.XemHopDong = XemHopDongDuAn();   // 10/12: tab Đấu thầu & HĐ chỉ người xem được hợp đồng (BE DauThauHopDong kiểm lại)
                ViewBag.XemHoSo = XemHoSoDuAn();         // 11/12: tab Hồ sơ chỉ người xem được hồ sơ dự án — trước đây gọi /TheoDoiDuAn/HoSo cho mọi người → lỗi 403 ghi nhật ký
                return PartialView("~/Views/DuAn/QuanLyDuAn/PopupView.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }
        // Đọc JSON từ API, trả theo khuôn của màn hình
        private JsonResult DocJson<T>(string url, object thamSo)
        {
            ResponseData response = this.PostAPI(url, thamSo);
            return Json(new { IsSuccess = response.Status, response.Message, Data = response.Status && response.Data != null ? JsonConvert.DeserializeObject<T>(response.Data.ToString()) : default });
        }

        private JsonResult GhiJson(string url, object thamSo)
        {
            if (thamSo == null) return Json(new { IsSuccess = false, Message = "Dữ liệu không hợp lệ" });
            ResponseData response = this.PostAPI(url, thamSo);
            return Json(new { IsSuccess = response.Status, Message = response.Status ? response.Data?.ToString() : response.Message });
        }

        [HttpGet]
        public IActionResult QuyTrinh(Guid id) => DocJson<MODELS.DUAN.QUANLYDUAN.Dtos.MODELQuyTrinhDuAn>(URL_API.QUANLYDUAN_QUYTRINH, new { Id = id });

        [HttpGet]
        public IActionResult QuyTrinhMau(MODELS.DUAN.QUANLYDUAN.Dtos.LayMauQuyTrinhRequest param) => DocJson<MODELS.DUAN.QUANLYDUAN.Dtos.MODELQuyTrinhDuAn>(URL_API.QUANLYDUAN_QUYTRINHMAU, param);

        [HttpGet]
        public IActionResult QuyTrinhTongHop() => DocJson<MODELS.DUAN.QUANLYDUAN.Dtos.MODELQuyTrinhTongHop>(URL_API.QUANLYDUAN_QUYTRINHTONGHOP, new { });

        [HttpPost]
        public JsonResult LuuQuyTrinh([FromBody] MODELS.DUAN.QUANLYDUAN.Dtos.MODELQuyTrinhDuAn param) => GhiJson(URL_API.QUANLYDUAN_LUUQUYTRINH, param);

        [HttpPost]
        public JsonResult LuuMauQuyTrinh(MODELS.DUAN.QUANLYDUAN.Dtos.LuuMauQuyTrinhRequest param) => GhiJson(URL_API.QUANLYDUAN_LUUMAUQUYTRINH, param);

        [HttpPost]
        public JsonResult ApDungQuyTrinh([FromBody] MODELS.DUAN.QUANLYDUAN.Dtos.ApDungQuyTrinhRequest param) => GhiJson(URL_API.QUANLYDUAN_APDUNGQUYTRINH, param);

        // Định mức, quy trình, hồ sơ theo loại hợp đồng; truyền id dự án thì kèm phần chỉnh riêng
        [HttpGet]
        public IActionResult CauHinhHopDong(Guid? id) => DocJson<MODELS.TAICHINH.QUANLYCHI.Dtos.MODELCauHinhHopDong>(URL_API.QUANLYDUAN_CAUHINHHOPDONG, new { Id = id ?? Guid.Empty });

        [HttpPost]
        public JsonResult LuuCauHinh([FromBody] MODELS.TAICHINH.QUANLYCHI.Dtos.LuuCauHinhRequest param) => GhiJson(URL_API.QUANLYDUAN_LUUCAUHINH, param);

        // Chi phí dự án: nhân công quy đổi theo lương và các khoản chi, kèm chứng minh
        [HttpGet]
        public IActionResult ChiPhiCacDuAn() => DocJson<MODELS.TAICHINH.QUANLYCHI.Dtos.MODELChiPhiTongHop>(URL_API.QUANLYDUAN_CHIPHICACDUAN, new { });

        // Mọi tệp của công việc, dự án; kèm địa chỉ máy chủ tệp để xem trực tiếp
        // Bản đồ vị trí làm việc, chấm công theo khoảng ngày
        [HttpGet]
        public IActionResult ViTriThongKe(string loai, DateTime? tuNgay, DateTime? denNgay, bool caNhan = false) // sb-bando-canhan
        {
            ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_VITRITHONGKE, new MODELS.DUAN.QUANLYDUAN.Dtos.ViTriRequest { Loai = loai ?? "", TuNgay = tuNgay, DenNgay = denNgay, CaNhan = caNhan });
            return Json(new { IsSuccess = response.Status, response.Message, Data = response.Status && response.Data != null ? JsonConvert.DeserializeObject<MODELS.DUAN.QUANLYDUAN.Dtos.MODELViTriThongKe>(response.Data.ToString()) : null });
        }

        // Bản đồ chủ đầu tư
        [HttpGet]
        public IActionResult BanDoChuDauTu()
        {
            ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_BANDOCHUDAUTU, new GetAllRequest());
            return Json(new { IsSuccess = response.Status, response.Message, Data = response.Status && response.Data != null ? JsonConvert.DeserializeObject<List<MODELS.DUAN.QUANLYDUAN.Dtos.MODELChuDauTuBanDo>>(response.Data.ToString()) : null });
        }

        [HttpPost]
        public IActionResult LuuToaDoChuDauTu([FromBody] MODELS.DUAN.QUANLYDUAN.Dtos.LuuToaDoChuDauTuRequest param)
        {
            ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_LUUTOADOCHUDAUTU, param);
            return Json(new { IsSuccess = response.Status, Message = response.Status ? response.Data?.ToString() : response.Message });
        }

        // Vị trí đã lưu của công việc, dự án, chấm công
        [HttpGet]
        public IActionResult ViTri(string loai, Guid id)
        {
            ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_VITRI, new MODELS.DUAN.QUANLYDUAN.Dtos.ViTriRequest { Loai = loai ?? "", Id = id });
            return Json(new { IsSuccess = response.Status, response.Message, Data = response.Status && response.Data != null ? JsonConvert.DeserializeObject<List<MODELS.DUAN.QUANLYDUAN.Dtos.MODELViTri>>(response.Data.ToString()) : null });
        }

        [HttpPost]
        public IActionResult DemTep([FromBody] MODELS.DUAN.HOSODUAN.Dtos.DemTepRequest param)
        {
            if (param?.Ids == null || param.Ids.Count == 0) return Json(new { IsSuccess = true, Data = new Dictionary<string, int>() });
            return DocJson<Dictionary<string, int>>(URL_API.QUANLYDUAN_DEMTEP, param);
        }

        // Danh sách gọn cho màn Quản lý dự án và tab Biểu đồ: chỉ các cột hiển thị
        [HttpPost]
        public IActionResult DanhSach(GetListQuanLyDuAnRequest param, int trang = 1, int so = 300)
        {
            param.PageIndex = Math.Max(1, trang) - 1; param.RowPerPage = Math.Clamp(so, 1, 500); param.TextSearch = param.TextSearch?.Trim() ?? "";
            ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GETLIST, param);
            if (!response.Status || response.Data == null) return Json(new { IsSuccess = false, response.Message });
            var kq = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
            var ds = JsonConvert.DeserializeObject<List<MODELQuanLyDuAn>>(kq.Data?.ToString() ?? "[]", new JsonSerializerSettings { NullValueHandling = NullValueHandling.Ignore }) ?? new();
            return Json(new { IsSuccess = true, Tong = kq.TotalRow, Data = ds.Select(x => new { x.Id, x.MaDuAn, x.TenDuAn, x.NguoiChuTri, x.NguoiChuTriId, x.ChuDauTu, x.TrangThaiDuAnId, x.GiaiDoan, x.TongCV, x.TongGioCong, x.TongGioCongHoanThanh, x.TyLeHoanThanh, x.TienDo, x.ThoiGianBatDau, x.ThoiGianKetThuc, x.ThoiGianConLai, x.TinhThanh, x.TinhThanhId, x.LoaiHD, x.SoHopDong, x.DonViKyHD, x.GiaTriHD, x.SoTienThuChi, x.IsActived }) });
        }

        // Giờ công theo loại công việc: chỉ đọc khi người dùng mở các cột này
        [HttpPost]
        public async Task<IActionResult> GioCong()
        {
            var loai = this.PostAPIAsync(URL_API.LOAICONGVIEC_GETALLFORCOMBOBOX, new GetAllRequest()); var gio = this.PostAPIAsync(URL_API.QUANLYDUAN_GETGIOCONGTHEOVITRIVIECLAM, new PostGioCongDuAnRequest());
            var l = await loai; var g = await gio;
            if (!l.Status || !g.Status) return Json(new { IsSuccess = false, Message = l.Status ? g.Message : l.Message });
            return Json(new { IsSuccess = true, Loai = JsonConvert.DeserializeObject<List<MODELCombobox>>(l.Data?.ToString() ?? "[]").Select(x => new { x.Value, x.Text }), Gio = JsonConvert.DeserializeObject<List<MODELGetGioCongDuAn>>(g.Data?.ToString() ?? "[]").Select(x => new { x.Id, x.LoaiCongViecId, x.SoGioCong }) });
        }

        [HttpGet]
        // 05/12/2026: toanBo = mọi tệp toàn hệ thống (Hồ sơ chung › Tất cả tệp)
        public IActionResult TepTatCa(Guid? duAnId, Guid? congViecId, bool toanBo = false, bool daXoa = false, bool mau = false, bool khoDuAn = false)   // 14/12: khoDuAn = Kho hồ sơ dự án «Tất cả dự án»
        {
            ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_TEPTATCA, new { DuAnId = duAnId, CongViecId = congViecId, ToanBo = toanBo, DaXoa = daXoa, Mau = mau, KhoDuAn = khoDuAn });
            return Json(new { IsSuccess = response.Status, response.Message, Data = response.Status && response.Data != null ? JsonConvert.DeserializeObject<MODELS.DUAN.HOSODUAN.Dtos.MODELTepTatCa>(response.Data.ToString()) : null, May = GetBEFileUrl(), Toi = GetUserName() });   // 05/12: Toi = tài khoản đăng nhập → Hồ sơ chung mặc định «Của tôi»
        }

        [HttpGet]
        public IActionResult ChiPhiDuAn(Guid id) => DocJson<MODELS.TAICHINH.QUANLYCHI.Dtos.MODELChiPhiDuAn>(URL_API.QUANLYDUAN_CHIPHIDUAN, new { Id = id });

        // Sổ theo dõi nhúng trong màn hình dự án
        [HttpGet]
        public IActionResult SoTheoDoi(DateTime? tuNgay, DateTime? denNgay) => DocJson<List<MODELS.TAICHINH.QUANLYCHI.Dtos.MODELTrangSo>>(URL_API.QUANLYCHI_SOTHEODOI, new MODELS.TAICHINH.QUANLYCHI.Requests.BaoCaoLoiNhuanRequest { TuNgay = tuNgay, DenNgay = denNgay });

        [HttpGet]
        public IActionResult PhuongAn(Guid? id) => DocJson<MODELS.TAICHINH.QUANLYCHI.Dtos.MODELPhuongAnTongHop>(URL_API.QUANLYDUAN_PHUONGAN, new { Id = id ?? Guid.Empty });

        #region add new du an
        public ActionResult ShowInsertPopup()
        {
            try
            {
                PostQuanLyDuAnRequest obj = new();

                ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GETBYPOST, new { Id = Guid.Empty });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostQuanLyDuAnRequest>(response.Data.ToString());
                }

                ViewBag.XemHopDong = XemHopDongDuAn();   // 12/12: tab 2 «Giá trị hợp đồng» chỉ người xem được hợp đồng (BE sp_DUAN_HopDongGiaTri kiểm lại)
                ViewBag.CoSuaDuAn = true;
                return PartialView("~/Views/DuAn/QuanLyDuAn/PopupAddNew.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }
        [HttpPost]
        public JsonResult PostAddNew([DataSourceRequest] DataSourceRequest dataSourceRequest, PostQuanLyDuAnRequest param)
        {
            try
            {
                if (param != null && !param.IsEdit) ModelState.Remove(nameof(param.LoaiHopDongId));   // 12/12 hình 21: loại hợp đồng nhập ở bước 2, không bắt buộc khi tạo
                if (param != null && ModelState.IsValid)
                {
                    ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_InsertAddNew, param);
                    if (!response.Status)
                    {
                        return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
                    }
                }
                else
                {
                    return Json(new { IsSuccess = false, Message = CommonFunc.GetModelState(this.ModelState), Data = "" });
                }
                return Json(new { IsSuccess = true, Message = "", Data = param.IsEdit });
            }
            catch (Exception ex)
            {
                string message = "Lỗi cập nhật thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        #endregion

        #region update popup
        // 10/12/2026 — xem thông tin hợp đồng (= BE CanViewProjectContract): CEO / admin / toàn quyền QLDA (Thêm∧Sửa∧Xoá) HOẶC Kế toán (xem chi phí)
        private bool XemHopDongDuAn()
        {
            try
            {
                var u = GetUserName(); var pq = GetPhanQuyen();
                if (FE.Helpers.Common.LaToanQuyen(u) || CeoHoacCo("duan_moiduancontroller") || CoQuyenPhanCong("duan_hopdongcontroller") || (pq.IsThem && pq.IsCapNhat && pq.IsXoa)) return true;   // 12/12/2026 P1-1 đợt 2
                return GetPhanQuyen("dashboardtaichinhcontroller").IsXem
                    || (GetPhanQuyen("quanlychicontroller").IsXem && GetPhanQuyen("quanlythucontroller").IsXem && GetPhanQuyen("payrollcontroller").IsXem);
            }
            catch { return false; }
        }

        /// <summary>11/12/2026 — cùng điều kiện BE TheoDoiDuAnController.XemHoSo (Hồ sơ dự án ∨ Cây hồ sơ dự án, quyền Xem). Lỗi đọc quyền → true (để BE quyết, không ẩn nhầm).</summary>
        private bool XemHoSoDuAn()
        {
            try { return GetPhanQuyen("hosoduancontroller")?.IsXem == true || GetPhanQuyen("cayhosoduancontroller")?.IsXem == true; }
            catch { return true; }
        }

        public ActionResult ShowUpdatePopup(Guid id)
        {
            try
            {
                // Không lấy được dữ liệu thì báo lỗi, không mở form trống để khỏi lưu nhầm thành dự án mới
                ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GETBYPOST, new { Id = id, Gon = true });
                if (!response.Status || response.Data == null) throw new Exception(string.IsNullOrWhiteSpace(response.Message) ? "Không đọc được dự án." : response.Message);
                ViewBag.id = id;
                var obj = JsonConvert.DeserializeObject<PostQuanLyDuAnRequest>(response.Data.ToString());
                // 01/12/2026: popup SỬA luôn là dự án đã có — đặt IsEdit để tiêu đề, trường ẩn và luồng lưu không rơi về «Thêm dự án mới»
                if (obj != null) obj.IsEdit = true;

                ViewBag.XemHopDong = XemHopDongDuAn();   // 10/12: tab Đấu thầu & HĐ chỉ người xem được hợp đồng (BE DauThauHopDong kiểm lại)
                // 12/12/2026 — «Cập nhật dự án» dùng chung popup 3 tab với «Thêm dự án» (tệp mô tả «Cập nhật dư an.docx»: Thông tin chung ·
                // Giá trị hợp đồng · Kế hoạch thực hiện). Form đầy đủ cũ (PopupDetail) vẫn mở được qua ShowUpdatePopupDayDu («⋯ Thông tin khác»).
                try { ViewBag.CoSuaDuAn = QuyenTheoDuAn(FE.Helpers.Common.ToanQuyenCeo(GetPhanQuyen(), GetUserName()), id)?.IsCapNhat == true; } catch { ViewBag.CoSuaDuAn = true; }
                return PartialView("~/Views/DuAn/QuanLyDuAn/PopupAddNew.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        /// <summary>12/12/2026 — form cập nhật đầy đủ cũ (PopupDetail: kế hoạch xây dựng, biên bản, thành phần…) mở từ «⋯ Thông tin khác» của popup 3 tab.</summary>
        public ActionResult ShowUpdatePopupDayDu(Guid id)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GETBYPOST, new { Id = id, Gon = true });
                if (!response.Status || response.Data == null) throw new Exception(string.IsNullOrWhiteSpace(response.Message) ? "Không đọc được dự án." : response.Message);
                ViewBag.id = id;
                var obj = JsonConvert.DeserializeObject<PostQuanLyDuAnRequest>(response.Data.ToString());
                if (obj != null) obj.IsEdit = true;
                ViewBag.XemHopDong = XemHopDongDuAn();
                return PartialView("~/Views/DuAn/QuanLyDuAn/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        public ActionResult ShowPopupPhanCong(Guid id)
        {
            try
            {
                // Không lấy được dữ liệu thì báo lỗi, không mở form trống để khỏi lưu nhầm thành dự án mới
                ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GETBYPOST, new { Id = id, Gon = true });
                if (!response.Status || response.Data == null) throw new Exception(string.IsNullOrWhiteSpace(response.Message) ? "Không đọc được dự án." : response.Message);
                ViewBag.id = id;
                var obj = JsonConvert.DeserializeObject<PostQuanLyDuAnRequest>(response.Data.ToString());

                return PartialView("~/Views/DuAn/QuanLyDuAn/PopupPhanCong.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }
        #endregion
        #region post
        // Ô nào có trên form thì ghi ô đó; danh sách nhân sự rỗng vẫn tính là có gửi nhờ dấu TruongGui
        private void GhiTruongGui(PostQuanLyDuAnRequest param)
        {
            param.TruongGui = (param.TruongGui ?? new List<string>()).Concat(Request.Form.Keys).Distinct().ToList();
            if (!param.TruongGui.Contains(nameof(param.PhanCongNhanSu))) param.PhanCongNhanSu = null;
        }
        [HttpPost]
        public JsonResult Post([DataSourceRequest] DataSourceRequest dataSourceRequest, PostQuanLyDuAnRequest param, string? Json_ListChiPhiThucHien)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    ResponseData response;

                    // Phần form không gửi thì để null: máy chủ giữ nguyên dữ liệu đang lưu
                    static T? Doc<T>(string? json) where T : class => string.IsNullOrWhiteSpace(json) ? null : JsonConvert.DeserializeObject<T>(json);
                    GhiTruongGui(param);
                    param.KeHoachXayDung = Doc<List<POSTKeHoachXayDungRequest>>(param.KeHoachXayDungJSON);
                    param.ListChiPhiThucHien = Doc<List<PostChiPhiThucHienRequest>>(Json_ListChiPhiThucHien);
                    // Biên bản, báo cáo chỉ ghi khi thêm mới
                    if (!param.IsEdit)
                    {
                        param.VatTuThietBiPhanMem = Doc<POSTVatTuThietBiPhanMemRequest>(param.VatTuThietBiPhanMemJSON);
                        param.CvDeNghiTrienKhaiKiemThu = Doc<POSTCvDeNghiTrienKhaiKiemThuRequest>(param.CvDeNghiTrienKhaiKiemThuJSON);
                        param.BBKiemPhanMemNoiBo = Doc<POSTBBKiemPhanMemNoiBoTruocKhiCaiDatRequest>(param.BBKiemPhanMemNoiBoJSON);
                        param.KeHoachVanHanhThuNghiem = Doc<POSTKeHoachVanHanhThuNghiemRequest>(param.KeHoachVanHanhThuNghiemJSON);
                        param.KichBanVanHanhThuNghiem = Doc<POSTKichBanVanHanhThuNghiemRequest>(param.KichBanVanHanhThuNghiemJSON);
                        param.BaoCaoKiemThu = Doc<POSTQuanLyDuAn_BaoCaoKiemThuRequest>(param.BaoCaoKiemThuJSON);
                        param.BienBanNghiemThu = Doc<POSTQuanLyDuAn_BienBanNghiemThuRequest>(param.BienBanNghiemThuJSON);
                        param.BienBanNghiemThuCaiDat = Doc<POSTQuanLyDuAn_BienBanNghiemThuCaiDatRequest>(param.BienBanNghiemThuCaiDatJSON);
                        param.KeHoachTrienKhaiTapHuan = Doc<POSTQuanLyDuAn_KeHoachTrienKhaiTapHuanRequest>(param.KeHoachTrienKhaiTapHuanJSON);
                        param.BienBanXacNhanHDSD = Doc<POSTQuanLyDuAn_BienBanXacNhanHDSDRequest>(param.BienBanXacNhanHDSDJSON);
                        param.BienBanBanGiaoMaNguon = Doc<POSTQuanLyDuAn_BienBanBanGiaoMaNguonRequest>(param.BienBanBanGiaoMaNguonJSON);
                        param.BaoCaoHoanThanhHopDong = Doc<POSTQuanLyDuAn_BaoCaoHoanThanhHopDongRequest>(param.BaoCaoHoanThanhHopDongJSON);
                    }

                    if (param.IsEdit)
                    {
                        response = this.PostAPI(URL_API.QUANLYDUAN_UPDATE, param);
                    }
                    else
                    {
                        response = this.PostAPI(URL_API.QUANLYDUAN_INSERT, param);
                    }
                    if (!response.Status)
                    {
                        return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
                    }
                }
                else
                {
                    return Json(new { IsSuccess = false, Message = CommonFunc.GetModelState(this.ModelState), Data = "" });
                }
                return Json(new { IsSuccess = true, Message = "", Data = param.IsEdit });
            }
            catch (Exception ex)
            {
                string message = "Lỗi cập nhật thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }
        [HttpPost]
        public JsonResult PostPhanCongNhanSu([DataSourceRequest] DataSourceRequest dataSourceRequest, PostQuanLyDuAnRequest param)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    ResponseData response;


                    GhiTruongGui(param);
                    if (param.IsEdit)
                    {
                        response = this.PostAPI(URL_API.QUANLYDUAN_UpdateNhanSuDuAn, param);
                        if (!response.Status)
                        {
                            return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
                        }
                    }


                }
                else
                {
                    return Json(new { IsSuccess = false, Message = CommonFunc.GetModelState(this.ModelState), Data = "" });
                }
                return Json(new { IsSuccess = true, Message = "", Data = param.IsEdit });
            }
            catch (Exception ex)
            {
                string message = "Lỗi cập nhật thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }
        #endregion

        [HttpPost]
        public IActionResult KiemTraXoa(List<Guid> listSelectedId) => DocJson<List<MODELKiemTraXoaDuAn>>(URL_API.QUANLYDUAN_KIEMTRAXOA, new { ids = listSelectedId });

        [HttpPost]
        public JsonResult Delete([DataSourceRequest] DataSourceRequest dataSourceRequest, List<Guid> listSelectedId)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_DELETELIST, new { ids = listSelectedId }); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        public ActionResult GetAllComboBoxNew(GetListQuanLyCongViecRequest param)
        {
            ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GETALLCOMBOBOX_CONGVIEC, param);

            if (response == null || response.Data == null)
            {
                return Json(new List<MODELCombobox>()); // hoặc Json(null)
            }

            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }

        public ActionResult GetAllComboBox(GetAllRequest param)
        {
            var response = this.PostAPI(URL_API.QUANLYDUAN_GETALLCOMBOBOX, param);
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }

        public ActionResult GetAllComboBoxByCurrentUser(Guid? id)
        {
            if (id == null)
            {
                var user = _contextAccessor.HttpContext.User.Identity.Name;
                ResponseData responseUser = this.PostAPI(URL_API.TAIKHOAN_GETBYUSERNAME, new GetByUserNameRequest { UserName = user });
                MODELTaiKhoan resultUser = new();
                if (responseUser.Status)
                {
                    resultUser = JsonConvert.DeserializeObject<MODELTaiKhoan>(responseUser.Data.ToString());
                }
                if (resultUser != null)
                {
                    id = resultUser.Id;
                }
                else
                {
                    id = new Guid();
                }
            }
            var response = this.PostAPI(URL_API.QUANLYDUAN_GETALLCOMBOBOXBYCURRENTUSER, new { Id = id });
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }

        public ActionResult TongHopDuAn(Guid id)
        {
            try
            {
                GetByIdRequest param = new GetByIdRequest()
                {
                    Id = id,
                };
                var result = new List<MODELCongViecDuAn>();
                ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GETLIST_CONGVIEC_DUAN_FROM_BUOC, param);

                if (response.Status)
                {
                    result = JsonConvert.DeserializeObject<List<MODELCongViecDuAn>>(response.Data.ToString());
                }

                return PartialView("~/Views/DuAn/QuanLyDuAn/TongHopDuAn.cshtml", result);
            }
            catch (Exception ex)
            {

                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");

            }
        }

        #region Trang thai

        public ActionResult GetChuDauTu(GetListQuanLyDuAnRequest param)
        {

            var response = this.PostAPI(URL_API.QUANLYDUAN_GETCHUDAUTU, param);

            if (response == null || response.Data == null)
            {
                return Json(new List<MODELCombobox>());
            }
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }

        public ActionResult GetNguoiChuTri(GetListQuanLyDuAnRequest param)
        {

            var response = this.PostAPI(URL_API.QUANLYDUAN_GETNGUOICHUTRI, param);
            if (response == null || response.Data == null)
            {
                return Json(new List<MODELCombobox>());
            }


            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
        public IActionResult PhanLoaiBuocThucHien(string TrangThai)
        {
            ViewBag.TrangThai = TrangThai;
            return PartialView("~/Views/DuAn/QuanLyDuAn/PhanLoaiBuocThucHien.cshtml", GetPhanQuyen());
        }


        public ActionResult GetBuoc([DataSourceRequest] DataSourceRequest request, GetListQuanLyDuAnRequest param)
        {
            try
            {
                var result = new List<MODELTrangThaiBuocDuAn>();
                ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GETLIST_BUOC_DUAN, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    result = JsonConvert.DeserializeObject<List<MODELTrangThaiBuocDuAn>>(response.Data.ToString());
                    dataSourceResult = result.ToDataSourceResult(request);
                    dataSourceResult.Data = result.OrderBy(m => m.Ma).ToList();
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

        public IActionResult GetDanhSachDuAnTheoBuoc([DataSourceRequest] DataSourceRequest request, GetListQuanLyDuAnRequest param)
        {
            try
            {
                var result = new List<MODELDuAn>();
                param ??= new GetListQuanLyDuAnRequest();

                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GETLIST_DUAN_THEOBUOC, param);

                if (response == null || response.Data == null)
                {
                    return Json(new List<MODELDuAn>()); // hoặc Json(null)
                }

                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);

                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELDuAn>>(dataResult.Data.ToString());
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
        #region Grant Get danh sach du an
        public IActionResult Grant()
        {
            return PartialView("~/Views/DuAn/QuanLyDuAn/Grant.cshtml");
        }

        public ActionResult GrantList([DataSourceRequest] DataSourceRequest request, GetListQuanLyDuAnRequest param)
        {
            try
            {

                var result = new List<MODELQuanLyDuAn>();
                param.TextSearch ??= "";
                ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GETLIST_DUAN, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    result = JsonConvert.DeserializeObject<List<MODELQuanLyDuAn>>(response.Data.ToString());
                    var ganttData = result.Select((p, index) => new MODELTaskGantt
                    {
                        Id = p.Id,
                        Title = p.TenDuAn,
                        Start = p.ThoiGianBatDau,
                        End = p.ThoiGianKetThuc,
                        ParentId = null, // Nếu có phân cấp, hãy chỉnh lại chỗ này
                        Summary = false,
                        Expanded = true,
                        PercentComplete = (decimal)(p.TyLeHoanThanh ?? 0) / 100m,
                        OrderId = index + 1,
                        ChuDauTu = p.ChuDauTu,
                        NguoiChuTri = p.NguoiChuTri,
                        GiaiDoan = p.GiaiDoan,
                        Tinh = p.TinhThanh ?? p.Tinh
                    }).ToList();
                    dataSourceResult = ganttData.ToDataSourceResult(request);
                    dataSourceResult.Data = ganttData.ToList();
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

        public IActionResult GetById(GetByIdRequest request)
        {
            try
            {
                if (ModelState.IsValid)
                {
                    MODELQuanLyDuAn obj = new();

                    ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GETBYID, request);
                    if (!response.Status)
                    {
                        return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
                    }
                    else
                    {
                        obj = JsonConvert.DeserializeObject<MODELQuanLyDuAn>(response.Data.ToString());
                    }

                    return Json(new { IsSuccess = true, Data = obj });
                }
                else
                {
                    return Json(new { IsSuccess = false, Message = CommonFunc.GetModelState(this.ModelState), Data = "" });
                }
            }
            catch (Exception ex)
            {
                string message = "Lỗi lấy thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        //public ActionResult GetThongKeTrangThaiDuAn(GetListQuanLyDuAnRequest param)
        //{
        //    var response = this.PostAPI(URL_API.QUANLYDUAN_GETTHONGKETRANGTHAIDUAN, param);
        //    var result = JsonConvert.DeserializeObject<MODELThongKeTrangThai>(response.Data.ToString());
        //    return Json(result);
        //}
        //[HttpPost]
        public ActionResult GetThongKeTrangThaiDuAn(
    GetListQuanLyDuAnRequest param)
        {
            if (param == null)
            {
                return BadRequest(new
                {
                    message = "Tham số thống kê không hợp lệ."
                });
            }

            var response = this.PostAPI(
                URL_API.QUANLYDUAN_GETTHONGKETRANGTHAIDUAN,
                param);

            if (response?.Data == null)
            {
                return StatusCode(502, new
                {
                    message = "API không trả về dữ liệu thống kê dự án."
                });
            }

            var json = response.Data.ToString();

            if (string.IsNullOrWhiteSpace(json))
            {
                return StatusCode(502, new
                {
                    message = "Dữ liệu thống kê dự án bị rỗng."
                });
            }

            try
            {
                var result =
                    JsonConvert.DeserializeObject<MODELThongKeTrangThai>(json);

                if (result == null)
                {
                    return StatusCode(502, new
                    {
                        message = "Dữ liệu thống kê dự án không hợp lệ."
                    });
                }

                return Json(result);
            }
            catch (JsonException)
            {
                return StatusCode(502, new
                {
                    message = "Dữ liệu thống kê dự án không đúng định dạng."
                });
            }
        }

        #region GetTimelineGiaiDoan
        [HttpGet]
        public IActionResult GetTimelineGiaiDoan(Guid? id)
        {
            if (!id.HasValue || id == Guid.Empty)
                return BadRequest(new { success = false, message = "Id không hợp lệ." });

            try
            {
                var request = new GetByIdRequest { Id = id };

                var response = this.PostAPI(
                    URL_API.QUANLYDUAN_GETTIMELINEGIAIDOAN,
                    request
                );

                if (response?.Data == null)
                    return Ok(new
                    {
                        success = false,
                        message = "Không có dữ liệu."
                    });

                var result = JsonConvert.DeserializeObject<List<GiaiDoanTimelineDto>>(
                    response.Data.ToString()
                );

                return Ok(new
                {
                    success = true,
                    data = result ?? new List<GiaiDoanTimelineDto>()
                });
            }
            catch (Exception ex)
            {
                return StatusCode(500, new
                {
                    success = false,
                    message = ex.Message
                });
            }
        }

        [HttpGet]
        public IActionResult RenderTimelineGiaiDoan(Guid? id)
        {

            return PartialView("~/Views/Shared/PartialTemplates/GetTimelineGiaiDoan.cshtml", id);
        }

        #endregion



        #region GetProjectCardDto
        public IActionResult GetProjectCardDto(GetAllRequest request)
        {

            ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GETPROJECTCARDDTO, request);
            List<ProjectCardDto> result = new List<ProjectCardDto>();
            try
            {
                if (response.Status)
                {
                    result = JsonConvert.DeserializeObject<List<ProjectCardDto>>(response.Data.ToString());
                }
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult
                {
                    Errors = "Lỗi tải danh sách: " + ex.Message
                });
            }

            return PartialView("~/Views/DuAn/TheoDoiDuAn/ListTask.cshtml", result);
        }
        public ActionResult GetProjectCardCounts(GetAllRequest param)
        {
            var response = this.PostAPI(URL_API.QUANLYDUAN_GETPROJECTCARDCOUNTS, param);
            var result = JsonConvert.DeserializeObject<ProjectCardCountsDto>(response.Data.ToString());
            return Json(result);
        }

        public ActionResult GetBoardTimeline(Guid? id)
        {
            var response = this.PostAPI(URL_API.QUANLYDUAN_GETBOARDTIMELINE, new { id = id });
            var result = JsonConvert.DeserializeObject<BoardResponse>(response.Data.ToString());
            return Json(result);
        }

        #endregion

        // [04/12] Giờ công theo vị trí việc làm: chỉ nhận mảng; lỗi / dữ liệu khác → rỗng (trước đây làm sập cả trang danh sách dự án)
        private static List<MODELGetGioCongDuAn> DocDsGioCong(ResponseData r)
        {
            try
            {
                var s = r != null && r.Status ? r.Data?.ToString() : null;
                if (string.IsNullOrWhiteSpace(s) || !s.TrimStart().StartsWith("[")) return new List<MODELGetGioCongDuAn>();
                return JsonConvert.DeserializeObject<List<MODELGetGioCongDuAn>>(s) ?? new List<MODELGetGioCongDuAn>();
            }
            catch { return new List<MODELGetGioCongDuAn>(); }
        }

        #region ListDetail
        public IActionResult ListDetail(GetAllRequest request)
        {

            ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GETPROJECTCARDDTO, request);
            List<ProjectCardDto> result = new List<ProjectCardDto>();
            try
            {
                if (response.Status)
                {
                    result = JsonConvert.DeserializeObject<List<ProjectCardDto>>(response.Data.ToString());
                }
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult
                {
                    Errors = "Lỗi tải danh sách: " + ex.Message
                });
            }

            return PartialView("~/Views/DuAn/TheoDoiDuAn/ListDetail.cshtml", result);
        }
        #endregion
        #region  LoadTask
        [HttpGet]
        public IActionResult GetTask()
        {
            return PartialView("~/Views/DuAn/TheoDoiDuAn/Task.cshtml");
        }
        #endregion
        #region  LoadList
        [HttpGet]
        public IActionResult List(Guid? id)
        {

            ViewBag.GiaiDoanId = id ?? Guid.Empty;
            ResponseData responseVTCV = this.PostAPI(URL_API.LOAICONGVIEC_GETALLFORCOMBOBOX, new GetAllRequest());
            var columnsVitricongviec = JsonConvert.DeserializeObject<List<MODELCombobox>>(responseVTCV.Data.ToString());
            ViewBag.columnsVitricongviec = columnsVitricongviec;


            var responseGiocongvtvl = this.PostAPI(URL_API.QUANLYDUAN_GETGIOCONGTHEOVITRIVIECLAM, new PostGioCongDuAnRequest());
            var resultGiocongvtvl = DocDsGioCong(responseGiocongvtvl);   // [04/12] API lỗi / không trả mảng → danh sách trống, trang vẫn mở
            ViewBag.listGioCongTheoVitriCongviec = resultGiocongvtvl;

            return PartialView("~/Views/DuAn/QuanLyDuAn/List.cshtml", GetPhanQuyen());
        }
        #endregion


        #region GetTimelineGroupNgay

        public IActionResult GetTimelineGroupNgay([DataSourceRequest] DataSourceRequest request, GetListQuanLyDuAnRequest param)
        {
            try
            {
                var result = new List<MODELTimelineGroupNgayDto>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;



                ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GETTIMELINEGROUPNGAY, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELTimelineGroupNgayDto>>(dataResult.Data.ToString());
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


        #region

        public IActionResult GetTimelineGroupNgayDetail([DataSourceRequest] DataSourceRequest request, GetListQuanLyDuAnRequest param)
        {
            try
            {
                var result = new List<MODELTimelineGroupNgayDto>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;



                ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GETTIMELINEGROUPNGAYDETAIL, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELTimelineGroupNgayDto>>(dataResult.Data.ToString());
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




        #region GetCongViecStatusOptionsDuAnListCongViec

        public IActionResult GetCongViecStatusOptionsDuAnListCongViec(
    [DataSourceRequest] DataSourceRequest request,
    PostTrangThaiCongViecGetListPagingRequest param)
        {
            try
            {
                param ??= new PostTrangThaiCongViecGetListPagingRequest();
                param.TextSearch = param.TextSearch?.Trim() ?? string.Empty;

                ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GETCONGVIECSTATUSOPTIONDUANLISTCONGVIEC, param);

                if (response == null || response.Data == null)
                    return Json(new List<MODELTimelineGroupNgayDto>().ToDataSourceResult(request));

                if (!response.Status)
                    throw new Exception(response.Message);

                // ✅ response.Data là ARRAY -> deserialize list trực tiếp
                var result = JsonConvert.DeserializeObject<List<MODELTimelineGroupNgayDto>>(response.Data.ToString())
                             ?? new List<MODELTimelineGroupNgayDto>();

                // ✅ DataSourceResult đúng chuẩn Kendo
                var dsResult = result.ToDataSourceResult(request);
                dsResult.Total = result.Count; // nếu không có paging server
                dsResult.Data = result;

                return Json(dsResult);
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult
                {
                    Errors = "Lỗi tải danh sách: " + ex.Message
                });
            }
        }

        public ActionResult GetCongViecStatusOptionsDuAn([DataSourceRequest] DataSourceRequest request, PostTrangThaiCongViecGetListPagingRequest param)
        {
            try
            {
                var result = new List<MODELTrangThaiCongViec>();
                ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GETCONGVIECSTATUSOPTIONDUAN, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    result = JsonConvert.DeserializeObject<List<MODELTrangThaiCongViec>>(response.Data.ToString());
                    dataSourceResult = result.ToDataSourceResult(request);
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
        #region GetAllNamDuAn
        public ActionResult GetAllNamDuAn()
        {
            try
            {
                var apiRes = this.PostAPI(URL_API.QUANLYDUAN_GETALLNAMDUAN, new GetAllRequest());

                // ✅ Nếu API null hoặc lỗi thì trả fallback năm hiện tại
                if (apiRes == null || apiRes.Status == false || apiRes.Data == null)
                {
                    var y = DateTime.Now.Year;
                    var fallback = new List<MODELCombobox>
            {
                new MODELCombobox { Value = y.ToString(), Text = y.ToString() }
            };
                    return Json(fallback);
                }

                // ✅ Data có thể là JArray / object / string
                var json = apiRes.Data.ToString();
                if (string.IsNullOrWhiteSpace(json))
                {
                    var y = DateTime.Now.Year;
                    return Json(new List<MODELCombobox> {
                new MODELCombobox { Value = y.ToString(), Text = y.ToString() }
            });
                }

                var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(json) ?? new List<MODELCombobox>();

                // ✅ Nếu API trả rỗng, vẫn trả fallback
                if (result.Count == 0)
                {
                    var y = DateTime.Now.Year;
                    result.Add(new MODELCombobox { Value = y.ToString(), Text = y.ToString() });
                }

                return Json(result);
            }
            catch (Exception ex)
            {
                // ✅ Trả lỗi chi tiết ra client để anh nhìn thấy ngay (dev)
                Response.StatusCode = 500;
                return Json(new
                {
                    Status = false,
                    Message = ex.Message,
                    Detail = ex.ToString()
                });
            }
        }
        #endregion

        #region GetAllNamDuAn
        public ActionResult GetAllNguoiChuTri()
        {
            try
            {
                var apiRes = this.PostAPI(URL_API.QUANLYDUAN_GETALLNGUOICHUTRI, new GetAllRequest());

                // ✅ Nếu API null hoặc lỗi thì trả fallback năm hiện tại
                if (apiRes == null || apiRes.Status == false || apiRes.Data == null)
                {
                    var y = DateTime.Now.Year;
                    var fallback = new List<MODELCombobox>
            {
                new MODELCombobox { Value = y.ToString(), Text = y.ToString() }
            };
                    return Json(fallback);
                }

                // ✅ Data có thể là JArray / object / string
                var json = apiRes.Data.ToString();
                if (string.IsNullOrWhiteSpace(json))
                {
                    var y = DateTime.Now.Year;
                    return Json(new List<MODELCombobox> {
                new MODELCombobox { Value = y.ToString(), Text = y.ToString() }
            });
                }

                var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(json) ?? new List<MODELCombobox>();

                // ✅ Nếu API trả rỗng, vẫn trả fallback
                if (result.Count == 0)
                {
                    var y = DateTime.Now.Year;
                    result.Add(new MODELCombobox { Value = y.ToString(), Text = y.ToString() });
                }

                return Json(result);
            }
            catch (Exception ex)
            {
                // ✅ Trả lỗi chi tiết ra client để anh nhìn thấy ngay (dev)
                Response.StatusCode = 500;
                return Json(new
                {
                    Status = false,
                    Message = ex.Message,
                    Detail = ex.ToString()
                });
            }
        }
        #endregion



        #region GetLisUserThamGiaDuAn
        public ActionResult GetLisUserThamGiaDuAn(Guid? id)
        {

            var response = this.PostAPI(URL_API.QUANLYDUAN_GETLISTUSERTHAMGIADUAN, new { Id = id });
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);

        }

        public ActionResult GetLisUserThamGiaDuAn_LowerCase(Guid? id)
        {

            var response = this.PostAPI(URL_API.QUANLYDUAN_GETLISTUSERTHAMGIADUAN, new { Id = id });
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString() ?? "[]");
            if (result != null && result.Any())
            {
                foreach (var item in result)
                {
                    item.Value = item.Value?.ToLower();
                }
            }
            return Json(result);

        }
        #endregion



        #region DuAnTrackingPage
        public IActionResult DuAnTracking(Guid id)
        {
            if (id == Guid.Empty)
                return Content("id không hợp lệ");
            ProjectInfoVm data = new ProjectInfoVm();

            ResponseData response = this.PostAPI(
                URL_API.QUANLYDUAN_GETPROJECTINFOASYNC,
                new { Id = id }
            );

            if (response == null || !response.Status || response.Data == null)
            {
                return Json(new
                {
                    success = false,
                    message = response?.Message ?? "Không lấy được dữ liệu.",
                    data = new ProjectInfoVm()
                });
            }

            data = JsonConvert.DeserializeObject<ProjectInfoVm>(response.Data.ToString())
                   ?? new ProjectInfoVm();

            return PartialView("~/Views/Shared/PartialTemplates/_DuAnTracking.cshtml", data);
        }







        [HttpGet]
        public IActionResult GetDashboard(Guid? id)
        {

            try
            {
                DuAnTrackingDashboardVm data = new DuAnTrackingDashboardVm();

                ResponseData response = this.PostAPI(
                    URL_API.QUANLYDUAN_GETDASHBOARDASYNC,
                    new { Id = id }
                );

                if (response == null || !response.Status || response.Data == null)
                {
                    return Json(new
                    {
                        success = false,
                        message = response?.Message ?? "Không lấy được dữ liệu.",
                        data = new DuAnTrackingDashboardVm()
                    });
                }

                data = JsonConvert.DeserializeObject<DuAnTrackingDashboardVm>(response.Data.ToString())
                       ?? new DuAnTrackingDashboardVm();

                return Json(new
                {
                    success = true,
                    message = "",
                    data = data
                });
            }
            catch (Exception ex)
            {
                return Json(new
                {
                    success = false,
                    message = "Lỗi tải danh sách: " + ex.Message,
                    data = new DuAnTrackingDashboardVm()
                });
            }


        }


        public IActionResult GetTaskList([DataSourceRequest] DataSourceRequest request, GetListQuanLyDuAnRequest param)
        {
            try
            {
                param.PageIndex = request.Page <= 0 ? 0 : request.Page - 1;
                param.RowPerPage = request.PageSize <= 0 ? 20 : request.PageSize;

                ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GETTASKLISTASYNC, param);

                if (response == null || response.Data == null)
                {
                    return Json(new DataSourceResult
                    {
                        Data = new List<ProjectTaskVm>(),
                        Total = 0,
                        Errors = "Refresh F5"
                    });
                }

                if (!response.Status)
                {
                    return Json(new DataSourceResult
                    {
                        Data = new List<ProjectTaskVm>(),
                        Total = 0,
                        Errors = response.Message
                    });
                }

                var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString() ?? "");
                var result = dataResult?.Data == null
                    ? new List<ProjectTaskVm>()
                    : JsonConvert.DeserializeObject<List<ProjectTaskVm>>(dataResult.Data.ToString() ?? "") ?? new List<ProjectTaskVm>();

                return Json(new DataSourceResult
                {
                    Data = result,
                    Total = dataResult?.TotalRow ?? 0
                });
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult
                {
                    Data = new List<ProjectTaskVm>(),
                    Total = 0,
                    Errors = "Lỗi tải danh sách: " + ex.Message
                });
            }
        }

        [HttpGet]
        public IActionResult GetTaskDetail(GetListQuanLyDuAnRequest param)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GETTASKDETAILSASYNC, param);

                if (response == null || !response.Status || response.Data == null)
                {
                    return Json(new List<ProjectTaskDetailVm>());
                }

                var data = JsonConvert.DeserializeObject<List<ProjectTaskDetailVm>>(response.Data.ToString() ?? "")
                           ?? new List<ProjectTaskDetailVm>();

                return Json(data);
            }
            catch
            {
                return Json(new List<ProjectTaskDetailVm>());
            }
        }



        public IActionResult DuAnDashboard(Guid id)
        {
            if (id == Guid.Empty)
                return Content("Id không hợp lệ");

            return PartialView("~/Views/Shared/PartialTemplates/_DuAnDashboard.cshtml", id);
        }
        public IActionResult ProjectAnalytics(Guid id)
        {
            if (id == Guid.Empty)
                return Content("id không hợp lệ");
            ProjectInfoVm data = new ProjectInfoVm();

            ResponseData response = this.PostAPI(
                URL_API.QUANLYDUAN_GETPROJECTINFOASYNC,
                new { Id = id }
            );

            if (response == null || !response.Status || response.Data == null)
            {
                return Json(new
                {
                    success = false,
                    message = response?.Message ?? "Không lấy được dữ liệu.",
                    data = new ProjectInfoVm()
                });
            }

            data = JsonConvert.DeserializeObject<ProjectInfoVm>(response.Data.ToString())
                   ?? new ProjectInfoVm();

            return PartialView("~/Views/Shared/PartialTemplates/_ProjectAnalytics.cshtml", data);
        }


        [HttpGet]
        public IActionResult GetAnalyticsDashboard(Guid id)
        {
            try
            {
                var response = this.PostAPI(URL_API.QUANLYDUAN_GetAnalyticsDashboardAsync, new { Id = id });

                if (response == null || !response.Status || response.Data == null)
                {
                    return Json(new
                    {
                        success = false,
                        message = response?.Message ?? "Không lấy được dữ liệu."
                    });
                }

                var data = JsonConvert.DeserializeObject<ProjectAnalyticsDashboardVm>(response.Data.ToString() ?? "")
                           ?? new ProjectAnalyticsDashboardVm();

                return Json(new
                {
                    success = true,
                    data
                });
            }
            catch (Exception ex)
            {
                return Json(new
                {
                    success = false,
                    message = ex.Message
                });
            }
        }
        #endregion


        #region Ext 
        [HttpPost]
        public IActionResult GetProjectExtra(
    [FromBody] ProjectExtraOpenRequest request)
        {
            var response = this.PostAPI(
                URL_API.QUANLYDUAN_GETEXT,
                request
            );

            if (!response.Status)
            {
                return Json(new
                {
                    IsSuccess = false,
                    Message = response.Message,
                    Data = new List<ProjectExtraRowModel>()
                });
            }

            var result =
                JsonConvert.DeserializeObject<
                    List<ProjectExtraRowModel>
                >(
                    response.Data?.ToString() ?? "[]"
                ) ?? new List<ProjectExtraRowModel>();

            return Json(new
            {
                IsSuccess = true,
                Message = "",
                Data = result
            });
        }

        [HttpPost]
        public IActionResult SaveProjectExtra(
            [FromBody] ProjectExtraSaveRequest request)
        {
            var response = this.PostAPI(
                URL_API.QUANLYDUAN_SAVEEXT,
                request
            );

            return Json(new
            {
                IsSuccess = response.Status,
                Message = response.Message,
                Data = response.Data
            });
        }

        [HttpPost]
        public ActionResult DeleteProjectExtra([FromBody] ProjectExtraOpenRequest request)
        {
            var response = this.PostAPI(URL_API.QUANLYDUAN_DELETEEXT, request);
            return Json(new { IsSuccess = true, Message = "", Data = response.Data });
        }

        [HttpPost]
        public IActionResult VerifyProjectExtraKey([FromBody] ProjectExtraVerifyRequest request)
        {
            var response = this.PostAPI(URL_API.QUANLYDUAN_VEREXT, request);
            return Json(new { IsSuccess = true, Message = "", Data = response.Data });
        }
        public IActionResult ProjectExtra(Guid duAnId)
        {

            PostQuanLyDuAnRequest obj = new();

            ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GETBYPOST, new { Id = duAnId });

            if (response.Status)
            {
                ViewBag.id = duAnId;
                obj = JsonConvert.DeserializeObject<PostQuanLyDuAnRequest>(response.Data.ToString());
            }

            return PartialView("~/Views/TaiChinh/QuanLyChi/ProjectExtDetail.cshtml", obj);
        }
        #endregion

        public ActionResult GetAllTrangThaiComboBox(GetAllRequest param)
        {
            var response = this.PostAPI(URL_API.QUANLYDUAN_GETALLCOMBOBOX_TRANGTHAI, param);
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
    }
}
