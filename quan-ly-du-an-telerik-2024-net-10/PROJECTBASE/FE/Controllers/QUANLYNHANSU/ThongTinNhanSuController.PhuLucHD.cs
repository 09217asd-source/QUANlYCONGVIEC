using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers.QUANLYNHANSU
{
    // GAP 30/11/2026: Phụ lục hợp đồng lao động (màn riêng) — màn /ThongTinNhanSu/PhuLucHopDong + cầu nối JSON.
    // POST /ThongTinNhanSu/PhuLucHdApi/{id} → BE api/hopdongphuluc/{id}.
    public partial class ThongTinNhanSuController
    {
        private static readonly HashSet<string> _phuLucHdApi = new(StringComparer.OrdinalIgnoreCase)
        { "danh-sach", "hop-dong-nhan-su", "chi-tiet", "luu", "xoa" };

        public IActionResult PhuLucHopDong()
            => View("~/Views/QuanLyNhanSu/ThongTinNhanSu/PhanHe/PhuLucHopDong.cshtml",
                    GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());

        [HttpPost]
        public async Task<IActionResult> PhuLucHdApi(string id)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(id) || !_phuLucHdApi.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                var r = await PostAPIAsync("hopdongphuluc/" + id.ToLowerInvariant(), thamSo);
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
