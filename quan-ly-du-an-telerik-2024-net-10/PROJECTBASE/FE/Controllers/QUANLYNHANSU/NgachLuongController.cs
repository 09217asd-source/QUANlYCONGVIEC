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
    public class NgachLuongController : BaseController<NgachLuongController>
    {
        public IActionResult Index()
        {
            return View("~/Views/QuanLyNhanSu/NgachLuong/Index.cshtml", GetPhanQuyen());
        }

        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, PostNgachLuongGetListPagingRequest param)
        {
            try
            {
                var result = new List<NgachLuongModel>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.Keyword = param.Keyword == null ? string.Empty : param.Keyword.Trim();


                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_NGACHLUONG_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<NgachLuongModel>>(dataResult.Data.ToString());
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
        public IActionResult PopupEditor(Guid? id = null)
        {

            PostNgachLuongRequest model = new PostNgachLuongRequest();
            try
            {
                if (id.HasValue && id.Value != Guid.Empty)
                {
                    ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_NGACHLUONG_GETBYID, new { Id = id });
                    model = JsonConvert.DeserializeObject<PostNgachLuongRequest>(response.Data.ToString());
                }


            }
            catch
            {

            }

            return PartialView("~/Views/QuanLyNhanSu/NgachLuong/_PopupNgachLuongEditor.cshtml", model);
        }

        [HttpPost]
        public IActionResult Save([FromBody] PostNgachLuongRequest request)
        {

            StoreResultModel obj = new StoreResultModel();
            try
            {

                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_NGACHLUONG_SAVE, request);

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

                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_NGACHLUONG_DELETE, new { Id = id });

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
        [HttpGet]
        public IActionResult GetList_Combobox()
        {
            try
            {
                var response = this.PostAPI(URL_API.THONGTINNHANSU_NGACHLUONG_GETLIST,
                    new PostNgachLuongGetListPagingRequest
                    {
                        PageIndex = 1,
                        RowPerPage = 1000,
                        Keyword = string.Empty
                    });

                if (response == null || !response.Status || response.Data == null)
                    return Json(new List<MODELCombobox>());

                var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());

                var obj = dataResult?.Data == null
                    ? new List<NgachLuongModel>()
                    : JsonConvert.DeserializeObject<List<NgachLuongModel>>(dataResult.Data.ToString()) ?? new List<NgachLuongModel>();

                var list = obj
                    .Where(x => x.IsActived)
                    .Select(x => new MODELCombobox
                    {
                        Text = x.TenNgach,
                        Value = x.Id.ToString()
                    })
                    .ToList();

                return Json(list);
            }
            catch
            {
                return Json(new List<MODELCombobox>());
            }
        }


        [HttpGet]
        public IActionResult GetListCombobox(Guid? chucVuId, string text)
        {
            try
            {
                var response = this.PostAPI(URL_API.THONGTINNHANSU_NGACHLUONG_COMBOBOX,
                    new PostBacLuongRequest
                    {
                        ChucVuId = chucVuId,
                        Keyword = text
                    });

                var dataResult = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());

                return Json(dataResult);
            }
            catch
            {
                return Json(new List<MODELCombobox>());
            }
        }

    }
}
