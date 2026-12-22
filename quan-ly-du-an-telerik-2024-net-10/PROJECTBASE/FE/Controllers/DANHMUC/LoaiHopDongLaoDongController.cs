using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DANHMUC.LOAIHOPDONGLAODONG.Dtos;
using MODELS.DANHMUC.LOAIHOPDONGLAODONG.Requests;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;

namespace FE.Controllers.DANHMUC
{
    public class LoaiHopDongLaoDongController : BaseController<LoaiHopDongLaoDongController>
    {
        public IActionResult Index()
        {
            return View("~/Views/DanhMuc/LoaiHopDongLaoDong/Index.cshtml", GetPhanQuyen());
        }

        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, GetListPagingRequest param)
        {
            try
            {
                var result = new List<MODELLoaiHopDongLaoDong>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();

                ResponseData response = this.PostAPI(URL_API.LOAIHOPDONGLAODONG_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELLoaiHopDongLaoDong>>(dataResult.Data.ToString());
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

        public ActionResult ShowInsertPopup()
        {
            try
            {
                PostLoaiHopDongLaoDongRequest obj = new PostLoaiHopDongLaoDongRequest();
                ResponseData response = this.PostAPI(URL_API.LOAIHOPDONGLAODONG_GETBYPOST, new { Id = Guid.Empty });
                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostLoaiHopDongLaoDongRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/DanhMuc/LoaiHopDongLaoDong/PopupDetail.cshtml", obj);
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
                PostLoaiHopDongLaoDongRequest obj = new PostLoaiHopDongLaoDongRequest();
                ResponseData response = this.PostAPI(URL_API.LOAIHOPDONGLAODONG_GETBYPOST, new { Id = id });
                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostLoaiHopDongLaoDongRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/DanhMuc/LoaiHopDongLaoDong/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        [HttpPost]
        public JsonResult Post([DataSourceRequest] DataSourceRequest dataSourceRequest, PostLoaiHopDongLaoDongRequest param)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    ResponseData response;
                    if (param.IsEdit)
                    {
                        response = this.PostAPI(URL_API.LOAIHOPDONGLAODONG_UPDATE, param);
                    }
                    else
                    {
                        response = this.PostAPI(URL_API.LOAIHOPDONGLAODONG_INSERT, param);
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
                return Json(new { IsSuccess = false, Message = "Lỗi cập nhật thông tin: " + ex.Message, Data = "" });
            }
        }

        [HttpPost]
        public JsonResult Delete([DataSourceRequest] DataSourceRequest dataSourceRequest, List<Guid> listSelectedId)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.LOAIHOPDONGLAODONG_DELETELIST, new { ids = listSelectedId });
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = "Lỗi xóa thông tin: " + ex.Message, Data = "" });
            }
        }

        public ActionResult GetList_Combobox()
        {
            ResponseData response = this.PostAPI(URL_API.LOAIHOPDONGLAODONG_GETALLFORCOMBOBOX, new GetAllRequest());
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
    }
}
