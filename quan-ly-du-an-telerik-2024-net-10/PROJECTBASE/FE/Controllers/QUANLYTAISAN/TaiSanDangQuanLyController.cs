using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS.BASE;
using MODELS.QUANLYTAISAN.CHUYENGIAOTAISAN.Requests;
using MODELS.QUANLYTAISAN.THONGTINTAISAN.Dtos;
using MODELS.QUANLYTAISAN.THONGTINTAISAN.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.QUANLYTAISAN
{
    public class TaiSanDangQuanLyController : BaseController<TaiSanDangQuanLyController>
    {
        // Đọc danh sách CHỊU LỖI: BE có thể trả JSON object (vd 0 dòng) → luôn ra List<T>, không ném "Cannot deserialize ... into List".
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

        public IActionResult Index()
        {
            return View("~/Views/QuanLyTaiSan/TaiSanDangQuanLy/Index.cshtml", GetPhanQuyen());
        }

        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, PostThongTinTaiSanGetListPagingRequest param)
        {
            try
            {
                var result = new List<MODELThongTinTaiSan>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.TAISANDANGQUANLY_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELThongTinTaiSan>>(dataResult.Data.ToString());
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
                    ResponseData response = this.PostAPI(URL_API.TAISANDANGQUANLY_GETBYID, new { Id = id });

                    if (response.Status)
                    {
                        obj = JsonConvert.DeserializeObject<MODELThongTinTaiSan>(response.Data.ToString());
                    }
                }
                ViewBag.IsXacNhan = true;

                return PartialView("~/Views/QuanLyTaiSan/ThongTinTaiSan/PopupView.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        [HttpPost]
        public JsonResult XacNhanTaiSan(List<Guid> listSelectedId)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.TAISANDANGQUANLY_XACNHANTAISAN, new { ids = listSelectedId }); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xác nhận thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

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

                    ViewBag.ManHinh = "TaiSanDangQuanLy";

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
                ResponseData response = this.PostAPI(URL_API.TAISANDANGQUANLY_CHUYENGIAOTAISAN, request); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi chuyển giao tài sản: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        public ActionResult GetList_Combobox()
        {
            ResponseData response = this.PostAPI(URL_API.TAISANDANGQUANLY_GETALLFORCOMBOBOX, new { });
            if (response.Status)
            {
                return Json(DsAnToan<MODELCombobox>(response.Data));
            }

            return Json(new List<MODELCombobox>());
        }

        // VỊ TRÍ TÀI SẢN: bản đồ, sơ đồ tư duy, cập nhật vị trí, nhắc người giữ
        [HttpPost]
        public JsonResult ViTri()
        {
            ResponseData response = this.PostAPI(URL_API.TAISANDANGQUANLY_VITRI, new { });
            return Json(new { IsSuccess = response.Status, response.Message, Data = response.Status ? DsAnToan<MODELViTriTaiSan>(response.Data) : null });
        }

        [HttpPost]
        public JsonResult LichSuViTri(Guid id)
        {
            ResponseData response = this.PostAPI(URL_API.TAISANDANGQUANLY_LICHSUVITRI, new MODELS.GetByIdRequest { Id = id });
            return Json(new { IsSuccess = response.Status, response.Message, Data = response.Status ? DsAnToan<MODELLichSuViTriTaiSan>(response.Data) : null });
        }

        [HttpPost]
        public JsonResult LuuViTri([FromBody] LuuViTriTaiSanRequest param)
        {
            ResponseData response = this.PostAPI(URL_API.TAISANDANGQUANLY_LUUVITRI, param);
            return Json(new { IsSuccess = response.Status, Message = response.Status ? response.Data?.ToString() : response.Message });
        }
    }
}
