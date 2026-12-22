using FE.Helpers;
using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers.TAICHINH;

// 13/12/2026 — Thu – Chi › Thu: tab Tổng quan · Kế hoạch thu · Thu thực tế trong /QuanLyThu/Index (sb-tc-thu.js).
// Cầu nối POST /QuanLyThu/TongQuanThuApi/{lệnh} → BE api/quanlythu/tcthu-{doc|ghi|duyet}/{lệnh}. Quyền «Quản lý thu», không tạo quyền mới.
public partial class QuanLyThuController
{
    private static readonly HashSet<string> _tqThuDoc = new(StringComparer.OrdinalIgnoreCase) { "tong", "ls", "congno" };
    private static readonly HashSet<string> _tqThuGhi = new(StringComparer.OrdinalIgnoreCase) { "kh-quy", "trinh", "da-thu" };
    private static readonly HashSet<string> _tqThuDuyet = new(StringComparer.OrdinalIgnoreCase) { "duyet", "mokhoa" };

    [HttpPost]
    public async Task<IActionResult> TongQuanThuApi(string id)
    {
        try
        {
            id = (id ?? "").Trim().ToLowerInvariant();
            string nhom = _tqThuDoc.Contains(id) ? "tcthu-doc" : _tqThuGhi.Contains(id) ? "tcthu-ghi" : _tqThuDuyet.Contains(id) ? "tcthu-duyet" : throw new Exception("Chức năng không hợp lệ.");
            var q = GetPhanQuyen();
            if (q == null || !q.IsXem) throw new Exception("Bạn chưa được cấp quyền Quản lý thu.");
            if (nhom == "tcthu-ghi" && !q.IsCapNhat) throw new Exception("Bạn không có quyền cập nhật Quản lý thu.");
            if (nhom == "tcthu-duyet" && !q.IsDuyet) throw new Exception("Bạn không có quyền duyệt Quản lý thu.");
            var o = await SbCauNoiJson.DocBody(Request);
            var r = await PostAPIAsync("quanlythu/" + nhom + "/" + id, SbCauNoiJson.ThanhJson(o));
            return SbCauNoiJson.Tra(r.Status, r.Message, r.Data);
        }
        catch (Exception ex) { return SbCauNoiJson.Loi(ex.Message); }
    }
}
