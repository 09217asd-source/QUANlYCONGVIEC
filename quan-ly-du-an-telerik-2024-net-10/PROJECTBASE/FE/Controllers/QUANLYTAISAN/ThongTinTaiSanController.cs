using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.QUANLYTAISAN.CHUYENGIAOTAISAN.Dtos;
using MODELS.QUANLYTAISAN.CHUYENGIAOTAISAN.Requests;
using MODELS.QUANLYTAISAN.THONGTINTAISAN.Dtos;
using MODELS.QUANLYTAISAN.THONGTINTAISAN.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.QUANLYTAISAN
{
    public partial class ThongTinTaiSanController : BaseController<ThongTinTaiSanController>
    {
        // Đọc danh sách CHỊU LỖI: BE/SP có thể trả JSON array, một object đơn (vd 0 dòng → object), hoặc rỗng.
        // Luôn ra List<T>, KHÔNG ném (trước đây DeserializeObject<List> ném "Cannot deserialize ... into List" khi nhận object).
        private static List<T> DsAnToan<T>(object? raw)
        {
            var s = raw?.ToString();
            if (string.IsNullOrWhiteSpace(s)) return new List<T>();
            try
            {
                var tok = Newtonsoft.Json.Linq.JToken.Parse(s);
                if (tok.Type == Newtonsoft.Json.Linq.JTokenType.Array) return tok.ToObject<List<T>>() ?? new List<T>();
                if (tok.Type == Newtonsoft.Json.Linq.JTokenType.Object && tok.HasValues) { var item = tok.ToObject<T>(); return item == null ? new List<T>() : new List<T> { item }; }
                return new List<T>();
            }
            catch { return new List<T>(); }
        }

// Bản đồ vị trí theo địa chỉ chủ đầu tư (dùng chung dữ liệu với Quản lý dự án)
        public IActionResult BanDoChuDauTu()
        {
            ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_BANDOCHUDAUTU, new GetAllRequest());
            return Json(new { IsSuccess = response.Status, response.Message, Data = response.Status ? DsAnToan<MODELS.DUAN.QUANLYDUAN.Dtos.MODELChuDauTuBanDo>(response.Data) : null });
        }

        [HttpPost]
        public IActionResult LuuToaDoChuDauTu([FromBody] MODELS.DUAN.QUANLYDUAN.Dtos.LuuToaDoChuDauTuRequest param)
        {
            ResponseData response = this.PostAPI(URL_API.QUANLYDUAN_LUUTOADOCHUDAUTU, param);
            return Json(new { IsSuccess = response.Status, Message = response.Status ? response.Data?.ToString() : response.Message });
        }

        public IActionResult Index()
        {
            ViewBag.Admin = FE.Helpers.Common.LaToanQuyen(GetUserName());
            return View("~/Views/QuanLyTaiSan/ThongTinTaiSan/Index.cshtml", GetPhanQuyen());
        }

        // Giá trị, khấu hao, tài sản cần chú ý
        [HttpPost]
        public JsonResult GiaTri()
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.THONGTINTAISAN_GIATRI, new { });
                if (!response.Status) throw new Exception(response.Message);
                return Json(new { IsSuccess = true, Message = "", Data = DsAnToan<MODELGiaTriTaiSan>(response.Data) });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = ex.Message, Data = "" });
            }
        }

        // Dòng thời gian của một tài sản
        [HttpPost]
        public JsonResult VongDoi(Guid id)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.THONGTINTAISAN_VONGDOI, new GetByIdRequest { Id = id });
                if (!response.Status) throw new Exception(response.Message);
                return Json(new { IsSuccess = true, Message = "", Data = JsonConvert.DeserializeObject<MODELHoSoVongDoi>(response.Data.ToString()) });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = ex.Message, Data = "" });
            }
        }

        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, PostThongTinTaiSanGetListPagingRequest param)
        {
            try
            {
                var result = new List<MODELGetListThongTinTaiSan>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.THONGTINTAISAN_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELGetListThongTinTaiSan>>(dataResult.Data.ToString());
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

        public ActionResult ShowViewPopup(Guid id)
        {
            try
            {
                MODELThongTinTaiSan obj = new MODELThongTinTaiSan();

                if (id != null)
                {
                    ResponseData response = this.PostAPI(URL_API.THONGTINTAISAN_GETBYID, new { Id = id });

                    if (response.Status)
                    {
                        obj = JsonConvert.DeserializeObject<MODELThongTinTaiSan>(response.Data.ToString());
                    }
                }

                return PartialView("~/Views/QuanLyTaiSan/ThongTinTaiSan/PopupView.cshtml", obj);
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
                PostThongTinTaiSanRequest obj = new PostThongTinTaiSanRequest();

                ResponseData response = this.PostAPI(URL_API.THONGTINTAISAN_GETBYPOST, new { Id = Guid.Empty });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostThongTinTaiSanRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/QuanLyTaiSan/ThongTinTaiSan/PopupDetail.cshtml", obj);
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
                PostThongTinTaiSanRequest obj = new PostThongTinTaiSanRequest();

                ResponseData response = this.PostAPI(URL_API.THONGTINTAISAN_GETBYPOST, new { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostThongTinTaiSanRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/QuanLyTaiSan/ThongTinTaiSan/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        [HttpPost]
        public JsonResult Post([DataSourceRequest] DataSourceRequest dataSourceRequest, PostThongTinTaiSanRequest param, string? Json_ListLichSuSuDungTaiSan)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    if (!string.IsNullOrEmpty(Json_ListLichSuSuDungTaiSan))
                    {
                        param.ListLichSuSuDung = JsonConvert.DeserializeObject<List<PostLichSuSuDungTaiSanRequest>>(Json_ListLichSuSuDungTaiSan);
                    }
                    else
                    {
                        param.ListLichSuSuDung = new List<PostLichSuSuDungTaiSanRequest>();
                    }


                    ResponseData response;
                    if (param.IsEdit)
                    {
                        response = this.PostAPI(URL_API.THONGTINTAISAN_UPDATE, param);
                    }
                    else
                    {
                        response = this.PostAPI(URL_API.THONGTINTAISAN_INSERT, param);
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
                ResponseData response = this.PostAPI(URL_API.THONGTINTAISAN_DELETELIST, new { ids = listSelectedId }); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        public ActionResult GetList_Combobox()
        {
            ResponseData response = this.PostAPI(URL_API.THONGTINTAISAN_GETALLFORCOMBOBOX, new GetAllRequest());
            return Json(DsAnToan<MODELCombobox>(response?.Data));
        }

        public ActionResult UpdateAllBarCode()
        {
            try
            {
                var username = GetUserName();
                if (!FE.Helpers.Common.LaToanQuyen(username))   // 12/12/2026: + «Toàn quyền như admin»
                {
                    throw new Exception("Chỉ có admin mới được phép thực hiện chức năng này!");
                }

                ResponseData response = this.PostAPI(URL_API.THONGTINTAISAN_UPDATEALLBARCODE, new { }); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi cập nhật thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        // CHUYỂN GIAO TÀI SẢN
        public ActionResult ShowChuyenGiaoPopupPopup(List<Guid> TaiSanIds)
        {
            try
            {
                if (TaiSanIds.Any())
                {
                    POSTChuyenGiaoTaiSanRequest obj = new POSTChuyenGiaoTaiSanRequest
                    {
                        TaiSanIds = TaiSanIds,
                        TaiSanIdsJSON = JsonConvert.SerializeObject(TaiSanIds)
                    };

                    return PartialView("~/Views/QuanLyTaiSan/ThongTinTaiSan/PopupChuyenGiaoTaiSan.cshtml", obj);
                }
                else
                {
                    throw new Exception("Chưa có tài sản nào được chọn để chuyển giao.");
                }
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        [HttpPost]
        public ActionResult ChuyenGiaoTaiSan(POSTChuyenGiaoTaiSanRequest request)
        {
            try
            {
                if (string.IsNullOrEmpty(request.TaiSanIdsJSON))
                {
                    throw new Exception("Tài sản không được để trống");
                }
                request.TaiSanIds = JsonConvert.DeserializeObject<List<Guid>>(request.TaiSanIdsJSON);
                ResponseData response = this.PostAPI(URL_API.THONGTINTAISAN_CHUYENGIAOTAISAN, request); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi chuyển giao tài sản: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        public IActionResult GetListChuyenGiao([DataSourceRequest] DataSourceRequest request, POSTChuyenGiaoTaiSanGetListPagingRequest param)
        {
            try
            {
                var result = new List<MODELChuyenGiaoTaiSan>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.THONGTINTAISAN_GETLISTCHUYENGIAO, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELChuyenGiaoTaiSan>>(dataResult.Data.ToString());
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
        public JsonResult PostChuyenGiao(POSTUpdateChuyenGiaoTaiSanRequest param)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    ResponseData response = this.PostAPI(URL_API.THONGTINTAISAN_UPDATECHUYENGIAO, param);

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

        // VỊ TRÍ TÀI SẢN: bản đồ, sơ đồ tư duy, cập nhật vị trí, nhắc người giữ
        [HttpPost]
        public JsonResult ViTri()
        {
            ResponseData response = this.PostAPI(URL_API.THONGTINTAISAN_VITRI, new { });
            return Json(new { IsSuccess = response.Status, response.Message, Data = response.Status ? DsAnToan<MODELViTriTaiSan>(response.Data) : null });
        }

        [HttpPost]
        public JsonResult LichSuViTri(Guid id)
        {
            ResponseData response = this.PostAPI(URL_API.THONGTINTAISAN_LICHSUVITRI, new GetByIdRequest { Id = id });
            return Json(new { IsSuccess = response.Status, response.Message, Data = response.Status ? DsAnToan<MODELLichSuViTriTaiSan>(response.Data) : null });
        }

        [HttpPost]
        public JsonResult LuuViTri([FromBody] LuuViTriTaiSanRequest param)
        {
            ResponseData response = this.PostAPI(URL_API.THONGTINTAISAN_LUUVITRI, param);
            return Json(new { IsSuccess = response.Status, Message = response.Status ? response.Data?.ToString() : response.Message });
        }

        [HttpPost]
        public JsonResult NhacViTri([FromBody] NhacViTriTaiSanRequest param)
        {
            ResponseData response = this.PostAPI(URL_API.THONGTINTAISAN_NHACVITRI, param);
            return Json(new { IsSuccess = response.Status, Message = response.Status ? "Đã nhắc " + response.Data + " tài sản" : response.Message, Data = response.Status ? response.Data : null });
        }
    }
}
