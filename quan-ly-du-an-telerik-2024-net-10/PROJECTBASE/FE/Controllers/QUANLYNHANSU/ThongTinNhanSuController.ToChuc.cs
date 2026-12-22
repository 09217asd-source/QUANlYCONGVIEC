using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers.QUANLYNHANSU
{
    // 03/12/2026 — Khai báo tổ chức (mẫu Figma «Cơ cấu tổ chức»): /ThongTinNhanSu/KhaiBaoToChuc
    // Cầu nối JSON POST /ThongTinNhanSu/TcApi/{id} → BE api/thongtinnhansu/tochuc-{doc|luu|lich-su}. Dùng chung quyền «Thông tin nhân sự» (xem/cập nhật).
    public partial class ThongTinNhanSuController
    {
        private static readonly HashSet<string> _tcApi = new(StringComparer.OrdinalIgnoreCase) { "doc", "luu", "lich-su", "sinh-nhat", "nhac-ngay", "thieu-gio" };

        public IActionResult KhaiBaoToChuc() => ChanTrangCon("thongtinnhansu_khaibaotochuccontroller") ?? View("~/Views/QuanLyNhanSu/KhaiBaoToChuc/Index.cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());

        [HttpPost]
        public async Task<IActionResult> TcApi(string id)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(id) || !_tcApi.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                var r = await PostAPIAsync("thongtinnhansu/tochuc-" + id.ToLowerInvariant(), thamSo);
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
