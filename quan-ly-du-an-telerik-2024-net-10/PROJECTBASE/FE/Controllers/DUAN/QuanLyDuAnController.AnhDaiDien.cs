using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers.DUAN
{
    /// <summary>
    /// 13/12/2026 — ẢNH ĐẠI DIỆN (avatar) DỰ ÁN: POST /QuanLyDuAn/AnhApi/{ds|ls|quyen|luu|go|phuchoi} → BE api/quanlyduan/anh-*.
    /// Không thêm controller / quyền: BE xét quyền Cập nhật màn Quản lý dự án hoặc người chủ trì (ChuTriQuyen); «ds» chỉ cần đăng nhập.
    /// Giao diện: wwwroot/js/sb-duan-anh.js (SBDuAnAnh.html / .mo).
    /// </summary>
    public partial class QuanLyDuAnController
    {
        private static readonly Dictionary<string, string> _anhLenh = new(StringComparer.OrdinalIgnoreCase)
        {
            ["ds"] = "anh-ds", ["ls"] = "anh-ls", ["quyen"] = "anh-quyen",
            ["luu"] = "anh-ghi-luu", ["go"] = "anh-ghi-go", ["phuchoi"] = "anh-ghi-phuchoi",
        };

        [HttpPost]
        [RequestSizeLimit(1_000_000)]
        public async Task<IActionResult> AnhApi(string id)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(id) || !_anhLenh.TryGetValue(id, out var route)) throw new Exception("Chức năng không hợp lệ.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var d = (string.IsNullOrWhiteSpace(body) ? null : System.Text.Json.Nodes.JsonNode.Parse(body) as System.Text.Json.Nodes.JsonObject) ?? new System.Text.Json.Nodes.JsonObject();
                var r = await PostAPIAsync("quanlyduan/" + route, d);
                var duLieu = r?.Data?.ToString();
                Response.Headers["Cache-Control"] = "no-store";
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new
                {
                    IsSuccess = r != null && r.Status,
                    Message = r != null && r.Status ? "" : (r?.Message ?? "Không gọi được máy chủ."),
                    Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu)
                }), "application/json");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
