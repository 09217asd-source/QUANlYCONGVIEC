using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.QUANLYNHANSU.LAMVIECTAINHA.Dtos;
using MODELS.QUANLYNHANSU.LAMVIECTAINHA.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.QUANLYNHANSU
{
    public class LamViecTaiNhaController : BaseController<LamViecTaiNhaController>
    {
        public IActionResult Index()
        {
            return View("~/Views/QuanLyNhanSu/LamViecTaiNha/Index.cshtml", GetPhanQuyen());
        }

        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, POSTLamViecTaiNhaGetListPagingRequest param)
        {
            try
            {
                var result = new List<MODELLamViecTaiNhaGetListPaging>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.LAMVIECTAINHA_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELLamViecTaiNhaGetListPaging>>(dataResult.Data.ToString());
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
                MODELLamViecTaiNha obj = new MODELLamViecTaiNha();
                ResponseData response = this.PostAPI(URL_API.LAMVIECTAINHA_GETBYID, new { Id = id });
                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<MODELLamViecTaiNha>(response.Data.ToString());
                    if (obj != null)
                        obj.PhanQuyen = GetPhanQuyen();
                }
                ViewBag.ManHinh = ManHinh;

                return PartialView("~/Views/QuanLyNhanSu/LamViecTaiNha/PopupView.cshtml", obj);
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
                POSTLamViecTaiNhaRequest obj = new POSTLamViecTaiNhaRequest();

                ResponseData response = this.PostAPI(URL_API.LAMVIECTAINHA_GETBYPOST, new { Id = Guid.Empty });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<POSTLamViecTaiNhaRequest>(response.Data.ToString());
                    if (obj != null)
                        obj.PhanQuyen = GetPhanQuyen();
                }

                return PartialView("~/Views/QuanLyNhanSu/LamViecTaiNha/PopupDetail.cshtml", obj);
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
                POSTLamViecTaiNhaRequest obj = new POSTLamViecTaiNhaRequest();

                ResponseData response = this.PostAPI(URL_API.LAMVIECTAINHA_GETBYPOST, new { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<POSTLamViecTaiNhaRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/QuanLyNhanSu/LamViecTaiNha/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        [HttpPost]
        public JsonResult Post([DataSourceRequest] DataSourceRequest dataSourceRequest, POSTLamViecTaiNhaRequest param)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    ResponseData response;
                    if (param.IsEdit)
                    {
                        response = this.PostAPI(URL_API.LAMVIECTAINHA_UPDATE, param);
                    }
                    else
                    {
                        response = this.PostAPI(URL_API.LAMVIECTAINHA_INSERT, param);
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
                ResponseData response = this.PostAPI(URL_API.LAMVIECTAINHA_DELETELIST, new { ids = listSelectedId }); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        public JsonResult ExportWord(GetByIdRequest request)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.LAMVIECTAINHA_EXPORT_WORD, request);
                var result = JsonConvert.DeserializeObject<ResponseData>(response.Data.ToString());
                response.Status = result.Status;
                response.Message = result.Message;
                if (result.Status)
                {
                    response.Data = new
                    {
                        Host = GetBEFileUrl(),
                        DocumentUrl = result.Data.ToString()
                    };
                }
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = response.Data });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xuất thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        #region DUYỆT THÔNG TIN
        [HttpPost]
        public JsonResult GuiDuyet(GetByIdRequest request)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.LAMVIECTAINHA_GUIDUYET, request); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi gửi duyệt thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        [HttpPost]
        public JsonResult UpdateTrangThaiDuyetForList(PostLamViecTaiNhaUpdateTrangThaiDuyetForListRequest request)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.LAMVIECTAINHA_UPDATETRANGTHAIDUYETFORLIST, request); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {

                string message = "Lỗi cập nhật trạng thái duyệt thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        [HttpPost]
        public JsonResult UpdateTrangThaiDuyetForAll(PostLamViecTaiNhaUpdateTrangThaiDuyetForAllRequest request)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.LAMVIECTAINHA_UPDATETRANGTHAIDUYETFORALL, request); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {

                string message = "Lỗi cập nhật trạng thái duyệt thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }
        #endregion
    }
}
