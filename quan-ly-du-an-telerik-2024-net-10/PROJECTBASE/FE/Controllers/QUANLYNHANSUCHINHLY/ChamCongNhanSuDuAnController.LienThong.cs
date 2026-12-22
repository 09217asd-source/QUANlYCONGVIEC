using Microsoft.AspNetCore.Mvc;
using System;
using System.IO;
using System.Text.Json.Nodes;
using System.Threading.Tasks;

namespace FE.Controllers.QUANLYNHANSUCHINHLY
{
    // 16/12/2026 — /ChamCongNhanSuDuAn/LienThongSanLuong = «Đồng bộ sản lượng» từ hệ thống số hoá khác + cửa sổ «Lịch sử đồng bộ».
    //  POST /ChamCongNhanSuDuAn/LienThongApi/{lệnh} → BE api/ChamCongNhanSuDuAn/lt-{lệnh}. Quyền xét ở BE; trình duyệt không bao giờ gọi hệ thống kia.
    public partial class ChamCongNhanSuDuAnController
    {
        private const string MA_LIENTHONG = "chamcongnhansuchinhly_lienthongsanluongcontroller";
        private static readonly System.Collections.Generic.HashSet<string> _ltLenh = new(StringComparer.Ordinal) { "ds", "duan", "luu", "xoa", "nguoi", "viec", "o", "lan", "lan-ct", "ngay", "ghep", "ghep-viec", "ghi", "giu", "hoantac", "chapnhan" };

        public IActionResult LienThongSanLuong() => ChanTrangCon(MA_LIENTHONG) ?? View("~/Views/ChamCongNhanSuDuAn/LienThongSanLuong.cshtml");

        [HttpPost]
        public async Task<IActionResult> LienThongApi(string id)
        {
            try
            {
                id = (id ?? "").Trim().ToLowerInvariant();
                if (!_ltLenh.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var r = await PostAPIAsync($"ChamCongNhanSuDuAn/lt-{id}", (string.IsNullOrWhiteSpace(body) ? null : JsonNode.Parse(body) as JsonObject) ?? new JsonObject());
                var duLieu = r.Data?.ToString();
                Response.Headers["Cache-Control"] = "no-store";
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = !r.Status || string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
