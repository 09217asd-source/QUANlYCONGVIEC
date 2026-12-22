using MODELS.DUAN.GIOCONG;
using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DUAN.LICHSUCONGVIEC.Dtos;
using MODELS.DUAN.QUANLICONGVIEC_CHITIET.Dtos;
using MODELS.DUAN.QUANLICONGVIEC_CHITIET.Requests;
using MODELS.DUAN.QUANLYCONGVIEC.Dtos;
using MODELS.DUAN.QUANLYCONGVIEC.Requests;
using MODELS.DUAN.QUANLYDUAN.Requests;
using MODELS.HETHONG;
using MODELS.HETHONG.TAIKHOAN.Requests;
using MODELS.THONGKE.THONGKESOGIOCONG.Dtos;
using MODELS.THONGKE.THONGKESOGIOCONG.Requests;
using Newtonsoft.Json;
using Newtonsoft.Json.Linq;

namespace FE.Controllers.DUAN
{
    public partial class QuanLyCongViecController : BaseController<QuanLyCongViecController>
    {
        private readonly IHttpContextAccessor _contextAccessor;

        public QuanLyCongViecController(IHttpContextAccessor contextAccessor)
        {
            _contextAccessor = contextAccessor;
        }
        #region Chua phan loai
        public IActionResult Index(int? TrangThaiId)
        {
            var breadcrumbs = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Quản lý công việc", Url = "#", IsActive = true  }

            };

            ViewData["Breadcrumbs"] = breadcrumbs;
            MODELTaiKhoan result = NguoiDungNho();
            ViewBag.TrangThaiId = TrangThaiId;
            // Tối ưu tải trang (30/11/2026): dựng sẵn màn Phân việc ngay trong trang (trước đây trang tải xong mới gọi AJAX
            // /QuanLyCongViec/PhanViec — thêm 1 vòng ~1,5 giây + HTML 240KB). ViewBag giống hệt action PhanViec.
            ViewBag.userme = result?.UserName;
            ViewBag.UserId = result?.Id;
            ViewBag.PhongBanId = result?.PhongBanId;
            ViewBag.PhanViecSan = true;
            ViewBag.XemChamCong = new[] { "quanlychamcongcontroller", "dulieuchamcongcontroller", "chamcongtaihientruongcontroller", "chamcongcontroller" }.Any(x => GetPhanQuyen(x).IsXem);
            return View("~/Views/DuAn/QuanLyCongViec/Index.cshtml", GetPhanQuyen());
        }

