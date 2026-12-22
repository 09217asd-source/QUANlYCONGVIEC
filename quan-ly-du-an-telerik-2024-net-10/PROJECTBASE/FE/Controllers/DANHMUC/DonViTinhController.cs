using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using Newtonsoft.Json;

namespace FE.Controllers.DANHMUC
{
    public class DonViTinhController : BaseController<DonViTinhController>
    {
        // 07/12/2026 — màn danh mục sửa tại chỗ dùng chung (Views/DanhMuc/_DanhMucDon.cshtml + js/sb-dm-don.js); trước đây Index chưa có view.
        public IActionResult Index()
        {
            ViewBag.DmLoai = "donvitinh"; ViewBag.DmTen = "Đơn vị tính";
            return View("~/Views/DanhMuc/_DanhMucDon.cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());
        }

        // POST /DonViTinh/DanhMucDon/{ds|luu|xoa|phuchoi} → BE api/donvitinh/dm-* (BE kiểm quyền)
        [HttpPost]
        public async Task<IActionResult> DanhMucDon(string id, [FromBody] System.Text.Json.JsonElement thamSo)
        {
            try
            {
                id = (id ?? "").Trim().ToLowerInvariant();
                if (id != "ds" && id != "luu" && id != "xoa" && id != "phuchoi") throw new Exception("Chức năng không hợp lệ.");
                var r = await PostAPIAsync("donvitinh/dm-" + id, thamSo);
                var duLieu = r.Data?.ToString();
                return Content(JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
        public ActionResult GetList_Combobox()
        {
            ResponseData response = this.PostAPI(URL_API.DONVITINH_GETALLFORCOMBOBOX, new GetAllRequest());
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
    }
}
