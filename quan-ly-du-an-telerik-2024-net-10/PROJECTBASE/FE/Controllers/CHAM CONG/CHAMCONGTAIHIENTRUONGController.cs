using AngleSharp.Common;
using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.NGHIEPVU.NHOMQUANLYNHANSU.CHAMCONG.Dtos;
using MODELS.NGHIEPVU.NHOMQUANLYNHANSU.CHAMCONG.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.NGHIEPVU.NHOMQUANLYNHANSU.CHAMCONG
{
    public class CHAMCONGTAIHIENTRUONGController : BaseController<CHAMCONGTAIHIENTRUONGController>
    {
        public IActionResult Index()
        {
            ResponseData response_CaLamViec = PostAPI(URL_API.CALAMVIEC_GETALLFORCOMBOBOX, new { });
            ViewBag.CaLamViec = JsonConvert.DeserializeObject<List<MODELCombobox>>(response_CaLamViec.Data.ToString());

            return View("~/Views/NghiepVu/NhomQuanLyNhanSu/ChamCongTaiHienTruong/Index.cshtml", GetPhanQuyen());
        }

        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, MODELChamCongGetListPaging param)
        {
            try
            {
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();

                ResponseData response = this.PostAPI(URL_API.CHAMCONG_CHAMCONGTAIHIENTRUONG_GETBYID, param);

                DataSourceResult dataSourceResult = new DataSourceResult();
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    var result = JsonConvert.DeserializeObject<List<MODELChamCongGetListPaging>>(dataResult.Data.ToString());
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
        public IActionResult ShowViewPopup(MODELChamCongTaiHienTruong model)
        {
            ViewBag.User = GetUser(); //LẤY THÔNG TIN USER ĐANG ĐĂNG NHẬP
            try
            {
                return PartialView("~/Views/NghiepVu/NhomQuanLyNhanSu/ChamCongTaiHienTruong/PopupView.cshtml", model);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }
        public IActionResult ShowViewPopupChiTiet(Guid id)
        {
            MODELChamCongTaiHienTruong model = new MODELChamCongTaiHienTruong();
            ViewBag.User = GetUser(); //LẤY THÔNG TIN USER ĐANG ĐĂNG NHẬP
            try
            {
                if (id != null)
                {
                    ResponseData response = this.PostAPI(URL_API.CHAMCONG_CHAMCONGTAIHIENTRUONG_GETBYID, new { Id = id });

                    if (response.Status)
                    {
                        model = JsonConvert.DeserializeObject<MODELChamCongTaiHienTruong>(response.Data.ToString());
                    }
                }
                return PartialView("~/Views/NghiepVu/NhomQuanLyNhanSu/ChamCongTaiHienTruong/PopupViewChiTiet.cshtml", model);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }
        public IActionResult ShowChamCongMobilePopup()
        {
            ResponseData response_CaLamViec = PostAPI(URL_API.CALAMVIEC_GETALLFORCOMBOBOX, new { });
            ViewBag.CaLamViec = JsonConvert.DeserializeObject<List<MODELCombobox>>(response_CaLamViec.Data.ToString());
            //ViewBag.User = GetUser(); //LẤY THÔNG TIN USER ĐANG ĐĂNG NHẬP
            try
            {
                return PartialView("~/Views/NghiepVu/NhomQuanLyNhanSu/ChamCongTaiHienTruong/ChamCongMobile.cshtml", GetPhanQuyen());
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }
        /// <summary>
        /// Chi tiết chấm công tài khoản đăng nhập
        /// </summary>
        /// <param name="id"></param>
        /// <returns></returns>
        public ActionResult ShowDetailPopup(Guid id)
        {
            try
            {
                MODELChamCongTaiHienTruong obj = new MODELChamCongTaiHienTruong();

                if (id != null)
                {
                    ResponseData response = this.PostAPI(URL_API.CHAMCONG_CHAMCONGTAIHIENTRUONG_GETBYID, new { Id = id });

                    if (response.Status)
                    {
                        obj = JsonConvert.DeserializeObject<MODELChamCongTaiHienTruong>(response.Data.ToString());
                    }
                }

                return PartialView("~/Views/NghiepVu/NhomQuanLyNhanSu/ChamCongTaiHienTruong/ChiTietChamCongCaNhan.cshtml", obj);
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }
        [HttpPost]
        public JsonResult Post(PostChamCongTaiHienTruongRequest param, string? LAT, string? LON)
        {
            try
            {
                // Xử lý culture vi-VN parse dấu '.' thành phân cách hàng nghìn
                if (!string.IsNullOrEmpty(LAT) && decimal.TryParse(LAT, System.Globalization.NumberStyles.Any, System.Globalization.CultureInfo.InvariantCulture, out var latVal))
                {
                    param.LAT = Math.Round(latVal, 8);
                }
                if (!string.IsNullOrEmpty(LON) && decimal.TryParse(LON, System.Globalization.NumberStyles.Any, System.Globalization.CultureInfo.InvariantCulture, out var lonVal))
                {
                    param.LON = Math.Round(lonVal, 8);
                }

                ResponseData response;
                var response_Model = new MODELChamCongTaiHienTruong(); //model trả về từ api
                if (param != null && ModelState.IsValid)
                {
                    response = PostAPI(URL_API.CHAMCONG_CHAMCONGTAIHIENTRUONG, param);

                    if (!response.Status)
                    {
                        return Json(new { IsSuccess = false, response.Message, Data = "" });
                    }

                    if (response.Data != null)
                    {
                        response_Model = JsonConvert.DeserializeObject<MODELChamCongTaiHienTruong>(response.Data.ToString());
                    }
                }
                else
                {
                    return Json(new { IsSuccess = false, Message = CommonFunc.GetModelState(ModelState), Data = "" });
                }
                return Json(new { IsSuccess = true, Message = "", Data = response_Model });
            }
            catch (Exception ex)
            {
                string message = "Lỗi cập nhật thông tin: " + ex.Message;
                return Json(new { IsSuccess = false, Message = message, Data = "" });
            }
        }
        public IActionResult ThongKeKetQuaChamCongCaNhanTheoThang([DataSourceRequest] DataSourceRequest request, GetListPagingRequest param)
        {
            try
            {
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();

                ResponseData response = this.PostAPI(URL_API.CHAMCONG_THONGKEKETQUACHAMCONGCANHANTHEOTHANG, param);

                DataSourceResult dataSourceResult = new DataSourceResult();
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    var result = JsonConvert.DeserializeObject<List<MODELChamCongCaNhan_ThangGetListPaging>>(dataResult.Data.ToString());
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
    }
}
