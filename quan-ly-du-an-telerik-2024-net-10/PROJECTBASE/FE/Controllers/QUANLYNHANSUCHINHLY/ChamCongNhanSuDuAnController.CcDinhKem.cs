using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers.QUANLYNHANSUCHINHLY
{
    // 05/12/2026 — CHỨNG TỪ MINH CHỨNG cho DÒNG CHẤM CÔNG (khoản chi phí mua sắm / thuê mướn…, sản lượng nghiệm thu) — tuỳ chọn hoặc bắt buộc
    // theo «Cách quy đổi» của công việc (DM_CONGVIEC_QUYDOI.ChungTu). Dùng chung kho KT_DINHKEM (RefType 'CCCV', RefId = CHAMCONGNHANSUCHINHLY_CONGVIEC.Id)
    // qua BE api/ketoan-tienich/dinh-kem-*, nhưng kiểm QUYỀN MÀN CHẤM CÔNG thay cho quyền Kế toán; RefType bị ép 'CCCV'.
    // POST /ChamCongNhanSuDuAn/CcDinhKem/{id}; JS: SBKT.dinhKem('CCCV', id, tieuDe, onDoi, '/ChamCongNhanSuDuAn/CcDinhKem/').
    public partial class ChamCongNhanSuDuAnController
    {
        private static readonly HashSet<string> _ccdkXem = new(StringComparer.OrdinalIgnoreCase) { "dinh-kem-list", "dinh-kem-dem", "dinh-kem-tai", "dinh-kem-daxoa" };   // [06/12] daxoa/phuchoi: tệp đã xoá + phục hồi
        private static readonly HashSet<string> _ccdkGhi = new(StringComparer.OrdinalIgnoreCase) { "dinh-kem-luu", "dinh-kem-phuchoi" };
        private static readonly HashSet<string> _ccdkXoa = new(StringComparer.OrdinalIgnoreCase) { "dinh-kem-xoa" };

        [HttpPost]
        [RequestSizeLimit(40_000_000)]
        [RequestFormLimits(ValueLengthLimit = 40_000_000, MultipartBodyLengthLimit = 40_000_000)]
        public async Task<IActionResult> CcDinhKem(string id)
        {
            try
            {
                id = (id ?? "").Trim().ToLowerInvariant();
                if (!_ccdkXem.Contains(id) && !_ccdkGhi.Contains(id) && !_ccdkXoa.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                var q = GetPhanQuyen();
                if (q == null || !q.IsXem) throw new Exception("Bạn chưa được cấp quyền xem chấm công.");
                if (_ccdkGhi.Contains(id) && !(q.IsThem || q.IsCapNhat)) throw new Exception("Bạn không có quyền thêm/sửa chấm công.");
                if (_ccdkXoa.Contains(id) && !(q.IsXoa || q.IsCapNhat)) throw new Exception("Bạn không có quyền xoá tệp đính kèm.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var o = Newtonsoft.Json.Linq.JObject.Parse(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                o["RefType"] = "CCCV";   // ép loại — không cho đọc/ghi chứng từ khác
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
