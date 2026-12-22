using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers.QUANLYNHANSUCHINHLY
{
    // 04/12/2026 — Sổ BM12 (nhân sự thời vụ dự án SỐ HOÁ – CHỈNH LÝ): cầu nối JSON POST /ChamCongNhanVien/Bm12Api/{lệnh} → BE api/chamcongnhanvien/bm12-{lệnh}.
    // Giao diện là POPUP (wwwroot/js/sb-bm12.js) mở từ các màn sẵn có — không thêm controller / màn hình mới.
    // Dùng chung quyền «Chấm công lao động»: đọc cần Xem, ghi cần Cập nhật (BE kiểm lại lần nữa).
    public partial class ChamCongNhanVienController
    {
        private static readonly HashSet<string> _bm12Xem = new(StringComparer.OrdinalIgnoreCase) { "duan", "ds", "mo", "ls", "nhanluc", "chitra", "kethua" };
        private static readonly HashSet<string> _bm12Sua = new(StringComparer.OrdinalIgnoreCase) { "tao", "luu", "phuchoi", "khoa", "ghicc" };

        [HttpPost]
        public async Task<IActionResult> Bm12Api(string id)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(id) || !(_bm12Xem.Contains(id) || _bm12Sua.Contains(id))) throw new Exception("Chức năng không hợp lệ.");
                // quyền màn «Chấm công lao động»; người chỉ có quyền ở các màn chỉnh lý liên quan (chấm công NS chỉnh lý, nhân sự chỉnh lý, bảng lương chỉnh lý) vẫn mở được sổ theo quyền đó
                var q = GetPhanQuyen();
                foreach (var man in new[] { "chamcongnhansuchinhlycontroller" /* khoá quyền DB màn Chấm công sản lượng */, "nhansuchinhlycontroller" /* khoá quyền DB màn Nhân lực dự án */, "BangLuongChinhLyController" })
                { if (q?.IsXem ?? false) break; var q2 = GetPhanQuyen(man); if (q2?.IsXem ?? false) q = q2; }
                if (_bm12Sua.Contains(id) ? !(q?.IsCapNhat ?? false) : !(q?.IsXem ?? false)) throw new Exception(_bm12Sua.Contains(id) ? "Bạn chưa có quyền cập nhật Chấm công lao động." : "Bạn chưa có quyền xem Chấm công lao động.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                var r = await PostAPIAsync("chamcongnhanvien/bm12-" + id.ToLowerInvariant(), thamSo);
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Quyen = new { Xem = q?.IsXem ?? false, Sua = q?.IsCapNhat ?? false }, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
