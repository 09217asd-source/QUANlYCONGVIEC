using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers
{
    // 13/12/2026 — chủ dự án «trong nhóm Quản lý nhân sự thêm chức năng Tiền lương cho tài khoản có chức năng kế toán: gồm 6 màn hình
    // (mở trong cùng 1 view, không phải mở cửa sổ popup)» + hàng nút Lập bảng lương · Nhập giờ công OT · Tính thêm giờ · Tính lương chuẩn ·
    // Duyệt bảng lương · Thanh toán (mở tại chỗ). Thân màn = BẢNG THANH TOÁN TIỀN LƯƠNG VÀ PHỤ CẤP theo mẫu sheet NS 3341 của Sổ lương.
    // KHÔNG công thức / thủ tục mới: số đọc từ bảng lương tháng sẵn có (/Luong/TncnApi/bl-tonghop · ld-ds · sl-chitra-ds · tlbh-ds · ot-ds · ns-donvi ·
    // sl-dc-ds / sl-dc-ls), bảng công tháng (/ChamCongNhanVien/ChamNhanhApi/bc-thang); hành động gọi đúng nút của Sổ lương
    // (/Luong/CalculateAll = «Lưu bảng lương tháng», /Luong/TncnApi/ld = trình / duyệt / trả lại); sửa ô, chi trả, chuyển khoản mở màn gốc.
    // Quyền mở màn: dòng SYS_MENU «luong_tienluongcontroller» (DOCUMENTS/NhanSu/Luong/tienluong_sysmenu_13-12.sql — DEV ✓, PROD chưa; CSDL chưa có dòng → không chặn).
    // Dữ liệu / thao tác: quyền màn lương sẵn có qua phân hệ (?sbph=luong → payrollcontroller; người chỉ có quyền Kế toán → ?sbph=ketoan), BE kiểm lại.
    public partial class LuongController
    {
        [HttpGet]
        public IActionResult TienLuong()
        {
            var chan = ChanTheoDong("luong_tienluongcontroller");
            if (chan != null) return chan;
            var ph = (Request.Query["sbph"].ToString() ?? "").Trim().ToLowerInvariant();
            if (ph != "luong" && ph != "ketoan")
            {
                // tài khoản chỉ có quyền Kế toán (không có quyền Lương) → xét theo phân hệ Kế toán (danh sách phân hệ Kế toán có payroll)
                var phMoi = "luong";
                try
                {
                    var ql = GetPhanQuyen("payrollcontroller");
                    if (ql?.IsXem != true && GetPhanQuyen("ketoancontroller")?.IsXem == true) phMoi = "ketoan";
                }
                catch { }
                var qs = Microsoft.AspNetCore.WebUtilities.QueryHelpers.ParseQuery(Request.QueryString.Value);
                var d = new System.Collections.Generic.Dictionary<string, string?>();
                foreach (var kv in qs) if (!string.Equals(kv.Key, "sbph", System.StringComparison.OrdinalIgnoreCase)) d[kv.Key] = kv.Value.ToString();
                d["sbph"] = phMoi;
                return Redirect(Microsoft.AspNetCore.WebUtilities.QueryHelpers.AddQueryString(Request.PathBase + Request.Path, d));
            }
            // tab nhóm con «Chấm công – Thu nhập» (màn của chức năng khác) — ẩn tab không có quyền
            ViewBag.TlTabChamCong = ChanTheoDong("chamcongnhanvien_chamcongtuancontroller") == null;
            ViewBag.TlTabThuNhap = ChanTheoDong("luong_thunhapcontroller") == null;
            ViewBag.TlPh = ph;
            ViewData["Title"] = "Tiền lương";
            return View("~/Views/Luong/TienLuong.cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());
        }
    }
}
