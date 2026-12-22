using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers.DANHMUC
{
    // 07/12/2026 — LỊCH CÔNG TÁC (hình Drive Smartbee): hai mục đính kèm riêng «Giấy mời / Tài liệu» (RefType LCTGM) và «Biên bản họp» (LCTBB),
    // RefId = DANGKYLICHCONGTAC_THANHPHAN.Id, kho chung KT_DINHKEM qua BE api/ketoan-tienich/dinh-kem-* (BE xét lại theo RefType — BE/Helper/DinhKemQuyen.cs).
    // Quyền màn «Lịch công tác» (không tạo quyền mới): xem = Xem, tải lên / phục hồi = Thêm hoặc Cập nhật, xoá = Xoá hoặc Cập nhật.
    // POST /DangKyLichCongTac_ThanhPhan/LctDinhKem/{id}; RefType chỉ nhận LCTGM / LCTBB. Tệp đính kèm cũ (UploadFileBase) giữ nguyên.
    public partial class DangKyLichCongTac_thanhPhanController
    {
        private static readonly HashSet<string> _lctXem = new(StringComparer.OrdinalIgnoreCase) { "dinh-kem-list", "dinh-kem-dem", "dinh-kem-tai", "dinh-kem-daxoa" };
        private static readonly HashSet<string> _lctGhi = new(StringComparer.OrdinalIgnoreCase) { "dinh-kem-luu", "dinh-kem-phuchoi" };
        private static readonly HashSet<string> _lctXoa = new(StringComparer.OrdinalIgnoreCase) { "dinh-kem-xoa" };

        [HttpPost]
        [RequestSizeLimit(40_000_000)]
        [RequestFormLimits(ValueLengthLimit = 40_000_000, MultipartBodyLengthLimit = 40_000_000)]
        public async Task<IActionResult> LctDinhKem(string id)
        {
            try
            {
                id = (id ?? "").Trim().ToLowerInvariant();
                if (!_lctXem.Contains(id) && !_lctGhi.Contains(id) && !_lctXoa.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                var q = GetPhanQuyen();
                if (q == null || !q.IsXem) throw new Exception("Bạn chưa được cấp quyền xem lịch công tác.");
                if (_lctGhi.Contains(id) && !(q.IsThem || q.IsCapNhat)) throw new Exception("Bạn không có quyền thêm/sửa lịch công tác.");
                if (_lctXoa.Contains(id) && !(q.IsXoa || q.IsCapNhat)) throw new Exception("Bạn không có quyền xoá tệp đính kèm.");
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var o = Newtonsoft.Json.Linq.JObject.Parse(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                var loai = (o["RefType"]?.ToString() ?? "").Trim().ToUpperInvariant();
                o["RefType"] = loai == "LCTBB" ? "LCTBB" : "LCTGM";   // ép loại — chỉ hai mục của lịch công tác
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
