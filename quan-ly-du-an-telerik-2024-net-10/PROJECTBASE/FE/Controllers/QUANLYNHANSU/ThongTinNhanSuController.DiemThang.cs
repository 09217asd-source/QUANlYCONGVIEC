using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers.QUANLYNHANSU
{
    // Phase 20 (30/11/2026): Điểm đánh giá tháng · tích luỹ · thưởng cuối năm — màn /ThongTinNhanSu/DiemDanhGia + cầu nối JSON
    // POST /ThongTinNhanSu/DtApi/{id} → BE api/diemthang/{id}. Quyền (ceo/quản trị, quản lý cấp trên, chính mình) kiểm ở BE.
    public partial class ThongTinNhanSuController
    {
        private static readonly HashSet<string> _dtApi = new(StringComparer.OrdinalIgnoreCase)
        { "cua-toi", "ly-do-tru", "danh-sach", "tinh", "chot", "cham", "cham-ds", "cham-xoa", "khieu-nai", "thang-diem", "thang-diem-luu", "thuong-nam", "ty-le-luu", "dieu-chinh", "so-sanh", "quy-che", "quy-thuong-toi", "quy-thuong-nhanvien", "tong-cong-ty",
          "thuong-thamso", "thuong-congthuc", "thuong-kiem", "thuong-gialap", "thuong-chot", "thuong-giulai", "thuong-gialap-duan",
          "vinh-danh", "hieu-suat", "hieu-suat-ai", "hieu-suat-xuat", "qlcc-deudan", "qlcc-deudan-ai" };   // 16/12/2026 đánh giá đều đặn người quản lý chấm công   // 15/12/2026 bảng vinh danh   // 12/12/2026 cấu hình thưởng động (đợt 1)

        public IActionResult DiemDanhGia() => View("~/Views/QuanLyNhanSu/DiemDanhGia/Index.cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());

        [HttpPost]
        public async Task<IActionResult> DtApi(string id)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(id) || !_dtApi.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                var r = await PostAPIAsync("diemthang/" + id.ToLowerInvariant(), thamSo);
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
