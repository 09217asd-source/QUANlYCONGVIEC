using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers.QUANLYTAISAN
{
    // 01/12/2026 — Bảo trì tài sản (Odoo Maintenance): màn /ThongTinTaiSan/BaoTri + cầu nối /ThongTinTaiSan/BaoTriApi/{id} → BE api/taisan-baotri/{id}.
    // Quyền theo phân hệ Tài sản (GetPhanQuyen của ThongTinTaiSanController): xem / thêm-sửa / xoá.
    public partial class ThongTinTaiSanController
    {
        private static readonly HashSet<string> _btXem = new(StringComparer.OrdinalIgnoreCase) { "tong-quan", "tai-san", "ke-hoach", "phieu" };
        private static readonly HashSet<string> _btGhi = new(StringComparer.OrdinalIgnoreCase) { "ke-hoach-luu", "phieu-luu", "phieu-chuyen", "tao-phieu" };
        private static readonly HashSet<string> _btXoa = new(StringComparer.OrdinalIgnoreCase) { "ke-hoach-xoa", "phieu-xoa" };

        // 11/12/2026 — menu «Quản lý Tài sản › 05. Báo cáo – Thống kê» (thiết kế «Mô tả smartbee» hình 1–6): menu dựng link bằng Url.Action nên
        // không gắn được #tab → chuyển sang tab «Quản lý» sẵn có (thẻ thống kê + bảng quản lý + cảnh báo luân chuyển). Quyền = màn gốc (SYS_MENU dòng riêng chép PHANQUYEN).
        // 11/12/2026 khuya: kiểm theo tài liệu — «Báo cáo – Thống kê» = «Tổng hợp giá trị, chi phí, khấu hao và hiệu quả sử dụng» → tab «Giá trị, khấu hao»
        // (trước mở tab «Quản lý» — trùng mục «Tài sản» cùng nhóm).
        public IActionResult BaoCao() => ChanTrangCon("thongtintaisan_baocaocontroller") ?? Redirect("/ThongTinTaiSan/Index#gia-tri");

        public IActionResult BaoTri() => ChanTrangCon("thongtintaisan_baotricontroller") ?? View("~/Views/QuanLyTaiSan/ThongTinTaiSan/BaoTri.cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());

        [HttpPost]
        public async Task<IActionResult> BaoTriApi(string id)
        {
            try
            {
                id = (id ?? "").Trim().ToLowerInvariant();
                if (!_btXem.Contains(id) && !_btGhi.Contains(id) && !_btXoa.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                var q = GetPhanQuyen();
                if (q == null || !q.IsXem) throw new Exception("Bạn chưa được cấp quyền phân hệ Tài sản.");
                if (_btGhi.Contains(id) && !(q.IsThem || q.IsCapNhat)) throw new Exception("Bạn không có quyền thêm/sửa bảo trì tài sản.");
                if (_btXoa.Contains(id) && !q.IsXoa) throw new Exception("Bạn không có quyền xoá.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                var r = await PostAPIAsync("taisan-baotri/" + id, thamSo);
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message,
                    Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
