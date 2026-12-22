using FE.Constants;
using FE.Models;
using Kendo.Mvc.Extensions;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using MODELS.THONGKE.THONGKESOGIOCONG.Dtos;
using MODELS.THONGKE.THONGKESOGIOCONG.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.THONGKE
{
    public class ThongKeSoGioCongController : BaseController<ThongKeSoGioCongController>
    {
        public IActionResult Index()
        {
            ViewBag.DocViewerUrl = GetDocviewerUrl();
            ViewBag.BEFileUrl = GetBEFileUrl();
            var breadcrumbs = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Thống kê số giờ công", Url = "#", IsActive = true  }

            };
            //var congViecId = 
            ViewData["Breadcrumbs"] = breadcrumbs;

            var user = GetUser();
            ViewBag.DonViId = user.DonViId;
            ViewBag.PhongBanId = user.PhongBanId;

            return View("~/Views/DuAn/ThongKeSoGioCong/Index.cshtml", GetPhanQuyen());
        }
        /// <summary>Số liệu xem trực tiếp, không tạo tệp</summary>
        [HttpPost]
        public IActionResult DuLieu(GetListThongKeSoGioCongRequest param)
        {
            var r = PostAPI(URL_API.THONGKESOGIOCONG_DULIEU, param);
            return Content(JsonConvert.SerializeObject(new { IsSuccess = r.Status, r.Message, r.Data }), "application/json");
        }

        public IActionResult ExportExcel(GetListThongKeSoGioCongRequest param)
        {
            ResponseData response = new ResponseData();
            try
            {
                response = this.PostAPI(URL_API.THONGKESOGIOCONGNHANVIEN, param);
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

        #region Theo doi cham cong
        public IActionResult ThongKeSoGioCong(int? nam, int? thang)
        {
            // Màn hình cũ gọi nhầm lệnh xuất tệp nên không có số liệu; nay dùng chung màn hình chính
            return RedirectToAction("Index", new { nam, thang });
        }
        [HttpPost]
        public IActionResult ThongKeSoGioCong_Read(
      [DataSourceRequest] DataSourceRequest request,
      GetListThongKeSoGioCongRequest param)
        {
            try
            {
                var result = new List<MODELThongKeSoGioCong>();

                param.PageIndex = 1;
                param.RowPerPage = 10000;
                param.TextSearch = string.IsNullOrWhiteSpace(param.TextSearch)
                    ? string.Empty
                    : param.TextSearch.Trim();

                ResponseData response = this.PostAPI(URL_API.THONGKESOGIOCONGNHANVIEN, param);

                if (response == null || response.Data == null)
                {
                    return Json(new DataSourceResult
                    {
                        Errors = "Refresh F5"
                    });
                }

                if (!response.Status)
                    throw new Exception(response.Message);

                var dataResult = JsonConvert.DeserializeObject<GetListPagingResponse>(
                    response.Data.ToString()
                );

                if (dataResult?.Data != null)
                {
                    result = JsonConvert.DeserializeObject<List<MODELThongKeSoGioCong>>(
                        dataResult.Data.ToString()
                    ) ?? new List<MODELThongKeSoGioCong>();
                }

                foreach (var item in result)
                {
                    item.TongSoNgayLamViec = item.TongSoNgayCongTieuChuan ?? 0;

                    item.LechNgaySoVoiMayChamCong =
                        (item.TongSoNgayCongTieuChuan ?? 0) - item.SoNgayChamCong;

                    item.TongNgayHuongLuong =
                        item.TongGioHuongLuong.HasValue
                            ? Math.Round(item.TongGioHuongLuong.Value / 8, 2)
                            : 0;

                    item.TongNgayKhongHuongLuong =
                        item.TongGioKhongHuongLuong.HasValue
                            ? Math.Round(item.TongGioKhongHuongLuong.Value / 8, 2)
                            : 0;
                }

                var dataSourceResult = result.ToDataSourceResult(request);
                dataSourceResult.Total = result.Count;
                dataSourceResult.Data = result;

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
        #endregion
        [HttpGet]
        [Authorize]
        [ResponseCache(NoStore = true, Location = ResponseCacheLocation.None)]
        public IActionResult GetHeaderCaNhan()
        {
            try
            {
                var response = this.PostAPI(
                    URL_API.THONGKESOGIOCONGHEADERCANHAN,
                    new GetAllRequest()
                );

                if (!response.Status)
                    throw new Exception(response.Message);

                if (response.Data == null)
                    throw new Exception("Không có dữ liệu thống kê.");

                var result = JsonConvert
                    .DeserializeObject<MODELHeaderCaNhan>(
                        response.Data.ToString()
                    );

                return Json(new
                {
                    IsSuccess = true,
                    Data = result,
                    Message = string.Empty
                });
            }
            catch (Exception ex)
            {
                return Json(new
                {
                    IsSuccess = false,
                    Data = new MODELHeaderCaNhan(),
                    Message = ex.Message
                });
            }
        }

        #region Cảnh báo chờ tôi duyệt / xác nhận
        [HttpGet]
        [Authorize]
        [ResponseCache(NoStore = true, Location = ResponseCacheLocation.None)]
        public IActionResult GetCanhBaoDuyet()
        {
            try
            {
                var response = this.PostAPI(URL_API.THONGKESOGIOCONGCANHBAODUYET, new GetAllRequest());
                if (!response.Status || response.Data == null)
                    throw new Exception(response.Message);

                var result = JsonConvert.DeserializeObject<MODELCanhBaoDuyet>(response.Data.ToString()) ?? new MODELCanhBaoDuyet();
                foreach (var nhom in result.Nhom)
                    nhom.Url = GetUrlCanhBaoDuyet(nhom.Ma);

                return Json(new { IsSuccess = true, Data = result, Message = string.Empty });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Data = new MODELCanhBaoDuyet(), Message = ex.Message });
            }
        }

        private string? GetUrlCanhBaoDuyet(string ma)
        {
            switch (ma)
            {
                case "NGHIPHEP": return Url.Action("Index", "NghiPhep");
                case "LAMVIECTAINHA": return Url.Action("Index", "LamViecTaiNha");
                case "TAMUNG": return Url.Action("Index", "QuanLyTamUng");
                case "THANHTOANTAMUNG": return Url.Action("Index", "QuanLyThanhToanTamUng");
                case "DENGHITHANHTOAN": return Url.Action("Index", "QuanLyDeNghiThanhToan");
                case "KEHOACHCHIPHI": return Url.Action("Index", "KeHoachChiPhi");
                case "CONGVIECMOI": return Url.Action("Index", "QuanLyCongViec", new { module = "phanViec", workTab = "choduyet" });
                case "CONGVIECHOANTHANH": return Url.Action("Index", "QuanLyCongViec", new { module = "phanViec", workTab = "dangxuly" });
                case "KETQUAFIX": return Url.Action("Index", "QuanLyCongViec", new { module = "phanViec", workTab = "assigned" });
                case "TAISAN": return Url.Action("Index", "TaiSanDangQuanLy");
                default: return null;
            }
        }
        #endregion
    }
}
