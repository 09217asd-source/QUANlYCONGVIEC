using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DANHMUC.CONGVIECTRONGGIAIDOAN.Dtos;
using MODELS.DANHMUC.CONGVIECTRONGGIAIDOAN.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.DANHMUC;
public class CongViecTrongGiaiDoanController : BaseController<CongViecTrongGiaiDoanController>
{
    public IActionResult Index()
    {
        return View("~/Views/DanhMuc/CongViecTrongGiaiDoan/Index.cshtml", GetPhanQuyen());
    }

    public IActionResult GetList([DataSourceRequest] DataSourceRequest request, PostCongViecTrongGiaiDoanGetListRequest param)
    {
        try
        {
            var result = new List<MODELCongViecTrongGiaiDoan>();
            param.PageIndex = request.Page - 1;
            param.RowPerPage = request.PageSize;
            param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


            ResponseData response = this.PostAPI(URL_API.CONGVIECTRONGGIAIDOAN_GETLIST, param);
            DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
            if (response.Status)
            {
                var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                result = JsonConvert.DeserializeObject<List<MODELCongViecTrongGiaiDoan>>(dataResult.Data.ToString());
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
            MODELCongViecTrongGiaiDoan obj = new();

            if (id != null)
            {
                ResponseData response = this.PostAPI(URL_API.CONGVIECTRONGGIAIDOAN_GETBYID, new { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<MODELCongViecTrongGiaiDoan>(response.Data.ToString());
                }
            }

            return PartialView("~/Views/DanhMuc/CongViecTrongGiaiDoan/PopupView.cshtml", obj);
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
            PostCongViecTrongGiaiDoanRequest obj = new();

            ResponseData response = this.PostAPI(URL_API.CONGVIECTRONGGIAIDOAN_GETBYPOST, new { Id = Guid.Empty });

            if (response.Status)
            {
                obj = JsonConvert.DeserializeObject<PostCongViecTrongGiaiDoanRequest>(response.Data.ToString());
            }

            return PartialView("~/Views/DanhMuc/CongViecTrongGiaiDoan/PopupDetail.cshtml", obj);
        }
        catch (Exception ex)
        {
            ViewBag.ErrorMessage = ex.Message;
            return PartialView("~/Views/Shared/ErrorPartial.cshtml");
        }
    }
    public ActionResult ShowInsertFromKeHoach(Guid? id)
    {
        try
        {
            PostCongViecTrongGiaiDoanRequest obj = new();


            ResponseData response = this.PostAPI(URL_API.CONGVIECTRONGGIAIDOAN_GETBYPOSTFROMGIAIDOAN, new PostCongViecTrongGiaiDoanRequest() { Id = Guid.Empty, GiaiDoanId = id });

            if (response.Status)
            {
                obj = JsonConvert.DeserializeObject<PostCongViecTrongGiaiDoanRequest>(response.Data.ToString());
            }

            return PartialView("~/Views/DanhMuc/CongViecTrongGiaiDoan/PopupDetailKeHoach.cshtml", obj);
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
            PostCongViecTrongGiaiDoanRequest obj = new();

            ResponseData response = this.PostAPI(URL_API.CONGVIECTRONGGIAIDOAN_GETBYPOST, new { Id = id });

            if (response.Status)
            {
                obj = JsonConvert.DeserializeObject<PostCongViecTrongGiaiDoanRequest>(response.Data.ToString());
            }

            return PartialView("~/Views/DanhMuc/CongViecTrongGiaiDoan/PopupDetail.cshtml", obj);
        }
        catch (Exception ex)
        {
            ViewBag.ErrorMessage = ex.Message;
            return PartialView("~/Views/Shared/ErrorPartial.cshtml");
        }
    }

    [HttpPost]
    public JsonResult Post([DataSourceRequest] DataSourceRequest dataSourceRequest, PostCongViecTrongGiaiDoanRequest param)
    {
        try
        {
            if (param != null && ModelState.IsValid)
            {
                ResponseData response;
                if (param.IsEdit)
                {
                    response = this.PostAPI(URL_API.CONGVIECTRONGGIAIDOAN_UPDATE, param);
                }
                else
                {
                    response = this.PostAPI(URL_API.CONGVIECTRONGGIAIDOAN_INSERT, param);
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
            ResponseData response = this.PostAPI(URL_API.CONGVIECTRONGGIAIDOAN_DELETELIST, new { ids = listSelectedId }); ;
            return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
        }
        catch (Exception ex)
        {
            string message = "Lỗi xóa thông tin: " + ex.Message;
            return Json(new { IsSuccess = false, Message = message, Data = "" });
        }
    }

    public ActionResult GetAllComboBox(GetAllRequest param)
    {
        ResponseData response = this.PostAPI(URL_API.CONGVIECTRONGGIAIDOAN_GETALLCOMBOBOX, param);
        var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
        return Json(result);
    }


    public ActionResult GetAllComboBoxByGiaiDoan(PostCongViecTrongGiaiDoanGetAllRequest param)
    {
        ResponseData response = this.PostAPI(URL_API.CONGVIECTRONGGIAIDOAN_GETALLCOMBOBOXBYGIAIDOAN, param);
        var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
        return Json(result);
    }

    #region GetCongViecGiaiDoan
    public ActionResult GetCongViecGiaiDoan(PostCongViecTrongGiaiDoanGetAllRequest param)
    {
        ResponseData response = this.PostAPI(URL_API.CONGVIECTRONGGIAIDOAN_GETCONGVIECGIAIDOAN, param);
        var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
        return Json(result);
    }

    #endregion
}
