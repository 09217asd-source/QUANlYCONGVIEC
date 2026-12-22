using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.Threading.Tasks;

namespace FE.Controllers.QUANLYNHANSUCHINHLY
{
    // 13/12/2026 (chủ dự án) — «ĐĂNG KÝ LÀM THÊM NGOÀI GIỜ» (Chấm công – Thu nhập; hình «Nhập giờ công OT»).
    // Trang riêng /ChamCongNhanVien/DangKyOT (?che=canhan|quanly|ketoan&thang=yyyy-MM&id=) — vẽ bằng mô-đun dùng chung wwwroot/js/sb-dangky-ot.js
    // (SBDangKyOT.mount(el, { cheDo, thang, nhanSuId, phongBanId })) để màn Thu nhập / Tiền lương nhúng tại chỗ.
    // Quyền: dòng SYS_MENU «chamcongnhanvien_dangkyotcontroller» (Xem + Thêm cấp sẵn vai trò nền «Cá nhân (tối giản)»);
    // phạm vi / duyệt xét ở SQL dbo.sp_HR_OT_DANGKY. SQL: DOCUMENTS/ChamCong/DangKyOT/dangky_ot_13-12.sql. BE: api/chamcongnhanvien/dkot-{lệnh}.
    public partial class ChamCongNhanVienController
    {
        private const string DKOT_MA = "chamcongnhanvien_dangkyotcontroller";
        private static readonly HashSet<string> _dkotLenhFe = new(StringComparer.OrdinalIgnoreCase) { "ds", "chon", "luu", "huy", "xn", "duyet", "huyduyet", "dcgio", "ls" };

        public IActionResult DangKyOT()
        {
            var chan = ChanTheoDong(DKOT_MA); if (chan != null) return chan;
            return View("~/Views/ChamCongNhanVien/DangKyOT.cshtml");
        }

        [HttpPost]
        [RequestSizeLimit(1024 * 1024)]
        public async Task<IActionResult> DangKyOTApi(string id)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(id) || !_dkotLenhFe.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                string body; using (var sr = new System.IO.StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var d = (string.IsNullOrWhiteSpace(body) ? null : System.Text.Json.Nodes.JsonNode.Parse(body) as System.Text.Json.Nodes.JsonObject) ?? new System.Text.Json.Nodes.JsonObject();
                return ChamNhanhTra(await PostAPIAsync("chamcongnhanvien/dkot-" + id.ToLowerInvariant(), d));
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
