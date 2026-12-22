using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers.QUANLYNHANSUCHINHLY
{
    // 12/12/2026 — hộp «Thông báo dự án của tôi» (wwwroot/js/sb-tb-duan.js; mở từ chuông › menu tắt tạm hoặc ?tbduan=1).
    //  POST /ChamCongNhanVien/TbThamQuyenApi/{tc-doc|tc-luu} → BE chamcongnhanvien/tbtq-{lệnh}; chỉ tuỳ chọn của chính người đăng nhập.
    public partial class ChamCongNhanVienController
    {
        [HttpPost]
        public async Task<IActionResult> TbThamQuyenApi(string id)
        {
            try
            {
                if (id != "tc-doc" && id != "tc-luu") throw new Exception("Chức năng không hợp lệ.");
                var thamSo = await ChamNhanhDocBody();
                return ChamNhanhTra(await PostAPIAsync("chamcongnhanvien/tbtq-" + id, thamSo));
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
