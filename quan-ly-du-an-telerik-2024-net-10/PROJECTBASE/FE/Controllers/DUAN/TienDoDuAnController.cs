using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS.BASE;
using MODELS.DUAN.TIENDODUAN.Dtos;
using MODELS.DUAN.TIENDODUAN.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.DUAN
{
    public partial class TienDoDuAnController : BaseController<TienDoDuAnController>
    {
        public IActionResult Index()
        {
            var breadcrumbs = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Tiến độ dự án", Url = "#", IsActive = true  }
            };
            ViewData["Breadcrumbs"] = breadcrumbs;
            ViewBag.IsPartialView = false;
            return View("~/Views/DuAn/TienDoDuAn/Index.cshtml", GetPhanQuyen());
        }

        public IActionResult IndexPartialView()
        {
            var breadcrumbs = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Tiến độ dự án", Url = "#", IsActive = true  }
            };
            ViewData["Breadcrumbs"] = breadcrumbs;
            ViewBag.IsPartialView = true;
            return PartialView("~/Views/DuAn/TienDoDuAn/Index.cshtml", GetPhanQuyen());
        }

        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, POSTTienDoDuAnGetListPagingRequest param)
        {
            try
            {
                var result = new List<MODELTienDoDuAn>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.TextSearch = param.TextSearch == null ? string.Empty : param.TextSearch.Trim();

                ResponseData response = this.PostAPI(URL_API.TIENDODUAN_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MODELTienDoDuAn>>(dataResult.Data.ToString());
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
