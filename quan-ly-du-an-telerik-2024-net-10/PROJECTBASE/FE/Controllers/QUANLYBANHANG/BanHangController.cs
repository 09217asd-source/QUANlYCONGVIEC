using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.DANHMUC.HANGHOA.Requests;
using MODELS.QUANLYBANHANG.BANHANG.Dtos;
using MODELS.QUANLYBANHANG.BANHANG.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.DANHMUC
{
    public class BanHangController : BaseController<BanHangController>
    {
        public IActionResult Index()
        {
            return View("~/Views/QuanLyBanHang/BanHang/Index.cshtml", GetPhanQuyen());
        }

        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, PostBanHangGetlistpangingRequests param)
        {
            try
            {
                var result = new List<MODELBanHang>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();


                ResponseData response = this.PostAPI(URL_API.BANHANG_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (!response.Status)
                {
                    throw new Exception(response.Message);
                }

                var dataResult = JsonConvert.DeserializeObject<MODELBanHangGetListPagingResponse>(response.Data.ToString());
                result = JsonConvert.DeserializeObject<List<MODELBanHang>>(dataResult.Data.ToString());
                dataSourceResult = result.ToDataSourceResult(request);
                dataSourceResult.Total = dataResult.TotalRow;
                dataSourceResult.Data = result;

                return Json(new
                {
                    Total = dataSourceResult.Total,
                    Data = dataSourceResult.Data,
                    TongLoiNhuan = dataResult.TongLoiNhuan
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
                var result = new List<MODELBanHang>();
                ResponseData response = this.PostAPI(URL_API.BANHANG_GETLIST, new GetAllRequest());

                if (response.Status)
                {
                    result = JsonConvert.DeserializeObject<List<MODELBanHang>>(response.Data.ToString());
                }
                else
                {
                    throw new Exception(response.Message);
                }

                return Json(result);
            }
            catch
            {
                return Json(new List<MODELBanHang>());
            }
        }

        public ActionResult ShowViewPopup(Guid id)
        {
            try
            {
                PostBanHangRequest obj = new PostBanHangRequest();

                if (id != null)
                {
                    ResponseData response = this.PostAPI(URL_API.BANHANG_GETBYID, new { Id = id });

                    if (response.Status)
                    {
                        obj = JsonConvert.DeserializeObject<PostBanHangRequest>(response.Data.ToString());
                    }
                }

                return PartialView("~/Views/QuanLyBanHang/BanHang/PopupView.cshtml", obj);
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
                PostBanHangRequest obj = new PostBanHangRequest();

                ResponseData response = this.PostAPI(URL_API.BANHANG_GETBYPOST, new { Id = Guid.Empty });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostBanHangRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/QuanLyBanHang/BanHang/PopupDetail.cshtml", obj);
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
                PostBanHangRequest obj = new PostBanHangRequest();

                ResponseData response = this.PostAPI(URL_API.BANHANG_GETBYPOST, new { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<PostBanHangRequest>(response.Data.ToString());
                }

                return PartialView("~/Views/QuanLyBanHang/BanHang/PopupDetail.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }
        //public static List<PostDonGiaXuat> Parse(string phieuNhapIds, string donGiaXuat)
        //{
        //    if (string.IsNullOrWhiteSpace(phieuNhapIds) || string.IsNullOrWhiteSpace(donGiaXuat))
        //        return new List<PostDonGiaXuat>();

        //    var arrPhieu = phieuNhapIds.Split(';', StringSplitOptions.RemoveEmptyEntries);
        //    var arrDonGia = donGiaXuat.Split(new[] { "\r\n" }, StringSplitOptions.RemoveEmptyEntries);

        //    // Ghép theo thứ tự
        //    return arrPhieu
        //        .Zip(arrDonGia, (phieu, gia) => new PostDonGiaXuat
        //        {
        //            PhieuNhapId = phieu.Trim(),
        //            DonGiaXuat = gia.Trim()
        //        })
        //        .ToList();
        //}
        [HttpPost]
        public JsonResult Post(PostBanHangRequest param, string? Json_ListChiTiet)
        {
            try
            {
                ResponseData response;
                //var response_Model = new MODELBanHang(); //model trả về từ api
                if (param != null && ModelState.IsValid)
                {
                    //truyền json lên để tránh lỗi format number
                    if (!string.IsNullOrEmpty(Json_ListChiTiet))
                    {
                        param.ListChiTiet = JsonConvert.DeserializeObject<List<PostBanHang_ChiTietRequest>>(Json_ListChiTiet);
                    }
                    if (param.IsEdit)
                    {
                        response = PostAPI(URL_API.BANHANG_UPDATE, param);
                    }
                    else
                    {
                        response = PostAPI(URL_API.BANHANG_INSERT, param);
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
                ResponseData response = this.PostAPI(URL_API.BANHANG_DELETELIST, new { ids = listSelectedId }); ;
                return Json(new { IsSuccess = response.Status, Message = response.Message, Data = "" });
            }
            catch (Exception ex)
            {
                string message = "Lỗi xóa thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }

        public ActionResult GetList_Combobox(PostHangHoaGetAllRequests request)
        {
            request.BanHang = true;
            ResponseData response = this.PostAPI(URL_API.HANGHOA_GETALLFORCOMBOBOX, request);
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
    }
}
