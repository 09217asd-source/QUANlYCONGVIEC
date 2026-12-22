using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.TAICHINH.QUANLYCHI.Dtos;
using MODELS.TAICHINH.QUANLYCHI.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.TAICHINH
{
    public partial class QuanLyChiController : BaseController<QuanLyChiController>
    {
        // Cảnh báo theo dõi trên header (BE lọc theo quyền)
        [HttpPost]
        public JsonResult CanhBaoTheoDoi()
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.CANHBAO_THEODOI, new { });
                if (!response.Status) throw new Exception(response.Message);

                var data = JsonConvert.DeserializeObject<List<MODELCanhBaoTheoDoi>>(response.Data.ToString()) ?? new List<MODELCanhBaoTheoDoi>();
                foreach (var nhom in data)
                {
                    nhom.Url = nhom.Ma switch
                    {
                        "CHI" => Url.Action("Index", "QuanLyChi"),
                        "THU" => Url.Action("Index", "QuanLyThu"),
                        "LUONG" or "CHOTLUONG" or "KTLUONG" => Url.Action("QuanLyLuong", "Luong"),
                        "HOPDONG" => Url.Action("Index", "ThongTinNhanSu"),
                        "XE" => Url.Action("Index", "QuanLyXe"),
                        "LOINHUAN" => Url.Action("Index", "DashBoardTaiChinh") + "#dieu-hanh",
                        "CONGNO" => Url.Action("Index", "DashBoardTaiChinh") + "?sheet=congno#dieu-hanh",
                        "TAISAN" => Url.Action("Index", "ThongTinTaiSan") + "#can-chu-y",
                        "GIOCONG" => Url.Action("Index", "ThongKeSoGioCongTheoDuAn"),
                        _ => null
                    };
                }
                return Json(new { IsSuccess = true, Message = "", Data = data });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = ex.Message, Data = "" });
            }
        }

        // Ngân sách còn lại của dự án khi lập phiếu chi
        [HttpPost]
        public JsonResult NganSachDuAn(Guid id)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCHI_NGANSACHDUAN, new GetByIdRequest { Id = id });
                if (!response.Status) throw new Exception(response.Message);
                return Json(new { IsSuccess = true, Message = "", Data = JsonConvert.DeserializeObject<MODELNganSachDuAn>(response.Data.ToString()) });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = ex.Message, Data = "" });
            }
        }

        public IActionResult Index()
        {
            var breadcrumbs = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Quản lý tài chính", Url = "#", IsActive = true  }

            };

            ViewData["Breadcrumbs"] = breadcrumbs;
            ViewBag.QuyenLuong = GetPhanQuyen("payrollcontroller");
            return View("~/Views/TaiChinh/QuanLyChi/Index.cshtml", GetPhanQuyen());
        }

        // Sổ theo dõi và phương án hợp đồng nhúng trong màn hình
        [HttpGet]
        public IActionResult SoTheoDoi(DateTime? tuNgay, DateTime? denNgay)
        {
            ResponseData response = this.PostAPI(URL_API.QUANLYCHI_SOTHEODOI, new MODELS.TAICHINH.QUANLYCHI.Requests.BaoCaoLoiNhuanRequest { TuNgay = tuNgay, DenNgay = denNgay });
            return Json(new { IsSuccess = response.Status, response.Message, Data = response.Status && response.Data != null ? JsonConvert.DeserializeObject<List<MODELS.TAICHINH.QUANLYCHI.Dtos.MODELTrangSo>>(response.Data.ToString()) : null });
        }

        [HttpGet]
        public IActionResult PhuongAn()
        {
            ResponseData response = this.PostAPI(URL_API.QUANLYCHI_PHUONGAN, new { });
            return Json(new { IsSuccess = response.Status, response.Message, Data = response.Status && response.Data != null ? JsonConvert.DeserializeObject<MODELS.TAICHINH.QUANLYCHI.Dtos.MODELPhuongAnTongHop>(response.Data.ToString()) : null });
        }

        // Kế toán lương xem và lập phiếu ngay tại Quản lý chi (BE kiểm tra quyền bảng lương)
        [HttpPost]
        public JsonResult KeToanLuong(MODELS.QUANLYNHANSU.PAYROLL.Requests.LapPhieuLuongRequest param)
        {
            if (param == null) return Json(new { IsSuccess = false, Message = "Dữ liệu không hợp lệ" });
            param.Loai = "XEM";
            ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_KETOANLUONG, param);
            return Json(new { IsSuccess = response.Status, response.Message, Data = response.Status && response.Data != null ? JsonConvert.DeserializeObject<MODELS.QUANLYNHANSU.PAYROLL.Dtos.KeToanLuongModel>(response.Data.ToString()) : null });
        }

        [HttpPost]
        public JsonResult LapPhieuLuong([FromBody] MODELS.QUANLYNHANSU.PAYROLL.Requests.LapPhieuLuongRequest param)
        {
            if (param == null) return Json(new { IsSuccess = false, Message = "Dữ liệu không hợp lệ" });
            ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_LAPPHIEULUONG, param);
            return Json(new { IsSuccess = response.Status, response.Message, Data = response.Data?.ToString() });
        }

        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, PostQuanLyChiGetListPaging param)
        {
            try
            {
                var result = new List<MODELQuanLyChi>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.QUANLYCHI_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (!response.Status)
                {
                    throw new Exception(response.Message);
                }

                var dataResult = JsonConvert.DeserializeObject<MODELQuanLyChiGetListPagingResponse>(response.Data.ToString());
                result = JsonConvert.DeserializeObject<List<MODELQuanLyChi>>(dataResult.Data.ToString());
                dataSourceResult = result.ToDataSourceResult(request);
                dataSourceResult.Total = dataResult.TotalRow;
                dataSourceResult.Data = result;

                return Json(new
                {
                    Total = dataSourceResult.Total,
                    Data = dataSourceResult.Data,
                    TongTienChi = dataResult.TongTienChi
                });
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult
                {
                    Errors = "Lỗi tải danh sách: " + ex.Message
                });
            }
        }

        public IActionResult GetListAll()
        {
            try
            {
                var result = new List<MODELQuanLyChi>();
                ResponseData response = this.PostAPI(URL_API.QUANLYCHI_GETLIST, new GetAllRequest());

                if (response.Status)
                {
                    result = JsonConvert.DeserializeObject<List<MODELQuanLyChi>>(response.Data.ToString());
                }
                else
                {
                    throw new Exception(response.Message);
                }

                return Json(result);
            }
            catch
            {
                return Json(new List<MODELQuanLyChi>());
            }
        }

        public ActionResult ShowViewPopup(Guid id)
        {
            try
            {
                PostQuanLyChiRequest obj = new PostQuanLyChiRequest();

                if (id != Guid.Empty)
                {
                    ResponseData response = this.PostAPI(URL_API.QUANLYCHI_GETBYPOST, new { Id = id });

                    if (response.Status)
                    {
                        obj = JsonConvert.DeserializeObject<PostQuanLyChiRequest>(response.Data.ToString());
                    }
                }

                return PartialView("~/Views/TaiChinh/QuanLyChi/PopupView.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        public ActionResult ShowInsertPopup()
        {
            try
            {
                PostQuanLyChiRequest obj = new PostQuanLyChiRequest();

                ResponseData response = this.PostAPI(URL_API.QUANLYCHI_GETBYPOST, new { Id = Guid.Empty });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostQuanLyChiRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/TaiChinh/QuanLyChi/PopupDetailNew.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        public ActionResult ShowUpdatePopup(Guid id)
        {
            try
            {
                PostQuanLyChiRequest obj = new PostQuanLyChiRequest();

                ResponseData response = this.PostAPI(URL_API.QUANLYCHI_GETBYPOST, new { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostQuanLyChiRequest>(response.Data.ToString());
                }
                return PartialView("~/Views/TaiChinh/QuanLyChi/PopupDetailNew.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        [HttpPost]
        public JsonResult Post([DataSourceRequest] DataSourceRequest dataSourceRequest, PostQuanLyChiRequest param)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    // Parse JsonChiTiet và JsonDinhKhoan từ view sang List model trước khi gửi sang BE
                    if (!string.IsNullOrEmpty(param.JsonChiTiet))
                    {
                        try
                        {
                            param.ListChiTiet = JsonConvert.DeserializeObject<List<PostQuanLyChiChiTietRequest>>(param.JsonChiTiet) ?? new();
                        }
                        catch { }
                    }

                    if (!string.IsNullOrEmpty(param.JsonDinhKhoan))
                    {
                        try
                        {
                            param.ListDinhKhoan = JsonConvert.DeserializeObject<List<PostQuanLyChiDinhKhoanRequest>>(param.JsonDinhKhoan) ?? new();
                        }
                        catch { }
                    }

                    ResponseData response;
                    if (param.IsEdit)
                    {
                        response = this.PostAPI(URL_API.QUANLYCHI_UPDATE, param);
                    }
                    else
                    {
                        response = this.PostAPI(URL_API.QUANLYCHI_INSERT, param);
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
        public JsonResult Delete([DataSourceRequest] DataSourceRequest dataSourceRequest, List<Guid> listSelectedId)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCHI_DELETELIST, new { ids = listSelectedId }); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }
        [HttpPost]
        public JsonResult Duyet([DataSourceRequest] DataSourceRequest dataSourceRequest, DeleteListRequest param)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCHI_DUYET, param); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi duyệt thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }
        [HttpPost]
        public JsonResult GuiThongTin([DataSourceRequest] DataSourceRequest dataSourceRequest, QuanLyChiDuyetRequest param)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCHI_GUITHONGTIN, param); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi duyệt thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        #region QuanLyChiChiTiet
        public IActionResult GetListChiTiet([DataSourceRequest] DataSourceRequest request, PostQuanLyChiChiTietGetListRequest param)
        {
            try
            {
                var result = new List<MODELQuanLyChiChiTiet>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.QUANLYCHICHITIET_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELQuanLyChiChiTiet>>(dataResult.Data.ToString());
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
        public JsonResult PostChiTiet(PostQuanLyChiChiTietRequest param)
        {
            try
            {
                //if (ModelState.IsValid)
                //{
                ResponseData response;
                if (param.IsEdit)
                {
                    response = this.PostAPI(URL_API.QUANLYCHICHITIET_UPDATE, param);
                }
                else
                {
                    response = this.PostAPI(URL_API.QUANLYCHICHITIET_INSERT, param);
                }

                if (!response.Status)
                {
                    throw new Exception(response.Message);
                }
                //}
                //else
                //{
                //    return Json(new { IsSuccess = false, Message = CommonFunc.GetModelState(this.ModelState), Data = "" });
                //}
                return Json(new { IsSuccess = true, Message = "", Data = "" });
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult
                {
                    Errors = ex.Message
                });
            }
        }

        [HttpPost]
        public JsonResult DeleteChiTiet(List<Guid> listSelectedId)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYCHICHITIET_DELETELIST, new { ids = listSelectedId });
                if (!response.Status)
                {
                    throw new Exception(response.Message);
                }
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }
        #endregion

        public ActionResult GetAllComboboxNguonChi()
        {
            ResponseData response = this.PostAPI(URL_API.QUANLYCHI_GETALLCOMBOBOX_NGUONCHI, new GetAllRequest());
            if (response == null || response.Data == null)
            {
                return Json(new List<MODELCombobox>()); // hoặc Json(null)
            }
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
    }
}
