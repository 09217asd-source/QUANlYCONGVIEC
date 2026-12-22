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
    public class BacLuongController : BaseController<BacLuongController>
    {
        public IActionResult Index()
        {
            return View("~/Views/QuanLyNhanSu/BacLuong/Index.cshtml", GetPhanQuyen());
        }
        [HttpGet]
        public IActionResult GetList_ComboboxByNgachAndChucVu(Guid? chucVuId, Guid? ngachLuongId, string text)
        {
            try
            {
                var response = this.PostAPI(URL_API.THONGTINNHANSU_NGACHLUONG_NGACHCHUCVU,
                    new PostBacLuongRequest
                    {
                        ChucVuId = chucVuId,
                        Keyword = text,
                        NgachLuongId = ngachLuongId,

                    });

                var dataResult = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());

                return Json(dataResult);
            }
            catch
            {
                return Json(new List<MODELCombobox>());
            }
        }
        [HttpGet]
        public IActionResult GetById(Guid id)
        {
            BacLuongDetailModel obj = new BacLuongDetailModel();
            try
            {

                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_BACLUONG_GETBYID, new GetByIdRequest { Id = id });

                if (response.Status)
                {
                    obj = JsonConvert.DeserializeObject<BacLuongDetailModel>(response.Data.ToString());
                }

            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;

            }
            return Json(new
            {
                success = true,
                data = obj
            });


        }
        public IActionResult GetListPaging([DataSourceRequest] DataSourceRequest request, PostBacLuongGetListPagingRequest param)
        {
            try
            {
                var result = new List<BacLuongModel>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.Keyword = param.Keyword == null ? string.Empty : param.Keyword.Trim();


                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_BACLUONG_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<BacLuongModel>>(dataResult.Data.ToString());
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

            PostBacLuongRequest model = new PostBacLuongRequest();
            try
            {
                if (id.HasValue && id.Value != Guid.Empty)
                {
                    ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_BACLUONG_GETBYID, new { Id = id });
                    model = JsonConvert.DeserializeObject<PostBacLuongRequest>(response.Data.ToString());
                }
                else
                {

                    model = new PostBacLuongRequest
                    {
                        SoThangXetNang = 36,
                        LoaiLuong = 2,
                        IsActived = true
                    };
                }

            }
            catch
            {

            }

            return PartialView("~/Views/QuanLyNhanSu/BacLuong/_PopupBacLuongEditor.cshtml", model);
        }

        [HttpPost]
        public IActionResult Save([FromBody] PostBacLuongRequest request)
        {

            StoreResultModel obj = new StoreResultModel();
            try
            {

                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_BACLUONG_SAVE, request);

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

                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_BACLUONG_DELETE, new { Id = id });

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
        public IActionResult GetDefaultBacLuongByChucVu(Guid chucVuId)
        {
            ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_BACLUONG_GETBYCHUCVU, new { Id = chucVuId });


            var result = JsonConvert.DeserializeObject<BacLuongDefaultModel>(response.Data.ToString());

            return Json(new
            {
                success = !response.Status,
                message = response.Message,
                data = result
            });
        }

    }
}
