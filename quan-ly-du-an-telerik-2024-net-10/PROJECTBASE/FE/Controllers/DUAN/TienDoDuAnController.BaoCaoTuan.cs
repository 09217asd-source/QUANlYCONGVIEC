using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.IO;
using System.Threading.Tasks;

namespace FE.Controllers.DUAN;

// 04/12/2026 — tab «Báo cáo tiến độ tuần» trong Tiến độ dự án (hình Drive #6/#43/#49/#183). POST /TienDoDuAn/BctdApi/{bctd|bctd-ghi} → BE api/tiendoduan/bctd[-ghi] (quyền Tiến độ dự án: XEM / THEMMOI).
public partial class TienDoDuAnController
{
    private static readonly HashSet<string> _BctdApiHop = new(StringComparer.OrdinalIgnoreCase) { "bctd", "bctd-ghi" };

    [HttpPost]
    public async Task<IActionResult> BctdApi(string id)
    {
        try
        {
            id = (id ?? "").Trim().ToLowerInvariant();
            if (!_BctdApiHop.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
            string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
            var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(string.IsNullOrWhiteSpace(body) ? "{}" : body);
            var r = await PostAPIAsync("tiendoduan/" + id, thamSo);
            var duLieu = r.Data?.ToString();
            return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
        }
        catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
    }

    // Đính kèm dùng chung KT_DINHKEM qua BE api/ketoan-tienich/dinh-kem-* — ép RefType 'BCTD', kiểm quyền màn này (xem; ghi cần thêm/cập nhật).
    // JS: SBKT.dinhKem('BCTD', id, tieuDe, onDoi, '/TienDoDuAn/BctdDinhKem/')
    private static readonly HashSet<string> _BctdDinhKemXem = new(StringComparer.OrdinalIgnoreCase) { "dinh-kem-list", "dinh-kem-dem", "dinh-kem-tai", "dinh-kem-daxoa" };   // [06/12] daxoa/phuchoi: tệp đã xoá + phục hồi (hộp 📎)
    [HttpPost]
    [RequestSizeLimit(40_000_000)]
    [RequestFormLimits(ValueLengthLimit = 40_000_000, MultipartBodyLengthLimit = 40_000_000)]
    public async Task<IActionResult> BctdDinhKem(string id)
    {
        try
        {
            id = (id ?? "").Trim().ToLowerInvariant();
            if (!_BctdDinhKemXem.Contains(id) && id != "dinh-kem-luu" && id != "dinh-kem-xoa" && id != "dinh-kem-phuchoi") throw new Exception("Chức năng không hợp lệ.");
            var q = GetPhanQuyen();
            if (q == null || !q.IsXem) throw new Exception("Bạn chưa được cấp quyền xem chức năng này.");
            if (!_BctdDinhKemXem.Contains(id) && !(q.IsThem || q.IsCapNhat || q.IsXoa)) throw new Exception("Bạn không có quyền đính kèm tệp.");
            string body; using (var sr = new StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
            var o = Newtonsoft.Json.Linq.JObject.Parse(string.IsNullOrWhiteSpace(body) ? "{}" : body);
            o["RefType"] = "BCTD";
            var thamSo = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>(o.ToString(Newtonsoft.Json.Formatting.None));
            var r = await PostAPIAsync("ketoan-tienich/" + id, thamSo);
            var duLieu = r.Data?.ToString();
            return Content(Newtonsoft.Json.JsonConvert.SerializeObject(new { IsSuccess = r.Status, Message = r.Status ? "" : r.Message, Data = string.IsNullOrEmpty(duLieu) ? null : (object)new Newtonsoft.Json.Linq.JRaw(duLieu) }), "application/json; charset=utf-8");
        }
        catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
    }
}
