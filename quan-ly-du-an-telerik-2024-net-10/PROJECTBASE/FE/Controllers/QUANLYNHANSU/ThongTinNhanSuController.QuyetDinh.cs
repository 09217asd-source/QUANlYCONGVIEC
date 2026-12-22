using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers.QUANLYNHANSU
{
    // GAP 30/11/2026: Quyết định nhân sự (bổ nhiệm / điều chuyển / nghỉ việc + bàn giao) — màn /ThongTinNhanSu/QuyetDinhNhanSu + cầu nối JSON.
    // POST /ThongTinNhanSu/QdNsApi/{id} → BE api/quyetdinhnhansu/{id}. Áp hiệu lực + ghi lịch sử xử lý ở BE/SP.
    public partial class ThongTinNhanSuController
    {
        private static readonly HashSet<string> _qdNsApi = new(StringComparer.OrdinalIgnoreCase)
        { "danh-sach", "chi-tiet", "luu", "xoa", "dinh-kem-list", "dinh-kem-luu", "dinh-kem-tai", "dinh-kem-xoa", "dinh-kem-daxoa", "dinh-kem-phuchoi" };   // [06/12] daxoa/phuchoi: tệp đã xoá + phục hồi

        public IActionResult QuyetDinhNhanSu()
            => View("~/Views/QuanLyNhanSu/ThongTinNhanSu/PhanHe/QuyetDinhNhanSu.cshtml",
                    GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());

        [HttpPost]
        public async Task<IActionResult> QdNsApi(string id)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(id) || !_qdNsApi.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                var r = await PostAPIAsync("quyetdinhnhansu/" + id.ToLowerInvariant(), thamSo);
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
