using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers.QUANLYNHANSUCHINHLY
{
    // 05/12/2026 — Phân công dự án › Người lao động (wwwroot/js/sb-pcld.js) + khối «Tin nhắn với người quản lý» trên trang quét mã.
    //  - POST /ChamCongNhanVien/LaoDongApi/{lệnh}: cần đăng nhập → BE chamcongnhanvien/laodong-{lệnh} (quyền xét ở SQL theo dự án).
    //  - POST /ChamCongNhanVien/LaoDongQrApi/{xem|gui}: công khai, chỉ chuyển token thẻ / điện thoại → BE laodongcong-cong-{xem|gui}.
    public partial class ChamCongNhanVienController
    {
        private static readonly HashSet<string> _laoDongLenh = new(StringComparer.OrdinalIgnoreCase) { "tq", "ds", "ls", "tim", "them", "nghi", "nhanlai", "tn-ds", "tn-gui" };

        [HttpPost]
        public async Task<IActionResult> LaoDongApi(string id)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(id) || !_laoDongLenh.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                var thamSo = await ChamNhanhDocBody();
                return ChamNhanhTra(await PostAPIAsync("chamcongnhanvien/laodong-" + id.ToLowerInvariant(), thamSo));
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }

        [AllowAnonymous]
        [HttpPost]
        public async Task<IActionResult> LaoDongQrApi(string id)
        {
            try
            {
                if (id != "xem" && id != "gui") throw new Exception("Chức năng không hợp lệ.");
                var thamSo = await ChamNhanhDocBody();
                thamSo.Remove("DuAnId");   // dự án lấy theo thẻ / mã điểm, không theo tham số
                Response.Headers["Cache-Control"] = "no-store";
                return ChamNhanhTra(LoginAPI("chamcongnhanvien/laodongcong-cong-" + id, thamSo));
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
