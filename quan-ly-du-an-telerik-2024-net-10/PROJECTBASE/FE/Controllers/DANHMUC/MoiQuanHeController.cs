using FE.Constants;
using FE.Models;
using Microsoft.AspNetCore.Mvc;
using MODELS;
using MODELS.BASE;
using Newtonsoft.Json;
using System.Collections.Generic;

namespace FE.Controllers.DANHMUC
{
    public class MoiQuanHeController : BaseController<MoiQuanHeController>
    {
        // 07/12/2026 — màn danh mục sửa tại chỗ dùng chung (Views/DanhMuc/_DanhMucDon.cshtml + js/sb-dm-don.js); trước đây chưa có màn.
        public IActionResult Index()
        {
            ViewBag.DmLoai = "moiquanhe"; ViewBag.DmTen = "Mối quan hệ gia đình";
            return View("~/Views/DanhMuc/_DanhMucDon.cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());
        }

        // POST /moiquanhe/DanhMucDon/{ds|luu|xoa|phuchoi} → BE api/moiquanhe/dm-* (BE kiểm quyền)
        [HttpPost]
        public async Task<IActionResult> DanhMucDon(string id, [FromBody] System.Text.Json.JsonElement thamSo)
        {
            try
            {
                id = (id ?? "").Trim().ToLowerInvariant();
                if (id != "ds" && id != "luu" && id != "xoa" && id != "phuchoi") throw new Exception("Chức năng không hợp lệ.");
                var r = await PostAPIAsync("moiquanhe/dm-" + id, thamSo);
                var duLieu = r.Data?.ToString();
                return Content(JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
        public ActionResult GetList_Combobox()
        {
            ResponseData response = PostAPI(URL_API.DM_MOIQUANHE_GETALLCOMBOBOX, new GetAllRequest());
            var result = JsonConvert.DeserializeObject<List<MODELCombobox>>(response.Data.ToString());
            return Json(result);
        }
    }
}
