using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DANHMUC.LOAICHIPHI.Dtos;
using MODELS.DANHMUC.LOAICHIPHI.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.DANHMUC
{
    public class LoaiChiPhiController : BaseController<LoaiChiPhiController>
    {
        public IActionResult Index()
        {
            return View("~/Views/DanhMuc/LoaiChiPhi/Index.cshtml", GetPhanQuyen());
        }

        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, GetListPagingRequest param)
        {
            try
            {
                var result = new List<MODELLoaiChiPhi>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();

                ResponseData response = this.PostAPI(URL_API.DM_LOAICHIPHI_GETLIST, param);

                if (response.Status)
                {
                    DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELLoaiChiPhi>>(dataResult.Data.ToString());
                    dataSourceResult = result.ToDataSourceResult(request);
                    dataSourceResult.Total = dataResult.TotalRow;
                    dataSourceResult.Data = result;
                    return Json(dataSourceResult);
                }
                else
                {
                    throw new Exception(response.Message);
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

        public ActionResult ShowInsertPopup()
        {
            try
            {
                POSTLoaiChiPhiRequest obj = new POSTLoaiChiPhiRequest();
                ResponseData response = this.PostAPI(URL_API.DM_LOAICHIPHI_GETBYPOST, new { Id = Guid.Empty });
                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<POSTLoaiChiPhiRequest>(response.Data.ToString());
                    return PartialView("~/Views/DanhMuc/LoaiChiPhi/PopupDetail.cshtml", obj);
                }
                else
                {
                    throw new Exception(response.Message);
                }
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
                POSTLoaiChiPhiRequest obj = new POSTLoaiChiPhiRequest();
                ResponseData response = this.PostAPI(URL_API.DM_LOAICHIPHI_GETBYPOST, new { Id = id });
                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<POSTLoaiChiPhiRequest>(response.Data.ToString());
                    return PartialView("~/Views/DanhMuc/LoaiChiPhi/PopupDetail.cshtml", obj);
                }
                else
                {
                    throw new Exception(response.Message);
                }
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        [HttpPost]
        public JsonResult Post(POSTLoaiChiPhiRequest param)
        {
            try
            {
                ResponseData response;
                if (param != null && ModelState.IsValid)
                {
                    if (param.IsEdit)
                    {
                        response = this.PostAPI(URL_API.DM_LOAICHIPHI_UPDATE, param);
                    }
                    else
                    {
                        response = this.PostAPI(URL_API.DM_LOAICHIPHI_INSERT, param);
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
        public JsonResult Delete(List<Guid> listSelectedId)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.DM_LOAICHIPHI_DELETELIST, new { ids = listSelectedId }); ;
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
            ResponseData response = this.PostAPI(URL_API.DM_LOAICHIPHI_GETALLCOMBOBOX, new GetAllRequest());
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data == null ? "[]" : response.Data.ToString());
            return Json(result);
        }

        public ActionResult GetById(Guid id)
        {
            try
            {
                MODELLoaiChiPhi obj = new MODELLoaiChiPhi();

                if (id != Guid.Empty)
                {
                    ResponseData response = this.PostAPI(URL_API.DM_LOAICHIPHI_GETBYID, new { Id = id });

                    if (response.Status)
                    {
                        obj = JsonConvert.DeserializeObject<MODELLoaiChiPhi>(response.Data.ToString());
                    }
                    else
                    {
                        throw new Exception(response.Message);
                    }
                }

                return Json(new { IsSuccess = true, Data = obj });
            }
            catch (Exception ex)
            {
                string message = "Lỗi lấy thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message });
            }
        }
    }
}
