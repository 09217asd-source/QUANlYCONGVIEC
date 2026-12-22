using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;

using MODELS.DANHMUC.QUANLYXE.Dtos;
using MODELS.DANHMUC.QUANLYXE.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.DANHMUC
{
    public class QuanLyXeController : BaseController<QuanLyXeController>
    {
        public IActionResult Index()
        {
            return View("~/Views/DanhMuc/QuanLyXe/Index.cshtml", GetPhanQuyen());
        }

        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, PostQuanLyXeGetListPagingRequest param)
        {
            try
            {
                var result = new List<MODELQuanLyXe>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.QUANLYXE_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELQuanLyXe>>(dataResult.Data.ToString());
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

        public IActionResult GetListAll()
        {
            try
            {
                var result = new List<MODELQuanLyXe>();
                ResponseData response = this.PostAPI(URL_API.QUANLYXE_GETLIST, new GetAllRequest());

                if (response.Status)
                {
                    result = JsonConvert.DeserializeObject<List<MODELQuanLyXe>>(response.Data.ToString());
                }
                else
                {
                    throw new Exception(response.Message);
                }

                return Json(result);
            }
            catch
            {
                return Json(new List<MODELQuanLyXe>());
            }
        }

        public ActionResult ShowViewPopup(Guid id)
        {
            try
            {
                MODELQuanLyXe obj = new MODELQuanLyXe();

                if (id != null)
                {
                    ResponseData response = this.PostAPI(URL_API.QUANLYXE_GETBYID, new { Id = id });

                    if (response.Status)
                    {
                        obj = JsonConvert.DeserializeObject<MODELQuanLyXe>(response.Data.ToString());
                    }
                }

                return PartialView("~/Views/DanhMuc/QuanLyXe/PopupView.cshtml", obj);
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
                PostQuanLyXeRequest obj = new PostQuanLyXeRequest();

                ResponseData response = this.PostAPI(URL_API.QUANLYXE_GETBYPOST, new { Id = Guid.Empty });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostQuanLyXeRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/DanhMuc/QuanLyXe/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        public ActionResult ShowUpdatePopup(Guid ID)
        {
            try
            {
                PostQuanLyXeRequest obj = new PostQuanLyXeRequest();

                ResponseData response = this.PostAPI(URL_API.QUANLYXE_GETBYPOST, new { Id = ID });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostQuanLyXeRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/DanhMuc/QUANLYXE/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        [HttpPost]
        public JsonResult Post([DataSourceRequest] DataSourceRequest dataSourceRequest, PostQuanLyXeRequest param)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    ResponseData response;
                    if (param.IsEdit)
                    {
                        response = this.PostAPI(URL_API.QUANLYXE_UPDATE, param);
                    }
                    else
                    {
                        response = this.PostAPI(URL_API.QUANLYXE_INSERT, param);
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
                ResponseData response = this.PostAPI(URL_API.QUANLYXE_DELETELIST, new { ids = listSelectedId });
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        //public ActionResult GetList_Combobox()
        //{
        //    ResponseData response = this.PostAPI(URL_API.CONGTAC_PHUONGTIEN_GETALLFORCOMBOBOX, new GetAllRequest());
        //    var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
        //    return Json(result);
        //}
        public ActionResult GetAllComboBox(GetAllRequest param)
        {
            var response = this.PostAPI(URL_API.QUANLYXE_GETALLFORCOMBOBOX, param);

            // Log dữ liệu trả về để kiểm tra
            Console.WriteLine("API Response: " + response.Data.ToString());

            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }

    }
}
