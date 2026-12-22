using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DUAN.QUANLYVANBAN.Dtos;
using MODELS.DUAN.QUANLYVANBAN.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.DANHMUC
{
    public class QuanLyVanBanDenController : BaseController<QuanLyVanBanDenController>
    {
        public IActionResult Index()
        {
            return View("~/Views/DuAn/QuanLyVanBanDen/Index.cshtml", GetPhanQuyen());
        }

        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, PostQuanLyVanBanGetlistPagingRequests param)
        {
            try
            {
                var result = new List<MODELQuanLyVanBan>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.QUANLYVANBAN_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELQuanLyVanBan>>(dataResult.Data.ToString());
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

        public ActionResult ShowViewPopup(Guid id, string ManHinh = "")
        {
            try
            {
                PostQuanLyVanBanRequests obj = new();

                if (id != null)
                {
                    ResponseData response = this.PostAPI(URL_API.QUANLYVANBAN_GETBYID, new { Id = id });

                    if (response.Status)
                    {
                        obj = JsonConvert.DeserializeObject<PostQuanLyVanBanRequests>(response.Data.ToString());
                    }
                }

                ViewBag.ManHinh = ManHinh;

                return PartialView("~/Views/DuAn/QuanLyVanBanDen/PopupView.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        public ActionResult ShowInsertPopup(Guid? DuAnId, string ManHinh = "")
        {
            try
            {
                PostQuanLyVanBanRequests obj = new();

                ResponseData response = this.PostAPI(URL_API.QUANLYVANBAN_GETBYPOST, new { Id = Guid.Empty });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostQuanLyVanBanRequests>(response.Data.ToString());
                }

                obj.LoaiVanBanId = Guid.Parse("AC3387FC-CD45-4AE6-8EB4-FE5EFAECED9A");
                obj.DuAnId = DuAnId.HasValue ? DuAnId.Value : Guid.Empty;
                ViewBag.ManHinh = ManHinh;

                return PartialView("~/Views/DuAn/QuanLyVanBanDen/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        public ActionResult ShowUpdatePopup(Guid id, string ManHinh = "")
        {
            try
            {
                PostQuanLyVanBanRequests obj = new();

                ResponseData response = this.PostAPI(URL_API.QUANLYVANBAN_GETBYPOST, new { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostQuanLyVanBanRequests>(response.Data.ToString());
                }

                ViewBag.ManHinh = ManHinh;

                return PartialView("~/Views/DuAn/QuanLyVanBanDen/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        [HttpPost]
        public JsonResult Post([DataSourceRequest] DataSourceRequest dataSourceRequest, PostQuanLyVanBanRequests param)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    ResponseData response;
                    if (param.IsEdit)
                    {
                        response = this.PostAPI(URL_API.QUANLYVANBAN_UPDATE, param);
                    }
                    else
                    {
                        response = this.PostAPI(URL_API.QUANLYVANBAN_INSERT, param);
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
                ResponseData response = this.PostAPI(URL_API.QUANLYVANBAN_DELETELIST, new { ids = listSelectedId }); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        public ActionResult GetAllComBoBox(GetAllRequest param)
        {
            ResponseData response = this.PostAPI(URL_API.QUANLYVANBAN_GETALLCOMBOBOX, param);
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }

        // ===================== LUÂN CHUYỂN / XỬ LÝ VĂN BẢN =====================
        [HttpPost]
        public ActionResult Chuyen(PostVanBanChuyenRequest param)
        {
            ResponseData response = this.PostAPI(URL_API.QUANLYVANBAN_CHUYEN, param);
            return Json(response);
        }

        [HttpPost]
        public ActionResult LuanChuyen(Guid id)
        {
            ResponseData response = this.PostAPI(URL_API.QUANLYVANBAN_LUANCHUYEN, new { Id = id });
            var result = (response != null && response.Status && response.Data != null)
                ? JsonConvert.DeserializeObject<List<MODELVanBanLuanChuyen>>(response.Data.ToString())
                : new List<MODELVanBanLuanChuyen>();
            return Json(new { Status = true, Data = result });
        }

        [HttpPost]
        public ActionResult CapNhatLuanChuyen(PostVanBanCapNhatLuanChuyenRequest param)
        {
            ResponseData response = this.PostAPI(URL_API.QUANLYVANBAN_CAPNHATLUANCHUYEN, param);
            return Json(response);
        }
    }
}
