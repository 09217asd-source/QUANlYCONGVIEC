using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using System;
using System.IO;
using System.Linq;
using System.Threading.Tasks;

namespace FE.Controllers.QuanLyHeThong
{
    // 06/12/2026 — TÍCH HỢP ZALO OA (DOCUMENTS/HeThong/TichHop_Zalo_06-12.md)
    //  - POST /CauHinhHeThong/ZaloApi/{cauhinh-doc|cauhinh-luu|cauhinh-kiemtra|cauhinh-lammoi|hopthu|lienket} → BE api/cauhinhhethong/zalo-*
    //    cauhinh-*: quyền trang Cấu hình hệ thống (BE kiểm thêm «chỉ ceo»); hopthu: CEO + người xử lý (BE kiểm); lienket: mọi tài khoản.
    //  - POST /CauHinhHeThong/ZaloWebhook: địa chỉ CÔNG KHAI (HTTPS) khai báo trên Zalo for Developers › Webhook khi BE không ra Internet;
    //    chuyển nguyên văn thân + header X-ZEvent-Signature cho BE (BE kiểm chữ ký), luôn trả 200 nhanh.
    public partial class CauHinhHeThongController
    {
        private static readonly string[] _zaloLenh = { "cauhinh-doc", "cauhinh-luu", "cauhinh-kiemtra", "cauhinh-lammoi", "hopthu", "lienket" };

        [HttpPost]
        [RequestSizeLimit(8 * 1024 * 1024)]
        public async Task<IActionResult> ZaloApi(string id)
        {
            try
            {
                if (string.IsNullOrEmpty(id) || !_zaloLenh.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                if (id.StartsWith("cauhinh-"))
                {
                    var q = GetPhanQuyen(); var xem = id == "cauhinh-doc" || id == "cauhinh-kiemtra";
                    if (xem ? !(q?.IsXem ?? false) : !(q?.IsCapNhat ?? false)) throw new Exception(xem ? "Bạn chưa có quyền xem cấu hình." : "Bạn chưa có quyền cập nhật cấu hình.");
                }
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                var r = await PostAPIAsync("cauhinhhethong/zalo-" + id, thamSo);
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }

        [AllowAnonymous]
        [HttpPost]
        [RequestSizeLimit(1024 * 1024)]
        public async Task<IActionResult> ZaloWebhook()
        {
            try
            {
                string body; using (var sr = new StreamReader(Request.Body, System.Text.Encoding.UTF8)) body = await sr.ReadToEndAsync();
                using var client = FE.Helpers.Common.TaoClient();
                client.Timeout = TimeSpan.FromSeconds(8);
                client.BaseAddress = new Uri(FE.Helpers.Common.CauHinh("BEUrl"));
                using var rq = new System.Net.Http.HttpRequestMessage(System.Net.Http.HttpMethod.Post, "cauhinhhethong/zalo-webhook") { Content = new System.Net.Http.StringContent(body, System.Text.Encoding.UTF8, "application/json") };
                var ky = Request.Headers["X-ZEvent-Signature"].ToString();
                if (ky != "") rq.Headers.TryAddWithoutValidation("X-ZEvent-Signature", ky);
                using var rs = await client.SendAsync(rq);
                if (!rs.IsSuccessStatusCode) return StatusCode(502);   // BE lỗi → Zalo gửi lại sau
            }
            catch { return StatusCode(503); /* BE tạm không nối được: Zalo gửi lại sau */ }
            return Json(new { error = 0 });
        }

        [AllowAnonymous]
        [HttpGet]
        [ActionName("ZaloWebhook")]
        public IActionResult ZaloWebhookKiem() => Json(new { error = 0, message = "SmartBee Zalo webhook" });
    }
}
