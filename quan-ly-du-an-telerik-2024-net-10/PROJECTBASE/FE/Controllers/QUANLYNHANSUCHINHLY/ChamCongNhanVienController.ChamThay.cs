using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using System;
using System.Threading.Tasks;

namespace FE.Controllers.QUANLYNHANSUCHINHLY
{
    // 16/12/2026 — Giao người lao động CHẤM THAY bằng mã QR cá nhân (không cần tài khoản):
    //  POST /ChamCongNhanVien/ChamThayApi/{giao|bo|ct|ls}   — quản lý đã đăng nhập (màn Nhân lực dự án, wwwroot/js/sb-nhanluc.js)
    //  POST /ChamCongNhanVien/ChamThayQrApi/{xem|xacminh|vaora|dd|khai|bosung} — trang quét QR (wwwroot/js/sb-chamthay.js); luôn gọi KHÔNG kèm tài khoản
    //  → BE api/chamcongnhanvien/chamthay-* | chamthaycong-* → dbo.sp_CL_CHAMTHAY (SQL kiểm quyền, phạm vi, khoá tháng, tự ghi lịch sử).
    public partial class ChamCongNhanVienController
    {
        private static readonly System.Collections.Generic.HashSet<string> _chamThayLenh = new(StringComparer.OrdinalIgnoreCase) { "giao", "bo", "ct", "ls" };
        private static readonly System.Collections.Generic.HashSet<string> _chamThayCong = new(StringComparer.OrdinalIgnoreCase) { "xem", "xacminh", "vaora", "dd", "khai", "bosung" };

        [HttpPost]
        public async Task<IActionResult> ChamThayApi(string id)
        {
            try
            {
                id = (id ?? "").Trim().ToLowerInvariant();
                if (!_chamThayLenh.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                var thamSo = await ChamNhanhDocBody();
                Response.Headers["Cache-Control"] = "no-store";
                return ChamNhanhTra(await PostAPIAsync("chamcongnhanvien/chamthay-" + id, thamSo));
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }

        [AllowAnonymous]
        [HttpPost]
        [RequestSizeLimit(512 * 1024)]
        public async Task<IActionResult> ChamThayQrApi(string id)
        {
            try
            {
                id = (id ?? "").Trim().ToLowerInvariant();
                if (!_chamThayCong.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                var thamSo = await ChamNhanhDocBody();
                Response.Headers["Cache-Control"] = "no-store";
                return ChamNhanhTra(LoginAPI("chamcongnhanvien/chamthaycong-" + id, thamSo));
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
