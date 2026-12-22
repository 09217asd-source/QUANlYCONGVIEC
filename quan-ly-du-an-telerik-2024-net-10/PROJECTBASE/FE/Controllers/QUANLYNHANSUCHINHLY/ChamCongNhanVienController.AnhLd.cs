using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers.QUANLYNHANSUCHINHLY
{
    // 05/12/2026 — Người lao động tự gắn ảnh đại diện trên trang quét mã (ChamNhanhQr). Công khai: chỉ chuyển token thẻ / điện thoại + ảnh
    //  POST /ChamCongNhanVien/LaoDongAnhApi/{ai|luu} → BE chamcongnhanvien/anhld-{ai|luu} (BE lưu tệp, SQL xác định người theo token).
    public partial class ChamCongNhanVienController
    {
        [AllowAnonymous]
        [HttpPost]
        [RequestSizeLimit(6_000_000)]
        public async Task<IActionResult> LaoDongAnhApi(string id)
        {
            try
            {
                if (id != "ai" && id != "luu") throw new Exception("Chức năng không hợp lệ.");
                var thamSo = await ChamNhanhDocBody();
                foreach (var k in new[] { "NhanSuId", "HinhAnh", "DuAnId" }) thamSo.Remove(k);   // người lấy theo token, đường dẫn do BE đặt
                Response.Headers["Cache-Control"] = "no-store";
                return ChamNhanhTra(LoginAPI("chamcongnhanvien/anhld-" + id, thamSo));
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
