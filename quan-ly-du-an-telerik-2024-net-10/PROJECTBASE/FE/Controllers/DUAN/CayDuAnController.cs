using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS.DUAN.CAYDUAN.Dtos;
using Newtonsoft.Json;

namespace FE.Controllers.DUAN
{
    public class CayDuAnController : BaseController<CayDuAnController>
    {
        public IActionResult Index(Guid? DuAnId)
        {
            try
            {
                var breadcrumbs = new List<MODELS.BREADCRUMB.Breadcrumb>
                {
                    new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
                    new MODELS.BREADCRUMB.Breadcrumb { Name = "Dự án", Url = "#", IsActive = true  },
                    new MODELS.BREADCRUMB.Breadcrumb { Name = "Cây dự án", Url = "#" , IsActive = true }

                };
                ViewData["Breadcrumbs"] = breadcrumbs;

                // Data
                var result = new List<MODELCayDuAn>();
                ResponseData response = this.PostAPI(URL_API.CAYDUAN_GETLISTDUAN, new { });
                if (response.Status)
                {
                    result = JsonConvert.DeserializeObject<List<MODELCayDuAn>>(response.Data.ToString());
                }
                else
                {
                    throw new Exception(response.Message);
                }
                ViewBag.Data = result;
                ViewBag.DuAnId = DuAnId;
                ViewBag.IsPartialView = false;
                return View("~/Views/DuAn/CayDuAn/Index.cshtml", GetPhanQuyen());
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return View("~/Views/Shared/ErrorPartial.cshtml");
            }
        }
        public IActionResult IndexPartialView(Guid? DuAnId)
        {
            try
            {
                // Data
                var result = new List<MODELCayDuAn>();
                ResponseData response = this.PostAPI(URL_API.CAYDUAN_GETLISTDUAN, new { });
                if (response.Status)
                {
                    result = JsonConvert.DeserializeObject<List<MODELCayDuAn>>(response.Data.ToString());
                }
                else
                {
                    throw new Exception(response.Message);
                }

                ViewBag.Data = result;
                ViewBag.DuAnId = DuAnId;
                ViewBag.IsPartialView = true;

                ViewBag.QuyenCongViec = GetPhanQuyen("QuanLyCongViecController");
                ViewBag.QuyenTamUng = GetPhanQuyen("QuanLyTamUngController");
                ViewBag.QuyenThanhToanTamUng = GetPhanQuyen("QuanLyThanhToanTamUngController");
                ViewBag.QuyenDeNghiThanhToan = GetPhanQuyen("QuanLyDeNghiThanhToanController");
                ViewBag.QuyenCayHoSoDuAn = GetPhanQuyen("CayHoSoDuAncontroller");
                ViewBag.QuyenVanBanDi = GetPhanQuyen("QuanLyVanBanDiController");
                ViewBag.QuyenVanBanDen = GetPhanQuyen("QuanLyVanBanDenController");
                ViewBag.QuyenChiPhi = GetPhanQuyen("CayDuAn_ChiPhiController");

                return PartialView("~/Views/DuAn/CayDuAn/IndexPartialView.cshtml", GetPhanQuyen());
            }
            catch (Exception ex)
            {
                ViewBag.ErrorMessage = ex.Message;
                return PartialView("~/Views/Shared/ErrorPartial.cshtml");
            }
        }


    }
}
