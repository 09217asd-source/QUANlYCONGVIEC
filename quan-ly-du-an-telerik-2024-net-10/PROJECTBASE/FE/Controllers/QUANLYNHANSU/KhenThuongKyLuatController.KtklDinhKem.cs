using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers.QUANLYNHANSU
{
    // 06/12/2026 — Đính kèm tệp cho QUYẾT ĐỊNH KHEN THƯỞNG / KỶ LUẬT (bản scan quyết định…), mở từ popup Sửa / Xem.
    // Kho chung KT_DINHKEM (RefType 'KTKL', RefId = NHANSU_QUANLYKHENTHUONGKYLUAT.Id) qua BE api/ketoan-tienich/dinh-kem-*,
    // kiểm QUYỀN màn «Khen thưởng kỷ luật» (không tạo quyền mới); RefType bị ép 'KTKL' — không đọc được chứng từ khác.
    // POST /KhenThuongKyLuat/KtklDinhKem/{id}; JS: SBKT.dinhKem('KTKL', id, tieuDe, onDoi, '/KhenThuongKyLuat/KtklDinhKem/').
    public partial class KhenThuongKyLuatController
    {
        private static readonly HashSet<string> _ktklXem = new(StringComparer.OrdinalIgnoreCase) { "dinh-kem-list", "dinh-kem-dem", "dinh-kem-tai", "dinh-kem-daxoa" };
        private static readonly HashSet<string> _ktklGhi = new(StringComparer.OrdinalIgnoreCase) { "dinh-kem-luu", "dinh-kem-phuchoi" };
        private static readonly HashSet<string> _ktklXoa = new(StringComparer.OrdinalIgnoreCase) { "dinh-kem-xoa" };

        [HttpPost]
        [RequestSizeLimit(40_000_000)]
        [RequestFormLimits(ValueLengthLimit = 40_000_000, MultipartBodyLengthLimit = 40_000_000)]
        public async Task<IActionResult> KtklDinhKem(string id)
        {
            try
            {
                id = (id ?? "").Trim().ToLowerInvariant();
                if (!_ktklXem.Contains(id) && !_ktklGhi.Contains(id) && !_ktklXoa.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                var q = GetPhanQuyen();
                if (q == null || !q.IsXem) throw new Exception("Bạn chưa được cấp quyền xem khen thưởng kỷ luật.");
                if (_ktklGhi.Contains(id) && !(q.IsThem || q.IsCapNhat)) throw new Exception("Bạn không có quyền thêm/sửa quyết định khen thưởng kỷ luật.");
                if (_ktklXoa.Contains(id) && !(q.IsXoa || q.IsCapNhat)) throw new Exception("Bạn không có quyền xoá tệp đính kèm.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var o = Newtonsoft.Json.Linq.JObject.Parse(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                o["RefType"] = "KTKL";   // ép loại — không cho đọc/ghi chứng từ khác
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
