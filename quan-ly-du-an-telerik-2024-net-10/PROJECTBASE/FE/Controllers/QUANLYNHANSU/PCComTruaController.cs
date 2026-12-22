using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.QUANLYNHANSU.PCCOMTRUA.Dtos;
using MODELS.QUANLYNHANSU.PCCOMTRUA.Requests;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;

namespace FE.Controllers.QUANLYNHANSU
{
    public class PCComTruaController : BaseController<PCComTruaController>
    {
        public IActionResult Index()
        {
            return View("~/Views/QuanLyNhanSu/PCComTrua/IndexNew.cshtml", GetPhanQuyen());
        }

        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, GetListPhuCapComTruaRequest param)
        {
            try
            {
                var result = new List<MODELPhuCapComTrua>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();

                ResponseData response = this.PostAPI(URL_API.NHANSU_PHUCAP_COMTRUA_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELPhuCapComTrua>>(dataResult.Data.ToString());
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

        public ActionResult ShowInsertPopup(Guid? id = null)
        {
            try
            {
                PostPhuCapComTruaRequest obj = new PostPhuCapComTruaRequest();
                Guid searchId = id.HasValue ? id.Value : Guid.Empty;
                ResponseData response = this.PostAPI(URL_API.NHANSU_PHUCAP_COMTRUA_GETBYPOST, new { Id = searchId });
                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostPhuCapComTruaRequest>(response.Data.ToString());
                }

                if (id.HasValue && id.Value != Guid.Empty && obj != null)
                {
                    obj.Id = Guid.NewGuid();
                    obj.IsEdit = false;
                    obj.NgayApDung = DateTime.Today;
                    if (obj.ChiTiets != null)
                    {
                        foreach (var ct in obj.ChiTiets)
                        {
                            ct.Id = Guid.Empty;
                            ct.PhuCapId = obj.Id;
                            ct.IsDeleted = false;
                        }
                    }
                }

                ModelState.Clear();

                return PartialView("~/Views/QuanLyNhanSu/PCComTrua/PopupDetail.cshtml", obj);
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
                PostPhuCapComTruaRequest obj = new PostPhuCapComTruaRequest();
                ResponseData response = this.PostAPI(URL_API.NHANSU_PHUCAP_COMTRUA_GETBYPOST, new { Id = id });
                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostPhuCapComTruaRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/QuanLyNhanSu/PCComTrua/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        [HttpPost]
        public JsonResult Post([DataSourceRequest] DataSourceRequest dataSourceRequest, PostPhuCapComTruaRequest param)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    ResponseData response;
                    if (param.IsEdit)
                    {
                        response = this.PostAPI(URL_API.NHANSU_PHUCAP_COMTRUA_UPDATE, param);
                    }
                    else
                    {
                        response = this.PostAPI(URL_API.NHANSU_PHUCAP_COMTRUA_INSERT, param);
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
                ResponseData response = this.PostAPI(URL_API.NHANSU_PHUCAP_COMTRUA_DELETELIST, new { ids = listSelectedId });
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = "Lỗi xóa thông tin: " + ex.Message, Data = "" });
            }
        }
    }
}
