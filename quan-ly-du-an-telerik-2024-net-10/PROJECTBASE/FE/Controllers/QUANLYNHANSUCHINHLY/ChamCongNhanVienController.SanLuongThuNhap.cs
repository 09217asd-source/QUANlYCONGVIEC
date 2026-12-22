using Microsoft.AspNetCore.Mvc;
using System;
using System.Collections.Generic;
using System.Threading.Tasks;

namespace FE.Controllers.QUANLYNHANSUCHINHLY
{
    // 13/12/2026 (chủ dự án) — «SẢN LƯỢNG – THU NHẬP» (nhóm menu Chấm công – Sản lượng dự án).
    // Theo dự án × tháng: mỗi người lao động sản lượng từng việc, đơn giá, thành tiền (cùng số Bảng tiền công — sp_CL_DongBoThanhTien /
    // fn_CL_MucCongNgay / fn_CL_QuyDoi, không tính song song), đã chi trả / tạm ứng (HR_THOIVU_CHITRA), còn phải trả / chi thừa;
    // xuất Excel đúng bố cục mẫu «Bảng lương T.. + Mb ck», đối chiếu với tệp Excel tải lên. JS: wwwroot/js/sb-sanluong-thunhap.js.
    // Quyền: dòng SYS_MENU «chamcongnhanvien_sanluongthunhapcontroller» (admin bật/tắt ở Phân quyền; SQL DOCUMENTS/ChamCong/SanLuongThuNhap/sanluong_thunhap_13-12.sql),
    // dữ liệu theo dự án xét ở SQL (fn_CL_SL_Quyen — cùng quyền Nhập nhanh sản lượng). BE: api/chamcongnhanvien/sltn-{lệnh}.
    public partial class ChamCongNhanVienController
    {
        private const string SLTN_MA = "chamcongnhanvien_sanluongthunhapcontroller";
        private static readonly HashSet<string> _sltnLenhFe = new(StringComparer.OrdinalIgnoreCase) { "ds", "rs", "ky" };   // bản 3: rs rà soát · ky làm tròn / trình / xác nhận (quyền kiểm ở SP)

        // 14/12/2026 — chủ dự án «6 màn hình là sáu chức năng gắn vào menu, chứ không phải tab»: mỗi bước quy trình tiền công là MỘT chức năng
        // SYS_MENU riêng (admin bật / tắt từng chức năng ở Phân quyền), cùng view + cùng nguồn sltn-*, màn khoá vào bước đó (không thanh 6 tab).
        // SQL: DOCUMENTS/ChamCong/SanLuongThuNhap/tiencong_6chucnang_14-12.sql. Menu: nhóm «03. Chấm công – Thu nhập» (sb-khung.js hienMuc).
        private static readonly (int Buoc, string Action, string Ten)[] _tienCong =
        {
            (1, "TienCongChamCong", "Tổng hợp chấm công"),
            (2, "TienCongSanLuong", "Chấm sản lượng"),
            (3, "TienCongKeHoach", "So sánh kế hoạch – thực tế"),
            (4, "TienCongTinh", "Tính tiền công"),
            (5, "TienCongBangKe", "Bảng kê chi tiền công"),
            (6, "TienCongChuyenKhoan", "Chuyển khoản MB"),
        };
        private static string MaTienCong(string action) => "chamcongnhanvien_" + action.ToLowerInvariant() + "controller";
        private IActionResult ManTienCong(int buoc)
        {
            var x = _tienCong[buoc - 1];
            var chan = ChanTheoDong(MaTienCong(x.Action)); if (chan != null) return chan;
            ViewBag.SltnBuoc = buoc; ViewBag.SltnTen = x.Ten;
            return View("~/Views/ChamCongNhanVien/SanLuongThuNhap.cshtml");
        }
        public IActionResult TienCongChamCong() => ManTienCong(1);
        public IActionResult TienCongSanLuong() => ManTienCong(2);
        public IActionResult TienCongKeHoach() => ManTienCong(3);
        public IActionResult TienCongTinh() => ManTienCong(4);
        public IActionResult TienCongBangKe() => ManTienCong(5);
        public IActionResult TienCongChuyenKhoan() => ManTienCong(6);

        // lối cũ «Sản lượng – Thu nhập» / «Tiền công» (link đã lưu, ghim): chuyển sang chức năng «Tính tiền công» (hoặc chức năng đầu tiên được Xem), giữ ?duAnId=&thang=
        public IActionResult SanLuongThuNhap()
        {
            var qs = Request.QueryString.HasValue ? Request.QueryString.Value : "";
            foreach (var b in new[] { 4, 1, 2, 3, 5, 6 })
                if (ChanTheoDong(MaTienCong(_tienCong[b - 1].Action)) == null) return Redirect("/ChamCongNhanVien/" + _tienCong[b - 1].Action + qs);
            var chan = ChanTheoDong(SLTN_MA); if (chan != null) return chan;
            return Redirect("/ChamCongNhanVien/TienCongTinh" + qs);
        }

        [HttpPost]
        [RequestSizeLimit(1024 * 1024)]
        public async Task<IActionResult> SanLuongThuNhapApi(string id)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(id) || !_sltnLenhFe.Contains(id)) throw new Exception("Chức năng không hợp lệ.");
                string body; using (var sr = new System.IO.StreamReader(Request.Body)) body = await sr.ReadToEndAsync();
                var d = (string.IsNullOrWhiteSpace(body) ? null : System.Text.Json.Nodes.JsonNode.Parse(body) as System.Text.Json.Nodes.JsonObject) ?? new System.Text.Json.Nodes.JsonObject();
                return ChamNhanhTra(await PostAPIAsync("chamcongnhanvien/sltn-" + id.ToLowerInvariant(), d));
            }
            catch (Exception ex) { return Json(new { IsSuccess = false, Message = ex.Message }); }
        }
    }
}
