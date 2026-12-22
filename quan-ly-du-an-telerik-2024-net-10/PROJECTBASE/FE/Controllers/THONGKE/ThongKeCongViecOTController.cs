using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS.BASE;
using MODELS.THONGKE.THONGKECONGVIECOT.Dtos;
using MODELS.THONGKE.THONGKECONGVIECOT.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.THONGKE
{
    public class ThongKeCongViecOTController : BaseController<ThongKeCongViecOTController>
    {
        public IActionResult Index()
        {
            var breadcrumbs = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Thống kê danh sách OT", Url = "#", IsActive = true }
            };
            ViewData["Breadcrumbs"] = breadcrumbs;

            var user = GetUser();
            ViewBag.User = user;

            return View("~/Views/ThongKe/ThongKeCongViecOT/Index.cshtml", GetPhanQuyen());
        }

        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, GetListCongViecOTRequest param)
        {
            try
            {
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;

                ResponseData response = this.PostAPI(URL_API.THONGKECONGVIECOT_GETLIST, param);
                if (response == null || response.Data == null)
                {
                    return Json(new DataSourceResult { Errors = "Không phản hồi từ API" });
                }

                if (!response.Status)
                {
                    throw new Exception(response.Message);
                }

                var pagingResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                var result = JsonConvert.DeserializeObject<List<MODELThongKeCongViecOT>>(pagingResult.Data.ToString()) ?? new List<MODELThongKeCongViecOT>();

                var dataSourceResult = result.ToDataSourceResult(request);
                dataSourceResult.Total = pagingResult.TotalRow;
                dataSourceResult.Data = result;

                return Json(dataSourceResult);
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult { Errors = "Lỗi tải danh sách: " + ex.Message });
            }
        }

        public IActionResult Export(GetListCongViecOTRequest param)
        {
            ResponseData response = new ResponseData();
            try
            {
                response = this.PostAPI(URL_API.THONGKECONGVIECOT_EXPORT, param);
                if (!response.Status)
                {
                    return Json(response);
                }

                var result = JsonConvert.DeserializeObject<ResponseData>(response.Data.ToString());
                if (result.Status)
                {
                    response.Data = new
                    {
                        Host = GetBEFileUrl(),
                        DocumentUrl = result.Data.ToString()
                    };
                }
                return Json(response);
            }
            catch (Exception ex)
            {
                response.Status = false;
                response.Message = "lỗi không xuất file" + ex.Message;
            }

            return Json(response);
        }
    }
}
