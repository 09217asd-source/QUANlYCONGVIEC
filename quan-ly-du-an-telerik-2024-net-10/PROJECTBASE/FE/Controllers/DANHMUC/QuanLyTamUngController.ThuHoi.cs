using FE.Helpers;
using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers.DANHMUC
{
    /// <summary>
    /// 16/12/2026 — «Tạm ứng và thu hồi» (chủ dự án «Làm theo mẫu»): xin tạm ứng, quyết toán dần bằng hoá đơn hoặc nộp lại tiền, gia hạn, nhắc.
    /// GET /QuanLyTamUng/ThuHoi?muc=toi|duyet|thu&amp;khoan= — quyền: chức năng SYS_MENU quanlytamung_thuhoicontroller.
    /// Phiếu tạm ứng + luồng duyệt dùng nguyên trang Lap và sp_TC_DuyetPhieu; phần thu hồi → BE api/quanlytamung/thuhoi/{lenh}, tệp → thuhoi-tep/{lenh}.
    /// </summary>
    public partial class QuanLyTamUngController
    {
        private const string QUYEN_THUHOI = "quanlytamung_thuhoicontroller";

        [HttpGet]
        public IActionResult ThuHoi()
        {
            var chan = ChanTheoDong(QUYEN_THUHOI);
            if (chan != null) return chan;
            var tu = GetPhanQuyen("quanlytamungcontroller");
            var dn = GetPhanQuyen("quanlydenghithanhtoancontroller");
            ViewBag.CauHinh = System.Text.Json.JsonSerializer.Serialize(new
            {
                toi = GetUser()?.UserName ?? GetUserName(),
                tuXem = tu?.IsXem == true, tuThem = tu?.IsThem == true,
                ttXem = GetPhanQuyen("quanlythanhtoantamungcontroller")?.IsXem == true,
                dnThem = dn?.IsThem == true
            });
            return View("~/Views/DanhMuc/QuanLyTamUng/ThuHoi.cshtml");
        }

        private static readonly HashSet<string> _thLenh = new(StringComparer.OrdinalIgnoreCase)
            { "ds", "chitiet", "canhbao", "gui", "xacnhan", "tuchoi", "rut", "huy", "giahan", "giahan-xl", "giahan-rut", "nhac", "quydinh", "quydinh-luu" };
        private static readonly HashSet<string> _thTep = new(StringComparer.OrdinalIgnoreCase)
            { "dinh-kem-list", "dinh-kem-tai", "dinh-kem-luu", "dinh-kem-xoa", "dinh-kem-daxoa", "dinh-kem-phuchoi" };

        private async Task<IActionResult> ThCau(string duong, string? id, HashSet<string> cho)
        {
            try
            {
                id = (id ?? "").Trim().ToLowerInvariant();
                if (!cho.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                var q = GetPhanQuyen(QUYEN_THUHOI);
                if (q == null || !q.IsXem) throw new Exception("Bạn chưa được cấp quyền xem màn này.");
                var r = await PostAPIAsync("quanlytamung/" + duong + "/" + id, SbCauNoiJson.ThanhJson(await SbCauNoiJson.DocBody(Request)));
                return SbCauNoiJson.Tra(r.Status, r.Message, r.Data);
            }
            catch (Exception ex) { return SbCauNoiJson.Loi(ex.Message); }
        }

        [HttpPost]
        public Task<IActionResult> ThuHoiApi(string id) => ThCau("thuhoi", id, _thLenh);

        [HttpPost]
        [RequestSizeLimit(40_000_000)]
        public Task<IActionResult> ThuHoiTepApi(string id) => ThCau("thuhoi-tep", id, _thTep);
    }
}
