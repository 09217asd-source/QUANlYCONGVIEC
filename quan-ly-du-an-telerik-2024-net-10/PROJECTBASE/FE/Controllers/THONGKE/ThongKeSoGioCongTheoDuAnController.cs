using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS.THONGKE.THONGKESOGIOCONGTHEODUAN.Dtos;
using MODELS.THONGKE.THONGKESOGIOCONGTHEODUAN.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.THONGKE
{
    public class ThongKeSoGioCongTheoDuAnController : BaseController<ThongKeSoGioCongTheoDuAnController>
    {
        public IActionResult Index()
        {
            ViewBag.DocViewerUrl = GetDocviewerUrl();
            ViewBag.BEFileUrl = GetBEFileUrl();
            var breadcrumbs = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Thống kê số giờ công theo dự án", Url = "#", IsActive = true  }

            };
            //var congViecId = 
            ViewData["Breadcrumbs"] = breadcrumbs;
            return View("~/Views/DuAn/ThongKeSoGioCongTheoDuAn/Index.cshtml");
        }
        public JsonResult TheoDoiHopDong()
        {
            return LayDanhSach<MODELTheoDoiGioCongHopDong>(URL_API.THEODOI_GIOCONG_HOPDONG, new { });
        }

        public JsonResult TheoDoiHopDong_Viec(GetListThongKeSoGioCongTheoDuAnRequest param)
        {
            return LayDanhSach<MODELTheoDoiGioCongHopDong_Viec>(URL_API.THEODOI_GIOCONG_HOPDONG_VIEC, param);
        }

        private JsonResult LayDanhSach<T>(string url, object param)
        {
            try
            {
                ResponseData response = this.PostAPI(url, param);
                if (!response.Status) throw new Exception(response.Message);
                return Json(new { IsSuccess = true, Message = "", Data = JsonConvert.DeserializeObject<List<T>>(response.Data.ToString()) });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = ex.Message, Data = "" });
            }
        }

        public IActionResult ExportExcel(GetListThongKeSoGioCongTheoDuAnRequest param)
        {
            ResponseData response = new ResponseData();
            try
            {
                response = this.PostAPI(URL_API.THONGKESOGIOCONGTHEODUAN, param);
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
    }
}
