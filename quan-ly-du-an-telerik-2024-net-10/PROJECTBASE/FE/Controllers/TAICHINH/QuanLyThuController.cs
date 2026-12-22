using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.TAICHINH.QUANLYTHU.Dtos;
using MODELS.TAICHINH.QUANLYTHU.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.TAICHINH;

public partial class QuanLyThuController : BaseController<QuanLyThuController>
{
    public IActionResult Index()
    {
        var breadcrumbs = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Quản lý thu", Url = "#", IsActive = true  }

            };

        ViewData["Breadcrumbs"] = breadcrumbs;
        return View("~/Views/TaiChinh/QuanLyThu/Index.cshtml", GetPhanQuyen());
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

    public IActionResult GetList([DataSourceRequest] DataSourceRequest request, PostQuanLyThuGetListPaging param)
    {
        try
        {
            var result = new List<MODELQuanLyThu>();
            param.PageIndex = request.Page > 0 ? request.Page - 1 : 0;
            param.RowPerPage = request.PageSize > 0 ? request.PageSize : (param.RowPerPage > 0 ? param.RowPerPage : 50);
            param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


            ResponseData response = this.PostAPI(URL_API.QUANLYTHU_GETLIST, param);
            DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
            if (!response.Status)
            {
                throw new Exception(response.Message);
            }

            var dataResult = JsonConvert.DeserializeObject<MODELQuanLyThuGetListPagingResponse>(response.Data.ToString());
            result = JsonConvert.DeserializeObject<List<MODELQuanLyThu>>(dataResult.Data.ToString());
            dataSourceResult = result.ToDataSourceResult(request);
            dataSourceResult.Total = dataResult.TotalRow;
            dataSourceResult.Data = result;

            return Json(new
            {
                Total = dataSourceResult.Total,
                Data = dataSourceResult.Data,
                TongTienThu = dataResult.TongTienThu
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

    public ActionResult ShowViewPopup(Guid id)
    {
        try
        {
            PostQuanLyThuRequest obj = new();

            if (id != Guid.Empty)
            {
                ResponseData response = this.PostAPI(URL_API.QUANLYTHU_GETBYPOST, new { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostQuanLyThuRequest>(response.Data.ToString());
                }
            }

            return PartialView("~/Views/TaiChinh/QuanLyThu/PopupView.cshtml", obj);
        }
        catch (Exception ex)
        {
            ViewBag.ErrorMessage = ex.Message;
            return PartialView("~/Views/Shared/ErrorPartial.cshtml");
        }
    }

    [HttpGet]
    public IActionResult GetThongKeThuDuAn(Guid duAnId, Guid? phieuThuId)
    {
        try
        {
            ResponseData response = this.PostAPI(URL_API.QUANLYTHU_GETTHONGKEDUAN, new GetThongKeThuDuAnRequest
            {
                DuAnId = duAnId,
                PhieuThuId = phieuThuId
            });

            if (response != null && response.Status && response.Data != null)
            {
                var data = JsonConvert.DeserializeObject<MODELThongKeThuDuAn>(response.Data.ToString());
                return Json(new { IsSuccess = true, Data = data });
            }
            return Json(new { IsSuccess = false, Message = response?.Message ?? "Không lấy được dữ liệu" });
        }
        catch (Exception ex)
        {
            return Json(new { IsSuccess = false, Message = ex.Message });
        }
    }

    [HttpGet]
    public IActionResult GetById(Guid id)
    {
        try
        {
            if (id == Guid.Empty)
                return Json(new { IsSuccess = false, Message = "Id không hợp lệ" });

            ResponseData response = this.PostAPI(URL_API.QUANLYTHU_GETBYPOST, new { Id = id });
            if (response != null && response.Status && response.Data != null)
            {
                var obj = JsonConvert.DeserializeObject<PostQuanLyThuRequest>(response.Data.ToString());
                return Json(new { IsSuccess = true, Data = obj });
            }
            return Json(new { IsSuccess = false, Message = response?.Message ?? "Không tìm thấy dữ liệu" });
        }
        catch (Exception ex)
        {
            return Json(new { IsSuccess = false, Message = ex.Message });
        }
    }

    public ActionResult ShowInsertPopup()
    {
        try
        {
            PostQuanLyThuRequest obj = new();

            ResponseData response = this.PostAPI(URL_API.QUANLYTHU_GETBYPOST, new { Id = Guid.Empty });

            if (response.Status)
            {
                obj = JsonConvert.DeserializeObject<PostQuanLyThuRequest>(response.Data.ToString());
            }

            return PartialView("~/Views/TaiChinh/QuanLyThu/PopupDetailNew.cshtml", obj);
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
            PostQuanLyThuRequest obj = new();

            ResponseData response = this.PostAPI(URL_API.QUANLYTHU_GETBYPOST, new { Id = id });

            if (response.Status)
            {
                obj = JsonConvert.DeserializeObject<PostQuanLyThuRequest>(response.Data.ToString());
            }

            return PartialView("~/Views/TaiChinh/QuanLyThu/PopupDetailNew.cshtml", obj);
        }
        catch (Exception ex)
        {
            ViewBag.ErrorMessage = ex.Message;
            return PartialView("~/Views/Shared/ErrorPartial.cshtml");
        }
    }

    [HttpPost]
    public JsonResult Post([DataSourceRequest] DataSourceRequest dataSourceRequest, PostQuanLyThuRequest param)
    {
        try
        {
            if (param != null && ModelState.IsValid)
            {
                if (!string.IsNullOrEmpty(param.JsonDinhKhoan))
                {
                    try
                    {
                        param.ChiTiets = JsonConvert.DeserializeObject<List<PostQuanLyThuChiTietRequest>>(param.JsonDinhKhoan) ?? new();
                    }
                    catch { }
                }

                ResponseData response;
                if (param.IsEdit)
                {
                    response = this.PostAPI(URL_API.QUANLYTHU_UPDATE, param);
                }
                else
                {
                    response = this.PostAPI(URL_API.QUANLYTHU_INSERT, param);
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
            ResponseData response = this.PostAPI(URL_API.QUANLYTHU_DELETELIST, new { ids = listSelectedId }); ;
            return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
        }
        catch (Exception ex)
        {
            string message = "Lỗi xóa thông tin: " + ex.Message;
            return Json(new { IsSuccess = false, Message = message, Data = "" });
        }
    }

    // loai: GUI, DUYET, BODUYET
    [HttpPost]
    public JsonResult TrangThai(string loai, List<Guid> listSelectedId)
    {
        try
        {
            var url = loai switch { "GUI" => URL_API.QUANLYTHU_GUIDUYET, "DUYET" => URL_API.QUANLYTHU_DUYET, "BODUYET" => URL_API.QUANLYTHU_BODUYET, _ => throw new Exception("Thao tác không hợp lệ") };
            ResponseData response = this.PostAPI(url, new { ids = listSelectedId });
            return Json(new { IsSuccess = response.Status, Message = response.Message });
        }
        catch (Exception ex)
        {
            return Json(new { IsSuccess = false, Message = ex.Message });
        }
    }

    [HttpGet]
    public IActionResult TimHopDong(string tuKhoa)
    {
        ResponseData response = this.PostAPI(URL_API.QUANLYTHU_TIMHOPDONG, new { TextSearch = tuKhoa ?? "" });
        return Json(response.Status && response.Data != null ? JsonConvert.DeserializeObject<List<MODELHopDongThu>>(response.Data.ToString()) : new List<MODELHopDongThu>());
    }

    [HttpGet]
    public IActionResult SoDuTaiKhoan(SoDuTaiKhoanRequest param)
    {
        ResponseData response = this.PostAPI(URL_API.QUANLYTHU_SODU, param);
        return Json(new { IsSuccess = response.Status, Data = response.Status && response.Data != null ? JsonConvert.DeserializeObject<MODELSoDuTaiKhoan>(response.Data.ToString()) : null });
    }

    #region QuanLyThuChiTiet

    public IActionResult GetListChiTiet([DataSourceRequest] DataSourceRequest request, PostQuanLyThuChiTietGetListRequest param)
    {
        try
        {
            var result = new List<MODELQuanLyThuChiTiet>();
            param.PageIndex = request.Page - 1;
            param.RowPerPage = request.PageSize;
            param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


            ResponseData response = this.PostAPI(URL_API.QUANLYTHUCHITIET_GETLIST, param);
            DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
            if (response.Status)
            {
                var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                result = JsonConvert.DeserializeObject<List<MODELQuanLyThuChiTiet>>(dataResult.Data.ToString());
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
    public JsonResult PostChiTiet(PostQuanLyThuChiTietRequest param)
    {
        try
        {
            //if (ModelState.IsValid)
            //{
            ResponseData response;
            if (param.IsEdit)
            {
                response = this.PostAPI(URL_API.QUANLYTHUCHITIET_UPDATE, param);
            }
            else
            {
                response = this.PostAPI(URL_API.QUANLYTHUCHITIET_INSERT, param);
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
            ResponseData response = this.PostAPI(URL_API.QUANLYTHUCHITIET_DELETELIST, new { ids = listSelectedId });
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
}