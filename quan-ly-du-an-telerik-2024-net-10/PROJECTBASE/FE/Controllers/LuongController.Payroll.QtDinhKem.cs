using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers
{
    // 04/12/2026 — Mẫu Figma 18: đính kèm (quyết định, hợp đồng…) cho DÒNG QUÁ TRÌNH THÂM NIÊN.
    // Dùng chung kho đính kèm KT_DINHKEM (RefType 'QTBL', RefId = HR_QUATRINH_BACLUONG.Id) qua BE api/ketoan-tienich/dinh-kem-*,
    // nhưng kiểm QUYỀN LƯƠNG (màn Payroll / Sổ lương) thay cho quyền Kế toán; RefType bị ép 'QTBL' — không đọc được chứng từ kế toán.
    // POST /Luong/QtDinhKem/{id}; JS: SBKT.dinhKem('QTBL', qtId, tieuDe, onDoi, '/Luong/QtDinhKem/').
    public partial class LuongController
    {
        private static readonly HashSet<string> _qtdkXem = new(StringComparer.OrdinalIgnoreCase) { "dinh-kem-list", "dinh-kem-dem", "dinh-kem-tai", "dinh-kem-daxoa" };   // [06/12] daxoa/phuchoi: tệp đã xoá + phục hồi (hộp 📎)
        private static readonly HashSet<string> _qtdkGhi = new(StringComparer.OrdinalIgnoreCase) { "dinh-kem-luu", "dinh-kem-phuchoi" };
        private static readonly HashSet<string> _qtdkXoa = new(StringComparer.OrdinalIgnoreCase) { "dinh-kem-xoa" };

        [HttpPost]
        [RequestSizeLimit(40_000_000)]
        [RequestFormLimits(ValueLengthLimit = 40_000_000, MultipartBodyLengthLimit = 40_000_000)]
        public async Task<IActionResult> QtDinhKem(string id)
        {
            try
            {
                id = (id ?? "").Trim().ToLowerInvariant();
                if (!_qtdkXem.Contains(id) && !_qtdkGhi.Contains(id) && !_qtdkXoa.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                var q = QuyenDuLieuLuong();
                if (q == null || !q.IsXem) throw new Exception("Bạn chưa được cấp quyền xem lương.");
                if (_qtdkGhi.Contains(id) && !(q.IsThem || q.IsCapNhat)) throw new Exception("Bạn không có quyền thêm/sửa quá trình lương.");
                if (_qtdkXoa.Contains(id) && !(q.IsXoa || q.IsCapNhat)) throw new Exception("Bạn không có quyền xoá tệp đính kèm.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var o = Newtonsoft.Json.Linq.JObject.Parse(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                o["RefType"] = "QTBL";   // ép loại — không cho đọc/ghi chứng từ khác
                var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(o.ToString(Newtonsoft.Json.Formatting.None));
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
