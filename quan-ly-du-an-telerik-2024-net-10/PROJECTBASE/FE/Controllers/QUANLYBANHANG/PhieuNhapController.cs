using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.COMMON;
using MODELS.DANHMUC.HANGHOA.Requests;
using MODELS.QUANLYBANHANG.PHIEUNHAP.Dtos;
using MODELS.QUANLYBANHANG.PHIEUNHAP.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.DANHMUC
{
    public class PhieuNhapController : BaseController<PhieuNhapController>
    {
        public IActionResult Index()
        {
            return View("~/Views/QuanLyBanHang/PhieuNhap/Index.cshtml", GetPhanQuyen());
        }

        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, PostPhieuNhapGetlistpagingRequests param)
        {
            try
            {
                var result = new List<MODELPhieuNhap>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.PHIEUNHAP_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (!response.Status)
                {
                    throw new Exception(response.Message);
                }

                var dataResult = JsonConvert.DeserializeObject<MODELPhieuNhapGetListPagingResponse>(response.Data.ToString());
                result = JsonConvert.DeserializeObject<List<MODELPhieuNhap>>(dataResult.Data.ToString());
                dataSourceResult = result.ToDataSourceResult(request);
                dataSourceResult.Total = dataResult.TotalRow;
                dataSourceResult.Data = result;

                return Json(new
                {
                    Total = dataSourceResult.Total,
                    Data = dataSourceResult.Data,
                    TongTien = dataResult.TongTien
                });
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
                var result = new List<MODELPhieuNhap>();
                ResponseData response = this.PostAPI(URL_API.PHIEUNHAP_GETLIST, new GetAllRequest());

                if (response.Status)
                {
                    result = JsonConvert.DeserializeObject<List<MODELPhieuNhap>>(response.Data.ToString());
                }
                else
                {
                    throw new Exception(response.Message);
                }

                return Json(result);
            }
            catch
            {
                return Json(new List<MODELPhieuNhap>());
            }
        }

        public ActionResult ShowViewPopup(Guid id)
        {
            try
            {
                PostPhieuNhapRequest obj = new PostPhieuNhapRequest();

                if (id != null)
                {
                    ResponseData response = this.PostAPI(URL_API.PHIEUNHAP_GETBYID, new { Id = id });

                    if (response.Status)
                    {
                        obj = JsonConvert.DeserializeObject<PostPhieuNhapRequest>(response.Data.ToString());
                    }
                }

                return PartialView("~/Views/QuanLyBanHang/PhieuNhap/PopupView.cshtml", obj);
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
                PostPhieuNhapRequest obj = new PostPhieuNhapRequest();

                ResponseData response = this.PostAPI(URL_API.PHIEUNHAP_GETBYPOST, new { Id = Guid.Empty });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostPhieuNhapRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/QuanLyBanHang/PhieuNhap/PopupDetail.cshtml", obj);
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
                PostPhieuNhapRequest obj = new PostPhieuNhapRequest();

                ResponseData response = this.PostAPI(URL_API.PHIEUNHAP_GETBYPOST, new { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostPhieuNhapRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/QuanLyBanHang/PhieuNhap/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }

        [HttpPost]
        public JsonResult Post(PostPhieuNhapRequest param, string? Json_ListChiTiet)
        {
            try
            {
                ResponseData response;
                // var response_Model = new MODELPhieuNhap(); //model trả về từ api
                if (param != null && ModelState.IsValid)
                {
                    //truyền json lên để tránh lỗi format number
                    if (!string.IsNullOrEmpty(Json_ListChiTiet))
                    {
                        param.ListChiTiet = JsonConvert.DeserializeObject<List<PostPhieuNhap_ChiTietRequest>>(Json_ListChiTiet);
                    }
                    if (param.IsEdit)
                    {
                        response = PostAPI(URL_API.PHIEUNHAP_UPDATE, param);
                    }
                    else
                    {
                        response = PostAPI(URL_API.PHIEUNHAP_INSERT, param);
                    }

                    if (!response.Status)
                    {
                        return Json(new { IsSuccess = false, response.Message, Data = "" });
                    }
                }
                else
                {
                    return Json(new { IsSuccess = false, Message = CommonFunc.GetModelState(ModelState), Data = "" });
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
                ResponseData response = this.PostAPI(URL_API.PHIEUNHAP_DELETELIST, new { ids = listSelectedId }); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }
        [HttpGet]
        public IActionResult Get_VonBanHang(PostHangHoaGetAllRequests param)
        {
            try
            {
                var result = new MODELPhieuNhap();
                ResponseData response = this.PostAPI(URL_API.PHIEUNHAP_GETGIAVON, param);
                if (response.Status)
                {
                    result = JsonConvert.DeserializeObject<MODELPhieuNhap>(response.Data.ToString());
                }
                else
                {
                    throw new Exception(response.Message);
                }

                return Json(new { IsSuccess = true, Data = result });
            }
            catch (Exception ex)
            {
                string message = "Lỗi: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message });
            }
        }

    }
}
