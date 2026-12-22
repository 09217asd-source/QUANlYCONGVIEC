using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.QUANLYNHANSU.PAYROLL.Dtos;
using MODELS.QUANLYNHANSU.THONGTINNHANSU.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.QUANLYNHANSU
{
    public class LuongKhoanController : BaseController<LuongKhoanController>
    {
        public IActionResult Index(int? nam, int? thang)
        {
            var chanDong = ChanTheoDong("luongkhoancontroller"); if (chanDong != null) return chanDong;   // 12/12/2026: dòng SYS_MENU riêng — admin phân quyền (sysmenu_dich_link_12-12.sql)
            var breadcrumbs = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/luong/quanlyluong" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Quản lý lương khoán ", Url = "#", IsActive = true  }

            };
            ViewBag.nam = nam;
            ViewBag.thang = thang;
            ViewData["Breadcrumbs"] = breadcrumbs;
            ViewData["Breadcrumbs"] = breadcrumbs;
            return PartialView("~/Views/QuanLyNhanSu/LuongKhoan/Index.cshtml");
        }

        [HttpPost]
        public IActionResult TinhLuongKhoanThang(PostTinhLuongKhoanThangRequest model)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_LUONGKHOAN_TINHLUONG, model);

                if (response == null)
                {
                    return Json(new { Error = true, Message = "Không nhận được phản hồi từ API." });
                }

                if (!response.Status)
                {
                    return Json(new { Error = true, Message = response.Message });
                }

                return Json(new { Error = false, Message = response.Message ?? "Đã tính lương khoán thành công." });
            }
            catch (Exception ex)
            {
                return Json(new { Error = true, Message = ex.Message });
            }
        }
        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, PostLuongKhoanGetListPagingRequest param)
        {
            try
            {
                var result = new List<LuongKhoanModel>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.Keyword = param.Keyword == null ? string.Empty : param.Keyword.Trim();


                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_LUONGKHOAN_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<LuongKhoanModel>>(dataResult.Data.ToString());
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

        [HttpPost]
        public IActionResult SaveLuongKhoan(PostLuongKhoanSaveRequest request)
        {

            StoreResultModel obj = new StoreResultModel();
            try
            {

                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_LUONGKHOAN_SAVE, request);

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<StoreResultModel>(response.Data.ToString());
                }

            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;

            }
            return Json(obj ?? new StoreResultModel
            {
                Success = false,
                Message = "Không thể lưu dữ liệu."
            });

        }

        public IActionResult Popup(Guid? id, int? nam, int? thang)
        {
            var model = new LuongKhoanModel
            {
                Nam = nam ?? DateTime.Now.Year,
                Thang = thang ?? DateTime.Now.Month
            };
            if (id != null && id.HasValue)
            {
                ResponseData response = this.PostAPI(
                           URL_API.THONGTINNHANSU_LUONGKHOAN_GETBYID,
                          new GetByIdRequest { Id = id }
                       );



                var data = JsonConvert.DeserializeObject<LuongKhoanModel>(
                              response.Data.ToString()
                          );
                model = data;
            }
            return PartialView("~/Views/QuanLyNhanSu/LuongKhoan/_Popup.cshtml", model);
        }
    }
}
