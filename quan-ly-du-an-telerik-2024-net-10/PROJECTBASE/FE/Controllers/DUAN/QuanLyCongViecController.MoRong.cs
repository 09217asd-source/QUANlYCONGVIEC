using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers.DUAN
{
    // 01/12/2026 — Checklist, người theo dõi, nhãn trên công việc (JS sb-congviec-morong.js, SBCV) + màn OKR /QuanLyCongViec/Okr.
    // Cầu nối /QuanLyCongViec/MoRongApi/{id} → BE api/congviec-morong/{id}. Cần quyền xem Quản lý công việc (người tham gia việc tick checklist được);
    // sửa/xoá mục tiêu OKR do BE kiểm (người tạo / phụ trách / admin, ceo).
    public partial class QuanLyCongViecController
    {
        private static readonly HashSet<string> _mrApi = new(StringComparer.OrdinalIgnoreCase)
        { "tong-hop", "tom-tat", "con-dem", "checklist-luu", "checklist-danh-dau", "checklist-xoa", "theo-doi", "viec-theo-doi", "nhan", "nhan-gan", "okr", "okr-muctieu-luu", "okr-ketqua-luu", "okr-xoa", "truong", "truong-dinh-nghia", "truong-gia-tri", "lich" };

        public IActionResult TruongTuyBien() => View("~/Views/DuAn/QuanLyCongViec/TruongTuyBien.cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());
        public IActionResult LichCongViec() => View("~/Views/DuAn/QuanLyCongViec/LichCongViec.cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());
        public IActionResult Okr() => View("~/Views/DuAn/QuanLyCongViec/Okr.cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());

        [HttpPost]
        public async Task<IActionResult> MoRongApi(string id)
        {
            try
            {
                id = (id ?? "").Trim().ToLowerInvariant();
                if (!_mrApi.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                var q = GetPhanQuyen();
                if (q == null || !q.IsXem) throw new Exception("Bạn chưa được cấp quyền Quản lý công việc.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                var r = await PostAPIAsync("congviec-morong/" + id, thamSo);
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message,
                    Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
