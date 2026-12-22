using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DUAN.QUANLYDUAN.Dtos;
using MODELS.DUAN.QUANLYDUAN.Requests;
using MODELS.DUAN.TRANGTHAICONGVIEC.Dtos;
using Newtonsoft.Json;

namespace FE.Controllers.DUAN
{
    public partial class TheoDoiDuAnController : BaseController<TheoDoiDuAnController>
    {
        public IActionResult Index(Guid? id)
        {
            var chan = ChanMan(); if (chan != null) return chan;   // 16/12/2026: chưa có quyền Xem → trang báo, không để trắng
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


            ViewBag.XemChiPhi = XemChiPhi();
            ViewBag.XemViec = GetPhanQuyen("quanlycongvieccontroller").IsXem;
            return View("~/Views/DuAn/TheoDoiDuAn/Index.cshtml", GetPhanQuyen());
        }

        // Cùng điều kiện với BE: dashboard tài chính, hoặc đủ thu, chi, lương
        private bool XemChiPhi() => GetPhanQuyen("dashboardtaichinhcontroller").IsXem
            || (GetPhanQuyen("quanlychicontroller").IsXem && GetPhanQuyen("quanlythucontroller").IsXem && GetPhanQuyen("payrollcontroller").IsXem);

        // Chi phí từng dự án, bản công khai chỉ để xem
        public IActionResult ChiPhiCongKhai(Guid? id)
        {
            var quyen = GetPhanQuyen();
            if (!quyen.IsXem) return View("~/Views/Shared/NoPermission.cshtml");
            ViewBag.ChiPhiCongKhai = true;
            ViewBag.ChiPhiDuAnId = id;
            return View("~/Views/DuAn/TheoDoiDuAn/Index.cshtml", quyen);
        }

        // Sơ đồ tư duy theo dõi một dự án
        [HttpGet]
        public IActionResult SoDo(Guid id) => DocJson<MODELS.DUAN.QUANLYDUAN.Dtos.MODELSoDoDuAn>(URL_API.THEODOIDUAN_SODO, new { Id = id });

        [HttpGet]
        public IActionResult ChiPhiCongKhaiDuLieu(Guid? id) => DocJson<List<MODELS.TAICHINH.QUANLYCHI.Dtos.MODELChiPhiCongKhai>>(URL_API.THEODOIDUAN_CHIPHICONGKHAI, new { Id = id ?? Guid.Empty });



        #region Quy trình, phương án hợp đồng, sổ theo dõi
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
        public IActionResult QuyTrinh(Guid id) => DocJson<MODELS.DUAN.QUANLYDUAN.Dtos.MODELQuyTrinhDuAn>(URL_API.THEODOIDUAN_QUYTRINH, new { Id = id });

        [HttpGet]
        public IActionResult QuyTrinhMau(MODELS.DUAN.QUANLYDUAN.Dtos.LayMauQuyTrinhRequest param) => DocJson<MODELS.DUAN.QUANLYDUAN.Dtos.MODELQuyTrinhDuAn>(URL_API.THEODOIDUAN_QUYTRINHMAU, param);

        // Bản đồ dự án theo chủ đầu tư
        [HttpGet]
        public IActionResult BanDoChuDauTu() => DocJson<List<MODELS.DUAN.QUANLYDUAN.Dtos.MODELChuDauTuBanDo>>(URL_API.THEODOIDUAN_BANDOCHUDAUTU, new { });

        [HttpPost]
        public JsonResult LuuToaDoChuDauTu([FromBody] MODELS.DUAN.QUANLYDUAN.Dtos.LuuToaDoChuDauTuRequest param) => GhiJson(URL_API.THEODOIDUAN_LUUTOADOCHUDAUTU, param);

        [HttpGet]
        public IActionResult QuyTrinhTongHop() => DocJson<MODELS.DUAN.QUANLYDUAN.Dtos.MODELQuyTrinhTongHop>(URL_API.THEODOIDUAN_QUYTRINHTONGHOP, new { });

        [HttpPost]
        public JsonResult LuuQuyTrinh([FromBody] MODELS.DUAN.QUANLYDUAN.Dtos.MODELQuyTrinhDuAn param) => GhiJson(URL_API.THEODOIDUAN_LUUQUYTRINH, param);

        [HttpPost]
        public JsonResult LuuMauQuyTrinh(MODELS.DUAN.QUANLYDUAN.Dtos.LuuMauQuyTrinhRequest param) => GhiJson(URL_API.THEODOIDUAN_LUUMAUQUYTRINH, param);

        [HttpPost]
        public JsonResult ApDungQuyTrinh([FromBody] MODELS.DUAN.QUANLYDUAN.Dtos.ApDungQuyTrinhRequest param) => GhiJson(URL_API.THEODOIDUAN_APDUNGQUYTRINH, param);

        // Định mức, quy trình, hồ sơ theo loại hợp đồng; truyền id dự án thì kèm phần chỉnh riêng
        [HttpGet]
        public IActionResult CauHinhHopDong(Guid? id) => DocJson<MODELS.TAICHINH.QUANLYCHI.Dtos.MODELCauHinhHopDong>(URL_API.THEODOIDUAN_CAUHINHHOPDONG, new { Id = id ?? Guid.Empty });

        [HttpPost]
        public JsonResult LuuCauHinh([FromBody] MODELS.TAICHINH.QUANLYCHI.Dtos.LuuCauHinhRequest param) => GhiJson(URL_API.THEODOIDUAN_LUUCAUHINH, param);

