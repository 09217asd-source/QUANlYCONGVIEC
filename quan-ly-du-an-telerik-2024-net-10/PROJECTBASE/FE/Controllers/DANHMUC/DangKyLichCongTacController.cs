using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DANHMUC.DANGKYLICHCONGTAC.Dtos;
using MODELS.DANHMUC.DANGKYLICHCONGTAC.Requests;
using MODELS.DANHMUC.Dtos;
using Newtonsoft.Json;

namespace FE.Controllers.DANHMUC
{
    public class DangKyLichCongTacController : BaseController<DangKyLichCongTacController>
    {
        public IActionResult Index()
        {
            return View("~/Views/DanhMuc/DangKyLichCongTac/Index.cshtml", GetPhanQuyen());
        }
        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, PostDangKyLichCongTacGetListPagingRequest param)
        {
            try
            {
              
                var currentUser = HttpContext.User.Identity.Name;
                param.NguoiTao = currentUser;
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.DANGKYLICHCONGTAC_GETLIST, param);
                var result = new List<MODELDangKyLichCongTac>();
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELDangKyLichCongTac>>(dataResult.Data.ToString());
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
                var result = new List<MODELDangKyLichCongTac>();
                ResponseData response = this.PostAPI(URL_API.DANGKYLICHCONGTAC_GETLIST, new GetAllRequest());

                if (response.Status)
                {
                    result = JsonConvert.DeserializeObject<List<MODELDangKyLichCongTac>>(response.Data.ToString());
                }
                else
                {
                    throw new Exception(response.Message);
                }

                return Json(result);
            }
            catch
            {
                return Json(new List<MODELDangKyLichCongTac>());
            }
        }

        public ActionResult ShowViewPopup(Guid id)
        {
            try
            {
                MODELDangKyLichCongTac obj = new MODELDangKyLichCongTac();

                if (id != null)
                {
                    ResponseData response = this.PostAPI(URL_API.DANGKYLICHCONGTAC_GETBYID, new { Id = id });

                    if (response.Status)
                    {
                        obj = JsonConvert.DeserializeObject<MODELDangKyLichCongTac>(response.Data.ToString());
                    }
                }

                return PartialView("~/Views/DanhMuc/DangKyLichCongTac/PopupView.cshtml", obj);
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
                ViewBag.PhanQuyen = GetPhanQuyen();
                

                PostDangKyLichCongTacRequest obj = new PostDangKyLichCongTacRequest();

                ResponseData response = this.PostAPI(URL_API.DANGKYLICHCONGTAC_GETBYPOST, new { Id = Guid.Empty });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostDangKyLichCongTacRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/DanhMuc/DangKyLichCongTac/PopupDetail.cshtml", obj);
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
                ViewBag.PhanQuyen = GetPhanQuyen();

                PostDangKyLichCongTacRequest obj = new PostDangKyLichCongTacRequest();

                ResponseData response = this.PostAPI(URL_API.DANGKYLICHCONGTAC_GETBYPOST, new { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostDangKyLichCongTacRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/DanhMuc/DangKyLichCongTac/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        [HttpPost]
        public JsonResult Post([DataSourceRequest] DataSourceRequest dataSourceRequest, PostDangKyLichCongTacRequest param)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    ResponseData response;
                    if (param.IsEdit)
                    {
                        response = this.PostAPI(URL_API.DANGKYLICHCONGTAC_UPDATE, param);
                    }
                    else
                    {
                        response = this.PostAPI(URL_API.DANGKYLICHCONGTAC_INSERT, param);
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
                ResponseData response = this.PostAPI(URL_API.DANGKYLICHCONGTAC_DELETELIST, new { ids = listSelectedId }); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }
        //public ActionResult GETALLLCOM()
        //{
        //    ResponseData response = this.PostAPI(URL_API.DANGKYLICHCONGTAC_THANHPHAN_GETALLFORCOMBOBOX, new GetAllRequest());
        //    var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
        //    return Json(result);
        //}

    }
}
