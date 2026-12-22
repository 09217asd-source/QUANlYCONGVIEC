using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS.BASE;
using MODELS.QUANLYNHANSU.PAYROLL.Dtos;
using Newtonsoft.Json;

namespace FE.Controllers.QUANLYNHANSU
{
    public class MucLuongCoSoController : BaseController<MucLuongCoSoController>
    {
        public IActionResult Index()
        {
            return View("~/Views/QuanLyNhanSu/MucLuongCoSo/Index.cshtml", GetPhanQuyen());
        }

        public IActionResult GetListPaging([DataSourceRequest] DataSourceRequest request, PostMucLuongCoSoGetListPagingRequest param)
        {
            try
            {
                var result = new List<MucLuongCoSoModel>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.Keyword = param.Keyword == null ? string.Empty : param.Keyword.Trim();


                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_LUONGCOSO_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<MucLuongCoSoModel>>(dataResult.Data.ToString());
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
            var model = new MucLuongCoSoModel
            {
                TuNgay = DateTime.Now.Date,
                IsActived = true
            };

            try
            {
                if (id.HasValue && id.Value != Guid.Empty)
                {
                    ResponseData response = this.PostAPI(
                        URL_API.THONGTINNHANSU_LUONGCOSO_GETBYID,
                        new { Id = id.Value }
                    );

                    if (response != null && response.Status && response.Data != null)
                    {
                        var data = JsonConvert.DeserializeObject<MucLuongCoSoModel>(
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
                "~/Views/QuanLyNhanSu/MucLuongCoSo/_PopupEditor.cshtml",
                model
            );
        }




        [HttpPost]
        public IActionResult Save(PostMucLuongCoSoRequest request)
        {

            StoreResultModel obj = new StoreResultModel();
            try
            {

                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_LUONGCOSO_SAVE, request);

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

                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_LUONGCOSO_DELETE, new { Id = id });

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
