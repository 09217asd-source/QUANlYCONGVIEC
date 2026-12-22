using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS.THONGKE.THONGKESOGIOCONG.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.THONGKE
{
    public class BaoCaoNhanSuCongViecController : BaseController<BaoCaoNhanSuCongViecController>
    {
        public IActionResult Index()
        {
            ViewBag.DocViewerUrl = GetDocviewerUrl();
            ViewBag.BEFileUrl = GetBEFileUrl();
            var breadcrumbs = new List<MODELS.BREADCRUMB.Breadcrumb>
            {
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Trang chủ", Url = "/" },
                new MODELS.BREADCRUMB.Breadcrumb { Name = "Báo cáo công việc của nhân viên", Url = "#", IsActive = true  }

            };
            //var congViecId = 
            ViewData["Breadcrumbs"] = breadcrumbs;

            var user = GetUser();
            ViewBag.DonViId = user.DonViId;
            ViewBag.PhongBanId = user.PhongBanId;

            return View("~/Views/ThongKe/BaoCaoNhanSuCongViec/Index.cshtml", GetPhanQuyen());
        }
        public IActionResult ExportExcel(GetListThongKeSoGioCongRequest param)
        {
            ResponseData response = new ResponseData();
            try
            {
                response = this.PostAPI(URL_API.BAOCAO_NHANSU_CONGVIEC_EXPORT, param);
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
