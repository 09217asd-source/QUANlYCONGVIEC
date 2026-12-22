using FE.Constants;
using FE.Models;
using Kendo.Mvc.UI;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.QUANLYNHANSU.PAYROLL.Dtos;
using Newtonsoft.Json;

namespace FE.Controllers.QUANLYNHANSU
{
    // Quan ly NGUOI KY bieu mau theo thoi diem (point-in-time): Nguoi lap bieu / Ke toan / Thu truong.
    // Du lieu qua BE (demo.py mock) -> SP sp_HR_NguoiKy_* tren DB.
    public class NguoiKyController : BaseController<NguoiKyController>
    {
        public IActionResult Index()
        {
            var chanDong = ChanTheoDong("nguoikycontroller"); if (chanDong != null) return chanDong;   // 12/12/2026: dòng SYS_MENU riêng — admin phân quyền (sysmenu_dich_link_12-12.sql)
            var quyen = GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen();
            quyen.IsXem = true;
            return View("~/Views/QuanLyNhanSu/NguoiKy/Index.cshtml", quyen);
        }

        [HttpPost]
        public IActionResult GetList([DataSourceRequest] DataSourceRequest request, NguoiKyModel param)
        {
            try
            {
                ResponseData resp = this.PostAPI(URL_API.NGUOIKY_GETLIST, param);
                var list = (resp != null && resp.Status && resp.Data != null)
                    ? JsonConvert.DeserializeObject<List<NguoiKyModel>>(resp.Data.ToString())
                    : new List<NguoiKyModel>();
                return Json(new DataSourceResult { Data = list, Total = list.Count });
            }
            catch (Exception ex)
            {
                return Json(new DataSourceResult { Data = new List<NguoiKyModel>(), Total = 0, Errors = ex.Message });
            }
        }

        [HttpPost]
        public IActionResult Save([FromBody] NguoiKyModel param)
        {
            var resp = this.PostAPI(URL_API.NGUOIKY_SAVE, param);
            return Json(new { success = resp != null && resp.Status });
        }

        [HttpPost]
        public IActionResult Delete(Guid id)
        {
            var resp = this.PostAPI(URL_API.NGUOIKY_DELETE, new { Id = id });
            return Json(new { success = resp != null && resp.Status });
        }

        [HttpGet]
        public IActionResult GetHieuLuc(string ngay)
        {
            var resp = this.PostAPI(URL_API.NGUOIKY_GETHIEULUC, new { Ngay = ngay });
            var list = (resp != null && resp.Status && resp.Data != null)
                ? JsonConvert.DeserializeObject<List<NguoiKyModel>>(resp.Data.ToString())
                : new List<NguoiKyModel>();
            return Json(new { success = true, data = list });
        }
    
        [HttpGet]
        public IActionResult GetNhanSu()
        {
            var resp = this.PostAPI(URL_API.NGUOIKY_GETNHANSU, new { });
            var list = (resp != null && resp.Status && resp.Data != null)
                ? JsonConvert.DeserializeObject<List<Dictionary<string, object>>>(resp.Data.ToString())
                : new List<Dictionary<string, object>>();
            return Json(new { data = list });
        }
}
}
