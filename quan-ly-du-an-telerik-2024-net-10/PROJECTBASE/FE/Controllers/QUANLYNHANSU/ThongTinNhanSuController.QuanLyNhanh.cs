using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers.QUANLYNHANSU
{
    // 03/12/2026 — Nhân sự › tab «Quản lý nhanh»: cầu nối JSON POST /ThongTinNhanSu/NsnApi/{id} → BE api/thongtinnhansu/nsn-{id}.
    // Dùng chung quyền «Thông tin nhân sự»: đọc cần Xem, sửa / phục hồi cần Cập nhật (BE kiểm lại lần nữa).
    public partial class ThongTinNhanSuController
    {
        private static readonly HashSet<string> _nsnXem = new(StringComparer.OrdinalIgnoreCase) { "tg-doc", "tg-ds", "danhmuc", "ds", "doc", "lichsu", "ls-dc", "kiemtra", "khoi", "thoivu", "duan", "canhbao", "chuyenlo", "chuyennhom-ds", "360", "da-nhanluc", "da-tim", "da-lo", "biendong", "luingay-ds", "dongdot-ds", "xuat", "nhap-ds", "themdot-ds", "tusua-ds", "hoso-luong" };   // 13/12 hoso-luong: dạng xem mới hồ sơ nhân sự
        private static readonly HashSet<string> _nsnSua = new(StringComparer.OrdinalIgnoreCase) { "tg-luu", "tg-them", "tg-tralai", "luu", "phuchoi", "duan-gan", "duan-bo", "chuyenphong", "chuyennhom", "chuyennhom-hoantac", "da-vao", "da-ra", "da-hoantac", "luingay", "luingay-hoantac", "dongdot", "dongdot-hoantac", "da-ganchitra", "nhap", "nhap-hoantac", "themdot", "themdot-hoantac", "tusua-duyet", "tusua-tuchoi" };

        [HttpPost]
        public async Task<IActionResult> NsnApi(string id)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(id) || !(_nsnXem.Contains(id) || _nsnSua.Contains(id))) throw new Exception("Chức năng không hợp lệ.");
                var q = GetPhanQuyen();
                if (_nsnSua.Contains(id) ? !(id.Equals("tg-them", StringComparison.OrdinalIgnoreCase) ? (q?.IsThem ?? false) : (q?.IsCapNhat ?? false)) : !(q?.IsXem ?? false)) throw new Exception(_nsnSua.Contains(id) ? "Bạn chưa có quyền cập nhật hồ sơ nhân sự." : "Bạn chưa có quyền xem hồ sơ nhân sự.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                var r = await PostAPIAsync("thongtinnhansu/nsn-" + id.ToLowerInvariant(), thamSo);
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
