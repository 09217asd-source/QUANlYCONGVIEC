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
    public class NhanSuNgayLamViecController : BaseController<NhanSuNgayLamViecController>
    {
        public IActionResult Index(int? nam, int? thang)
        {
            ViewBag.DocViewerUrl = GetDocviewerUrl();
            ViewBag.BEFileUrl = GetBEFileUrl();
            var breadcrumbs = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/luong/quanlyluong" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Theo dõi ngày công nhân viên", Url = "#", IsActive = true  }

            };

            ViewData["Breadcrumbs"] = breadcrumbs;
            ViewBag.nam = nam;
            ViewBag.thang = thang;
            return View("~/Views/QuanLyNhanSu/NhanSuNgayLamViec/Index.cshtml", GetPhanQuyen());
        }


        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, PostNhanSuNgayLamViecGetListRequest param)
        {
            try
            {
                var result = new List<NhanSuNgayLamViecThangModel>();
                param.PageIndex = request.Page - 1;
                param.RowPerPage = request.PageSize;
                param.Keyword = param.Keyword == null ? string.Empty : param.Keyword.Trim();


                ResponseData response = this.PostAPI(URL_API.THONGTINNHANSU_NGAYLAMVIEC_GETLISTNHANSUNGAYLAMVIEC, param);
                DataSourceResult dataSourceResult = result.ToDataSourceResult(request);
                if (response.Status)
                {
                    var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(response.Data.ToString());
                    result = JsonConvert.DeserializeObject<List<NhanSuNgayLamViecThangModel>>(dataResult.Data.ToString());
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
        public ActionResult Generate(PostGenerateNhanSuNgayLamViecRequest param)
        {
            var response = this.PostAPI(URL_API.THONGTINNHANSU_NGAYLAMVIEC_NHANSU, param);
            var result = JsonConvert.DeserializeObject<StoreResultModel>(response.Data.ToString());
            return Json(result);
        }

        public IActionResult Form(Guid id)
        {
            ResponseData response = this.PostAPI(
                       URL_API.THONGTINNHANSU_NGAYLAMVIEC_NHANSUBYID,
                      new GetByIdRequest()
                      {
                          Id = id
                      }
                   );


            var data = JsonConvert.DeserializeObject<NhanSuNgayLamViecThangModel>(response.Data.ToString());
            return PartialView("~/Views/QuanLyNhanSu/NhanSuNgayLamViec/_Form.cshtml", data ?? new NhanSuNgayLamViecThangModel());
        }

        [HttpPost]
        public ActionResult Update(PostUpdateNhanSuNgayLamViecRequest param)
        {
            var response = this.PostAPI(URL_API.THONGTINNHANSU_NGAYLAMVIEC_NHANSUUPDATE, param);
            var result = JsonConvert.DeserializeObject<StoreResultModel>(response.Data.ToString());
            return Json(result);
        }

        [HttpPost]
        public ActionResult ChotCong(GetByIdRequest param)
        {
            var response = this.PostAPI(URL_API.THONGTINNHANSU_NGAYLAMVIEC_NHANSUCHOT, param);
            var result = JsonConvert.DeserializeObject<StoreResultModel>(response.Data.ToString());
            return Json(result);
        }

        public IActionResult MoKhoaForm(Guid id)
        {

            var model = new PostMoKhoaNhanSuNgayLamViecRequest
            {
                Id = id
            };
            return PartialView("~/Views/QuanLyNhanSu/NhanSuNgayLamViec/_MoKhoaForm.cshtml", model);
        }

        public ActionResult MoKhoa(PostMoKhoaNhanSuNgayLamViecRequest param)
        {
            var response = this.PostAPI(URL_API.THONGTINNHANSU_NGAYLAMVIEC_NHANSUMOKHOA, param);
            var result = JsonConvert.DeserializeObject<StoreResultModel>(response.Data.ToString());
            return Json(result);
        }



    }
}
