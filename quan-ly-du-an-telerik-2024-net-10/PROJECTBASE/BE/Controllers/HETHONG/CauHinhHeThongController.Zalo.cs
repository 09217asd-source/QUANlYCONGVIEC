using BE.Helper;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.DependencyInjection;
using MODELS.COMMON;
using REPONSITORY.HETHONG;
using System.IO;
using System.Threading.Tasks;

namespace BE.Controllers.NHOMCHUCNANGQUANLYHETHONG
{
    // 06/12/2026 — TÍCH HỢP ZALO OA (DOCUMENTS/HeThong/TichHop_Zalo_06-12.md). Dùng chung quyền trang Cấu hình hệ thống, không tạo quyền mới:
    //  - zalo-webhook   : [AllowAnonymous] Zalo gọi vào (hoặc FE /CauHinhHeThong/ZaloWebhook chuyển tiếp nguyên văn) — chỉ kiểm chữ ký + ghi log, trả 200 ngay.
    //  - zalo-cauhinh-* : CEO (xem/sửa khoá, token, người xử lý, kiểm tra kết nối, làm mới token) — service kiểm thêm «chỉ ceo».
    //  - zalo-hopthu    : CEO + «Người xử lý» do CEO chọn (service kiểm).  - zalo-lienket: mọi tài khoản đăng nhập (liên kết Zalo của chính mình).
    public partial class CauHinhHeThongController
    {
        private IActionResult ZaloBat(System.Func<IZaloService, object> f)
        {
            try { return Ok(new ApiOkResponse(f(HttpContext.RequestServices.GetRequiredService<IZaloService>()))); }
            catch (System.Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }
        private async Task<string> ZaloBody()
        {
            using var sr = new StreamReader(Request.Body, System.Text.Encoding.UTF8);
            return await sr.ReadToEndAsync();
        }

        [HttpPost, Route("zalo-webhook")]
        [AllowAnonymous]
        [RequestSizeLimit(1024 * 1024)]
        [AttributePermission(Action = ActionType.NONE)]
        public async Task<IActionResult> ZaloWebhook()
        {
            // Zalo yêu cầu trả 200 trong < 2 giây và sẽ gửi lại nếu lỗi → luôn trả 200; lỗi ghi vào HT_ZALO_WEBHOOK_LOG
            try { var body = await ZaloBody(); HttpContext.RequestServices.GetRequiredService<IZaloService>().NhanWebhook(body, Request.Headers["X-ZEvent-Signature"].ToString()); }
            catch { }
            return Ok(new { error = 0 });
        }
        [HttpGet, Route("zalo-webhook")]
        [AllowAnonymous]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult ZaloWebhookKiem() => Ok(new { error = 0, message = "SmartBee Zalo webhook" });

        [HttpPost, Route("zalo-cauhinh-doc")][AttributePermission(Action = ActionType.XEM)]
        public IActionResult ZaloCauHinhDoc() => ZaloBat(s => s.CauHinhDoc());
        [HttpPost, Route("zalo-cauhinh-luu")][AttributePermission(Action = ActionType.CAPNHAT)]
        public async Task<IActionResult> ZaloCauHinhLuu() { var b = await ZaloBody(); return ZaloBat(s => s.CauHinhLuu(b)); }
        [HttpPost, Route("zalo-cauhinh-kiemtra")][AttributePermission(Action = ActionType.XEM)]
        public IActionResult ZaloKiemTra() => ZaloBat(s => s.KiemTra());
        [HttpPost, Route("zalo-cauhinh-lammoi")][AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult ZaloLamMoi() => ZaloBat(s =>
        {
            if (!global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.CeoHoacCo(HttpContext, "cauhinhhethong_zalocontroller")) throw new System.Exception("Chỉ CEO được làm mới token Zalo.");
            return s.LamMoiToken(true);
        });

        [HttpPost, Route("zalo-hopthu")]
        [RequestSizeLimit(8 * 1024 * 1024)]
        [AttributePermission(Action = ActionType.NONE)]
        public async Task<IActionResult> ZaloHopThu() { var b = await ZaloBody(); return ZaloBat(s => s.HopThu(b)); }

        [HttpPost, Route("zalo-lienket")]
        [AttributePermission(Action = ActionType.NONE)]
        public async Task<IActionResult> ZaloLienKet() { var b = await ZaloBody(); return ZaloBat(s => s.LienKet(b)); }
    }
}
