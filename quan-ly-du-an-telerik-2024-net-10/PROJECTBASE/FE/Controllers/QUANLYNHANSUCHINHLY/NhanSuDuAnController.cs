using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DANHMUC.CONGVIEC.Dtos;
using MODELS.DUAN.GHINHANCHIPHITHUCTEDUAN.Requests;
using MODELS.DUAN.KeHoachChiPhi.Dtos;
using MODELS.QUANLYNHANSU.THONGTINNHANSU.Dtos;
using MODELS.QUANLYNHANSU.THONGTINNHANSU.Requests;
using MODELS.QUANLYNHANSUCHINHLY.CHAMCONG.Requests;
using MODELS.QUANLYNHANSUCHINHLY.Dtos;
using MODELS.QUANLYNHANSUCHINHLY.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.QUANLYNHANSUCHINHLY
{
    // 09/12/2026 — tên «dự án» tổng quát: lớp/URL/view/model/service là NhanSuDuAn. Khoá quyền giữ «nhansuchinhlycontroller» (DỮ LIỆU DB:
    //   PHANQUYEN, SYS_MENU.ControllerName, SP) — không đổi DB. Thuộc tính gắn cột/tham số SP (NhanSuChinhLyId, ListDataNhanSuChinhLy…) giữ nguyên.
    [KhoaQuyenCu("nhansuchinhly")]
    public partial class NhanSuDuAnController : BaseController<NhanSuDuAnController>
    {
        public IActionResult Index()
        {
            var chan = ChanMan(); if (chan != null) return chan;   // 16/12/2026: chưa có quyền Xem → trang báo, không để trắng
            return View("~/Views/NhanSuDuAn/Index.cshtml", GetPhanQuyen());
        }
        public IActionResult NhanSuDuAnGetList([DataSourceRequest] DataSourceRequest request, GetThongTinNhanSuRequest param)
        {
            try
            {
                var result = new List<MODELThongTinNhanSu>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = int.MaxValue;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.NHANSUDUAN_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELThongTinNhanSu>>(dataResult.Data.ToString());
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
        public IActionResult NhanSuDuAnCongViecGetList([DataSourceRequest] DataSourceRequest request, GetThongTinNhanSu_CongViecRequest param)
        {
            try
            {
                var result = new List<MODELCongViec>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = int.MaxValue;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.NHANSUDUAN_CONGVIEC_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELCongViec>>(dataResult.Data.ToString());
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
        public IActionResult GetCongViecByNhanSu(GetByPostRequest request)
        {
            try
            {
                if (ModelState.IsValid)
                {
                    List<MODELNhanSuDuAn_CongViec> obj = new();

                    ResponseData response = this.PostAPI(URL_API.NHANSUDUAN_CONGVIEC_GETBYNHANSUID, request);
                    if (!response.Status)
                    {
                        return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
                    }
                    else
                    {
                        obj = JsonConvert.DeserializeObject<List<MODELNhanSuDuAn_CongViec>>(response.Data.ToString());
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
        [HttpPost]
        public IActionResult GetNoiLamViecByNhanSu(GetByPostRequest request)
        {
            try
            {
                if (ModelState.IsValid)
                {
                    List<MODELNhanSuDuAn_NoiLamViec> obj = new();

                    ResponseData response = this.PostAPI(URL_API.NHANSUDUAN_NOILAMVIEC_GETBYNHANSUID, request);
                    if (!response.Status)
                    {
                        return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
                    }
                    else
                    {
                        obj = JsonConvert.DeserializeObject<List<MODELNhanSuDuAn_NoiLamViec>>(response.Data.ToString());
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
        [HttpPost]
        public JsonResult Post(PostListDataChinhLyRequest param)
        {
            try
            {
                param.ListDataNhanSuChinhLy_CongViecs = JsonConvert.DeserializeObject<List<PostNhanSuDuAn_CongViecRequest>>(param.ListDataNhanSuChinhLy_CongViecStr);
                if (param != null && ModelState.IsValid)
                {
                    ResponseData response;
                    response = this.PostAPI(URL_API.NHANSUDUAN_INSERTORUPDATE, param);
                    if (!response.Status)
                    {
                        return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
                    }
                }
                else
                {
                    return Json(new { IsSuccess = false, Message = CommonFunc.GetModelState(this.ModelState), Data = "" });
                }
                return Json(new { IsSuccess = true, Message = "", Data = true });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = "Lỗi cập nhật thông tin: " + ex.Message, Data = "" });
            }
        }
    }
}
