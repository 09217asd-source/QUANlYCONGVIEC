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
    public class KhoanNgayNghiTangThemController : BaseController<KhoanNgayNghiTangThemController>
    {
        public IActionResult Index(int? nam, int? thang)
        {
            var breadcrumbs = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/luong/quanlyluong" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Quản lý chi phí nghỉ lễ/tết ", Url = "#", IsActive = true  }

            };
            ViewBag.nam = nam;
            ViewBag.thang = thang;
            ViewData["Breadcrumbs"] = breadcrumbs;
            ViewData["Breadcrumbs"] = breadcrumbs;
            return View("~/Views/QuanLyNhanSu/KhoanNgayNghiTangThem/Index.cshtml");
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
            return PartialView("~/Views/QuanLyNhanSu/KhoanNgayNghiTangThem/_Popup.cshtml", model);
        }
        // 10/12/2026: nút Xoá trên Index gọi /KhoanNgayNghiTangThem/Delete nhưng chưa có action (404) — nối route BE sẵn có
        // luongkhoan-tangthem-delete (sp_HR_KhoanNgayNghiTangThem_Delete xoá mềm IsDeleted = 1, phục hồi được). Trả Error/Message đúng dạng JS đang đọc.
        [HttpPost]
        public IActionResult Delete(Guid id)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_LUONGKHOAN_TANGTHEM_DELETE, new GetByIdRequest { Id = id });
                if (response != null && response.Status && response.Data != null)
                {
                    var kq = JsonConvert.DeserializeObject<StoreResultModel>(response.Data.ToString());
                    if (kq != null && kq.Success) return Json(new { Error = false, kq.Message });
                    return Json(new { Error = true, Message = kq?.Message ?? "Không xoá được điều chỉnh." });
                }
                return Json(new { Error = true, Message = response?.Message ?? "Không xoá được điều chỉnh." });
            }
            catch (Exception ex)
            {
                return Json(new { Error = true, Message = ex.Message });
            }
        }

        [HttpPost]
        public IActionResult Save(PostKhoanNgayNghiTangThemRequest request)
        {

            StoreResultModel obj = new StoreResultModel();
            try
            {

                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_LUONGKHOAN_TANGTHEM_SAVE, request);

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






        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, PostKhoanNgayNghiTangThemGetListRequest param)
        {
            try
            {
                var result = new List<KhoanNgayNghiTangThemModel>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.Keyword = param.Keyword == null ? string.Empty : param.Keyword.Trim();


                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_LUONGKHOAN_GETLIST_TANGTHEM, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<KhoanNgayNghiTangThemModel>>(dataResult.Data.ToString());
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
