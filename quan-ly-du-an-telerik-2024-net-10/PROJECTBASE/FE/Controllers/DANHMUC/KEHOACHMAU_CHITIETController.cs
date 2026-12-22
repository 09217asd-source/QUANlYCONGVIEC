using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DANHMUC.KEHOACHMAU_CHITIET.Dtos;
using MODELS.DANHMUC.KEHOACHMAU_CHITIET.Requests;
using MODELS.DANHMUC.QUANLYXE.Requests;
using MODELS.DUAN.QUANLYCONGVIEC.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.DANHMUC
{
    public class KEHOACHMAU_CHITIETController : BaseController<KEHOACHMAU_CHITIETController>
    {
        public IActionResult Index()
        {
            return View("~/Views/DanhMuc/KEHOACHMAU_CHITIET/Index.cshtml", GetPhanQuyen());
        }

        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, PostKEHOACHMAU_CHITIETGetListPagingRequest param)
        {
            try
            {
                var result = new List<MODELKEHOACHMAU_CHITIET>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.KEHOACHMAU_CHITIET_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELKEHOACHMAU_CHITIET>>(dataResult.Data.ToString());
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
                MODELKEHOACHMAU_CHITIET obj = new MODELKEHOACHMAU_CHITIET();

                if (id != null)
                {
                    ResponseData response = this.PostAPI(URL_API.KEHOACHMAU_CHITIET_GETBYID, new { Id = id });

                    if (response.Status)
                    {
                        obj = JsonConvert.DeserializeObject<MODELKEHOACHMAU_CHITIET>(response.Data.ToString());
                    }
                }

                return PartialView("~/Views/DanhMuc/KEHOACHMAU_CHITIET/PopupView.cshtml", obj);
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
                PostKEHOACHMAU_CHITIETRequest obj = new PostKEHOACHMAU_CHITIETRequest();

                ResponseData response = this.PostAPI(URL_API.KEHOACHMAU_CHITIET_GETBYPOST, new { Id = Guid.Empty });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostKEHOACHMAU_CHITIETRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/DanhMuc/KEHOACHMAU_CHITIET/PopupDetail.cshtml", obj);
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
                PostKEHOACHMAU_CHITIETRequest obj = new PostKEHOACHMAU_CHITIETRequest();

                ResponseData response = this.PostAPI(URL_API.KEHOACHMAU_CHITIET_GETBYPOST, new { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostKEHOACHMAU_CHITIETRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/DanhMuc/KEHOACHMAU_CHITIET/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        [HttpPost]
        public JsonResult Post(PostKEHOACHMAU_CHITIETRequest param)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    ResponseData response;
                    if (param.IsEdit)
                    {
                        response = this.PostAPI(URL_API.KEHOACHMAU_CHITIET_UPDATE, param);
                    }
                    else
                    {
                        response = this.PostAPI(URL_API.KEHOACHMAU_CHITIET_INSERT, param);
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
                ResponseData response = this.PostAPI(URL_API.KEHOACHMAU_CHITIET_DELETELIST, new { ids = listSelectedId }); ;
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
            ResponseData response = this.PostAPI(URL_API.KEHOACHMAU_CHITIET_GETALLFORCOMBOBOX, param);
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
    }
}