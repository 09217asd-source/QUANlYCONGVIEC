using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DANHMUC.LOAITAISAN.Dtos;
using MODELS.DANHMUC.LOAITAISAN.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.DANHMUC
{
    public class LoaiTaiSanController : BaseController<LoaiTaiSanController>
    {
        public IActionResult Index()
        {
            return View("~/Views/DanhMuc/LoaiTaiSan/Index.cshtml", GetPhanQuyen());
        }
        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, PostLoaiTaiSanGetListPagingRequest param)
        {
            try
            {
                var result = new List<MODELLoaiTaiSan>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.LOAITAISAN_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELLoaiTaiSan>>(dataResult.Data.ToString());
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
                MODELLoaiTaiSan obj = new MODELLoaiTaiSan();

                if (id != null)
                {
                    ResponseData response = this.PostAPI(URL_API.LOAITAISAN_GETBYID, new { Id = id });

                    if (response.Status)
                    {
                        obj = JsonConvert.DeserializeObject<MODELLoaiTaiSan>(response.Data.ToString());
                    }
                }

                return PartialView("~/Views/DanhMuc/LoaiTaiSan/PopupView.cshtml", obj);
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
                PostLoaiTaiSanRequest obj = new PostLoaiTaiSanRequest();

                ResponseData response = this.PostAPI(URL_API.LOAITAISAN_GETBYPOST, new { Id = Guid.Empty });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostLoaiTaiSanRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/DanhMuc/LoaiTaiSan/PopupDetail.cshtml", obj);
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
                PostLoaiTaiSanRequest obj = new PostLoaiTaiSanRequest();

                ResponseData response = this.PostAPI(URL_API.LOAITAISAN_GETBYPOST, new { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostLoaiTaiSanRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/DanhMuc/LoaiTaiSan/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        [HttpPost]
        public JsonResult Post([DataSourceRequest] DataSourceRequest dataSourceRequest, PostLoaiTaiSanRequest param)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    ResponseData response;
                    if (param.IsEdit)
                    {
                        response = this.PostAPI(URL_API.LOAITAISAN_UPDATE, param);
                    }
                    else
                    {
                        response = this.PostAPI(URL_API.LOAITAISAN_INSERT, param);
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
                ResponseData response = this.PostAPI(URL_API.LOAITAISAN_DELETELIST, new { ids = listSelectedId }); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        public ActionResult GetList_Combobox(GetAllRequest param)
        {
            ResponseData response = this.PostAPI(URL_API.LOAITAISAN_GETALLFORCOMBOBOX, param);
            var s = response?.Data?.ToString();
            try { return Json(string.IsNullOrWhiteSpace(s) ? new List<MODELCombobox>() : (JsonConvert.DeserializeObject<List<MODELCombobox>>(s) ?? new List<MODELCombobox>())); }
            catch { return Json(new List<MODELCombobox>()); }
        }
    }
}
