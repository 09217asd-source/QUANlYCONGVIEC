using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using MODELS.DUAN.CAYDUAN.CHIPHI.Dtos;
using MODELS.DUAN.CAYDUAN.CHIPHI.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.DUAN
{
    public class CayDuAn_ChiPhiController : BaseController<CayDuAn_ChiPhiController>
    {
        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, POSTCayDuAn_ChiPhiGetListPagingRequest param)
        {
            try
            {
                var result = new List<MODELCayDuAn_ChiPhi>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.CAYHOSODUAN_CHIPHI_GETLISTCHIPHI, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (!response.Status)
                {
                    throw new Exception(response.Message);
                }

                var dataResult = JsonConvert.DeserializeObject<MODELCayDuAn_ChiPhiGetListPagingReponse>(response.Data.ToString());
                result = JsonConvert.DeserializeObject<List<MODELCayDuAn_ChiPhi>>(dataResult.Data.ToString());
                dataSourceResult = result.ToDataSourceResult(request);
                dataSourceResult.Total = dataResult.TotalRow;
                dataSourceResult.Data = result;

                return Json(new
                {
                    Total = dataSourceResult.Total,
                    Data = dataSourceResult.Data,
                    TongTienThanhToan = dataResult.TongTienThanhToan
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
                MODELCayDuAn_ChiPhi obj = new();

                if (id != null)
                {
                    ResponseData response = this.PostAPI(URL_API.CAYHOSODUAN_CHIPHI_GETBYID, new { Id = id });

                    if (response.Status)
                    {
                        obj = JsonConvert.DeserializeObject<MODELCayDuAn_ChiPhi>(response.Data.ToString());
                    }
                }

                return PartialView("~/Views/DuAn/CayDuAn/ChiPhiDuAn/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        public ActionResult ShowInsertPopup(Guid? DuAnId)
        {
            try
            {
                POSTCayDuAn_ChiPhiRequest obj = new();

                ResponseData response = this.PostAPI(URL_API.CAYHOSODUAN_CHIPHI_GETBYPOST, new { Id = Guid.Empty });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<POSTCayDuAn_ChiPhiRequest>(response.Data.ToString());
                }
                obj.DuAnId = DuAnId.HasValue ? DuAnId.Value : Guid.Empty;

                return PartialView("~/Views/DuAn/CayDuAn/ChiPhiDuAn/PopupDetail.cshtml", obj);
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
                POSTCayDuAn_ChiPhiRequest obj = new();

                ResponseData response = this.PostAPI(URL_API.CAYHOSODUAN_CHIPHI_GETBYPOST, new { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<POSTCayDuAn_ChiPhiRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/DuAn/CayDuAn/ChiPhiDuAn/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        [HttpPost]
        public JsonResult Post(POSTCayDuAn_ChiPhiRequest param)
        {
            try
            {

                if (param != null && ModelState.IsValid)
                {
                    ResponseData response;
                    if (param.IsEdit)
                    {
                        response = PostAPI(URL_API.CAYHOSODUAN_CHIPHI_UPDATE, param);
                    }
                    else
                    {
                        response = PostAPI(URL_API.CAYHOSODUAN_CHIPHI_INSERT, param);
                    }


                    if (!response.Status)
                    {
                        return Json(new { IsSuccess = false, response.Message, Data = "" });
                    }
                }
                else
                {
                    return Json(new { IsSuccess = false, Message = CommonFunc.GetModelState(ModelState), Data = "" });
                }
                return Json(new { IsSuccess = true, Message = "", Data = param.IsEdit });
            }
            catch (Exception ex)
            {
                string message = "Lỗi sửa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        [HttpPost]
        public JsonResult DeleteList(List<Guid> listSelectedId)
        {
            try
            {
                ResponseData response = PostAPI(URL_API.CAYHOSODUAN_CHIPHI_DELETE_LIST, new { ids = listSelectedId }); ;

                return Json(new { IsSuccess = response.Status, response.Message, Data = "" });
            }
            catch (Exception ex)
            {

                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }
    }
}
