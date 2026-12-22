using FE.Helpers;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using System;
using System.Threading.Tasks;

namespace FE.Controllers.QUANLYTAISAN
{
    // 09/12/2026 — Tài sản luân chuyển + QR mobile (theo chốt chủ dự án):
    //   GET  /assets/scan/{code}           : trang điện thoại CÔNG KHAI. code = QrToken RIÊNG (mã ngẫu nhiên, đổi/thu hồi được), KHÔNG phải MaTaiSan.
    //                                        Chưa đăng nhập: XEM CƠ BẢN (tên/mã/đang ở dự án nào · ai giữ). Thao tác (nhận/bàn giao/kiểm kê) phải đăng nhập + quyền.
    //   POST /ThongTinTaiSan/AssetScanCong : lấy thông tin CƠ BẢN (ẩn danh được) → BE [AllowAnonymous] thongtintaisan/ts-scancongkhai (sp scan-congkhai).
    //   POST /ThongTinTaiSan/TsAnh         : chuyển ảnh base64 (báo hỏng / kiểm kê) sang BE lưu — CẦN đăng nhập.
    //   Hành động gọi /ThongTinTaiSan/QuanLyApi/{lệnh}?toi=1 (cần đăng nhập, BE + SP tự kiểm quyền).
    public partial class ThongTinTaiSanController
    {
        [AllowAnonymous]
        [HttpGet]
        [Route("assets/scan/{code?}")]
        public IActionResult AssetScan(string code)
        {
            Response.Headers["Referrer-Policy"] = "no-referrer";
            Response.Headers["Cache-Control"] = "no-store";
            Response.Headers["X-Robots-Tag"] = "noindex, nofollow";
            // code = QrToken (≤32 hex). Giữ nguyên để JS truyền làm Token; không lộ gì thêm.
            ViewBag.Token = System.Text.RegularExpressions.Regex.IsMatch(code ?? "", "^[0-9a-fA-F]{1,32}$") ? (code ?? "") : "";
            ViewBag.DaDangNhap = User?.Identity?.IsAuthenticated == true;
            return View("~/Views/QuanLyTaiSan/TaiSanDangQuanLy/Scan.cshtml");
        }

        // Thông tin CƠ BẢN cho trang quét — ẩn danh được. Người đã đăng nhập gửi kèm JWT (SP vẫn chỉ trả dữ liệu công khai);
        // chưa đăng nhập → gọi bằng tài khoản dịch vụ (LoginAPI) tới endpoint [AllowAnonymous].
        [AllowAnonymous]
        [HttpPost]
        public async Task<IActionResult> AssetScanCong()
        {
            try
            {
                var o = await SbCauNoiJson.DocBody(Request);
                var body = SbCauNoiJson.ThanhJson(o);
                if (User?.Identity?.IsAuthenticated == true)
                {
                    var r = await PostAPIAsync("thongtintaisan/ts-scancongkhai", body);
                    if (r.Status || !(r.Message ?? "").Contains("Unauthorized", StringComparison.OrdinalIgnoreCase))
                        return SbCauNoiJson.Tra(r.Status, r.Message, r.Data);
                }
                var r2 = LoginAPI("thongtintaisan/ts-scancongkhai", body);
                return SbCauNoiJson.Tra(r2.Status, r2.Message, r2.Data);
            }
            catch (Exception ex) { return SbCauNoiJson.Loi(ex.Message); }
        }

        [HttpPost]
        public async Task<IActionResult> TsAnh()
        {
            try
            {
                var o = await SbCauNoiJson.DocBody(Request);
                var r = await PostAPIAsync("thongtintaisan/ts-anh", SbCauNoiJson.ThanhJson(o));
                return SbCauNoiJson.Tra(r.Status, r.Message, r.Data);
            }
            catch (Exception ex) { return SbCauNoiJson.Loi(ex.Message); }
        }
    }
}
