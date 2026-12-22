using FE.Helpers;
using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers.TAICHINH;

// 13/12/2026 — Thu – Chi › Chi (Chi-A): tab Tổng quan chi · Chi phí thực tế trong /QuanLyChi/Index (sb-tc-chi.js).
// Cầu nối POST /QuanLyChi/TongQuanChiApi/{tong|ds} → BE api/quanlychi/tcchi-doc/{lệnh}. Chỉ đọc, quyền Xem «Quản lý chi».
public partial class QuanLyChiController
{
    private static readonly HashSet<string> _tqChiDoc = new(StringComparer.OrdinalIgnoreCase) { "tong", "ds" };

    [HttpPost]
    public async Task<IActionResult> TongQuanChiApi(string id)
    {
        try
        {
            id = (id ?? "").Trim().ToLowerInvariant();
            if (!_tqChiDoc.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
            var q = GetPhanQuyen();
            if (q == null || !q.IsXem) throw new Exception("Bạn chưa được cấp quyền Quản lý chi.");
            var o = await SbCauNoiJson.DocBody(Request);
            var r = await PostAPIAsync("quanlychi/tcchi-doc/" + id, SbCauNoiJson.ThanhJson(o));
            return SbCauNoiJson.Tra(r.Status, r.Message, r.Data);
        }
        catch (Exception ex) { return SbCauNoiJson.Loi(ex.Message); }
    }

    // 13/12 Chi-B: /QuanLyChi/KeHoachChiApi/{doc|ls|luu|phuchoi} → BE api/quanlychi/tcchi-kh(-ghi)/{lệnh}. doc/ls = Xem, luu/phuchoi = Cập nhật «Quản lý chi».
    [HttpPost]
    public async Task<IActionResult> KeHoachChiApi(string id)
    {
        try
        {
            id = (id ?? "").Trim().ToLowerInvariant();
            bool ghi = id == "luu" || id == "phuchoi";
            if (!ghi && id != "doc" && id != "ls") throw new Exception("Chức năng không hợp lệ.");
            var q = GetPhanQuyen();
            if (q == null || !q.IsXem) throw new Exception("Bạn chưa được cấp quyền Quản lý chi.");
            if (ghi && !q.IsCapNhat) throw new Exception("Bạn chưa có quyền Cập nhật «Quản lý chi».");
            var o = await SbCauNoiJson.DocBody(Request);
            var r = await PostAPIAsync("quanlychi/" + (ghi ? "tcchi-kh-ghi/" : "tcchi-kh/") + id, SbCauNoiJson.ThanhJson(o));
            return SbCauNoiJson.Tra(r.Status, r.Message, r.Data);
        }
        catch (Exception ex) { return SbCauNoiJson.Loi(ex.Message); }
    }
}
