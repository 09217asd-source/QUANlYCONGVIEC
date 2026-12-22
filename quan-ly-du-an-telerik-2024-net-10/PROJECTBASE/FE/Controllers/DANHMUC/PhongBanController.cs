using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DANHMUC.PHONGBAN.Dtos;
using MODELS.DANHMUC.PHONGBAN.Requests;
using MODELS.DANHMUC.PHUONGXA.Requests;
using MODELS.DUAN.QUANLYCONGVIEC.Requests;
using MODELS.HETHONG.TAIKHOAN.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.DANHMUC
{
    public class PhongBanController : BaseController<PhongBanController>
    {
        public IActionResult Index()
        {
            return View("~/Views/DanhMuc/PhongBan/Index.cshtml", GetPhanQuyen());
        }

        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, GetListPhongBanRequest param)
        {
            try
            {
                var result = new List<MODELPhongBan>();
                param.DonViId = param.DonViId;
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.PHONGBAN_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELPhongBan>>(dataResult.Data.ToString());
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
                MODELPhongBan obj = new MODELPhongBan();

                if (id != null)
                {
                    ResponseData response = this.PostAPI(URL_API.PHONGBAN_GETBYID, new { Id = id });

                    if (response.Status)
                    {
                        obj = JsonConvert.DeserializeObject<MODELPhongBan>(response.Data.ToString());
                    }
                }

                return PartialView("~/Views/DanhMuc/PhongBan/PopupView.cshtml", obj);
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
                PostPhongBanRequest obj = new PostPhongBanRequest();

                ResponseData response = this.PostAPI(URL_API.PHONGBAN_GETBYPOST, new { Id = Guid.Empty });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostPhongBanRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/DanhMuc/PhongBan/PopupDetail.cshtml", obj);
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
                PostPhongBanRequest obj = new PostPhongBanRequest();

                ResponseData response = this.PostAPI(URL_API.PHONGBAN_GETBYPOST, new { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostPhongBanRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/DanhMuc/PhongBan/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        [HttpPost]
        public JsonResult Post([DataSourceRequest] DataSourceRequest dataSourceRequest, PostPhongBanRequest param)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    ResponseData response;
                    if (param.IsEdit)
                    {
                        response = this.PostAPI(URL_API.PHONGBAN_UPDATE, param);
                    }
                    else
                    {
                        response = this.PostAPI(URL_API.PHONGBAN_INSERT, param);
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
                ResponseData response = this.PostAPI(URL_API.PHONGBAN_DELETELIST, new { ids = listSelectedId }); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        // 03/12/2026 — dữ liệu liên quan / lịch sử + đã xoá / phục hồi (quyền theo màn Phòng ban ở BE)
        private ContentResult PbJson(string url, object body)
        {
            try
            {
                ResponseData r = this.PostAPI(url, body);
                return Content(JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Message, Data = r.Data }), "application/json");
            }
            catch (Exception ex) { return Content(JsonConvert.SerializeObject(new { IsSuccess = false, Message = ex.Message, Data = (object)null }), "application/json"); }
        }
        [HttpPost] public ContentResult RangBuoc(Guid id) => PbJson(URL_API.PHONGBAN_RANGBUOC, new { Id = id });
        [HttpPost] public ContentResult LichSu(Guid? id, Guid? donViId) => PbJson(URL_API.PHONGBAN_LICHSU, new { Id = id, DonViId = donViId });
        [HttpPost] public ContentResult PhucHoi(Guid id) => PbJson(URL_API.PHONGBAN_PHUCHOI, new { Id = id });
        [HttpPost] public ContentResult PhucHoiLS(long lsId) => PbJson(URL_API.PHONGBAN_PHUCHOI_LS, new { LsId = lsId });

        public ActionResult GetList_Combobox(GetAllRequest param)
        {
            ResponseData response = this.PostAPI(URL_API.PHONGBAN_GETALLFORCOMBOBOX, param);
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }

        public ActionResult GetList_ComboboxGroupDonVi(GetAllPhongBanRequest param)
        {
            ResponseData response = this.PostAPI(URL_API.PHONGBAN_GETALLFORCOMBOBOX_GROUPDONVI, param ?? new GetAllPhongBanRequest());
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }

        public ActionResult GetList_ComboboxWithDonVi(Guid? donViId)
        {
            // 04/12: «tất cả đơn vị» (không gửi / Guid rỗng) trước đây bị BE từ chối (DonViId bắt buộc) → danh sách phòng ban RỖNG. Nay lấy mọi phòng ban.
            ResponseData response = donViId.HasValue && donViId.Value != Guid.Empty
                ? this.PostAPI(URL_API.PHONGBAN_GETALLFORCOMBOBOX_DONVI, new GetAllPhongBanRequest { DonViId = donViId })
                : this.PostAPI(URL_API.PHONGBAN_GETALLFORCOMBOBOX, new GetAllRequest());
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
        public ActionResult GetList_ComboboxWithCaNhan()
        {
            ResponseData response = this.PostAPI(URL_API.PHONGBAN_GETALLFORCOMBOBOX_CANHAN, new { Id = Guid.Empty });
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }


        public ActionResult GetListPhongBanFromDateCV(GetListQuanLyCongViecRequest request)
        {
            ResponseData response = this.PostAPI(URL_API.PHONGBAN_GETLISTPHONGBANFROMDATECV, request);
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }

        #region GetListPhongBan
        public ActionResult GetListPhongBan(GetListQuanLyCongViecRequest request)
        {
            ResponseData response = this.PostAPI(URL_API.PHONGBAN_GETLISTPHONGBAN, request);
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
        #endregion

        public ActionResult GetList_Combobox_QuanLy(GetAllPhongBanQuanLyRequest param)
        {
            ResponseData response = this.PostAPI(URL_API.PHONGBAN_GETALLFORCOMBOBOX_QUANLY, param);
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
    }
}
