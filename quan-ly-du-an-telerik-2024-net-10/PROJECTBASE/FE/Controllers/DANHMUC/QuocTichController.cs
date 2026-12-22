using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using Newtonsoft.Json;

namespace FE.Controllers.DANHMUC
{
    public class QuocTichController : BaseController<QuocTichController>
    {
        // 07/12/2026 — màn danh mục sửa tại chỗ dùng chung (Views/DanhMuc/_DanhMucDon.cshtml + js/sb-dm-don.js); trước đây Index chưa có view.
        public IActionResult Index()
        {
            ViewBag.DmLoai = "quoctich"; ViewBag.DmTen = "Quốc tịch";
            return View("~/Views/DanhMuc/_DanhMucDon.cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());
        }

        // POST /QuocTich/DanhMucDon/{ds|luu|xoa|phuchoi} → BE api/quoctich/dm-* (BE kiểm quyền)
        [HttpPost]
        public async Task<IActionResult> DanhMucDon(string id, [FromBody] System.Text.Json.JsonElement thamSo)
        {
            try
            {
                id = (id ?? "").Trim().ToLowerInvariant();
                if (id != "ds" && id != "luu" && id != "xoa" && id != "phuchoi") throw new Exception("Chức năng không hợp lệ.");
                var r = await PostAPIAsync("quoctich/dm-" + id, thamSo);
                var duLieu = r.Data?.ToString();
                return Content(JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
        public ActionResult GetList_Combobox()
        {
            ResponseData response = this.PostAPI(URL_API.QUOCTICH_GETALLFORCOMBOBOX, new GetAllRequest());
            var s = response?.Data?.ToString();
            try { return Json(string.IsNullOrWhiteSpace(s) ? new List<MODELCombobox>() : (JsonConvert.DeserializeObject<List<MODELCombobox>>(s) ?? new List<MODELCombobox>())); }
            catch { return Json(new List<MODELCombobox>()); }
        }
    }
}
