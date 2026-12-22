using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DUAN.NOIDUNGYEUCAU.Dtos;
using MODELS.DUAN.NOIDUNGYEUCAU.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.DUAN
{
    public class NoiDungYeuCauController : BaseController<NoiDungYeuCauController>
    {
        public IActionResult Index()
        {
            var chanDong = ChanTheoDong("noidungyeucaucontroller"); if (chanDong != null) return chanDong;   // 12/12/2026: dòng SYS_MENU riêng — admin phân quyền (sysmenu_dich_link_12-12.sql)
            ViewBag.UserId = GetUserId();

            return View("~/Views/DuAn/NoiDungYeuCau/Index.cshtml", GetPhanQuyen());
        }

        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, GetListNoiDungYeuCauRequest param)
        {
            try
            {
                var result = new List<ModelNoiDungYeuCauGetListPaging>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.NOIDUNGYEUCAU_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListNoiDungYeuCauResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<ModelNoiDungYeuCauGetListPaging>>(dataResult.Data.ToString());
                    dataSourceResult = result.ToDataSourceResult(request);
                    dataSourceResult.Total = dataResult.TotalRow;
                    dataSourceResult.Data = result;

                    return Json(new
                    {
                        Total = dataSourceResult.Total,
                        Data = dataSourceResult.Data,
                        Tong = dataResult.Tong,
                        HoanThanh = dataResult.HoanThanh,
                        DaPulish = dataResult.DaPulish,
                        DaXuLy = dataResult.DaXuLy,
                        DangThucHien = dataResult.DangThucHien,
                        Loi = dataResult.Loi,
                    });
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

        public ActionResult ShowViewPopup(Guid id, string ManHinh = "")
        {
            try
            {
                ModelNoiDungYeuCau obj = new ModelNoiDungYeuCau();
                ResponseData response = this.PostAPI(URL_API.NOIDUNGYEUCAU_GETBYPOST, new { Id = id });
                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<ModelNoiDungYeuCau>(response.Data.ToString());
                }
                ViewBag.ManHinh = ManHinh;

                return PartialView("~/Views/DuAn/NoiDungYeuCau/PopupView.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        public ActionResult ShowInsertPopup(Guid? duAnId = null)
        {
            try
            {
                PostNoiDungYeuCauRequest obj = new PostNoiDungYeuCauRequest();

                ResponseData response = this.PostAPI(URL_API.NOIDUNGYEUCAU_GETBYPOST, new { Id = Guid.Empty });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostNoiDungYeuCauRequest>(response.Data.ToString());
                }

                if (duAnId.HasValue && duAnId.Value != Guid.Empty)
                {
                    obj.DuAnId = duAnId.Value;
                }

                return PartialView("~/Views/DuAn/NoiDungYeuCau/PopupDetail.cshtml", obj);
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
                PostNoiDungYeuCauRequest obj = new PostNoiDungYeuCauRequest();

                ResponseData response = this.PostAPI(URL_API.NOIDUNGYEUCAU_GETBYPOST, new { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostNoiDungYeuCauRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/DuAn/NoiDungYeuCau/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        [HttpPost]
        public JsonResult Post([DataSourceRequest] DataSourceRequest dataSourceRequest, PostNoiDungYeuCauRequest param)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    ResponseData response;
                    if (param.IsEdit)
                    {
                        response = this.PostAPI(URL_API.NOIDUNGYEUCAU_UPDATE, param);
                    }
                    else
                    {
                        response = this.PostAPI(URL_API.NOIDUNGYEUCAU_INSERT, param);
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
                ResponseData response = this.PostAPI(URL_API.NOIDUNGYEUCAU_DELETELIST, new { ids = listSelectedId }); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        public ActionResult GetList_DoUuTien_Combobox()
        {
            ResponseData response = this.PostAPI(URL_API.NOIDUNGYEUCAU_GETALLDOUUTIENFORCOMBOBOX, new GetAllRequest());
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }

        public ActionResult GetList_TinhTrang_Combobox()
        {
            ResponseData response = this.PostAPI(URL_API.NOIDUNGYEUCAU_GETALLTINHTRANGFORCOMBOBOX, new GetAllRequest());
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }

        public ActionResult GetList_PhanHe_Combobox(GetAllPhanHeForAutoCompleteRequest request)
        {
            ResponseData response = this.PostAPI(URL_API.NOIDUNGYEUCAU_GETALLPHANHEFORCOMBOBOX, request);
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }

        public ActionResult GetList_PhongBan_Combobox(GetAllPhanHeForAutoCompleteRequest request)
        {
            ResponseData response = this.PostAPI(URL_API.NOIDUNGYEUCAU_GETALLPHONGBANFORCOMBOBOX, request);
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
    }
}
