using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers.DUAN
{
    // 05/12/2026 — ĐÍNH KÈM BỔ SUNG cho giấy tờ trong Hồ sơ mẫu (ngoài tệp mẫu chính chọn từ máy / trích từ tài liệu có sẵn):
    // hướng dẫn, ví dụ điền mẫu, phụ lục… Dùng chung kho KT_DINHKEM (RefType 'BMKEM', RefId = NGHIEPVU_HOSOMAU_BIEUMAU.Id)
    // qua BE api/ketoan-tienich/dinh-kem-*, nhưng kiểm QUYỀN HỒ SƠ (giống BE TheoDoiDuAn: xem = hồ sơ dự án / hồ sơ mẫu, sửa = cập nhật hồ sơ mẫu);
    // RefType bị ép 'BMKEM' — không đọc được chứng từ khác. Tệp kèm hiện ở Hồ sơ mẫu của dự án / công việc và «Dùng mẫu» được như tệp mẫu.
    // POST /TheoDoiDuAn/BmDinhKem/{id}; JS: SBKT.dinhKem('BMKEM', bieuMauId, tieuDe, onDoi, '/TheoDoiDuAn/BmDinhKem/').
    public partial class TheoDoiDuAnController
    {
        private static readonly HashSet<string> _bmdkXem = new(StringComparer.OrdinalIgnoreCase) { "dinh-kem-list", "dinh-kem-dem", "dinh-kem-tai", "dinh-kem-daxoa" };   // [06/12] daxoa/phuchoi: tệp đã xoá + phục hồi (hộp 📎)
        private static readonly HashSet<string> _bmdkGhi = new(StringComparer.OrdinalIgnoreCase) { "dinh-kem-luu", "dinh-kem-xoa", "dinh-kem-phuchoi" };

        [HttpPost]
        [RequestSizeLimit(40_000_000)]
        [RequestFormLimits(ValueLengthLimit = 40_000_000, MultipartBodyLengthLimit = 40_000_000)]
        public async Task<IActionResult> BmDinhKem(string id)
        {
            try
            {
                id = (id ?? "").Trim().ToLowerInvariant();
                if (!_bmdkXem.Contains(id) && !_bmdkGhi.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                var mau = GetPhanQuyen("hosomaucontroller");
                var xem = (mau?.IsXem ?? false) || (GetPhanQuyen("hosoduancontroller")?.IsXem ?? false) || (GetPhanQuyen("cayhosoduancontroller")?.IsXem ?? false);
                if (!xem) throw new Exception("Bạn chưa được cấp quyền xem hồ sơ.");
                if (_bmdkGhi.Contains(id) && !(mau?.IsCapNhat ?? false)) throw new Exception("Bạn chưa được cấp quyền sửa hồ sơ mẫu.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var o = Newtonsoft.Json.Linq.JObject.Parse(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                o["RefType"] = "BMKEM";   // ép loại — không cho đọc/ghi chứng từ khác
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
