using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers
{
    // 30/11/2026 — Tiện ích chung phân hệ Kế toán (như phần mềm kế toán chuyên nghiệp):
    // đính kèm chứng từ gốc, thêm/sửa/xóa tài khoản, nhập Excel theo mẫu (Tài khoản, Bút toán, Hóa đơn, TSCĐ/CCDC).
    // POST /KeToan/KtTienIch/{id} (JSON) → BE api/ketoan-tienich/{id}. Kiểm quyền phân hệ Kế toán tại đây trước khi chuyển tiếp.
    // JS dùng chung: wwwroot/js/sb-kt-congcu.js (window.SBKT).
    public partial class KeToanController
    {
        private static readonly HashSet<string> _ktXem = new(StringComparer.OrdinalIgnoreCase) { "dinh-kem-list", "dinh-kem-dem", "dinh-kem-tai", "doc-tep", "dinh-kem-daxoa" };   // [06/12] daxoa/phuchoi: tệp đã xoá + phục hồi (hộp 📎)
        private static readonly HashSet<string> _ktGhi = new(StringComparer.OrdinalIgnoreCase) { "dinh-kem-luu", "taikhoan-luu", "nhap-excel", "dinh-kem-phuchoi" };
        private static readonly HashSet<string> _ktXoa = new(StringComparer.OrdinalIgnoreCase) { "dinh-kem-xoa", "taikhoan-xoa" };

        [HttpPost]
        [RequestSizeLimit(40_000_000)]
        [RequestFormLimits(ValueLengthLimit = 40_000_000, MultipartBodyLengthLimit = 40_000_000)]
        public async Task<IActionResult> KtTienIch(string id)
        {
            try
            {
                id = (id ?? "").Trim().ToLowerInvariant();
                if (!_ktXem.Contains(id) && !_ktGhi.Contains(id) && !_ktXoa.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                var q = GetPhanQuyen();
                if (q == null || !q.IsXem) throw new Exception("Bạn chưa được cấp quyền phân hệ Kế toán.");
                if (_ktGhi.Contains(id) && !(q.IsThem || q.IsCapNhat)) throw new Exception("Bạn không có quyền thêm/sửa dữ liệu kế toán.");
                if (_ktXoa.Contains(id) && !q.IsXoa) throw new Exception("Bạn không có quyền xóa dữ liệu kế toán.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                // PostAPIAsync tuần tự hóa bằng System.Text.Json → chuyển nguyên JsonElement
                var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                var r = await PostAPIAsync("ketoan-tienich/" + id, thamSo);
                var duLieu = r.Data?.ToString();
                return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new
                {
                    IsSuccess = r.Status, Message = r.Status ? "" : r.Message,
                    Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu)
                }), "application/json; charset=utf-8");
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
