using FE.Constants;
using FE.Models;
using FE.Models.LichDangKyCongTac;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DANHMUC.BAOCAOCONGTAC.Requests;

using MODELS.DANHMUC.DANGKYLICHCONGTAC_THANHPHAN.Dtos;
using MODELS.DANHMUC.DANGKYLICHCONGTAC_THANHPHAN.Requests;
using MODELS.DANHMUC.Dtos;
using Newtonsoft.Json;
using static System.Runtime.InteropServices.JavaScript.JSType;
using System;

namespace FE.Controllers.DANHMUC
{
    public partial class DangKyLichCongTac_thanhPhanController : BaseController<DangKyLichCongTac_thanhPhanController>
    {
        public IActionResult Index()
        {
			var breadcrumbs = new List<MODELS.BREADCRUMB.Breadcrumb>
			{
				new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
				new MODELS.BREADCRUMB.Breadcrumb { Name = "Đăng ký lịch công tác", Url = "#", IsActive = true  }

			};

			ViewData["Breadcrumbs"] = breadcrumbs;
			return View("~/Views/DanhMuc/DangKyLichCongTac_ThanhPhan/Index.cshtml", GetPhanQuyen());
        }
        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, PostDangKyLichCongTac_ThanhPhanGetListPagingRequest param)
        {
            try
            {

                var currentUser = HttpContext.User.Identity.Name;

                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.DANGKYLICHCONGTAC_THANHPHAN_GETLIST, param);
                var result = new List<MODELDangKyLichCongTac_ThanhPhan>();
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELDangKyLichCongTac_ThanhPhan>>(dataResult.Data.ToString());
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
                var result = new List<MODELDangKyLichCongTac_ThanhPhan>();
                ResponseData response = this.PostAPI(URL_API.DANGKYLICHCONGTAC_THANHPHAN_GETLIST, new GetAllRequest());

                if (response.Status)
                {
                    result = JsonConvert.DeserializeObject<List<MODELDangKyLichCongTac_ThanhPhan>>(response.Data.ToString());
                }
                else
                {
                    throw new Exception(response.Message);
                }

                return Json(result);
            }
            catch
            {
                return Json(new List<MODELDangKyLichCongTac_ThanhPhan>());
            }
        }
        public IActionResult GetListlich()
       {
            try
            {
                List<MODELTemplateLichDangKyCongTac> result = new List<MODELTemplateLichDangKyCongTac>();

                ResponseData response = this.PostAPI(URL_API.DANGKYLICHCONGTAC_THANHPHAN_GETLIST, new GetAllRequest());

                if (response.Status && response.Data != null)
                {
                    var jsonObject = JsonConvert.DeserializeObject<dynamic>(response.Data.ToString());

                    if (jsonObject != null && jsonObject.Data != null)
                    {
                        foreach (var item in jsonObject.Data)
                        {
                            result.Add(new MODELTemplateLichDangKyCongTac
                            {
                                Id = item.Id,
                                Title = item.TenDuAn,  
                                Start = item.ThoiGianDi,
                                End = item.ThoiGianVe,
                                Description = item.DiaDiem,
                                IsAllDay = false
                            });
                        }
                    }
                } 
                // test thử api trên viwe $.getJSON('/DangKyLichCongTac_ThanhPhan/GetListlich', function(data) {
                //  console.log("Dữ liệu từ API:", data);
                 // });
            return Json(result);
            }
            catch (Exception ex)
            {
                Console.WriteLine($"Lỗi: {ex.Message}");
                return Json(new List<MODELTemplateLichDangKyCongTac>());
            }
        }
        public ActionResult ShowViewPopup(Guid id)
        {
            try
            {
                MODELDangKyLichCongTac_ThanhPhan obj = new MODELDangKyLichCongTac_ThanhPhan();

                if (id != null)
                {
                    ResponseData response = this.PostAPI(URL_API.DANGKYLICHCONGTAC_THANHPHAN_GETBYID, new { Id = id });

                    if (response.Status)
                    {
                        obj = JsonConvert.DeserializeObject<MODELDangKyLichCongTac_ThanhPhan>(response.Data.ToString());
                    }
                }

                return PartialView("~/Views/DanhMuc/DangKyLichCongTac_ThanhPhan/PopupView.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        public ActionResult ShowInsertPopup()
        {
            ViewBag.PhanQuyen = GetPhanQuyen();
            try
            {
                PostDangKyLichCongTac_ThanhPhanRequest obj = new PostDangKyLichCongTac_ThanhPhanRequest();

                ResponseData response = this.PostAPI(URL_API.DANGKYLICHCONGTAC_THANHPHAN_GETBYPOST, new { Id = Guid.Empty });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostDangKyLichCongTac_ThanhPhanRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/DanhMuc/DangKyLichCongTac_ThanhPhan/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        public ActionResult ShowUpdatePopup(Guid id)
        {
            ViewBag.PhanQuyen = GetPhanQuyen();
            try
            {
                PostDangKyLichCongTac_ThanhPhanRequest obj = new PostDangKyLichCongTac_ThanhPhanRequest();

                ResponseData response = this.PostAPI(URL_API.DANGKYLICHCONGTAC_THANHPHAN_GETBYPOST, new { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostDangKyLichCongTac_ThanhPhanRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/DanhMuc/DangKyLichCongTac_ThanhPhan/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        public JsonResult Post([DataSourceRequest] DataSourceRequest dataSourceRequest, PostDangKyLichCongTac_ThanhPhanRequest param, string? Json_ListSubTask)
        {
            try
            {
                if (param != null && ModelState.IsValid)
                {
                    if (!string.IsNullOrEmpty(Json_ListSubTask))
                    {
                        param.BaoCaoCongTac = JsonConvert.DeserializeObject<List<PostBaoCaoCongTacRequest>>(Json_ListSubTask);
                    }
                    ResponseData response;
                    if (param.IsEdit)
                    {
                        response = this.PostAPI(URL_API.DANGKYLICHCONGTAC_THANHPHAN_UPDATE, param);
                    }
                    else
                    {
                        response = this.PostAPI(URL_API.DANGKYLICHCONGTACTHANHPHAN_INSERT, param);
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
                ResponseData response = this.PostAPI(URL_API.DANGKYLICHCONGTAC_THANHPHAN_DELETELIST, new { ids = listSelectedId }); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }
        public ActionResult GetAllForCombobox()
        {
            ResponseData response = this.PostAPI(URL_API.DANGKYLICHCONGTAC_THANHPHAN_GETALLFORCOMBOBOX, new GetAllRequest());
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }

    }
}
