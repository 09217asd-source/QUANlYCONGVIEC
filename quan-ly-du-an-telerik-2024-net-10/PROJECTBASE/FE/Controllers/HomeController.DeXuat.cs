using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers
{
    // 01/12/2026 — Đề xuất & phê duyệt nhiều cấp dùng chung (1Office «Đề xuất», Base Request, AMIS, Odoo Approvals).
    // Màn /Home/DeXuat + cầu nối /Home/DxApi/{id} → BE api/dexuat/{id}. Mọi người dùng đăng nhập; quyền duyệt kiểm ở BE (đúng người đúng bước).
    public partial class HomeController
    {
        private static readonly HashSet<string> _dxApi = new(StringComparer.OrdinalIgnoreCase) { "danh-sach", "dem", "chi-tiet", "luu", "duyet", "rut-lai", "xoa" };
        public IActionResult DeXuat() => View("~/Views/Home/DeXuat.cshtml");

        // Biên bản cuộc họp (01/12/2026): /Home/CuocHop + /Home/ChApi/{id} → BE api/cuochop/{id}
        private static readonly HashSet<string> _chApi = new(StringComparer.OrdinalIgnoreCase) { "danh-sach", "chi-tiet", "luu", "xoa", "viec-luu", "viec-xoa", "tao-cong-viec", "dat-phong" };
        public IActionResult CuocHop() => View("~/Views/Home/CuocHop.cshtml");
        [HttpPost]
        public async Task<IActionResult> ChApi(string id)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(id) || !_chApi.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                var r = await PostAPIAsync("cuochop/" + id.ToLowerInvariant(), thamSo);
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message,
                    Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }

        // Kho tài liệu chung (01/12/2026): /Home/TaiLieu + /Home/TlApi/{id} → BE api/kho-tailieu/{id}
        private static readonly HashSet<string> _tlApi = new(StringComparer.OrdinalIgnoreCase) { "cay", "tep", "thu-muc-luu", "thu-muc-xoa", "tai-len", "tai-ve", "phien-ban", "tep-xoa" };
        public IActionResult TaiLieu() => View("~/Views/Home/TaiLieu.cshtml");
        [HttpPost]
        [RequestSizeLimit(60_000_000)]
        public async Task<IActionResult> TlApi(string id)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(id) || !_tlApi.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                var r = await PostAPIAsync("kho-tailieu/" + id.ToLowerInvariant(), thamSo);
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message,
                    Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }

        // Đặt phòng họp / thiết bị dùng chung (01/12/2026): /Home/PhongHop + /Home/PhApi/{id} → BE api/phonghop/{id}
        private static readonly HashSet<string> _phApi = new(StringComparer.OrdinalIgnoreCase) { "phong", "phong-luu", "lich", "dat", "huy" };
        public IActionResult PhongHop() => View("~/Views/Home/PhongHop.cshtml");
        [HttpPost]
        public async Task<IActionResult> PhApi(string id)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(id) || !_phApi.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                var r = await PostAPIAsync("phonghop/" + id.ToLowerInvariant(), thamSo);
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message,
                    Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }

        [HttpPost]
        public async Task<IActionResult> DxApi(string id)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(id) || !_dxApi.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                var r = await PostAPIAsync("dexuat/" + id.ToLowerInvariant(), thamSo);
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message,
                    Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
