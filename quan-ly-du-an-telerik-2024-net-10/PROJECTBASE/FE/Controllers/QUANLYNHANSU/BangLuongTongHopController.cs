using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using Newtonsoft.Json;

namespace FE.Controllers.QUANLYNHANSU
{
    public class BangLuongTongHopController : BaseController<BangLuongTongHopController>
    {
        public IActionResult Index()
        {
            var chanDong = ChanTheoDong("bangluongtonghopcontroller"); if (chanDong != null) return chanDong;   // 12/12/2026: dòng SYS_MENU riêng — admin phân quyền (sysmenu_dich_link_12-12.sql)
            return View("~/Views/QuanLyNhanSu/BangLuong/Index.cshtml", GetPhanQuyen());
        }

        [HttpPost]
        public IActionResult Export(int? nam, int? thang)
        {
            try
            {
                ResponseData response = this.PostAPI(URL_API.BANGLUONGTONGHOP_EXPORT, new { Nam = nam, Thang = thang });
                if (!response.Status)
                {
                    return BadRequest(response.Message);
                }

                var result = JsonConvert.DeserializeObject<ResponseData>(response.Data.ToString());
                var bytes = CommonFunc.ConvertBase64ToFile(result.Data);

                return File(
                    bytes,
                    "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
                    $"BangLuongTongHop_{DateTime.Now:yyyyMMddHHmmss}.xlsx"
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
