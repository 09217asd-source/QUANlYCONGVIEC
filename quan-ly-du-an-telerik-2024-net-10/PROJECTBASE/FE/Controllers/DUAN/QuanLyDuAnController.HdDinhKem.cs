using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Threading.Tasks;

namespace FE.Controllers.DUAN
{
    // 04/12/2026 — Đính kèm tệp cho HỢP ĐỒNG dự án (bản scan hợp đồng, phụ lục, biên bản…), mở từ màn Quản lý hợp đồng.
    // Dùng chung kho KT_DINHKEM (RefType 'HDDA', RefId = DUAN_HOPDONG.Id) qua BE api/ketoan-tienich/dinh-kem-*,
    // nhưng kiểm QUYỀN DỰ ÁN (controller QuanLyDuAn) thay cho quyền Kế toán; RefType bị ép 'HDDA' — không đọc được chứng từ khác.
    // POST /QuanLyDuAn/HdDinhKem/{id}; JS: SBKT.dinhKem('HDDA', hopDongId, tieuDe, onDoi, '/QuanLyDuAn/HdDinhKem/').
    public partial class QuanLyDuAnController
    {
        private static readonly HashSet<string> _hddkXem = new(StringComparer.OrdinalIgnoreCase) { "dinh-kem-list", "dinh-kem-dem", "dinh-kem-tai", "dinh-kem-daxoa" };   // [06/12] daxoa/phuchoi: tệp đã xoá + phục hồi (hộp 📎)
        private static readonly HashSet<string> _hddkGhi = new(StringComparer.OrdinalIgnoreCase) { "dinh-kem-luu", "dinh-kem-phuchoi" };
        private static readonly HashSet<string> _hddkXoa = new(StringComparer.OrdinalIgnoreCase) { "dinh-kem-xoa" };

        [HttpPost]
        [RequestSizeLimit(40_000_000)]
        [RequestFormLimits(ValueLengthLimit = 40_000_000, MultipartBodyLengthLimit = 40_000_000)]
        public async Task<IActionResult> HdDinhKem(string id)
        {
            try
            {
                id = (id ?? "").Trim().ToLowerInvariant();
                if (!_hddkXem.Contains(id) && !_hddkGhi.Contains(id) && !_hddkXoa.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                var q = GetPhanQuyen();
                string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var o = Newtonsoft.Json.Linq.JObject.Parse(string.IsNullOrWhiteSpace(body) ? "{}" : body);
                bool duocGoc = q != null && q.IsXem && (_hddkXem.Contains(id) || (_hddkGhi.Contains(id) && (q.IsThem || q.IsCapNhat)) || (_hddkXoa.Contains(id) && (q.IsXoa || q.IsCapNhat)));
                if (!duocGoc)
                {
                    // 07/12/2026 — «Dự án của tôi»: người quản lý chấm công dự án (header X-SB-DACT) xem / tải lên tệp hợp đồng CỦA CHÍNH DỰ ÁN ĐÓ
                    if (_hddkXoa.Contains(id) || !await HdDinhKemDaCuaToi(id, o))
                    {
                        if (q == null || !q.IsXem) throw new Exception("Bạn chưa được cấp quyền xem dự án.");
                        if (_hddkGhi.Contains(id)) throw new Exception("Bạn không có quyền thêm/sửa hợp đồng.");
                        throw new Exception("Bạn không có quyền xoá tệp đính kèm.");
                    }
                }
                o["RefType"] = "HDDA";   // ép loại — không cho đọc/ghi chứng từ khác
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

        /// <summary>
        /// 07/12/2026 — ngoại lệ HẸP cho «Dự án của tôi» (giống DaCuaToiQuyen phía BE): chỉ khi có header X-SB-DACT = DuAnId,
        /// hợp đồng (RefId) thuộc dự án đó (danh sách hợp đồng từ dbo.sp_CL_DUAN_CuaToi 'dact-tdhd' — SP tự kiểm quyền dự án),
        /// quyền dự án bit 1 để xem / bit 2 để tải lên · phục hồi; tệp (Id) phải thuộc hợp đồng đó. KHÔNG bao giờ cho xoá.
        /// </summary>
        private async Task<bool> HdDinhKemDaCuaToi(string lenh, Newtonsoft.Json.Linq.JObject o)
        {
            try
            {
                var da = FE.Helpers.Common.DaCuaToiTuYeuCau(Request);
                if (da == null || !Guid.TryParse(o["RefId"]?.ToString(), out var hd) || hd == Guid.Empty) return false;
                var r = PostAPI("chamcongnhanvien/chamnhanh-dact-tdhd", new Dictionary<string, object> { ["DuAnId"] = da });
                if (!r.Status || r.Data == null) return false;
                var j = Newtonsoft.Json.Linq.JToken.Parse(r.Data.ToString());
                int quyen = int.TryParse(j["Quyen"]?.ToString(), out var qq) ? qq : 0;
                if ((quyen & (_hddkGhi.Contains(lenh) ? 2 : 1)) == 0) return false;
                if (!((j["HopDong"] as Newtonsoft.Json.Linq.JArray)?.Any(x => Guid.TryParse(x?["Id"]?.ToString(), out var g) && g == hd) ?? false)) return false;
                // lệnh theo Id tệp: tệp phải nằm trong danh sách (đang có / đã xoá) của chính hợp đồng này
                if (lenh == "dinh-kem-tai" || lenh == "dinh-kem-phuchoi")
                {
                    if (!Guid.TryParse(o["Id"]?.ToString(), out var tep)) return false;
                    var ds = await PostAPIAsync("ketoan-tienich/" + (lenh == "dinh-kem-tai" ? "dinh-kem-list" : "dinh-kem-daxoa"), new { RefType = "HDDA", RefId = hd });
                    if (!ds.Status || ds.Data == null) return false;
                    var dsTep = Newtonsoft.Json.Linq.JToken.Parse(ds.Data.ToString()) as Newtonsoft.Json.Linq.JArray;
                    if (!(dsTep?.Any(x => Guid.TryParse(x?["Id"]?.ToString(), out var g) && g == tep) ?? false)) return false;
                }
                return true;
            }
            catch { return false; }
        }
    }
}
