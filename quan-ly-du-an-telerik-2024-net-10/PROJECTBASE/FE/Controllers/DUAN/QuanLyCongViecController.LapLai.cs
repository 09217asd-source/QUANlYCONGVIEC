using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers.DUAN
{
    // 01/12/2026 — Công việc lặp lại (AMIS, Base Wework, ClickUp, Jira): màn /QuanLyCongViec/LapLai + cầu nối /QuanLyCongViec/LapLaiApi/{id}
    // → BE api/congviec-laplai/{id}. Quyền theo Quản lý công việc (xem / thêm-sửa / xoá). Job BE (CongViecLapLaiScheduler) sinh việc mỗi giờ.
    public partial class QuanLyCongViecController
    {
        private static readonly HashSet<string> _llXem = new(StringComparer.OrdinalIgnoreCase) { "danh-sach", "du-an", "goi-y", "bo-qua", "bo-bo-qua", "tu-viec" };   // 13/12 P1-B: gợi ý / bỏ qua chỉ của chính người dùng, tu-viec SP tự kiểm
        private static readonly HashSet<string> _llGhi = new(StringComparer.OrdinalIgnoreCase) { "luu", "sinh-ngay" };
        private static readonly HashSet<string> _llXoa = new(StringComparer.OrdinalIgnoreCase) { "xoa" };

        // Tự động hoá (phase31): /QuanLyCongViec/TuDong + /QuanLyCongViec/TuDongApi/{id} → BE api/tudong/{id} (sửa luật: admin/ceo, kiểm ở BE)
        private static readonly HashSet<string> _tdApi = new(StringComparer.OrdinalIgnoreCase) { "danh-sach", "luu", "nhat-ky", "chay-ngay" };
        public IActionResult TuDong() => View("~/Views/DuAn/QuanLyCongViec/TuDong.cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());
        [HttpPost]
        public async Task<IActionResult> TuDongApi(string id)
        {
            try
            {
                id = (id ?? "").Trim().ToLowerInvariant();
                if (!_tdApi.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                var q = GetPhanQuyen(); if (q == null || !q.IsXem) throw new Exception("Bạn chưa được cấp quyền Quản lý công việc.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                var r = await PostAPIAsync("tudong/" + id, thamSo);
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message,
                    Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }

        public IActionResult LapLai() => View("~/Views/DuAn/QuanLyCongViec/LapLai.cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());

        [HttpPost]
        public async Task<IActionResult> LapLaiApi(string id)
        {
            try
            {
                id = (id ?? "").Trim().ToLowerInvariant();
                if (!_llXem.Contains(id) && !_llGhi.Contains(id) && !_llXoa.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                var q = GetPhanQuyen();
                if (q == null || !q.IsXem) throw new Exception("Bạn chưa được cấp quyền Quản lý công việc.");
                if (_llGhi.Contains(id) && !(q.IsThem || q.IsCapNhat)) throw new Exception("Bạn không có quyền tạo/sửa công việc lặp lại.");
                if (_llXoa.Contains(id) && !q.IsXoa) throw new Exception("Bạn không có quyền xoá.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                var r = await PostAPIAsync("congviec-laplai/" + id, thamSo);
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message,
                    Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
