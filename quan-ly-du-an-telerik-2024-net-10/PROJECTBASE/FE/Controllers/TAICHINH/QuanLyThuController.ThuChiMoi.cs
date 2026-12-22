using FE.Helpers;
using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers.TAICHINH;

// 16/12/2026 — «Thu – Chi (New)» (chủ dự án «Thêm chức năng mới … làm như các tập đoàn lớn»): một màn quản trị ngân quỹ, màn cũ /QuanLyThu, /QuanLyChi giữ nguyên.
//   GET /QuanLyThu/ThuChiMoi?tab=dongtien|phaithu|phaitra|so — quyền: chức năng SYS_MENU quanlythu_thuchimoicontroller (DOCUMENTS/TaiChinh/tc_nganquy_quyen_16-12.sql).
//   Dòng tiền: POST /QuanLyThu/NganQuyApi/{dongtien|thu-ds} → BE api/quanlythu/nganquy/{lenh} (sp_TC_NganQuy, chỉ đọc).
//   Phải thu / ghi đã thu: /QuanLyThu/TongQuanThuApi/{congno|da-thu} (sẵn có) · Tiền ra: /QuanLyChi/TongQuanChiApi/ds (sẵn có) · Phải trả: DuyetPhieuApi (sb-tc-duyet.js, sẵn có).
public partial class QuanLyThuController
{
    private const string QUYEN_THUCHIMOI = "quanlythu_thuchimoicontroller";
    private static readonly HashSet<string> _nqLenh = new(StringComparer.OrdinalIgnoreCase) { "dongtien", "thu-ds" };

    [HttpGet]
    public IActionResult ThuChiMoi()
    {
        var chan = ChanTheoDong(QUYEN_THUCHIMOI);
        if (chan != null) return chan;
        var thu = GetPhanQuyen("quanlythucontroller");
        var chi = GetPhanQuyen("quanlychicontroller");
        ViewBag.CauHinh = System.Text.Json.JsonSerializer.Serialize(new
        {
            toi = GetUser()?.UserName ?? GetUserName(),
            thuXem = thu?.IsXem == true, thuSua = thu?.IsCapNhat == true, thuThem = thu?.IsThem == true,
            chiXem = chi?.IsXem == true, chiThem = chi?.IsThem == true,
            tuXem = GetPhanQuyen("quanlytamungcontroller")?.IsXem == true,
            ttXem = GetPhanQuyen("quanlythanhtoantamungcontroller")?.IsXem == true,
            dnXem = GetPhanQuyen("quanlydenghithanhtoancontroller")?.IsXem == true
        });
        return View("~/Views/TaiChinh/QuanLyThu/ThuChiMoi.cshtml");
    }

    [HttpPost]
    public async Task<IActionResult> NganQuyApi(string id)
    {
        try
        {
            id = (id ?? "").Trim().ToLowerInvariant();
            if (!_nqLenh.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
            var q = GetPhanQuyen(QUYEN_THUCHIMOI);
            if (q == null || !q.IsXem) throw new Exception("Bạn chưa được cấp quyền Thu – Chi.");
            var o = await SbCauNoiJson.DocBody(Request);
            var r = await PostAPIAsync("quanlythu/nganquy/" + id, SbCauNoiJson.ThanhJson(o));
            return SbCauNoiJson.Tra(r.Status, r.Message, r.Data);
        }
        catch (Exception ex) { return SbCauNoiJson.Loi(ex.Message); }
    }
}
