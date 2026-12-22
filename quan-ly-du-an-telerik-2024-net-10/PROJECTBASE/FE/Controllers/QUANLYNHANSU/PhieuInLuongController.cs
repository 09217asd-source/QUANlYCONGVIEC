using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS.BASE;
using MODELS.COMMON;
using MODELS.QUANLYNHANSU.PHIEUINLUONG.Dtos;
using MODELS.QUANLYNHANSU.PHIEUINLUONG.Requests;
using Newtonsoft.Json;

namespace FE.Controllers.QUANLYNHANSU
{
    public class PhieuInLuongController : BaseController<PhieuInLuongController>
    {
        public IActionResult Index()
        {
            return View("~/Views/QuanLyNhanSu/PhieuInLuong/Index.cshtml", GetPhanQuyen());
        }

        [HttpPost]
        public ActionResult GetData(GetPhieuInLuongRequest request)
        {
            try
            {
                if (request == null || request.NhanSuId == Guid.Empty)
                {
                    return Json(new { IsSuccess = false, Message = "Chưa chọn nhân sự." });
                }

                if (request.ThangNam == default)
                {
                    request.ThangNam = DateTime.Now;
                }

                var response = this.PostAPI(URL_API.PHIEUINLUONG_GETPHIEUINLUONG, request);
                if (response != null && response.Status && response.Data != null)
                {
                    var data = JsonConvert.DeserializeObject<ModelPhieuInLuong>(response.Data.ToString());
                    return Json(new { IsSuccess = true, Data = data });
                }

                return Json(new { IsSuccess = false, Message = response?.Message ?? "Không tìm thấy dữ liệu phiếu lương." });
            }
            catch (Exception ex)
            {
                return Json(new { IsSuccess = false, Message = ex.Message });
            }
        }

        [HttpPost]
        public IActionResult Export(GetPhieuInLuongRequest request)
        {
            try
            {
                if (request == null || request.NhanSuId == Guid.Empty)
                {
                    return BadRequest("Chưa chọn nhân sự.");
                }

                if (request.ThangNam == default)
                {
                    request.ThangNam = DateTime.Now;
                }

                ResponseData response = this.PostAPI(URL_API.PHIEUINLUONG_EXPORT, request);
                if (!response.Status)
                {
                    return BadRequest(response.Message);
                }

                var result = JsonConvert.DeserializeObject<ResponseData>(response.Data.ToString());
                var bytes = CommonFunc.ConvertBase64ToFile(result.Data);

                return File(
                    bytes,
                    "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
                    $"PhieuInLuong_{request.ThangNam:MMyyyy}.xlsx"
                );
            }
            catch (Exception ex)
            {
                return StatusCode(
                    StatusCodes.Status500InternalServerError,
                    CustomException.ConvertExceptionToMessage(ex, "Lỗi hệ thống")
                );
            }
        }
    }
}
