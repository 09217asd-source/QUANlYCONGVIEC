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
    public class ThangCongController : BaseController<ThangCongController>
    {
        public IActionResult Index(int? nam, int? thang)
        {
            var breadcrumbs = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/luong/quanlyluong" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Quản lý ngày nghỉ/lễ/tết", Url = "#", IsActive = true  }

            };
            ViewBag.nam = nam;
            ViewBag.thang = thang;
            ViewData["Breadcrumbs"] = breadcrumbs;
            ViewData["Breadcrumbs"] = breadcrumbs;
            return View("~/Views/QuanLyNhanSu/ThangCong/Index.cshtml");
        }


        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, PostThangCongGetListPagingRequest param)
        {
            try
            {
                var result = new List<ThangCongModel>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.Keyword = param.Keyword == null ? string.Empty : param.Keyword.Trim();


                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_NGAYLAMVIEC_GETLIST, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<ThangCongModel>>(dataResult.Data.ToString());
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
        public ActionResult GetChinhSachNgayCongCombobox()
        {
            var response = this.PostAPI(URL_API.THONGTINNHANSU_NGAYLAMVIEC_CHINHSACH, new GetAllRequest());
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
        [HttpPost]
        public ActionResult Generate(PostGenerateThangCongRequest param)
        {
            var response = this.PostAPI(URL_API.THONGTINNHANSU_NGAYLAMVIEC_GENERATETHANGCONG, param);
            var result = JsonConvert.DeserializeObject<StoreResultModel>(response.Data.ToString());
            return Json(result);
        }

        [HttpPost]
        public ActionResult Lock(PostLockThangCongRequest param)
        {
            var response = this.PostAPI(URL_API.THONGTINNHANSU_NGAYLAMVIEC_LOCKTHANGCONG, param);
            var result = JsonConvert.DeserializeObject<StoreResultModel>(response.Data.ToString());
            return Json(result);
        }



        public IActionResult Detail(int nam, int thang, Guid chinhSachNgayCongId)
        {
            ResponseData response = this.PostAPI(
                       URL_API.THONGTINNHANSU_NGAYLAMVIEC_GETDETAIL,
                      new PostThangCongDetailRequest()
                      {
                          Nam = nam,
                          Thang = thang,
                          ChinhSachNgayCongId = chinhSachNgayCongId
                      }
                   );

            var model = new PostPCDocHaiRequest
            {
                IsActived = true,
                IsTinhTheoNgayCong = true,
                SoTien = 0
            };
            var data = JsonConvert.DeserializeObject<List<ThangCongDetailModel>>(
                          response.Data.ToString()
                      );
            return PartialView("~/Views/QuanLyNhanSu/ThangCong/_Detail.cshtml", data ?? new List<ThangCongDetailModel>());
        }

        public IActionResult NgayNghiForm(Guid? id)
        {
            var model = new PostNgayNghiLeRequest
            {
                Id = null,
                Ngay = DateTime.Now,
                LoaiNgay = 1
            };
            if (id.HasValue && id.Value != Guid.Empty)
            {
                ResponseData response = this.PostAPI(
                       URL_API.THONGTINNHANSU_NGAYLAMVIEC_GETNGAYNGHILEBYID,
                      new GetByIdRequest()
                      {
                          Id = id
                      }
                   );
                var data = JsonConvert.DeserializeObject<NgayNghiLeModel>(
                        response.Data.ToString()
                    );
                if (data != null)
                {
                    model.Id = data.Id;
                    model.Ngay = data.Ngay;
                    model.TenNgay = data.TenNgay;
                    model.LoaiNgay = data.LoaiNgay;
                    model.GhiChu = data.GhiChu;
                }
            }


            return PartialView("~/Views/QuanLyNhanSu/ThangCong/_NgayNghiForm.cshtml", model);
        }



        [HttpPost]
        public IActionResult GetListNgayNghiLe([DataSourceRequest] DataSourceRequest request, PostNgayNghiLeGetListPagingRequest param)
        {
            try
            {
                var result = new List<NgayNghiLeModel>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.Keyword = param.Keyword == null ? string.Empty : param.Keyword.Trim();


                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_NGAYLAMVIEC_NGAYNGHILE, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<NgayNghiLeModel>>(dataResult.Data.ToString());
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
        public IActionResult SaveNgayNghiLe(PostNgayNghiLeRequest request)
        {

            StoreResultModel obj = new StoreResultModel();
            try
            {

                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_NGAYLAMVIEC_SAVENGAYNGHILE, request);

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
        public IActionResult DeleteNgayNghiLe(GetByIdRequest request)
        {

            StoreResultModel obj = new StoreResultModel();
            try
            {

                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_NGAYLAMVIEC_DELETENGAYNGHILE, request);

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
