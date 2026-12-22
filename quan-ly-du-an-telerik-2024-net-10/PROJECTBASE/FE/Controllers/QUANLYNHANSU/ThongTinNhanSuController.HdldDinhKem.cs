using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers.QUANLYNHANSU
{
    // 06/12/2026 — Đính kèm tệp cho HỢP ĐỒNG LAO ĐỘNG (bản scan hợp đồng, phụ lục…), mở từ tab «Hợp đồng» của hồ sơ nhân sự.
    // Kho chung KT_DINHKEM (RefType 'HDLD', RefId = NHANSU_QUANLYHOPDONG.Id) qua BE api/ketoan-tienich/dinh-kem-*,
    // kiểm QUYỀN «Thông tin nhân sự» (không tạo quyền mới); RefType bị ép 'HDLD' — không đọc được chứng từ khác.
    // POST /ThongTinNhanSu/HdldDinhKem/{id}; JS: SBKT.dinhKem('HDLD', hopDongId, tieuDe, onDoi, '/ThongTinNhanSu/HdldDinhKem/').
    // Cùng cầu nối cho PHỤ LỤC hợp đồng lao động: SBKT.dinhKem('PLHD', phuLucId, …) (màn /ThongTinNhanSu/PhuLucHopDong) — chỉ nhận HDLD | PLHD.
    public partial class ThongTinNhanSuController
    {
        private static readonly HashSet<string> _hdldXem = new(StringComparer.OrdinalIgnoreCase) { "dinh-kem-list", "dinh-kem-dem", "dinh-kem-tai", "dinh-kem-daxoa" };
        private static readonly HashSet<string> _hdldGhi = new(StringComparer.OrdinalIgnoreCase) { "dinh-kem-luu", "dinh-kem-phuchoi" };
        private static readonly HashSet<string> _hdldXoa = new(StringComparer.OrdinalIgnoreCase) { "dinh-kem-xoa" };

        [HttpPost]
        [RequestSizeLimit(40_000_000)]
        [RequestFormLimits(ValueLengthLimit = 40_000_000, MultipartBodyLengthLimit = 40_000_000)]
        public async Task<IActionResult> HdldDinhKem(string id)
        {
            try
            {
                id = (id ?? "").Trim().ToLowerInvariant();
                if (!_hdldXem.Contains(id) && !_hdldGhi.Contains(id) && !_hdldXoa.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                var q = GetPhanQuyen();
                if (q == null || !q.IsXem) throw new Exception("Bạn chưa được cấp quyền xem thông tin nhân sự.");
                if (_hdldGhi.Contains(id) && !(q.IsThem || q.IsCapNhat)) throw new Exception("Bạn không có quyền thêm/sửa hợp đồng lao động.");
                if (_hdldXoa.Contains(id) && !(q.IsXoa || q.IsCapNhat)) throw new Exception("Bạn không có quyền xoá tệp đính kèm.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var o = Newtonsoft.Json.Linq.JObject.Parse(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                var loai = (o["RefType"]?.ToString() ?? "").Trim().ToUpperInvariant();
                bool khongLoai = loai.Length == 0;   // SBKT gọi tải/xoá chỉ kèm Id → thử HDLD rồi PLHD (vẫn luôn ép một trong hai loại)
                o["RefType"] = loai == "PLHD" ? "PLHD" : "HDLD";   // ép loại (HDLD | PLHD) — không cho đọc/ghi chứng từ khác
                var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(o.ToString(Newtonsoft.Json.Formatting.None));
                var r = await PostAPIAsync("ketoan-tienich/" + id, thamSo);
                if (!r.Status && khongLoai && (id == "dinh-kem-tai" || id == "dinh-kem-xoa"))
                {
                    o["RefType"] = "PLHD";
                    var r2 = await PostAPIAsync("ketoan-tienich/" + id, System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(o.ToString(Newtonsoft.Json.Formatting.None)));
                    if (r2.Status) r = r2;
                }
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