        public IActionResult GetTongSoLuongCongViec(Guid? Id)
        {
            try
            {
                var tongSoCongViec = this.PostAPI(URL_API.QUANLYCONGVIEC_GETTONGSOCONGVIECTHEOUSER, new { taiKhoanId = Id });
                List<MODELTongSoCongViec> tongCongViec = [];
                if (tongSoCongViec.Status)
                {
                    tongCongViec = JsonConvert.DeserializeObject<List<MODELTongSoCongViec>>(tongSoCongViec.Data.ToString());
                    return Json(tongCongViec);
                }
                else
                {
                    throw new Exception(tongSoCongViec.Message);
                }
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult
                {
                    Errors = "Lỗi tải danh sách: " + ex.Message
                });
            }

        }

        public IActionResult GetTongSoGioCong(Guid? Id)
        {
            try
            {
                var tongSoCongViec = this.PostAPI(URL_API.QUANLYCONGVIEC_GETTONGSOGIOCONG, new { taiKhoanId = Id });
                var tongSoGioCong = new MODELTongSoGioCong();
                if (tongSoCongViec.Status)
                {
                    tongSoGioCong = JsonConvert.DeserializeObject<MODELTongSoGioCong>(tongSoCongViec.Data.ToString());
                    return Json(tongSoGioCong);
                }
                else
                {
                    throw new Exception(tongSoCongViec.Message);
                }
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult
                {
                    Errors = "Lỗi tải danh sách: " + ex.Message
                });
            }
        }
        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, GetListQuanLyCongViecRequest param)
        {
            try
            {
                var result = new List<MODELQuanLyCongViec>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_GETLIST, param);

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
                    result = JsonConvert.DeserializeObject<List<MODELQuanLyCongViec>>(dataResult.Data.ToString());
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



        public ActionResult ShowViewPopup(Guid id, bool IsDashboard = false)
        {
            try
            {
                PostQuanLyCongViecRequest obj = new();

                if (id != null)
                {
                    ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_GETBYPOST, new { Id = id });

                    if (response.Status)
                    {
                        obj = JsonConvert.DeserializeObject<PostQuanLyCongViecRequest>(response.Data.ToString());
                        obj.IsEdit = false;
                    }
                }
                var user = _contextAccessor.HttpContext.User.Identity.Name;
                ResponseData response1 = this.PostAPI(URL_API.TAIKHOAN_GETBYUSERNAME, new GetByUserNameRequest { UserName = user });
                MODELTaiKhoan result1 = new();
                if (response1.Status)
                {
                    result1 = JsonConvert.DeserializeObject<MODELTaiKhoan>(response1.Data.ToString());
                    ViewBag.UserId = result1.Id;
                }
                obj.IsDashBoard = IsDashboard;

                return PartialView("~/Views/DuAn/QuanLyCongViec/PopupView.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        // Âm thầm gửi vị trí truy cập (lúc đăng nhập) để lấy vị trí việc cho người cùng IP
        [HttpPost]
        public IActionResult LuuViTriTruyCap([FromBody] MODELS.DUAN.QUANLYDUAN.Dtos.LuuToaDoChuDauTuRequest param)
        {
            if (param == null || param.Lat == null || param.Lon == null) return Json(new { IsSuccess = false });
            ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_LUUVITRITRUYCAP, param);
            return Json(new { IsSuccess = response.Status });
        }

        // 30/11/2026: đo thời gian gọi BE khi mở popup công việc — xem ở DevTools › Network › (yêu cầu ShowInsert/ShowUpdatePopup) › Timing › Server Timing
        private void GhiServerTiming(string ten, double ms)
        {
            try { Response.Headers.Append("Server-Timing", ten + ";dur=" + Math.Round(ms, 1).ToString(System.Globalization.CultureInfo.InvariantCulture)); } catch { }
        }

        public ActionResult ShowInsertPopup(PostShowPopupInsertRequest request)
        {
            try
            {
                PostQuanLyCongViecRequest obj = new();

                var dongHo = System.Diagnostics.Stopwatch.StartNew();
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_GETBYPOST, new { Id = Guid.Empty });
                GhiServerTiming("be-getbypost", dongHo.Elapsed.TotalMilliseconds);
                // 30/11/2026: bỏ lệnh TAIKHOAN_GETBYUSERNAME (kết quả không dùng) — bớt 1 lượt gọi BE mỗi lần mở popup
                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostQuanLyCongViecRequest>(response.Data.ToString());
                    obj.DuAnId = request.DuAnId;
                    obj.GiaiDoanId = request.GiaiDoanId;
                    obj.CongViecGiaiDoanId = request.CongViecGiaiDoanId;
                    obj.IsRefresh = request.IsRefresh;
                    obj.TenCongViec = request.TenCongViec;
                    obj.NguoiKiemTraId = request.NguoiKiemTraId;
                    obj.GhiChu = request.GhiChu;
                    obj.YeuCauId = request.YeuCauId;
                    obj.TepDinhKemIDs = request.TepDinhKemIDs;
                    obj.IsDashBoard = request.IsDashboard;
                }
                ViewBag.UserId = obj.CurrentId.HasValue && obj.CurrentId.Value != Guid.Empty ? obj.CurrentId.Value.ToString() : GetUserId();
                return PartialView("~/Views/DuAn/QuanLyCongViec/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        public ActionResult ShowUpdatePopup(Guid id, bool IsDashboard = false)
        {
            try
            {
                PostQuanLyCongViecRequest obj = new();

                var dongHo = System.Diagnostics.Stopwatch.StartNew();
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_GETBYPOST, new { Id = id });
                GhiServerTiming("be-getbypost", dongHo.Elapsed.TotalMilliseconds);

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostQuanLyCongViecRequest>(response.Data.ToString());
                    obj.IsDashBoard = IsDashboard;
                }
                // 15/12/2026 P0-5: máy chủ lỗi / việc không còn → báo lỗi. Trước đây hiện form «Thêm mới» trống, dễ nhập nhầm thành việc mới.
                else throw new Exception("Không tải được công việc: " + (string.IsNullOrWhiteSpace(response.Message) ? "máy chủ chưa trả lời" : response.Message) + ". Đóng cửa sổ này rồi mở lại.");
                if (id != Guid.Empty && !obj.IsEdit) throw new Exception("Công việc này đã bị xoá hoặc bạn không xem được.");
                // 30/11/2026: Id người đăng nhập đã có trong model (CurrentId do BE GetByPost trả) → không gọi thêm TAIKHOAN_GETBYUSERNAME
                if (obj.CurrentId.HasValue && obj.CurrentId.Value != Guid.Empty) ViewBag.UserId = obj.CurrentId.Value;
                else
                {
                    var user = _contextAccessor.HttpContext.User.Identity.Name;
                    ResponseData response1 = this.PostAPI(URL_API.TAIKHOAN_GETBYUSERNAME, new GetByUserNameRequest { UserName = user });
                    if (response1.Status) ViewBag.UserId = JsonConvert.DeserializeObject<MODELTaiKhoan>(response1.Data.ToString()).Id;
                }

                return PartialView("~/Views/DuAn/QuanLyCongViec/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        [HttpPost]
        public JsonResult Post([DataSourceRequest] DataSourceRequest dataSourceRequest, PostQuanLyCongViecRequest param, string? Json_ListSubTask, string? LAT, string? LON)
        {
            try
            {
                // Xử lý culture vi-VN parse dấu '.' thành phân cách hàng nghìn
                if (!string.IsNullOrEmpty(LAT) && decimal.TryParse(LAT.Replace(',', '.'), System.Globalization.NumberStyles.Any, System.Globalization.CultureInfo.InvariantCulture, out var latVal))
                {
                    param.LAT = Math.Round(latVal, 8);
                }
                if (!string.IsNullOrEmpty(LON) && decimal.TryParse(LON.Replace(',', '.'), System.Globalization.NumberStyles.Any, System.Globalization.CultureInfo.InvariantCulture, out var lonVal))
                {
                    param.LON = Math.Round(lonVal, 8);
                }

                if (param != null && ModelState.IsValid)
                {
                    if (!string.IsNullOrEmpty(Json_ListSubTask))
                    {
                        //param.ListSubTask = JsonConvert.DeserializeObject<List<PostSubTaskRequests>>(Json_ListSubTask);
                        //param.listChiTiet = JsonConvert.DeserializeObject<List<PostChiTietCongViecRequest>>(Json_ListSubTask);
                        param.listCongViecChiTiet = JsonConvert.DeserializeObject<List<PostQuanLiCongViec_ChiTietRequest>>(Json_ListSubTask);
                        if (param.listCongViecChiTiet != null)
                        {
                            foreach (var item in param.listCongViecChiTiet)
                            {
                                if (item.LAT.HasValue) item.LAT = Math.Round(item.LAT.Value, 8);
                                if (item.LON.HasValue) item.LON = Math.Round(item.LON.Value, 8);
                            }
                        }
                    }
                    ResponseData response;
                    if (param.IsEdit)
                    {
                        response = this.PostAPI(URL_API.QUANLYCONGVIEC_UPDATE, param);
                    }
                    else
                    {
                        response = this.PostAPI(URL_API.QUANLYCONGVIEC_INSERT, param);
                    }
                    if (!response.Status)
                    {
                        return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
                    }
                    // 11/12/2026: trả kèm trạng thái xác nhận THẬT sau khi lưu (BE trả bản ghi đã cập nhật) — popup «Phê duyệt»
                    // dùng để báo rõ khi lưu xong mà việc vẫn chưa được phê duyệt (không phải quản lý/người duyệt), thay vì chỉ «đã cập nhật».
                    bool? daXacNhan = null;
                    string? ngayLui = null;
                    try
                    {
                        if (response.Data != null)
                        {
                            var jo = Newtonsoft.Json.Linq.JToken.Parse(response.Data.ToString());
                            var v = jo is Newtonsoft.Json.Linq.JObject o ? (o["IsXacNhan"] ?? o["isXacNhan"]) : null;
                            if (v != null && v.Type == Newtonsoft.Json.Linq.JTokenType.Boolean) daXacNhan = v.Value<bool>();
                            // 13/12/2026 — chủ dự án (P0-C): ngày bắt đầu sớm hơn mức cho phép (SYS_CONFIG.NgayNhapViecToiDa) máy chủ VẪN lùi,
                            // nhưng phải báo rõ — trước đây đổi âm thầm. So ngày gửi lên với ngày đã lưu.
                            var tu = jo is Newtonsoft.Json.Linq.JObject o2 ? (o2["DuKienTuNgay"] ?? o2["duKienTuNgay"]) : null;
                            if (!param.IsEdit && param.DuKienTuNgay.HasValue && tu != null && tu.Type != Newtonsoft.Json.Linq.JTokenType.Null
                                && DateTime.TryParse(tu.ToString(), out var tuLuu) && tuLuu.Date != param.DuKienTuNgay.Value.Date)
                                ngayLui = param.DuKienTuNgay.Value.ToString("dd/MM/yyyy") + " → " + tuLuu.ToString("dd/MM/yyyy");
                        }
                    }
                    catch { /* không đọc được → giữ null, FE coi như không biết */ }
                    return Json(new { IsSuccess = true, Message = "", Data = param.IsEdit, DaXacNhan = daXacNhan, NgayLui = ngayLui });
                }
                else
                {
                    return Json(new { IsSuccess = false, Message = CommonFunc.GetModelState(this.ModelState), Data = "" });
                }
            }
            catch (Exception ex)
            {
                string message = "Lỗi cập nhật thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        [HttpPost]
        public JsonResult Delete([DataSourceRequest] DataSourceRequest dataSourceRequest, List<Guid> listSelectedId)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_DELETELIST, new { ids = listSelectedId }); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }
        public ActionResult GetAllComboboxWithDuAn(PostQuanLyCongViecGetAllRequest param)
        {
            var response = this.PostAPI(URL_API.QUANLYCONGVIEC_GETALLCOMBOBOXWITHDUAN, param);
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
        public ActionResult GetAllComboBox(PostQuanLyCongViecGetAllRequest param)
        {
            var response = this.PostAPI(URL_API.QUANLYCONGVIEC_GETALLCOMBOBOX, param);
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
        public ActionResult GetAllComboBoxChiTietCongViec(GetByIdRequest request)
        {
            var response = this.PostAPI(URL_API.QUANLYCONGVIEC_GETCOMBOBOXBYCHITIETCV, request);
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
        public ActionResult GetComboBoxTrangThai(GetAllRequest param)
        {
            var response = this.PostAPI(URL_API.QUANLYCONGVIEC_GETCOMBOBOXTRANGTHAI, param);
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }

        /// <summary>
        /// Lọc trạng thái từ công việc
        /// </summary>
        /// <param name="param"></param>
        /// <returns></returns>
        public ActionResult GetComboBoxTrangThaiNew(GetListQuanLyCongViecRequest param)
        {

            ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_GETCOMBOBOXTRANGTHAINEW, param);

            if (response == null || response.Data == null)
            {
                return Json(new List<MODELCombobox>()); // hoặc Json(null)
            }

            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
        public ActionResult GetComboBoxTrangThaiBYUserName(GetAllRequest param)
        {
            var response = this.PostAPI(URL_API.QUANLYCONGVIEC_GETCOMBOBOXBYUSERNAME, param);
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
        #endregion

        #region Thong ke Tong

        public IActionResult Tong()
        {
            try
            {
                var response = this.PostAPI(URL_API.QUANLYCONGVIEC_TONG, new { });


                if (!response.Status || response.Data == null)
                {
                    return Json(new { Error = true, Message = "Không tìm thấy dữ liệu" });
                }


                var jsonData = Convert.ToString(response.Data);
                var data = string.IsNullOrEmpty(jsonData)
                    ? new List<MODELQuanLyCongViec>()
                    : JsonConvert.DeserializeObject<List<MODELQuanLyCongViec>>(jsonData) ?? new List<MODELQuanLyCongViec>();


                var model = new MODELQuanLyCongViecTK
                {
                    Tong = data.Count,
                    TongSoDongThang = data.FirstOrDefault()?.TongSoDongThang ?? 0
                };

                return Json(model);
            }
            catch (Exception ex)
            {
                return Json(new { Error = true, Message = ex.Message });
            }
        }


        #endregion

        #region ShowWorkHistory
        /// <summary>
        /// ShowWorkHistory
        /// </summary>
        /// <param name="id"></param>
        /// <returns></returns>
        /// 
        public ActionResult ShowWorkHistory(Guid id, bool IsDashboard = false)
        {
            ViewBag.IdCongViec = id;
            ViewBag.IsDashboard = IsDashboard;
            return PartialView("~/Views/DuAn/QuanLyCongViec/WorkHistory.cshtml");
        }
        [HttpPost]
        public JsonResult GetWorkHistory(Guid id)
        {
            try
            {
                List<MODELLichSuCongViec> obj = new();
                DataSourceResult dataSourceResult = new DataSourceResult();

                if (id != Guid.Empty)
                {
                    var response = this.PostAPI(URL_API.QUANLYCONGVIEC_LICHSUCONGVIEC, new { Id = id });

                    if (response.Status)
                    {
                        var datas = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                        obj = JsonConvert.DeserializeObject<List<MODELLichSuCongViec>>(datas.Data.ToString());

                        dataSourceResult.Data = obj;
                        dataSourceResult.Total = obj.Count;
                    }
                }

                return Json(dataSourceResult);
            }
            catch (Exception ex)
            {
                return Json(new { error = ex.Message });
            }
        }
        #endregion

        #region Danh sách công việc
        public ActionResult ChiTiet(PostQuanLyCongViecRequest request)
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
            }
            else
            {
                ViewBag.UserId = "";
            }
            ViewBag.TrangThaiId = request?.TrangThaiId ?? 86;
            return PartialView("~/Views/DuAn/QuanLyCongViec/ChiTiet.cshtml", GetPhanQuyen());
        }
        // Thông tin người dùng có từ lúc đăng nhập (bộ nhớ đệm), chỉ hỏi BE khi chưa có
        private MODELTaiKhoan NguoiDungNho()
        {
            MODELTaiKhoan? result = null;
            try { result = InfoHienHanh(new FE.Helpers.InMemoryCache().Get<string>(GetUserName() + "_info")) is string thongTin ? JsonConvert.DeserializeObject<MODELTaiKhoan>(thongTin) : null; } catch { }
            // bản ghi lúc đăng nhập có thể thiếu phòng ban hoặc thiếu Id (Guid rỗng) → hỏi lại BE.
            // 01/12/2026: thiếu Id làm window.__myId = Guid rỗng → các tab lọc theo "tôi" (Cá nhân, Việc đến) không lọc được danh sách.
            if ((result == null || result.Id == Guid.Empty || result.PhongBanId == null) && LamThayId() == null)   // 06/12: làm thay → giữ hồ sơ người được làm thay
            {
                ResponseData response = this.PostAPI(URL_API.TAIKHOAN_GETBYUSERNAME, new GetByUserNameRequest { UserName = _contextAccessor.HttpContext.User.Identity.Name });
                result = response.Status ? JsonConvert.DeserializeObject<MODELTaiKhoan>(response.Data.ToString()) : new MODELTaiKhoan();
            }
            return result ?? new MODELTaiKhoan();
        }

        public ActionResult PhanViec(GetListQuanLyCongViecRequest request)
        {
            MODELTaiKhoan result = NguoiDungNho();

            ViewBag.userme = result?.UserName;
            ViewBag.UserId = result?.Id;
            ViewBag.PhongBanId = result?.PhongBanId;



            return PartialView("~/Views/DuAn/QuanLyCongViec/PhanViec.cshtml", GetPhanQuyen());
        }

        // 14/12/2026 P1-C Đợt 3 (chủ dự án «Xoá Kanban cũ»): đã bỏ action BangKanban + view BangKanban.cshtml (bảng Kanban cũ, không menu / liên kết, 0 lượt mở); tab Kanban dùng QuanLyCongViecPro/KanbanTab

        public ActionResult ChuDauTu(GetListQuanLyCongViecRequest request)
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
            }
            else
            {
                ViewBag.UserId = "";
            }
            ViewBag.TrangThai = request?.TrangThai ?? "CHI-TIET";

            return PartialView("~/Views/DuAn/QuanLyCongViec/ChuDauTu.cshtml", GetPhanQuyen());
        }


        [HttpGet]
        public IActionResult GetListPhanViecCon(Guid? id)
        {
            try
            {
                if (id != null)
                {
                    ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_GETLIST_CONGVIECCON_GETBYID, new GetByIdRequest { Id = id });

                    if (response.Status)
                    {
                        var result = JsonConvert.DeserializeObject<List<MODELPhanViecCon>>(response.Data.ToString());
                        return Json(result);
                    }
                }
            }
            catch (Exception ex)
            {


            }
            return Json(null);

        }

        [HttpPost]
        public IActionResult GetDashboardPhanViec(GetPhanViecDashboardRequest request)
        {
            try
            {
                request ??= new GetPhanViecDashboardRequest();
                var khoaDb = "db|" + (User?.Identity?.Name ?? "") + "|" + JsonConvert.SerializeObject(request);
                return Json(QuaDem(khoaDb, () => TinhDashboardPhanViec(request)));
            }
            catch (Exception ex)
            {
                return Json(new { status = false, message = "Lỗi tải dashboard: " + ex.Message });
            }
        }
        private object TinhDashboardPhanViec(GetPhanViecDashboardRequest request)
        {
            try
            {
                var response = PostAPI(
                    URL_API.QUANLYCONGVIEC_GET_DASHBOARD,
                    request);

                if (response == null)
                    return (new { status = false, message = "Không nhận được phản hồi từ API." });

                if (!response.Status)
                    return (new { status = false, message = response.Message });

                var data = response.Data == null
                    ? new PhanViecDashboardDto()
                    : JsonConvert.DeserializeObject<PhanViecDashboardDto>(response.Data.ToString())
                        ?? new PhanViecDashboardDto();

                return new { status = true, data };
            }
            catch (Exception ex)
            {
                return (new { status = false, message = "Lỗi tải dashboard: " + ex.Message });
            }
        }


        //public IActionResult GetListPhanViec([DataSourceRequest] DataSourceRequest request, GetListQuanLyCongViecRequest param)
        //{
        //    try
        //    {
        //        param.PageIndex = Math.Max(request.Page - 1, 0);
        //        param.RowPerPage = request.PageSize;
        //        param.TextSearch = param.TextSearch?.Trim() ?? string.Empty;
        //        param.ChuDauTu = param.ChuDauTu?.Trim() ?? string.Empty;

        //        var response = PostAPI(URL_API.QUANLYCONGVIEC_GETLIST_PHANVIEC, param);

        //        if (response?.Data == null)
        //            return Json(new DataSourceResult { Data = Array.Empty<MODELQuanLyCongViecPhanViec>(), Total = 0 });

        //        if (!response.Status)
        //            throw new Exception(response.Message);

        //        var paging = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());

        //        var rows = paging?.Data == null
        //            ? new List<MODELQuanLyCongViecPhanViec>()
        //            : JsonConvert.DeserializeObject<List<MODELQuanLyCongViecPhanViec>>(paging.Data.ToString()) ?? new List<MODELQuanLyCongViecPhanViec>();

        //        return Json(new DataSourceResult
        //        {
        //            Data = rows,
        //            Total = paging?.TotalRow ?? 0
        //        });
        //    }
        //    catch (Exception ex)
        //    {
        //        return Json(new DataSourceResult
        //        {
        //            Errors = "Lỗi tải danh sách: " + ex.Message
        //        });
        //    }
        //}
        // ===== Bộ nhớ đệm ngắn cho màn Phân việc =====
        // Màn Phân việc gọi GetListPhanViec nhiều lần cùng lúc (lưới + 6–7 ô đếm trên tab + đếm "giao cho tôi") và gọi lại khi đổi tab.
        // Cùng người dùng + cùng tham số trong 20 giây → dùng lại kết quả; nhiều yêu cầu giống nhau đến cùng lúc chỉ gọi BE MỘT lần.
        // Mọi thao tác GHI (POST không bắt đầu bằng Get/Show/Export) của QuanLyCongViec xóa sạch bộ đệm → số liệu luôn mới sau khi sửa.
        private static readonly System.Collections.Concurrent.ConcurrentDictionary<string, (DateTime Luc, Lazy<object> Gt)> _demPV = new();
        private static readonly TimeSpan _demPVHan = TimeSpan.FromSeconds(20);
        public static void XoaDemPhanViec() => _demPV.Clear();
        private string KhoaDem(string loai)
        {
            var q = string.Join("&", Request.Query.Where(k => !string.Equals(k.Key, "_", StringComparison.Ordinal))
                .OrderBy(k => k.Key, StringComparer.Ordinal).Select(k => k.Key + "=" + k.Value));
            string than = "";
            if (Request.HasFormContentType) than = string.Join("&", Request.Form.OrderBy(k => k.Key, StringComparer.Ordinal).Select(k => k.Key + "=" + k.Value));
            return loai + "|" + (User?.Identity?.Name ?? "") + "|" + q + "|" + than;
        }
        private object QuaDem(string khoa, Func<object> tinh)
        {
            var bay = DateTime.UtcNow;
            if (_demPV.Count > 2000) foreach (var k in _demPV.Where(x => bay - x.Value.Luc > _demPVHan).Select(x => x.Key).ToList()) _demPV.TryRemove(k, out _);
            var muc = _demPV.AddOrUpdate(khoa,
                _ => (bay, new Lazy<object>(tinh, System.Threading.LazyThreadSafetyMode.ExecutionAndPublication)),
                (_, cu) => bay - cu.Luc > _demPVHan ? (bay, new Lazy<object>(tinh, System.Threading.LazyThreadSafetyMode.ExecutionAndPublication)) : cu);
            object kq;
            try { kq = muc.Gt.Value; } catch { _demPV.TryRemove(khoa, out _); throw; }
            // Kết quả lỗi thì không giữ lại
            if (kq is DataSourceResult d ? d.Errors != null : JsonConvert.SerializeObject(kq).Contains("\"status\":false")) _demPV.TryRemove(khoa, out _);
            return kq;
        }
        public override void OnActionExecuting(Microsoft.AspNetCore.Mvc.Filters.ActionExecutingContext context)
        {
            var ten = (context.ActionDescriptor as Microsoft.AspNetCore.Mvc.Controllers.ControllerActionDescriptor)?.ActionName ?? "";
            if (HttpMethods.IsPost(context.HttpContext.Request.Method) && !ten.StartsWith("Get", StringComparison.OrdinalIgnoreCase)
                && !ten.StartsWith("Show", StringComparison.OrdinalIgnoreCase) && !ten.StartsWith("Export", StringComparison.OrdinalIgnoreCase))
                XoaDemPhanViec();
            base.OnActionExecuting(context);
        }

        // ===== Phase 9 (30/11/2026): Duyệt giờ công theo tuần (giờ ghi ở chi tiết công việc / bấm giờ) =====
        public IActionResult DuyetGioCong()
        {
            return View("~/Views/DuAn/QuanLyCongViec/DuyetGioCong.cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());
        }
        [HttpPost]
        public JsonResult GetGioCong(GioCongGetListRequest param)
        {
            try
            {
                var response = PostAPI(URL_API.QUANLYCONGVIEC_GIOCONG_GETLIST, param);
                if (response == null || !response.Status) return Json(new { IsSuccess = false, Message = response?.Message ?? "Không tải được giờ công." });
                return Json(new { IsSuccess = true, Data = JsonConvert.DeserializeObject<List<MODELGioCongDong>>(response.Data?.ToString() ?? "[]") });
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
        [HttpPost]
        public JsonResult LuuDuyetGioCong(GioCongDuyetRequest param)
        {
            try
            {
                var response = PostAPI(URL_API.QUANLYCONGVIEC_GIOCONG_DUYET, param);
                if (response == null || !response.Status) return Json(new { IsSuccess = false, Message = response?.Message ?? "Không lưu được." });
                return Json(new { IsSuccess = true, Data = JsonConvert.DeserializeObject<MODELGioCongDuyetKetQua>(response.Data?.ToString() ?? "{}") });
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }

        // Đếm 6 tab trạng thái trong MỘT lần gọi (thay 6–9 lần GetListPhanViec chỉ để lấy tổng); dùng chung bộ đệm 20 giây
        public IActionResult GetDemTabPhanViec(GetListQuanLyCongViecRequest param)
        {
            return Json(QuaDem(KhoaDem("dem"), () =>
            {
                try
                {
                    param ??= new GetListQuanLyCongViecRequest();
                    param.TextSearch = param.TextSearch?.Trim() ?? string.Empty;
                    param.ChuDauTu = param.ChuDauTu?.Trim() ?? string.Empty;
                    var response = PostAPI(URL_API.QUANLYCONGVIEC_DEMTAB_PHANVIEC, param);
                    if (response == null || !response.Status || response.Data == null)
                        return (object)new { status = false, message = response?.Message ?? "Không đếm được." };
                    return new { status = true, data = JsonConvert.DeserializeObject<MODELDemTabPhanViec>(response.Data.ToString()) };
                }
                catch (Exception ex) { return new { status = false, message = ex.Message }; }
            }));
        }
        public IActionResult GetListPhanViec(
    [DataSourceRequest] DataSourceRequest request,
    GetListQuanLyCongViecRequest param)
        {
            return Json(QuaDem(KhoaDem("pv"), () => TinhListPhanViec(request, param)));
        }
        private DataSourceResult TinhListPhanViec(DataSourceRequest request, GetListQuanLyCongViecRequest param)
        {
            try
            {
                request ??= new DataSourceRequest();
                param ??= new GetListQuanLyCongViecRequest();

                var page = request.Page > 0 ? request.Page : 1;
                var pageSize = request.PageSize > 0
                    ? request.PageSize
                    : SYS_CONFIG.PAGE_SIZE_DEFAULT;

                param.PageIndex = page - 1;
                param.RowPerPage = pageSize;
                param.TextSearch = param.TextSearch?.Trim() ?? string.Empty;
                param.ChuDauTu = param.ChuDauTu?.Trim() ?? string.Empty;

                var response = PostAPI(
                    URL_API.QUANLYCONGVIEC_GETLIST_PHANVIEC,
                    param
                );

                // 01/12/2026: BE lỗi (Status = false, Data = null) trước đây trả danh sách RỖNG im lặng → tab có số nhưng lưới trống.
                // Nay báo lỗi ra lưới (Errors) và không bị bộ đệm 20 giây giữ lại.
                if (response != null && !response.Status)
                    throw new Exception(response.Message ?? "Không thể tải danh sách công việc.");

                if (response?.Data == null)
                {
                    return (new DataSourceResult
                    {
                        Data = Array.Empty<MODELQuanLyCongViecPhanViec>(),
                        Total = 0
                    });
                }

                var paging = JsonConvert.DeserializeObject<GetListPagingResponse>(
                    response.Data.ToString()
                );

                var rows = paging?.Data == null
                    ? new List<MODELQuanLyCongViecPhanViec>()
                    : JsonConvert.DeserializeObject<List<MODELQuanLyCongViecPhanViec>>(
                        paging.Data.ToString(),
                        // 01/12/2026: việc chưa có người thực hiện (kế hoạch tạo từ mẫu) có TienDo = NULL;
                        // trước đây 1 dòng như vậy làm lỗi cả trang ("Error converting value {null} to type 'System.Double'")
                        new JsonSerializerSettings { NullValueHandling = NullValueHandling.Ignore }
                    ) ?? new List<MODELQuanLyCongViecPhanViec>();

                return (new DataSourceResult
                {
                    Data = rows,
                    Total = paging?.TotalRow ?? 0
                });
            }
            catch (Exception ex)
            {
                return (new DataSourceResult
                {
                    Data = Array.Empty<MODELQuanLyCongViecPhanViec>(),
                    Total = 0,
                    Errors = "Lỗi tải danh sách: " + ex.Message
                });
            }
        }
        public IActionResult GetListChiTiet([DataSourceRequest] DataSourceRequest request, GetListQuanLyCongViecRequest param)
        {
            try
            {

                var result = new List<MODELQuanLiCongViecChiTiet>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;

                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_GETLISTCHITIETCONGVIECCON, param);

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
                    result = JsonConvert.DeserializeObject<List<MODELQuanLiCongViecChiTiet>>(dataResult.Data.ToString());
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
        public IActionResult GetListPhanViecCDT([DataSourceRequest] DataSourceRequest request, GetListQuanLyCongViecRequest param)
        {
            try
            {
                var result = new List<MODELQuanLyCongViecPhanViec>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();
                param.ChuDauTu = param.ChuDauTu == null ? string.Empty : param.ChuDauTu.Trim();
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_GETLIST_PHANVIEC_FROMCHUDAUTU, param);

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

        #region phan loai theo cdt

        public IActionResult GetListChuDauTu([DataSourceRequest] DataSourceRequest request, GetListQuanLyDuAnRequest param)
        {
            try
            {

                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_GETLIST_PHANVIEC_CHUDAUTU, param);

                if (response.Status)
                {
                    var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
                    return Json(result.ToDataSourceResult(request));
                }

            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult
                {
                    Errors = "Lỗi tải danh sách: " + ex.Message
                });
            }
            return Json(null);
        }

        #endregion

        #region
        [HttpGet]
        public IActionResult GetDanhSachChuDauTuDuAnGiaiDoan()
        {
            //var duAnList = _context.DuAn.ToList();
            //var giaiDoanList = _context.GiaiDoan.ToList();
            //var congViecList = _context.CongViec.ToList();

            //var result = duAnList
            //    .GroupBy(da => da.ChuDauTu)
            //    .Select(gChuDauTu => new
            //    {
            //        text = gChuDauTu.Key,
            //        level = "ChuDauTu",
            //        expanded = true,
            //        items = gChuDauTu.Select(da => new
            //        {
            //            text = da.TenGoi,
            //            id = da.Id,
            //            level = "DuAn",
            //            parentChuDauTu = gChuDauTu.Key,
            //            items = giaiDoanList
            //                .Join(congViecList.Where(c => c.DuAnId == da.Id),
            //                      gd => gd.Id,
            //                      cv => cv.GiaiDoanId,
            //                      (gd, cv) => new { gd, cv })
            //                .GroupBy(x => x.gd.Id)
            //                .Select(g => new
            //                {
            //                    text = g.First().gd.TenGoi
            //                         + $" ({g.Min(x => x.cv.NgayBatDau):dd/MM/yyyy} - {g.Max(x => x.cv.NgayKetThuc):dd/MM/yyyy})",
            //                    id = g.Key,
            //                    level = "GiaiDoan",
            //                    parentDuAnId = da.Id,
            //                    parentChuDauTu = gChuDauTu.Key
            //                }).ToList()
            //        }).ToList()
            //    }).ToList();

            return Json(null);
        }

        #endregion



        #region
        public ActionResult GetComboBoxTrangThaiFromDate(GetListQuanLyCongViecRequest param)
        {
            var response = this.PostAPI(URL_API.QUANLYCONGVIEC_GETCOMBOBOXTRANGTHAIFROMDATE, param);
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
        #endregion

        #region dashboard

        public ActionResult GetEmployeeSummary(GetThongKeSoGioCongRequest param)
        {
            try
            {
                var response = this.PostAPI(URL_API.GETEMPLOYEESUMMARY, param);

                if (response.Status)
                {
                    var json = response.Data?.ToString() ?? "{}";
                    var result = JsonConvert.DeserializeObject<EmployeeDashboardSummaryDto>(json)
                                      ?? new EmployeeDashboardSummaryDto();

                    return Json(result);
                }


                return Json(new EmployeeDashboardSummaryDto());
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult { Errors = "Lỗi tải danh sách: " + ex.Message });
            }
        }

        public ActionResult GetEmployeePriorityTasks(GetThongKeSoGioCongRequest param)
        {
            try
            {
                var response = this.PostAPI(URL_API.GetEmployeePriorityTasks, param);

                if (response.Status)
                {
                    var json = response.Data?.ToString() ?? "{}";
                    var result = JsonConvert.DeserializeObject<List<PriorityTaskDto>>(json)
                                      ?? new List<PriorityTaskDto>();

                    return Json(result);
                }
                return Json(new List<PriorityTaskDto>());
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult { Errors = "Lỗi tải danh sách: " + ex.Message });
            }
        }


        public ActionResult GetEmployeeTrendAsync(GetThongKeSoGioCongRequest param)
        {
            try
            {
                var response = this.PostAPI(URL_API.GetEmployeeTrend, param);

                if (response.Status)
                {
                    var json = response.Data?.ToString() ?? "{}";
                    var result = JsonConvert.DeserializeObject<List<TrendPointDto>>(json)
                                      ?? new List<TrendPointDto>();

                    return Json(result);
                }
                return Json(new List<TrendPointDto>());
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult { Errors = "Lỗi tải danh sách: " + ex.Message });
            }
        }


        public ActionResult GetTeamRanking(GetThongKeSoGioCongRequest param)
        {
            try
            {
                var response = this.PostAPI(URL_API.GetTeamRanking, param);

                if (response.Status)
                {
                    var json = response.Data?.ToString() ?? "{}";
                    var result = JsonConvert.DeserializeObject<List<RankingRowDto>>(json)
                                      ?? new List<RankingRowDto>();

                    return Json(result);
                }
                return Json(new List<RankingRowDto>());
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult { Errors = "Lỗi tải danh sách: " + ex.Message });
            }
        }

        public ActionResult GetManagerSummary(GetThongKeSoGioCongRequest param)
        {
            try
            {
                var response = this.PostAPI(URL_API.GetManagerSummary, param);

                if (response.Status)
                {
                    var json = response.Data?.ToString() ?? "{}";
                    var result = JsonConvert.DeserializeObject<ManagerSummaryDto>(json)
                                      ?? new ManagerSummaryDto();

                    return Json(result);
                }
                return Json(new ManagerSummaryDto());
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult { Errors = "Lỗi tải danh sách: " + ex.Message });
            }
        }

        public ActionResult GetProjectHealth(GetThongKeSoGioCongRequest param)
        {
            try
            {
                var response = this.PostAPI(URL_API.GetProjectHealth, param);

                if (response.Status)
                {
                    var json = response.Data?.ToString() ?? "{}";
                    var result = JsonConvert.DeserializeObject<List<ProjectHealthRowDto>>(json)
                                      ?? new List<ProjectHealthRowDto>();

                    return Json(result);
                }
                return Json(new List<ProjectHealthRowDto>());
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult { Errors = "Lỗi tải danh sách: " + ex.Message });
            }
        }

        public ActionResult GetWorkload(GetThongKeSoGioCongRequest param)
        {
            try
            {
                var response = this.PostAPI(URL_API.GetWorkload, param);

                if (response.Status)
                {
                    var json = response.Data?.ToString() ?? "{}";
                    var result = JsonConvert.DeserializeObject<List<WorkloadRowDto>>(json)
                                      ?? new List<WorkloadRowDto>();

                    return Json(result);
                }
                return Json(new List<WorkloadRowDto>());
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult { Errors = "Lỗi tải danh sách: " + ex.Message });
            }
        }

        public ActionResult GetManagerAlerts(GetThongKeSoGioCongRequest param)
        {
            try
            {
                var response = this.PostAPI(URL_API.GetManagerAlerts, param);

                if (response.Status)
                {
                    var json = response.Data?.ToString() ?? "{}";
                    var result = JsonConvert.DeserializeObject<List<AlertDto>>(json)
                                      ?? new List<AlertDto>();

                    return Json(result);
                }
                return Json(new List<AlertDto>());
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult { Errors = "Lỗi tải danh sách: " + ex.Message });
            }
        }






        public IActionResult GetDanhSachCapDuoiDashboard(
    [DataSourceRequest] DataSourceRequest request,
    GetListPagingRequest param)
        {
            // 1) Fallback chống null cho request/param
            request ??= new DataSourceRequest
            {
                Page = 1,
                PageSize = 20
            };

            param ??= new GetListPagingRequest();

            // 2) Chuẩn hoá paging: Kendo page là 1-based, backend hay dùng 0-based
            var page = request.Page <= 0 ? 1 : request.Page;
            var pageSize = request.PageSize <= 0 ? 20 : request.PageSize;

            param.PageIndex = page - 1;
            param.RowPerPage = pageSize;

            try
            {
                // Kết quả mặc định
                var rows = new List<TeamRankingRowDto>();
                var dsResult = rows.ToDataSourceResult(request);
                dsResult.Total = 0;

                // 3) Call API
                ResponseData response = this.PostAPI(URL_API.GetDanhSachCapDuoiDashboard, param);

                if (response == null)
                {
                    dsResult.Errors = "Không nhận được phản hồi từ API.";
                    return Json(dsResult);
                }

                if (!response.Status)
                {
                    dsResult.Errors = string.IsNullOrWhiteSpace(response.Message)
                        ? "API trả về lỗi."
                        : response.Message;
                    return Json(dsResult);
                }

                if (response.Data == null)
                {
                    dsResult.Errors = "API không có dữ liệu trả về.";
                    return Json(dsResult);
                }

                // 4) Parse response
                var paging = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString() ?? "");

                if (paging == null || paging.Data == null)
                {
                    dsResult.Errors = "Dữ liệu trả về không đúng cấu trúc.";
                    return Json(dsResult);
                }

                rows = JsonConvert.DeserializeObject<List<TeamRankingRowDto>>(paging.Data.ToString() ?? "")
                       ?? new List<TeamRankingRowDto>();

                // 5) Trả đúng format cho Kendo Grid
                dsResult = rows.ToDataSourceResult(request);
                dsResult.Total = paging.TotalRow;   // tổng từ server
                dsResult.Data = rows;               // data

                return Json(dsResult);
            }
            catch (Exception ex)
            {
                // Trả Errors theo chuẩn Kendo
                return Json(new DataSourceResult
                {
                    Errors = "Lỗi tải danh sách: " + ex.Message
                });
            }
        }
        #endregion

        #region GetThongTinCongViecSauCung
        [HttpGet]
        public IActionResult GetThongTinCongViecSauCung(Guid? id)
        {
            try
            {
                if (id != null)
                {
                    ResponseData response = this.PostAPI(URL_API.GETTHONGTINCONGVIECSAUCUNG, new GetByIdRequest { Id = id });

                    if (response.Status)
                    {
                        var result = JsonConvert.DeserializeObject<MODELMessage>(response.Data.ToString());
                        return Json(result);
                    }
                }
            }
            catch (Exception ex)
            {


            }
            return Json(null);

        }
        #endregion


        #region GetListPhanViecDuAn
        public IActionResult GetListPhanViecDuAn([DataSourceRequest] DataSourceRequest request, GetListQuanLyCongViecRequest param)
        {
            try
            {
                var result = new List<MODELCongViecFromDuAn>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();

                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_GETLIST_PHANVIEC_DUAN, param);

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
                    result = JsonConvert.DeserializeObject<List<MODELCongViecFromDuAn>>(dataResult.Data.ToString());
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




        #region GetThongTinFromDoiTuong
        public ActionResult GetThongTinFromDoiTuong(GetListQuanLyCongViecRequest param)
        {
            try
            {
                var response = this.PostAPI(URL_API.QUANLYCONGVIEC_GETTHONGTINFROMDOITUONG, param);

                if (response.Status)
                {
                    var json = response.Data?.ToString() ?? "{}";
                    var result = JsonConvert.DeserializeObject<MODELMessage>(json)
                                      ?? new MODELMessage();

                    return Json(result);
                }


                return Json(new MODELMessage());
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult { Errors = "Lỗi tải danh sách: " + ex.Message });
            }
        }
        #endregion


        #region ShowInsertFromKeHoach
        public ActionResult ShowInsertFromKeHoach(Guid? CongViecGiaiDoanId, Guid? GiaiDoanId, Guid? DuAnId)
        {
            try
            {
                PostQuanLyCongViecRequest obj = new();
                PostQuanLyCongViecRequest param = new PostQuanLyCongViecRequest()
                {
                    Id = Guid.Empty,
                    CongViecGiaiDoanId = CongViecGiaiDoanId,
                    GiaiDoanId = GiaiDoanId,
                    DuAnId = DuAnId
                };
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_GETBYPOSTFROMKEHOACH, param);

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostQuanLyCongViecRequest>(response.Data.ToString());
                    obj.DuAnId = DuAnId;
                    obj.GiaiDoanId = GiaiDoanId;
                    obj.CongViecGiaiDoanId = CongViecGiaiDoanId;

                }

                return PartialView("~/Views/DuAn/QuanLyCongViec/PopupDetailKeHoach.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }
        #endregion


        #region XacNhanNhanh

        [HttpPost]
        public JsonResult XacNhanNhanh([DataSourceRequest] DataSourceRequest dataSourceRequest, Guid? id)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_XACNHANNHAN, new { Id = id }); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xác nhận nhanh công việc: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }
        #endregion

        #region DuyetViecCon
        public ActionResult DuyetViecCon(Guid id)
        {
            try
            {
                PostQuanLyCongViecRequest obj = new();

                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_GETINFOCONGVIEC, new { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostQuanLyCongViecRequest>(response.Data.ToString());

                }

                return PartialView("~/Views/DuAn/QuanLyCongViec/DuyetViecCon.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }
        #endregion

        #region DuyetViecLoi
        public ActionResult DuyetViecLoi(Guid id)
        {
            try
            {
                PostQuanLyCongViecRequest obj = new();

                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_GETINFOCONGVIEC, new { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostQuanLyCongViecRequest>(response.Data.ToString());

                }

                return PartialView("~/Views/DuAn/QuanLyCongViec/DuyetViecLoi.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }
        #endregion

        #region EditViecCon
        public ActionResult EditViecCon(Guid id)
        {
            try
            {
                PostQuanLyCongViecRequest obj = new();

                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_GETINFOCONGVIEC, new { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostQuanLyCongViecRequest>(response.Data.ToString());

                }

                ViewBag.CheDo = "sua";   // 14/12/2026 P1-D Đợt 1: Sửa + Duyệt việc con dùng chung DuyetViecCon.cshtml (đã bỏ EditViecCon.cshtml)
                return PartialView("~/Views/DuAn/QuanLyCongViec/DuyetViecCon.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }
        #endregion

        #region XuLyViecCon
        public ActionResult XuLyViecCon(Guid id)
        {
            try
            {
                PostQuanLyCongViecRequest obj = new();

                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_GETINFOCONGVIEC, new { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostQuanLyCongViecRequest>(response.Data.ToString());

                }

                // 14/12/2026 P1-D (chủ dự án «Gộp Xử lý việc con»): XuLyViecCon.cshtml (753 dòng, không còn nút nào gọi — rà FE/CORE/BE/SQL DEV + PROD)
                // đã bỏ; action giữ lại cho link cũ, mở view chung Sửa việc con. Phục hồi: lấy XuLyViecCon.cshtml + dòng PartialView cũ từ HEAD.
                ViewBag.CheDo = "sua";
                return PartialView("~/Views/DuAn/QuanLyCongViec/DuyetViecCon.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }
        #endregion

        #region GetListDuyetCongViecCon
        public IActionResult GetListDuyetCongViecCon([DataSourceRequest] DataSourceRequest request, GetListQuanLyCongViecRequest param)
        {
            try
            {
                var result = new List<PostQuanLiCongViec_ChiTietRequest>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();
                param.ChuDauTu = param.ChuDauTu == null ? string.Empty : param.ChuDauTu.Trim();
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_GETLIST_DUYETCONGVIECCON, param);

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
                    result = JsonConvert.DeserializeObject<List<PostQuanLiCongViec_ChiTietRequest>>(dataResult.Data.ToString());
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
        #region GetListEditCongViecCon
        public IActionResult GetListEditCongViecCon([DataSourceRequest] DataSourceRequest request, GetListQuanLyCongViecRequest param)
        {
            try
            {
                var result = new List<PostQuanLiCongViec_ChiTietRequest>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();
                param.ChuDauTu = param.ChuDauTu == null ? string.Empty : param.ChuDauTu.Trim();
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_GETLIST_EDITCONGVIECCON, param);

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
                    result = JsonConvert.DeserializeObject<List<PostQuanLiCongViec_ChiTietRequest>>(dataResult.Data.ToString());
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

        #region PostCongViecCon
        [HttpPost]
        public JsonResult PostCongViecCon([DataSourceRequest] DataSourceRequest dataSourceRequest, PostQuanLyCongViecRequest param, string? Json_ListSubTask)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    if (!string.IsNullOrEmpty(Json_ListSubTask))
                    {
                        param.listCongViecChiTiet = JsonConvert.DeserializeObject<List<PostQuanLiCongViec_ChiTietRequest>>(Json_ListSubTask);
                        if (param.listCongViecChiTiet != null)
                        {
                            foreach (var item in param.listCongViecChiTiet)
                            {
                                if (item.LAT.HasValue) item.LAT = Math.Round(item.LAT.Value, 8);
                                if (item.LON.HasValue) item.LON = Math.Round(item.LON.Value, 8);
                            }
                        }
                    }
                    ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_UPDATECONGVIECCON, param);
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


        #region PostCongViecConNew
        [HttpPost]
        [ValidateAntiForgeryToken]
        public JsonResult PostCongViecConNew(PostQuanLiCongViec_ChiTietRequest param, string? LAT, string? LON)
        {
            try
            {
                if (!string.IsNullOrEmpty(LAT) && decimal.TryParse(LAT.Replace(',', '.'), System.Globalization.NumberStyles.Any, System.Globalization.CultureInfo.InvariantCulture, out var latVal))
                {
                    param.LAT = Math.Round(latVal, 8);
                }
                if (!string.IsNullOrEmpty(LON) && decimal.TryParse(LON.Replace(',', '.'), System.Globalization.NumberStyles.Any, System.Globalization.CultureInfo.InvariantCulture, out var lonVal))
                {
                    param.LON = Math.Round(lonVal, 8);
                }

                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_POSTCONGVIECCONNEW, param);

                return Json(new
                {
                    IsSuccess = response.Status,
                    Message = response.Message,
                    Data = "OK"
                });
            }
            catch (Exception ex)
            {
                return Json(new
                {
                    IsSuccess = false,
                    Message = "Lỗi PostCongViecConNew: " + ex.Message,
                    Data = ""
                });
            }
        }
        #endregion

        #region PheDuyetCongViecCon
        [HttpPost]
        public JsonResult PheDuyetCongViecCon([DataSourceRequest] DataSourceRequest dataSourceRequest, Guid? id)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_PHEDUYETCONGVIECCON, new { Id = id }); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi PheDuyetCongViecCon: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }
        #endregion

        #region CapNhatCongViecCon
        [HttpPost]
        public JsonResult CapNhatCongViecCon([DataSourceRequest] DataSourceRequest dataSourceRequest, PostQuanLiCongViec_ChiTietRequest param)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_CAPNHATCONGVIECCON, param); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi PheDuyetCongViecCon: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }
        #endregion


        #region CapNhatTruongViecCon (02/12/2026 — tự lưu một trường của một/nhiều việc con)
        [HttpPost]
        public JsonResult CapNhatTruongViecCon([FromBody] CapNhatTruongViecConRequest param)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_CAPNHATTRUONGVIECCON, param);
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = response.Data });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = "Lỗi CapNhatTruongViecCon: " + ex.Message, Data = "" });
            }
        }
        #endregion

        #region XoaCongViecCon
        [HttpPost]
        public JsonResult XoaCongViecCon([DataSourceRequest] DataSourceRequest dataSourceRequest, Guid? id)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_XOACONGVIECCON, new { Id = id }); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi PheDuyetCongViecCon: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }
        #endregion

        #region Get danh sach tai khoan co cong viec theo khoang thoi gian
        public ActionResult ThongKeXuLyCongViec(GetListQuanLyCongViecRequest param)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_THONGKEXULYCONGVIEC, param);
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

        #region Cay luan chuyen/cay thoi gian
        /// <summary>
        /// CayGiaoViec
        /// </summary>
        /// <param name="id"></param>
        /// <returns></returns>
        public ActionResult CayGiaoViec(Guid id)
        {
            PostQuanLyCongViecRequest obj = new();

            if (id != null)
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_GETBYPOST, new { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostQuanLyCongViecRequest>(response.Data.ToString());
                    obj.IsEdit = false;
                }
            }

            return PartialView("~/Views/DuAn/QuanLyCongViec/CayGiaoViecView.cshtml", obj);
        }
        public ActionResult TreeLuanChuyenDuAnView(Guid id)
        {
            PostQuanLyDuAnRequest obj = new();

            if (id != null)
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GETBYPOST, new { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostQuanLyDuAnRequest>(response.Data.ToString());

                }
            }

            return PartialView("~/Views/DuAn/QuanLyCongViec/TreeLuanChuyenDuAnView.cshtml", obj);
        }


        [HttpGet]
        public IActionResult GetTreeLuanChuyen(Guid iCongViecId)
        {
            try
            {
                List<TreeLuanChuyenNodeDto> data = new List<TreeLuanChuyenNodeDto>();

                ResponseData response = this.PostAPI(
                    URL_API.QUANLYCONGVIEC_GETTREELUANCHUYEN,
                    new { Id = iCongViecId }
                );

                if (response == null || !response.Status || response.Data == null)
                {
                    return Json(new
                    {
                        success = false,
                        message = response?.Message ?? "Không lấy được dữ liệu.",
                        data = new List<TreeLuanChuyenNodeDto>()
                    });
                }

                data = JsonConvert.DeserializeObject<List<TreeLuanChuyenNodeDto>>(response.Data.ToString())
                       ?? new List<TreeLuanChuyenNodeDto>();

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
                    data = new List<TreeLuanChuyenNodeDto>()
                });
            }
        }
        [HttpGet]
        public IActionResult GetChiTietHoatDongDuAn(Guid duAnId)
        {
            try
            {
                List<TreeLuanChuyenDuAnItem> data = new List<TreeLuanChuyenDuAnItem>();

                ResponseData response = this.PostAPI(
                    URL_API.QUANLYCONGVIEC_GETCHITIETHOATDONGDUAN,
                    new { Id = duAnId }
                );

                if (response == null || !response.Status || response.Data == null)
                {
                    return Json(new
                    {
                        success = false,
                        message = response?.Message ?? "Không lấy được dữ liệu.",
                        data = new List<TreeLuanChuyenDuAnItem>()
                    });
                }

                data = JsonConvert.DeserializeObject<List<TreeLuanChuyenDuAnItem>>(response.Data.ToString())
                       ?? new List<TreeLuanChuyenDuAnItem>();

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
                    data = new List<TreeLuanChuyenDuAnItem>()
                });
            }
        }
        #endregion



        #region quan ly nhac viec Reminder
        public IActionResult ReminderAdvancedDashboard()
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

            data = JsonConvert.DeserializeObject<ReminderAdvancedDashboardVm>(response.Data.ToString())
                   ?? new ReminderAdvancedDashboardVm();

            return PartialView("~/Views/DuAn/QuanLyCongViec/Reminder/_ReminderDashboardAdvanced.cshtml", data);
        }


        [HttpGet]
        public IActionResult QuanLyCongViec()
        {
            try
            {
                var response = this.PostAPI(URL_API.QUANLYCONGVIEC_GetTopbarAsync, new GetAllRequest());

                if (response == null || !response.Status || response.Data == null)
                {
                    return Json(new
                    {
                        success = false,
                        message = response?.Message ?? "Không lấy được dữ liệu."
                    });
                }

                var items = JsonConvert.DeserializeObject<List<ReminderItemVm>>(response.Data.ToString() ?? "")
                           ?? new List<ReminderItemVm>();
                return Json(new
                {
                    success = true,
                    total = items.Count,
                    overdue = items.Count(x => x.LoaiNhac == "QuaHan"),
                    today = items.Count(x => x.LoaiNhac == "HomNay"),
                    approve = items.Count(x => x.LoaiNhac == "ChoDuyet"),
                    error = items.Count(x => x.LoaiNhac == "CoLoi"),
                    items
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



        [HttpPost]
        public IActionResult TogglePin(PostQuanLyCongViecGetAllRequest param)
        {
            try
            {
                var response = this.PostAPI(URL_API.QUANLYCONGVIEC_TogglePinAsync, param);

                if (response == null || !response.Status || response.Data == null)
                {
                    return Json(new
                    {
                        success = false,
                        message = response?.Message ?? "Không lấy được dữ liệu."
                    });
                }

                bool pinned = false;

                if (response.Data != null)
                {
                    bool.TryParse(response.Data.ToString(), out pinned);
                }


                return Json(new { success = true, pinned });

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
        [HttpPost]
        public IActionResult MarkRead(PostQuanLyCongViecGetAllRequest param)
        {
            try
            {
                var response = this.PostAPI(URL_API.QUANLYCONGVIEC_MarkReadAsync, param);

                if (response == null || !response.Status || response.Data == null)
                {
                    return Json(new
                    {
                        success = false,
                        message = response?.Message ?? "Không lấy được dữ liệu."
                    });
                }

                bool pinned = false;

                if (response.Data != null)
                {
                    bool.TryParse(response.Data.ToString(), out pinned);
                }

                return Json(new { success = true });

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



        [HttpPost]
        public IActionResult Snooze(PostQuanLyCongViecGetAllRequest param)
        {
            try
            {
                var response = this.PostAPI(URL_API.QUANLYCONGVIEC_SnoozeAsync, param);

                if (response == null || !response.Status || response.Data == null)
                {
                    return Json(new
                    {
                        success = false,
                        message = response?.Message ?? "Không lấy được dữ liệu."
                    });
                }

                bool pinned = false;

                if (response.Data != null)
                {
                    bool.TryParse(response.Data.ToString(), out pinned);
                }

                return Json(new { success = true });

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



        [HttpPost]
        public async Task<IActionResult> PushTest()
        {
            var userId = GetCurrentUserId();

            //await _hubContext.Clients.Group($"REMINDER_{userId}")
            //    .SendAsync("receiveReminder", new
            //    {
            //        title = "Có nhắc việc mới",
            //        content = "Bạn có công việc cần chú ý.",
            //        created = DateTime.Now.ToString("dd/MM/yyyy HH:mm")
            //    });

            return Json(new { success = true });
        }
        private Guid GetCurrentUserId()
        {
            return Guid.Parse(User.FindFirst("UserId")!.Value);
        }

        private bool IsLeader()
        {
            return User.IsInRole("Admin")
                || User.IsInRole("LanhDao")
                || User.IsInRole("Manager");
        }
        #endregion


        #region Thong tin ve du an khi tao viec
        [HttpGet]
        public IActionResult GetProjectHoverPreview(Guid duAnId)
        {
            try
            {
                if (duAnId == Guid.Empty)
                    return Json(new { IsSuccess = false, Message = "Dự án không hợp lệ." });

                ResponseData apiResponse = this.PostAPI(
                    URL_API.QUANLYCONGVIEC_GET_HOVER_PREVIEW,
                    new GetProjectHoverPreviewRequest { DuAnId = duAnId });

                if (apiResponse == null)
                    return Json(new { IsSuccess = false, Message = "API không trả về dữ liệu." });

                if (!apiResponse.Status)
                    return Json(new
                    {
                        IsSuccess = false,
                        Message = apiResponse.Message ?? "Không tải được thông tin dự án."
                    });

                if (apiResponse.Data == null)
                    return Json(new { IsSuccess = false, Message = "API trả về Data rỗng." });

                var json = apiResponse.Data is string text
                    ? text
                    : JsonConvert.SerializeObject(apiResponse.Data);

                if (string.IsNullOrWhiteSpace(json) || json == "null")
                    return Json(new { IsSuccess = false, Message = "API trả về Data rỗng." });

                MODELProjectHoverPreview data = null;
                var wrapper = JsonConvert.DeserializeObject<BaseResponse<MODELProjectHoverPreview>>(json);

                if (wrapper != null)
                {
                    if (wrapper.Error)
                        return Json(new
                        {
                            IsSuccess = false,
                            Message = wrapper.Message ?? "Không tải được thông tin dự án."
                        });

                    data = wrapper.Data;
                }

                // Một số PostAPI đã bóc BaseResponse và chỉ đặt model trực tiếp trong Data.
                if (data == null)
                    data = JsonConvert.DeserializeObject<MODELProjectHoverPreview>(json);

                if (data == null || data.Id == Guid.Empty)
                    return Json(new
                    {
                        IsSuccess = false,
                        Message = "Không tìm thấy dữ liệu dự án hoặc dữ liệu trả về không đúng cấu trúc."
                    });

                // JavaScript cần nhận trực tiếp model tại response.Data.
                return Json(new { IsSuccess = true, Data = data });
            }
            catch (JsonException ex)
            {
                return Json(new
                {
                    IsSuccess = false,
                    Message = "Không đọc được dữ liệu trả về từ API: " + ex.Message
                });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = ex.Message });
            }
        }
        #endregion

        #region lich su thao tac cong viec
        [HttpGet]
        public IActionResult GetLichSuTongHop(Guid congViecId)
        {
            var emptyData = new List<MODELQuanLyCongViecTimeline>();

            try
            {
                if (congViecId == Guid.Empty)
                {
                    return Json(new
                    {
                        IsSuccess = false,
                        Message = "Công việc không hợp lệ.",
                        Total = 0,
                        Data = emptyData
                    });
                }

                ResponseData apiResponse = this.PostAPI(
                    URL_API.QUANLYCONGVIEC_GET_LICHSU_TONGHOP,
                    new GetLichSuTongHopRequest
                    {
                        CongViecId = congViecId
                    });

                if (apiResponse == null)
                {
                    return Json(new
                    {
                        IsSuccess = false,
                        Message = "API không trả về dữ liệu.",
                        Total = 0,
                        Data = emptyData
                    });
                }

                if (!apiResponse.Status)
                {
                    return Json(new
                    {
                        IsSuccess = false,
                        Message = apiResponse.Message
                            ?? "Không tải được lịch sử công việc.",
                        Total = 0,
                        Data = emptyData
                    });
                }

                if (apiResponse.Data == null)
                {
                    return Json(new
                    {
                        IsSuccess = true,
                        Message = "Công việc chưa có dữ liệu lịch sử.",
                        Total = 0,
                        Data = emptyData
                    });
                }

                var json = apiResponse.Data is string text
                    ? text
                    : JsonConvert.SerializeObject(apiResponse.Data);

                if (string.IsNullOrWhiteSpace(json)
                    || string.Equals(
                        json.Trim(),
                        "null",
                        StringComparison.OrdinalIgnoreCase))
                {
                    return Json(new
                    {
                        IsSuccess = true,
                        Message = "Công việc chưa có dữ liệu lịch sử.",
                        Total = 0,
                        Data = emptyData
                    });
                }

                var token = JToken.Parse(json);

                List<MODELQuanLyCongViecTimeline> data = null;
                string message = apiResponse.Message;

                /*
                 * PostAPI đã bóc BaseResponse:
                 * Data là mảng JSON trực tiếp.
                 */
                if (token.Type == JTokenType.Array)
                {
                    data = token.ToObject<
                        List<MODELQuanLyCongViecTimeline>>();
                }
                /*
                 * PostAPI chưa bóc BaseResponse:
                 * Data vẫn là object BaseResponse.
                 */
                else if (token.Type == JTokenType.Object)
                {
                    var wrapper = token.ToObject<
                        BaseResponse<List<MODELQuanLyCongViecTimeline>>>();

                    if (wrapper == null)
                    {
                        return Json(new
                        {
                            IsSuccess = false,
                            Message = "Dữ liệu API trả về không đúng cấu trúc.",
                            Total = 0,
                            Data = emptyData
                        });
                    }

                    if (wrapper.Error)
                    {
                        return Json(new
                        {
                            IsSuccess = false,
                            Message = wrapper.Message
                                ?? "Không tải được lịch sử công việc.",
                            Total = 0,
                            Data = emptyData
                        });
                    }

                    data = wrapper.Data;
                    message = wrapper.Message ?? message;
                }
                else
                {
                    return Json(new
                    {
                        IsSuccess = false,
                        Message = "Dữ liệu lịch sử trả về không đúng định dạng.",
                        Total = 0,
                        Data = emptyData
                    });
                }

                data = (data ?? emptyData)
                    .Where(x => x != null)
                    .OrderByDescending(x => x.CreatedDate)
                    .ThenByDescending(x => x.EventId)
                    .ToList();

                if (data.Count == 0
                    && string.IsNullOrWhiteSpace(message))
                {
                    message = "Công việc chưa có dữ liệu lịch sử.";
                }

                return Json(new
                {
                    IsSuccess = true,
                    Message = message,
                    Total = data.Count,
                    Data = data
                });
            }
            catch (JsonReaderException ex)
            {
                return Json(new
                {
                    IsSuccess = false,
                    Message = "API trả về JSON không hợp lệ: " + ex.Message,
                    Total = 0,
                    Data = emptyData
                });
            }
            catch (JsonSerializationException ex)
            {
                return Json(new
                {
                    IsSuccess = false,
                    Message = "Dữ liệu lịch sử không đúng cấu trúc model: "
                        + ex.Message,
                    Total = 0,
                    Data = emptyData
                });
            }
            catch (Exception ex)
            {
                return Json(new
                {
                    IsSuccess = false,
                    Message = ex.Message,
                    Total = 0,
                    Data = emptyData
                });
            }
        }
        #endregion



        #region Loc cong viec theo du an
        // Thêm URL vào FE.Constants.URL_API (điều chỉnh HostAPI theo quy ước dự án):
        // public const string DUANTHAMGIA_GETLIST = "api/du-an-tham-gia/get-list";
        // public const string DUANTHAMGIA_GETDETAIL = "api/du-an-tham-gia/get-detail";

        // Thêm các action sau vào QuanLyCongViecController.
        // Yêu cầu các using hiện có: Kendo.Mvc.UI, Newtonsoft.Json, MODELS.*, FE.Constants.

        public IActionResult DuAnThamGia()
        {
            var account = GetCurrentProjectAccount();
            if (account == null) return Unauthorized();
            ViewBag.UserId = account.Id;
            ViewBag.FullWidth = true;
            ViewData["Breadcrumbs"] = new List<MODELS.BREADCRUMB.Breadcrumb>
    {
        new() { Name = "Trang chủ", Url = "/" },
        new() { Name = "Dự án tôi tham gia", Url = "#", IsActive = true }
    };
            ViewBag.XemSoDo = GetPhanQuyen("theodoiduancontroller").IsXem;
            return PartialView("~/Views/DuAn/QuanLyCongViec/DuAnThamGia.cshtml", GetPhanQuyen());
        }


        // Dán các thành viên này vào QuanLyCongViecController hiện có.
        // Giữ constructor và các action khác. Controller cần field _cacheService hiện có
        // giống ViewComponent; inject IConfiguration vào field _configuration.
        // using Microsoft.Extensions.Configuration;
        // using Newtonsoft.Json;
        // using Newtonsoft.Json.Linq;

        [HttpGet]
        public IActionResult CongViecCaNhan()
        {
            try
            {
                var account = GetCurrentProjectAccount();
                if (account == null) return Unauthorized();
                var response = PostAPI(URL_API.QUANLYCONGVIEC_GET_CONGVIECCANHAN_VIEWMODEL, new { });
                if (!response.Status) throw new InvalidOperationException(response.Message);
                var model = JsonConvert.DeserializeObject<CongViecCaNhanViewModel>(response.Data?.ToString() ?? "{}");
                if (model == null) throw new InvalidOperationException("Không tải được danh sách nhân sự.");
                ViewBag.CurrentUserId = account.Id;
                ViewBag.CurrentUserAvatar = null;
                // Cache này chỉ dùng cho người đăng nhập, không dùng cho người được chọn khác.
                var username = User.Identity?.Name;
                ViewBag.CurrentUserAvatar = BuildPersonalAvatarUrl(account.AnhDaiDien);
                return PartialView("~/Views/DuAn/QuanLyCongViec/CongViecCaNhan.cshtml", model);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        [HttpGet]
        public IActionResult GetCongViecCaNhanDashboard([FromQuery] PersonalDashboardRequest request)
        {
            try
            {
                var account = GetCurrentProjectAccount();
                if (account == null) return Unauthorized();
                if (request == null || !ModelState.IsValid)
                    return BadRequest(new { success = false, message = "Dữ liệu lọc không hợp lệ." });
                if (request.TaiKhoanId == Guid.Empty)
                    return BadRequest(new { success = false, message = "Vui lòng chọn nhân sự cần theo dõi." });
                if (request.TuNgay == default || request.DenNgay == default || request.TuNgay.Date > request.DenNgay.Date)
                    return BadRequest(new { success = false, message = "Khoảng ngày không hợp lệ." });
                // Kiểm tra thêm ở FE bằng danh sách được backend cấp cho người đăng nhập.
                // Backend dashboard vẫn bắt buộc kiểm tra quyền bằng danh tính xác thực.
                var scope = PostAPI(URL_API.QUANLYCONGVIEC_GET_CONGVIECCANHAN_VIEWMODEL, new { });
                if (!scope.Status) throw new InvalidOperationException(scope.Message);
                var allowed = JsonConvert.DeserializeObject<CongViecCaNhanViewModel>(scope.Data?.ToString() ?? "{}");
                if (allowed?.NhanSu == null || !allowed.NhanSu.Any(x => x.Id == request.TaiKhoanId))
                    return StatusCode(403, new { success = false, message = "Bạn không có quyền theo dõi nhân sự này." });
                var response = PostAPI(URL_API.QUANLYCONGVIEC_GET_CONGVIECCANHAN_DASHBOARD, request);
                if (!response.Status) throw new InvalidOperationException(response.Message);
                // JObject giữ lại các trường mới trong response, không làm mất ảnh do DTO FE cũ.
                var data = JObject.Parse(response.Data?.ToString() ?? "{}");
                var returnedId = data.GetValue("TaiKhoanId", StringComparison.OrdinalIgnoreCase)?.ToString();
                if (!Guid.TryParse(returnedId, out var selectedId) || selectedId != request.TaiKhoanId)
                    throw new InvalidOperationException("Máy chủ trả về sai nhân sự.");
                var avatarProperty = data.Properties().FirstOrDefault(x => string.Equals(x.Name, "AnhDaiDien", StringComparison.OrdinalIgnoreCase));
                var avatar = BuildPersonalAvatarUrl(avatarProperty?.Value.Type == JTokenType.String ? avatarProperty.Value.ToString() : null);
                if (avatarProperty != null) avatarProperty.Value = avatar == null ? JValue.CreateNull() : new JValue(avatar);
                else data["AnhDaiDien"] = avatar == null ? JValue.CreateNull() : new JValue(avatar);
                // Serialize qua JsonConvert để bảo toàn JObject cả khi MVC dùng System.Text.Json.
                return Content(JsonConvert.SerializeObject(new { success = true, data }), "application/json; charset=utf-8");
            }
            catch (Exception ex)
            {
                return Json(new { success = false, message = ex.Message });
            }
        }

        private string? BuildPersonalAvatarUrl(string? path)
        {
            if (string.IsNullOrWhiteSpace(path)) return null;
            path = path.Trim();
            if (Uri.TryCreate(path, UriKind.Absolute, out var absolute))
                return absolute.Scheme == Uri.UriSchemeHttps ? absolute.AbsoluteUri : null;
            // 12/12/2026: ảnh qua FE (/Files/… sau đăng nhập) — cùng giao thức với trang nên không lo trộn http/https
            var host = FE.Helpers.Common.TepTrinhDuyet(Request);

            if (!Uri.TryCreate(host, UriKind.Absolute, out var baseUri) || (baseUri.Scheme != Uri.UriSchemeHttps && baseUri.Scheme != Uri.UriSchemeHttp))
                return null;
            return new Uri(new Uri(baseUri.AbsoluteUri.TrimEnd('/') + "/"), path.TrimStart('/')).AbsoluteUri;
        }


        [HttpPost]
        public IActionResult GetListDuAnThamGia(
    [DataSourceRequest] DataSourceRequest request,
    GetDuAnThamGiaRequest param)
        {
            try
            {
                request ??= new DataSourceRequest();
                param ??= new GetDuAnThamGiaRequest();

                var account = GetCurrentProjectAccount();
                if (account == null)
                    return Unauthorized();

                var page = request.Page > 0 ? request.Page : 1;
                var pageSize = request.PageSize > 0
                    ? Math.Min(request.PageSize, 100)
                    : SYS_CONFIG.PAGE_SIZE_DEFAULT;

                param.PageIndex = page - 1;
                param.RowPerPage = pageSize;
                param.TextSearch = param.TextSearch?.Trim() ?? string.Empty;
                param.VaiTro = NormalizeProjectRole(param.VaiTro);

                var response = PostAPI(
                    URL_API.QUANLYCONGVIEC_GET_DUANTHAMGIA,
                    param
                );

                if (response?.Data == null)
                {
                    return Json(new DataSourceResult
                    {
                        Data = Array.Empty<DuAnThamGiaDto>(),
                        Total = 0
                    });
                }

                if (!response.Status)
                {
                    throw new Exception(
                        response.Message ?? "Không thể tải danh sách dự án."
                    );
                }

                var paging = JsonConvert.DeserializeObject<GetListPagingResponse>(
                    response.Data.ToString()
                );

                var rows = paging?.Data == null
                    ? new List<DuAnThamGiaDto>()
                    : JsonConvert.DeserializeObject<List<DuAnThamGiaDto>>(
                        paging.Data.ToString()
                    ) ?? new List<DuAnThamGiaDto>();

                return Json(new DataSourceResult
                {
                    Data = rows,
                    Total = paging?.TotalRow ?? 0
                });
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult
                {
                    Data = Array.Empty<DuAnThamGiaDto>(),
                    Total = 0,
                    Errors = "Không tải được danh sách dự án: " + ex.Message
                });
            }
        }

        [HttpGet]
        public IActionResult GetChiTietDuAnThamGia(Guid duAnId)
        {
            try
            {
                var account = GetCurrentProjectAccount();
                if (account == null) return Unauthorized();
                var payload = new GetDuAnThamGiaRequest { DuAnId = duAnId };
                ResponseData response = PostAPI(URL_API.QUANLYCONGVIEC_GET_DUANCHITIETTHAMGIA, new { Id = duAnId });
                if (!response.Status) throw new Exception(response.Message);
                var data = JsonConvert.DeserializeObject<DuAnChiTietDashboardDto>(response.Data?.ToString() ?? "{}") ?? new();
                return Json(new { success = true, data });
            }
            catch (Exception ex)
            {
                return Json(new { success = false, message = ex.Message });
            }
        }

        private MODELS.HETHONG.MODELTaiKhoan? GetCurrentProjectAccount()
        {
            var userName = _contextAccessor.HttpContext?.User?.Identity?.Name;
            if (string.IsNullOrWhiteSpace(userName)) return null;
            ResponseData response = PostAPI(URL_API.TAIKHOAN_GETBYUSERNAME, new GetByUserNameRequest { UserName = userName });
            return response.Status && response.Data != null
                ? JsonConvert.DeserializeObject<MODELS.HETHONG.MODELTaiKhoan>(response.Data.ToString())
                : null;
        }

        private static string NormalizeProjectRole(string? value)
        {
            value = (value ?? "all").Trim().ToLowerInvariant();
            return value is "performer" or "reviewer" or "assignto" ? value : "all";
        }

        #endregion


        #region Nhac viec
        // 11/12/2026 — chủ dự án đổi tên đường dẫn «NhacViecDuKien» → «KetQuaTichLuy»; tên cũ chỉ chuyển hướng (giữ link / dấu trang cũ).
        [HttpGet]
        public ActionResult NhacViecDuKien()
        {
            if (string.Equals(Request.Headers["X-Requested-With"], "XMLHttpRequest", StringComparison.OrdinalIgnoreCase))
                return KetQuaTichLuy();
            return RedirectToActionPermanent(nameof(KetQuaTichLuy));
        }

        [HttpGet]
        public ActionResult KetQuaTichLuy()
        {
            try
            {
                // 12/12/2026 P1-5: «Thống kê công việc» (xếp hạng toàn công ty) = dòng SYS_MENU con, admin bật/tắt ở /VaiTro
                if (!FE.Helpers.Common.CoTab(User?.Identity?.Name, "quanlycongviec_thongkecontroller"))
                { ViewBag.ErrorMessage = "Bạn chưa được cấp quyền «Thống kê công việc». Liên hệ quản trị hệ thống."; return PartialView("~/Views/Shared/ErrorPartial.cshtml"); }
                // Nạp trong tab "Theo dõi kết quả" (AJAX) → chỉ trả phần nội dung; mở trực tiếp vẫn là trang đầy đủ
                if (string.Equals(Request.Headers["X-Requested-With"], "XMLHttpRequest", StringComparison.OrdinalIgnoreCase))
                    return PartialView("~/Views/DuAn/QuanLyCongViec/ThongKeCongViec.cshtml");
                return View("~/Views/DuAn/QuanLyCongViec/ThongKeCongViec.cshtml");
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }
        [HttpGet]
        public ActionResult GetNhacViecDuKien([FromQuery] GetNhacViecDuKienRequest request)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_GET_NHACVIEC_DUKIEN, request);
                if (!response.Status || response.Data == null)
                    return StatusCode(502, new { message = "Không tải được danh sách nhắc việc." });
                var items = JsonConvert.DeserializeObject<List<MODELNhacViecDuKien>>(response.Data.ToString())
                    ?? new List<MODELNhacViecDuKien>();
                var today = TimeZoneInfo.ConvertTimeFromUtc(DateTime.UtcNow,
                    TimeZoneInfo.FindSystemTimeZoneById("Asia/Ho_Chi_Minh")).ToString("yyyy-MM-dd");
                return Json(new { today, items });
            }
            catch (Exception ex)
            {
                return StatusCode(500, new { message = ex.Message });
            }
        }

        [HttpGet]
        public ActionResult GetThongKeGioCongPhongBan([FromQuery] GetThongKeGioCongPhongBanRequest request)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.THONGKESOGIOCONGPHONGBAN, request);
                if (!response.Status || response.Data == null)
                    return StatusCode(502, new { message = "Không tải được thống kê giờ công." });
                // 30/11/2026: BE có thể trả object (không có dữ liệu) thay vì mảng → không ném lỗi 500, trả danh sách rỗng
                var tok = Newtonsoft.Json.Linq.JToken.Parse(response.Data.ToString() ?? "[]");
                List<ThongKeGioCongThang> data =
                    tok is Newtonsoft.Json.Linq.JArray arr ? (arr.ToObject<List<ThongKeGioCongThang>>() ?? new List<ThongKeGioCongThang>())
                  : (tok is Newtonsoft.Json.Linq.JObject o && o["Data"] is Newtonsoft.Json.Linq.JArray da) ? (da.ToObject<List<ThongKeGioCongThang>>() ?? new List<ThongKeGioCongThang>())
                  : new List<ThongKeGioCongThang>();
                return Json(new { data });
            }
            catch (Exception ex)
            {
                return StatusCode(500, new { message = ex.Message });
            }
        }

        [HttpPost]
        [ValidateAntiForgeryToken]
        public ActionResult DanhDauNhacViecDaXem(Guid id)
        {
            try
            {
                if (id == Guid.Empty) return BadRequest(new { message = "Thiếu mã công việc." });
                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_DANHDAU_NHACVIEC_DAXEM,
                    new { Id = id });
                if (!response.Status || response.Data == null)
                    return StatusCode(502, new { message = "Không đánh dấu được công việc." });
                var success = JsonConvert.DeserializeObject<bool>(response.Data.ToString());
                return Json(new { success });
            }
            catch (Exception ex)
            {
                return StatusCode(500, new { message = ex.Message });
            }
        }


        #endregion


        #region quản lý file cho du an

        [HttpGet]
        public IActionResult TepCongViecDuAn(
     Guid duAnId,
     int page = 1,
     int pageSize = 12)
        {
            if (duAnId == Guid.Empty)
                return BadRequest("DuAnId không hợp lệ.");

            try
            {
                var result = this.PostAPI(
                    URL_API.QUANLYCONGVIEC_GETTEPCONGVIECDUAN,
                    new GetTepCongViecDuAnRequest
                    {
                        DuAnId = duAnId,
                        PageIndex = 0,
                        RowPerPage = 100
                    });

                if (result == null)
                    throw new Exception("Không nhận được phản hồi từ API.");

                if (!result.Status)
                {
                    throw new Exception(
                        string.IsNullOrWhiteSpace(result.Message)
                            ? "Không thể tải tệp đính kèm dự án."
                            : result.Message);
                }

                var json = result.Data?.ToString();

                if (string.IsNullOrWhiteSpace(json))
                    throw new Exception("API không trả về dữ liệu tệp dự án.");

                var data = JsonConvert
                    .DeserializeObject<TepDuAnTreeResponse>(json);

                if (data == null)
                    throw new Exception("Dữ liệu tệp dự án không hợp lệ.");

                var files = data.Files
                    ?? new List<MODELTepCongViecDuAn>();

                var model = new TepCongViecDuAnVm
                {
                    DuAnId = duAnId,

                    Files = files,

                    TreeNodes = data.TreeNodes
                        ?? new List<TepDuAnTreeNode>(),

                    TotalRow = files.Count,

                    PageIndex = 0,

                    PageSize = Math.Max(1, files.Count)
                };

                return PartialView(
                    "~/Views/DuAn/QuanLyCongViec/_TepDinhKemTheoDuAn.cshtml",
                    model);
            }
            catch (Exception ex)
            {
                return StatusCode(
                    StatusCodes.Status500InternalServerError,
                    "Lỗi tải tệp công việc: " + ex.Message);
            }
        }
        #endregion

        #region Dashboard công việc cá nhân
        // ======================================================================
        // QuanLyCongViecController.GetListNhanSuChamCong
        // Thay thế action cũ. Thay đổi so với bản cũ:
        //   1. Fallback page/pageSize nếu [DataSourceRequest] không bind được.
        //   2. Chặn an toàn khi API backend KHÔNG phân trang (trả về cả danh sách):
        //      tự cắt đúng trang và lấy Total = tổng số dòng.
        //   3. Chặn an toàn khi API trả TotalRow sai (0 hoặc nhỏ hơn số dòng thực tế):
        //      ước lượng Total để pager vẫn cho đi tiếp sang trang sau.
        //   4. Header X-Debug-* (chỉ khi Development) để kiểm tra API trả gì.
        // ======================================================================
        [HttpGet]
        [ResponseCache(NoStore = true, Location = ResponseCacheLocation.None)]
        public IActionResult GetListNhanSuChamCong(
            [DataSourceRequest] DataSourceRequest request,
            GetListNhanSuChamCongRequest param)
        {
            try
            {
                if (!ModelState.IsValid)
                {
                    return BadRequest(new { Message = CommonFunc.GetModelState(ModelState) });
                }

                param ??= new GetListNhanSuChamCongRequest();

                // Nhận phân trang từ Kendo; nếu binder không đọc được thì giữ giá trị đã bind vào param.
                if (request != null && request.Page > 0) param.Page = request.Page;
                if (request != null && request.PageSize > 0) param.PageSize = request.PageSize;

                if (param.Page < 1 || param.PageSize < 1 || param.PageSize > 100)
                {
                    return BadRequest(new { Message = "Phân trang không hợp lệ. Số dòng mỗi trang từ 1 đến 100." });
                }

                long skipLong = (long)(param.Page - 1) * param.PageSize;
                if (skipLong > int.MaxValue)
                {
                    return BadRequest(new { Message = "Chỉ số phân trang vượt giới hạn." });
                }
                int skip = (int)skipLong;

                param.TuNgay = param.TuNgay?.Date;
                param.DenNgay = param.DenNgay?.Date;
                param.TextSearch = param.TextSearch?.Trim() ?? string.Empty;

                if (param.TuNgay.HasValue && param.DenNgay.HasValue && param.TuNgay.Value > param.DenNgay.Value)
                {
                    return BadRequest(new { Message = "Từ ngày phải nhỏ hơn hoặc bằng đến ngày." });
                }

                if (param.TextSearch.Length > 4000)
                {
                    return BadRequest(new { Message = "Từ khóa tối đa 4.000 ký tự." });
                }

                if (param.DonViId == Guid.Empty) param.DonViId = null;
                if (param.PhongBanId == Guid.Empty) param.PhongBanId = null;

                ResponseData response = this.PostAPI(URL_API.QUANLYCONGVIEC_GET_LIST_NHANSUCHAMCONG, param);

                if (response == null)
                {
                    return StatusCode(502, new { Message = "Không nhận được phản hồi từ API chấm công." });
                }

                if (!response.Status)
                {
                    return BadRequest(new
                    {
                        Message = string.IsNullOrWhiteSpace(response.Message)
                            ? "Không tải được danh sách nhân sự chấm công."
                            : response.Message
                    });
                }

                var json = response.Data?.ToString();
                if (string.IsNullOrWhiteSpace(json))
                {
                    return StatusCode(502, new { Message = "API không trả về dữ liệu phân trang." });
                }

                var paging = JsonConvert.DeserializeObject<GetListPagingResponse>(json);
                if (paging == null)
                {
                    return StatusCode(502, new { Message = "Dữ liệu phân trang chấm công không hợp lệ." });
                }

                var rows = paging.Data == null
                    ? new List<MODELChamCongNhanSu>()
                    : JsonConvert.DeserializeObject<List<MODELChamCongNhanSu>>(paging.Data.ToString())
                      ?? new List<MODELChamCongNhanSu>();

                long apiTotal = paging.TotalRow;
                int apiRowCount = rows.Count;
                long total = apiTotal;

                if (rows.Count > param.PageSize)
                {
                    // (2) API trả về cả danh sách, không phân trang -> tự cắt trang tại đây.
                    total = Math.Max(total, rows.Count);
                    rows = rows.Skip(skip).Take(param.PageSize).ToList();
                }
                else if (total < skip + rows.Count)
                {
                    // (3) TotalRow sai (0 hoặc chỉ bằng số dòng của 1 trang).
                    // Nếu trang hiện tại đầy thì giả định còn trang sau để pager cho phép bấm tiếp.
                    total = skip + rows.Count + (rows.Count == param.PageSize ? 1 : 0);
                }

                var env = HttpContext.RequestServices.GetService(typeof(Microsoft.AspNetCore.Hosting.IWebHostEnvironment))
                          as Microsoft.AspNetCore.Hosting.IWebHostEnvironment;
                if (env != null && env.EnvironmentName == "Development")
                {
                    Response.Headers["X-Debug-Page"] = param.Page.ToString();
                    Response.Headers["X-Debug-PageSize"] = param.PageSize.ToString();
                    Response.Headers["X-Debug-ApiRows"] = apiRowCount.ToString();
                    Response.Headers["X-Debug-ApiTotalRow"] = apiTotal.ToString();
                }

                var result = new DataSourceResult
                {
                    Data = rows,
                    Total = (int)Math.Min(total, int.MaxValue)
                };

                return Content(
                    JsonConvert.SerializeObject(result, new JsonSerializerSettings
                    {
                        ContractResolver = new Newtonsoft.Json.Serialization.DefaultContractResolver()
                    }),
                    "application/json; charset=utf-8");
            }
            catch (Exception)
            {
                return StatusCode(500, new { Message = "Lỗi tải danh sách nhân sự chấm công." });
            }
        }
        #endregion
    }
}