        // Chi phí dự án: nhân công quy đổi theo lương và các khoản chi, kèm chứng minh
        [HttpGet]
        public IActionResult ChiPhiCacDuAn() => DocJson<MODELS.TAICHINH.QUANLYCHI.Dtos.MODELChiPhiTongHop>(URL_API.THEODOIDUAN_CHIPHICACDUAN, new { });

        [HttpGet]
        public IActionResult ChiPhiDuAn(Guid id) => DocJson<MODELS.TAICHINH.QUANLYCHI.Dtos.MODELChiPhiDuAn>(URL_API.THEODOIDUAN_CHIPHIDUAN, new { Id = id });

        // Sổ theo dõi nhúng trong màn hình dự án
        [HttpGet]
        public IActionResult SoTheoDoi(DateTime? tuNgay, DateTime? denNgay) => DocJson<List<MODELS.TAICHINH.QUANLYCHI.Dtos.MODELTrangSo>>(URL_API.QUANLYCHI_SOTHEODOI, new MODELS.TAICHINH.QUANLYCHI.Requests.BaoCaoLoiNhuanRequest { TuNgay = tuNgay, DenNgay = denNgay });

        [HttpGet]
        public IActionResult PhuongAn(Guid? id) => DocJson<MODELS.TAICHINH.QUANLYCHI.Dtos.MODELPhuongAnTongHop>(URL_API.THEODOIDUAN_PHUONGAN, new { Id = id ?? Guid.Empty });
        #endregion

        #region Hồ sơ dự án, hồ sơ mẫu
        [HttpGet]
        public IActionResult HoSo(Guid id) => DocJson<MODELS.DUAN.HOSODUAN.Dtos.MODELHoSoCuaDuAn>(URL_API.THEODOIDUAN_HOSO, new { Id = id });

        [HttpGet]
        public IActionResult HoSoTongHop() => DocJson<MODELS.DUAN.HOSODUAN.Dtos.MODELHoSoTongHop>(URL_API.THEODOIDUAN_HOSOTONGHOP, new { });

        [HttpPost]
        public JsonResult ApDungHoSo([FromBody] MODELS.DUAN.HOSODUAN.Dtos.ApDungHoSoRequest param) => GhiJson(URL_API.THEODOIDUAN_APDUNGHOSO, param);

        [HttpPost]
        public JsonResult BoHoSo(Guid id) => GhiJson(URL_API.THEODOIDUAN_BOHOSO, new { Id = id });

        [HttpPost]
        public JsonResult LuuTepHoSo([FromBody] MODELS.DUAN.HOSODUAN.Dtos.LuuTepHoSoRequest param) => GhiJson(URL_API.THEODOIDUAN_LUUTEPHOSO, param);

        [HttpPost]
        public JsonResult XoaTepHoSo(Guid id) => GhiJson(URL_API.THEODOIDUAN_XOATEPHOSO, new { Id = id });

        [HttpGet]
        public IActionResult HoSoMau() => DocJson<MODELS.NGHIEPVU.HOSOMAU.Dtos.MODELDsMauHoSo>(URL_API.THEODOIDUAN_HOSOMAU, new { });

        [HttpPost]
        public JsonResult LuuHoSoMau([FromBody] MODELS.NGHIEPVU.HOSOMAU.Dtos.MODELMauHoSo param) => GhiJson(URL_API.THEODOIDUAN_LUUHOSOMAU, param);

        [HttpPost]
        public JsonResult XoaHoSoMau(Guid id) => GhiJson(URL_API.THEODOIDUAN_XOAHOSOMAU, new { Id = id });

        [HttpPost]
        public JsonResult TaoMauGoiY([FromBody] MODELS.NGHIEPVU.HOSOMAU.Dtos.TaoMauGoiYRequest param) => GhiJson(URL_API.THEODOIDUAN_TAOMAUGOIY, param);

        // 05/12/2026 — phiên bản tệp biểu mẫu (phase33c)
        [HttpGet]
        public IActionResult HoSoMauPhienBan(Guid id) => DocJson<List<MODELS.NGHIEPVU.HOSOMAU.Dtos.MODELBmPhienBan>>(URL_API.THEODOIDUAN_HOSOMAU_PHIENBAN, new { Id = id });

        [HttpPost]
        public JsonResult HoSoMauKhoiPhuc([FromBody] MODELS.NGHIEPVU.HOSOMAU.Dtos.KhoiPhucPhienBanRequest param) => GhiJson(URL_API.THEODOIDUAN_HOSOMAU_KHOIPHUC, param);
        #endregion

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

        public ActionResult GetThongKeTrangThaiDuAn(GetListQuanLyDuAnRequest param)
        {
            var response = this.PostAPI(URL_API.QUANLYDUAN_GETTHONGKETRANGTHAIDUAN, param);
            var result = JsonConvert.DeserializeObject<MODELThongKeTrangThai>(response.Data.ToString());
            return Json(result);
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

        #region  ShowViewDuAn
        public ActionResult ShowViewDuAn(Guid? id)
        {
            return PartialView("~/Views/DuAn/TheoDoiDuAn/TaskDetail.cshtml", id);
        }
        #endregion
        #region  ShowViewCongViecDuAn
        public ActionResult ShowViewCongViecDuAn(Guid? id)
        {
            ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_GETBYID, new { Id = id });
            var obj = new MODELQuanLyDuAn()
            {
                Id = id != null ? id.Value : Guid.Empty,
                TenDuAn = "",
            };
            if (response.Status)
            {
                obj = JsonConvert.DeserializeObject<MODELQuanLyDuAn>(response.Data.ToString());
            }

            return PartialView("~/Views/DuAn/TheoDoiDuAn/ListDetail.cshtml", obj);
        }
        #endregion

    }
}
