using FE.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers.DUAN
{
    /// <summary>
    /// 07/12/2026 — ĐỐI TÁC THAM GIA DỰ ÁN (góp vốn / đối tác / liên quan bên ngoài — người KHÔNG tài khoản, hồ sơ ThongTinNhanSu có CCCD + SĐT).
    /// Không thêm controller / quyền:
    ///  - POST /QuanLyDuAn/DoiTacApi/{ds|tim|gan|huy|caplai|han|log|tongquan|huy-nhieu|han-nhieu|khoa|mokhoa|theodoi}: quản lý trong Phân công dự án / Xem dự án (wwwroot/js/sb-duan-doitac.js) — cần đăng nhập,
    ///    BE + SQL xét quyền dùng chung (ceo / chủ trì / Cập nhật Quản lý dự án hoặc Phân công dự án).
    ///  - GET /QuanLyDuAn/DoiTac?t={token}: trang CÔNG KHAI khi quét QR CÁ NHÂN (một người một mã cho mọi dự án được gán) → xác minh SĐT + 4 số cuối CCCD → xem tổng hợp chỉ đọc.
    ///    POST /QuanLyDuAn/DoiTacCong/{mo|xacminh|ds|xem|ngay|bangcong|thoat}: chỉ chuyển token / phiên + IP; BE + SQL kiểm chặt, tự khoá phạm vi đúng dự án của mã.
    ///    07/12: người đã đăng nhập + có quyền liên quan với dự án của mã (ceo / chủ trì / Xem QLDA · Phân công dự án) → xem thẳng, không hỏi SĐT / CCCD.
    /// </summary>
    public partial class QuanLyDuAnController
    {
        private static readonly HashSet<string> _doiTacLenh = new(StringComparer.OrdinalIgnoreCase) { "ds", "tim", "gan", "huy", "caplai", "han", "log", "tongquan", "huy-nhieu", "han-nhieu", "khoa", "mokhoa", "theodoi" };
        private static readonly HashSet<string> _doiTacCong = new(StringComparer.OrdinalIgnoreCase) { "mo", "xacminh", "ds", "xem", "ngay", "bangcong", "thoat" };

        private async Task<System.Text.Json.Nodes.JsonObject> DoiTacDocBody()
        {
            string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
            var d = (string.IsNullOrWhiteSpace(body) ? null : System.Text.Json.Nodes.JsonNode.Parse(body) as System.Text.Json.Nodes.JsonObject) ?? new System.Text.Json.Nodes.JsonObject();
            var ip = HttpContext.Connection.RemoteIpAddress?.ToString() ?? "";
            var xff = Request.Headers["X-Forwarded-For"].ToString();
            if (!string.IsNullOrWhiteSpace(xff)) ip = xff.Split(',')[0].Trim();
            var tb = Request.Headers.UserAgent.ToString();
            d["_ip"] = ip.Length > 64 ? ip[..64] : ip; d["_tb"] = tb.Length > 400 ? tb[..400] : tb;
            return d;
        }

        private IActionResult DoiTacTra(ResponseData r)
        {
            var duLieu = r.Data?.ToString();
            Response.Headers["Cache-Control"] = "no-store";
            return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json");
        }

        [HttpPost]
        public async Task<IActionResult> DoiTacApi(string id)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(id) || !_doiTacLenh.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                return DoiTacTra(await PostAPIAsync("chiphiduan/doitac-" + id.ToLowerInvariant(), await DoiTacDocBody()));
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }

        [AllowAnonymous]
        [HttpGet]
        public IActionResult DoiTac(string t)
        {
            Response.Headers["Referrer-Policy"] = "no-referrer";
            Response.Headers["Cache-Control"] = "no-store";
            Response.Headers["X-Robots-Tag"] = "noindex, nofollow";
            ViewBag.Token = System.Text.RegularExpressions.Regex.IsMatch(t ?? "", "^[0-9a-fA-F]{40}$") ? t!.ToLowerInvariant() : "";
            return View("~/Views/DuAn/QuanLyDuAn/DoiTacXem.cshtml");
        }

        [AllowAnonymous]
        [HttpPost]
        public async Task<IActionResult> DoiTacCong(string id)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(id) || !_doiTacCong.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                var lenh = "chiphiduan/doitaccong-" + id.ToLowerInvariant();
                var d = await DoiTacDocBody();
                // 07/12: người ĐÃ ĐĂNG NHẬP mở link → gửi kèm tài khoản; BE + SQL xét quyền liên quan với dự án của mã (có quyền thì xem thẳng, không xác minh).
                // Chưa đăng nhập / phiên đăng nhập hỏng → như người ngoài: căn cứ duy nhất là mã + phiên xác minh.
                if (User?.Identity?.IsAuthenticated == true)
                {
                    var r = await PostAPIAsync(lenh, d);
                    if (r.Status || !(r.Message ?? "").Contains("Unauthorized", StringComparison.OrdinalIgnoreCase)) return DoiTacTra(r);
                }
                return DoiTacTra(LoginAPI(lenh, d));
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
