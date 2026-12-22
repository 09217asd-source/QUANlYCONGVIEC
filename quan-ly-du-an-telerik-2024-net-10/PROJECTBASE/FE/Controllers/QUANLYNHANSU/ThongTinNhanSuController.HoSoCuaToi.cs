using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers.QUANLYNHANSU
{
    // 07/12/2026 — «Hồ sơ của tôi»: chính cá nhân cập nhật hồ sơ nhân sự của mình (không cần quyền màn Thông tin nhân sự).
    // GET /ThongTinNhanSu/HoSoCuaToi (trang; ?sbembed=1 trong khung) · GET /ThongTinNhanSu/HoSoCuaToiPopup (nội dung popup showModal)
    // POST /ThongTinNhanSu/HscnApi/{doc|luu|lichsu|phuchoi|huy} → BE api/thongtinnhansu/hscn-* (BE lấy tài khoản từ token,
    // KHÔNG gửi Id hồ sơ). JS: wwwroot/js/sb-hoso-cuatoi.js (SBHoSoCuaToi). SQL: DOCUMENTS/NhanSu/HoSoCuaToi/hoso_cuatoi_tucapnhat_07-12.sql
    public partial class ThongTinNhanSuController
    {
        private static readonly HashSet<string> _hscn = new(StringComparer.OrdinalIgnoreCase) { "doc", "luu", "lichsu", "phuchoi", "huy", "luong" };

        [HttpGet]
        public IActionResult HoSoCuaToi() => View("~/Views/QuanLyNhanSu/ThongTinNhanSu/HoSoCuaToi.cshtml");

        [HttpGet]
        public IActionResult HoSoCuaToiPopup() => PartialView("~/Views/QuanLyNhanSu/ThongTinNhanSu/_HoSoCuaToi.cshtml");

        [HttpPost]
        public async Task<IActionResult> HscnApi(string id)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(id) || !_hscn.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                var r = await PostAPIAsync("thongtinnhansu/hscn-" + id.ToLowerInvariant(), thamSo);
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
