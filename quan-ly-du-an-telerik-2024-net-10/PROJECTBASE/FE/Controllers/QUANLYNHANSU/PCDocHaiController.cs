using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS.BASE;
using MODELS.QUANLYNHANSU.PAYROLL.Dtos;
using MODELS.QUANLYNHANSU.THONGTINNHANSU.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.QUANLYNHANSU
{
    public class PCDocHaiController : BaseController<PCDocHaiController>
    {
        public IActionResult Index()
        {
            var chanDong = ChanTheoDong("pcdochaicontroller"); if (chanDong != null) return chanDong;   // 12/12/2026: dòng SYS_MENU riêng — admin phân quyền (sysmenu_dich_link_12-12.sql)
            var breadcrumbs = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/luong/quanlyluong" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Quản lý định mức độc hại", Url = "#", IsActive = true  }

            };

            ViewData["Breadcrumbs"] = breadcrumbs;
            return View("~/Views/QuanLyNhanSu/PCDocHai/Index.cshtml");
        }

        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, PostDocHaiGetListPagingRequest param)
        {
            try
            {
                var result = new List<PCDocHaiModel>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.Keyword = param.Keyword == null ? string.Empty : param.Keyword.Trim();


                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_DOCHAI_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<PCDocHaiModel>>(dataResult.Data.ToString());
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
        [HttpGet]
        public IActionResult PopupEditor(Guid? id)
        {
            var model = new PostPCDocHaiRequest
            {
                IsActived = true,
                IsTinhTheoNgayCong = true,
                SoTien = 0
            };

            try
            {
                if (id.HasValue && id.Value != Guid.Empty)
                {
                    ResponseData response = this.PostAPI(
                        URL_API.THONGTINNHANSU_DOCHAI_GETBYID,
                        new { Id = id.Value }
                    );

                    if (response != null && response.Status && response.Data != null)
                    {
                        var data = JsonConvert.DeserializeObject<PostPCDocHaiRequest>(
                            response.Data.ToString()
                        );

                        if (data != null)
                        {
                            model = data;
                        }
                    }
                }
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
            }

            return PartialView(
                "~/Views/QuanLyNhanSu/PCDocHai/_PopupEditor.cshtml",
                model
            );
        }




        [HttpPost]
        public IActionResult Save(PostPCDocHaiRequest request)
        {

            StoreResultModel obj = new StoreResultModel();
            try
            {

                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_DOCHAI_SAVE, request);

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

        [HttpPost]
        public IActionResult Delete(Guid id)
        {

            StoreResultModel obj = new StoreResultModel();
            try
            {

                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_DOCHAI_DELETE, new { Id = id });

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




    }
}
