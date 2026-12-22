using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.HETHONG.CAIDATBAOMAT.Dtos;
using MODELS.HETHONG.CAIDATBAOMAT.Requests;
using MODELS.HETHONG.CAUHINHHETHONG.Dtos;
using Newtonsoft.Json;

namespace FE.Controllers.HETHONG;
public class CaiDatBaoMatController : BaseController<CaiDatBaoMatController>
{
    public IActionResult Index()
    {
        PostCaiDatBaoMatRequest obj = new PostCaiDatBaoMatRequest();

        ResponseData response = PostAPI(URL_API.CAIDATBAOMAT_GETBYPOST, new { });

        if (response.Status)
        {
            obj = JsonConvert.DeserializeObject<PostCaiDatBaoMatRequest>(response.Data.ToString());
        }

        ViewBag.PHANQUYEN = GetPhanQuyen();
        var breadcrumbs = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Cài đặt bảo mật", Url = "#", IsActive = true  }

            };

        ViewData["Breadcrumbs"] = breadcrumbs;

        return View("~/Views/HeThong/CaiDatBaoMat/Index.cshtml", obj);
    }

    [HttpPost]
    public JsonResult UpdateSessionTime()
    {
        try
        {
            ResponseData response = this.PostAPI(URL_API.CAIDATBAOMAT_GETSESSIONTIME, new { });
            if (response.Status)
            {
                FE.Helpers.Common.SessionTime = JsonConvert.DeserializeObject<int>(response.Data.ToString());
            }

            return Json(new { IsSuccess = true, Message = "", Data = response.Data.ToString() });
        }
        catch (Exception ex)
        {
            string message = "Lỗi cập nhật thông tin: " + ex.Message;
            return Json(new { IsSuccess = false, Message = message, Data = "" });
        }
    }

    [HttpPost]
    public JsonResult Update(MODELCaiDatBaoMat request)
    {
        try
        {
            if(request != null && ModelState.IsValid)
            {
                ResponseData response;
                response = this.PostAPI(URL_API.CAIDATBAOMAT_UPDATE, request);
                if(!response.Status)
                {
                    return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
                }
            }
            else
            {
                return Json(new { IsSuccess = false, Message = CommonFunc.GetModelState(this.ModelState), Data = "" });
            }
            return Json(new { IsSuccess = true, Message = "", Data = "" });
        }
        catch(Exception ex)
        {
            string message = "Lỗi cập nhật thông tin: " + ex.Message;
            return Json(new { IsSuccess = false, Message = message, Data = "" });
        }
    }

    #region BLOCK IP
    public IActionResult GetListBlockIP([DataSourceRequest] DataSourceRequest request)
    {
        try
        {
            var result = new List<MODELBlockIP>();
            ResponseData response = this.PostAPI(URL_API.BLOCKIP_GETLIST, new GetAllRequest());

            DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
            if (response.Status)
            {
                var data = JsonConvert.DeserializeObject<List<string>>(response.Data.ToString());
                dataSourceResult = result.ToDataSourceResult(request);
                dataSourceResult.Total = data.Count;
                dataSourceResult.Data = data.Select(x => new MODELBlockIP { Ip = x }).ToList();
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
    public JsonResult UpdateBlockIP(List<MODELBlockIP> request)
    {
        try
        {
            ResponseData response = this.PostAPI(URL_API.BLOCKIP_POST, request.Select(x => x.Ip));
            if (!response.Status)
            {
                return Json(new { IsSuccess = false, Message = response.Message, Data = "" });
            }
            return Json(new { IsSuccess = true, Message = "", Data = "" });
        }
        catch (Exception ex)
        {
            string message = "Lỗi cập nhật thông tin: " + ex.Message;
            return Json(new { IsSuccess = false, Message = message, Data = "" });
        }
    }
    #endregion
}
