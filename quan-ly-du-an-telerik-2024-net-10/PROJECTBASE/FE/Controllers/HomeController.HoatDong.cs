using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers
{
    // 01/12/2026 — Hoạt động & ghi chú dùng chung (Odoo Activities + Chatter). Màn /Home/HoatDong («Hoạt động của tôi»)
    // + cầu nối JSON /Home/HdApi/{id} → BE api/hoatdong/{id}. Mọi người dùng đăng nhập đều dùng được; quyền sửa/xoá kiểm ở BE (người tạo / được giao / admin, ceo).
    // JS dùng chung: wwwroot/js/sb-hoatdong.js (window.SBHD).
    public partial class HomeController
    {
        private static readonly HashSet<string> _hdApi = new(StringComparer.OrdinalIgnoreCase) { "danh-sach", "cua-toi", "luu", "xong", "huy", "xoa", "nguoi-dung" };

        public IActionResult HoatDong() => View("~/Views/Home/HoatDong.cshtml");

        [HttpPost]
        public async Task<IActionResult> HdApi(string id)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(id) || !_hdApi.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                var r = await PostAPIAsync("hoatdong/" + id.ToLowerInvariant(), thamSo);
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message,
                    Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
