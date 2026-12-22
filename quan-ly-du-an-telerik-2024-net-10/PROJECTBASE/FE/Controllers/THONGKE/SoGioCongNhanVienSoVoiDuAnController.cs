using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS.THONGKE.THONGKESOGIOCONGTHEODUAN.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.THONGKE
{
    public class SoGioCongNhanVienSoVoiDuAnController : BaseController<SoGioCongNhanVienSoVoiDuAnController>
    {
        public IActionResult Index()
        {
            ViewBag.DocViewerUrl = GetDocviewerUrl();
            ViewBag.BEFileUrl = GetBEFileUrl();
            var user = GetUser();
            ViewBag.DonViId = user.DonViId;
            ViewBag.PhongBanId = user.PhongBanId;
            // Màn hình này dùng chung quyền với các thống kê giờ công
            ViewBag.DuocXem = new[] { "sogiocongnhanviensovoiduancontroller", "thongkesogiocongcontroller", "thongkesogiocongtheoduancontroller" }.Select(GetPhanQuyen).Any(x => x.IsXem || x.IsThongKe);
            return View("~/Views/ThongKe/SoGioCongNhanVienSoVoiDuAn/Index.cshtml");
        }

        /// <summary>Số liệu xem trực tiếp, không tạo tệp</summary>
        [HttpPost]
        public IActionResult DuLieu(POSTSoGioCongNhanVienSoVoiDuAnRequest param)
        {
            var r = PostAPI(URL_API.SOGIOCONGNHANVIENSOVOIDUAN_DULIEU, param);
            return Content(JsonConvert.SerializeObject(new { IsSuccess = r.Status, r.Message, r.Data }), "application/json");
        }

        public IActionResult ExportExcel(POSTSoGioCongNhanVienSoVoiDuAnRequest param)
        {
            ResponseData response = new ResponseData();
            try
            {
                response = this.PostAPI(URL_API.THONGKE_SOGIOCONGNHANVIENTHEODUAN_EXPORT, param);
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
