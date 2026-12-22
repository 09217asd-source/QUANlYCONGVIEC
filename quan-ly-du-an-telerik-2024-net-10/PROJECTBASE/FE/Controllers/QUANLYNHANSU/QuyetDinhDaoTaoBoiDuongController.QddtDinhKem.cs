using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers.QUANLYNHANSU
{
    // 06/12/2026 — Đính kèm tệp cho QUYẾT ĐỊNH ĐÀO TẠO BỒI DƯỠNG (bản scan quyết định…), mở từ popup Sửa / Xem.
    // Kho chung KT_DINHKEM (RefType 'QDDT', RefId = NV_QUYETDINHDAOTAOBOIDUONG.Id) qua BE api/ketoan-tienich/dinh-kem-*,
    // kiểm QUYỀN màn «Quyết định đào tạo bồi dưỡng» (không tạo quyền mới); RefType bị ép 'QDDT' — không đọc được chứng từ khác.
    // POST /QuyetDinhDaoTaoBoiDuong/QddtDinhKem/{id}; JS: SBKT.dinhKem('QDDT', id, tieuDe, onDoi, '/QuyetDinhDaoTaoBoiDuong/QddtDinhKem/').
    public partial class QuyetDinhDaoTaoBoiDuongController
    {
        private static readonly HashSet<string> _qddtXem = new(StringComparer.OrdinalIgnoreCase) { "dinh-kem-list", "dinh-kem-dem", "dinh-kem-tai", "dinh-kem-daxoa" };
        private static readonly HashSet<string> _qddtGhi = new(StringComparer.OrdinalIgnoreCase) { "dinh-kem-luu", "dinh-kem-phuchoi" };
        private static readonly HashSet<string> _qddtXoa = new(StringComparer.OrdinalIgnoreCase) { "dinh-kem-xoa" };

        [HttpPost]
        [RequestSizeLimit(40_000_000)]
        [RequestFormLimits(ValueLengthLimit = 40_000_000, MultipartBodyLengthLimit = 40_000_000)]
        public async Task<IActionResult> QddtDinhKem(string id)
        {
            try
            {
                id = (id ?? "").Trim().ToLowerInvariant();
                if (!_qddtXem.Contains(id) && !_qddtGhi.Contains(id) && !_qddtXoa.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                var q = GetPhanQuyen();
                if (q == null || !q.IsXem) throw new Exception("Bạn chưa được cấp quyền xem quyết định đào tạo bồi dưỡng.");
                if (_qddtGhi.Contains(id) && !(q.IsThem || q.IsCapNhat)) throw new Exception("Bạn không có quyền thêm/sửa quyết định đào tạo bồi dưỡng.");
                if (_qddtXoa.Contains(id) && !(q.IsXoa || q.IsCapNhat)) throw new Exception("Bạn không có quyền xoá tệp đính kèm.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var o = Newtonsoft.Json.Linq.JObject.Parse(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                o["RefType"] = "QDDT";   // ép loại — không cho đọc/ghi chứng từ khác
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
