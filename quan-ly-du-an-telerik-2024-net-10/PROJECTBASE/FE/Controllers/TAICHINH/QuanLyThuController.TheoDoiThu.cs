using FE.Helpers;
using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers.TAICHINH;

// 06/12/2026 — Theo Google Sheet vận hành (DOCUMENTS/RaSoat_LuongGoogleSheet_06-12.md mục 5, 7, 11):
//  - /QuanLyThu/TheoDoiThu : theo dõi thu & hồ sơ lưu (người phụ trách, gửi hồ sơ → xuất HĐ → thu tiền → thu hồi bản lưu, bảo lãnh,
//    việc cần làm + hạn, lịch sử + phục hồi), lịch chi tiền trong tháng, in nhãn «Bản lưu xin gửi về lại địa chỉ».
// Cầu nối POST /QuanLyThu/TheoDoiThuApi/{lệnh} → BE api/quanlythu/thu-{doc|ghi|xoa}/{lệnh}; POST /QuanLyThu/TheoDoiThuDinhKem/{id}
// → ketoan-tienich (ép RefType TCTHU). Quyền «Quản lý thu», không tạo quyền mới. Lịch chi cũng hiện ở Quản lý chi (sb-lichchi.js).
public partial class QuanLyThuController
{
    private static readonly HashSet<string> _thuDoc = new(StringComparer.OrdinalIgnoreCase) { "cauhinh", "chon", "ds", "ls" };
    private static readonly HashSet<string> _thuGhi = new(StringComparer.OrdinalIgnoreCase) { "luu", "nhap-dot", "phuchoi", "cauhinh-luu" };
    private static readonly HashSet<string> _thuXoa = new(StringComparer.OrdinalIgnoreCase) { "xoa" };
    private static readonly HashSet<string> _thuDkXem = new(StringComparer.OrdinalIgnoreCase) { "dinh-kem-list", "dinh-kem-dem", "dinh-kem-tai", "dinh-kem-daxoa" };
    private static readonly HashSet<string> _thuDkGhi = new(StringComparer.OrdinalIgnoreCase) { "dinh-kem-luu", "dinh-kem-phuchoi" };
    private static readonly HashSet<string> _thuDkXoa = new(StringComparer.OrdinalIgnoreCase) { "dinh-kem-xoa" };

    // 13/12 Đợt C: mở thẳng → về tab «Công nợ phải thu» của /QuanLyThu/Index; trong tab (sbembed=1) vẫn là sổ theo dõi đầy đủ
    public IActionResult TheoDoiThu()
    {
        if (Request.Query["sbembed"] != "1") return Redirect(Url.Action("Index", "QuanLyThu") + "#theo-doi-thu");
        return View("~/Views/TaiChinh/QuanLyThu/TheoDoiThu.cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());
    }

    [HttpPost]
    public async Task<IActionResult> TheoDoiThuApi(string id)
    {
        try
        {
            id = (id ?? "").Trim().ToLowerInvariant();
            string nhom = _thuDoc.Contains(id) ? "thu-doc" : _thuGhi.Contains(id) ? "thu-ghi" : _thuXoa.Contains(id) ? "thu-xoa" : throw new Exception("Chức năng không hợp lệ.");
            var q = GetPhanQuyen();
            if (q == null || !q.IsXem) throw new Exception("Bạn chưa được cấp quyền Quản lý thu.");
            if (nhom == "thu-ghi" && !q.IsCapNhat) throw new Exception("Bạn không có quyền cập nhật Quản lý thu.");
            if (nhom == "thu-xoa" && !q.IsXoa) throw new Exception("Bạn không có quyền xoá.");
            var o = await SbCauNoiJson.DocBody(Request);
            var r = await PostAPIAsync("quanlythu/" + nhom + "/" + id, SbCauNoiJson.ThanhJson(o));
            return SbCauNoiJson.Tra(r.Status, r.Message, r.Data);
        }
        catch (Exception ex) { return SbCauNoiJson.Loi(ex.Message); }
    }

    [HttpPost]
    [RequestSizeLimit(40_000_000)]
    [RequestFormLimits(ValueLengthLimit = 40_000_000, MultipartBodyLengthLimit = 40_000_000)]
    public async Task<IActionResult> TheoDoiThuDinhKem(string id)
    {
        try
        {
            id = (id ?? "").Trim().ToLowerInvariant();
            if (!_thuDkXem.Contains(id) && !_thuDkGhi.Contains(id) && !_thuDkXoa.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
            var q = GetPhanQuyen();
            if (q == null || !q.IsXem) throw new Exception("Bạn chưa được cấp quyền Quản lý thu.");
            if (_thuDkGhi.Contains(id) && !(q.IsThem || q.IsCapNhat)) throw new Exception("Bạn không có quyền đính kèm tệp.");
            if (_thuDkXoa.Contains(id) && !(q.IsXoa || q.IsCapNhat)) throw new Exception("Bạn không có quyền xoá tệp đính kèm.");
            var o = await SbCauNoiJson.DocBody(Request);
            o["RefType"] = "TCTHU";   // ép loại
            var r = await PostAPIAsync("ketoan-tienich/" + id, SbCauNoiJson.ThanhJson(o));
            return SbCauNoiJson.Tra(r.Status, r.Message, r.Data);
        }
        catch (Exception ex) { return SbCauNoiJson.Loi(ex.Message); }
    }
}
