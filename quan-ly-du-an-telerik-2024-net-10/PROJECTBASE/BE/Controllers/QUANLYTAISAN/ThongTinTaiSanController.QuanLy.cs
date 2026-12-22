using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;

namespace BE.Controllers.QUANLYTAISAN
{
    // 06/12/2026 — Bảng quản lý tài sản 360° (DOCUMENTS/TaiSan/quanly_taisan_360_06-12.sql, SP cổng JSON dbo.sp_TS_QUANLY).
    //   api/thongtintaisan/ql-doc/{lệnh}: quyền Xem màn «Thông tin tài sản» (bảng quản lý toàn công ty).
    //   api/thongtintaisan/ql-toi/{lệnh}: mọi tài khoản đăng nhập — «Tài sản của tôi»: người giữ / người được giao quản lý (vd trưởng phòng)
    //       chỉ thao tác trên tài sản của mình; SP tự kiểm (fn_TS_LaQuanLyTS = quyền Cập nhật màn Thông tin tài sản / ceo).
    public partial class ThongTinTaiSanController
    {
        // 09/12/2026 — Tài sản luân chuyển + QR mobile (DOCUMENTS/TaiSan/taisan_luanchuyen_qr_09-12.sql + _sp_09-12.sql, SP dbo.sp_TS_LUANCHUYEN).
        //   Lệnh luân chuyển/kiểm kê gọi sang sp_TS_LUANCHUYEN (cùng chữ ký, dùng chung route ql-doc/ql-toi + quyền màn này).
        private static readonly HashSet<string> _qlDoc = new(StringComparer.OrdinalIgnoreCase)
            { "tong", "ds", "hoso", "hoso-ls", "chon-ns", "chon-duan", "cauhinh", "kiemke-dot-ds", "kiemke-dot-luu", "canhbao", "qr-ma", "qr-doimoi",
              "nhucau-ds", "nhucau-denghi", "nhucau-xong", "nhucau-huy" };   // 16/12: nhu cầu máy từ kế hoạch dự án đã duyệt (sp_TS_NHUCAU — ghi: fn_TS_LaQuanLyTS)
        private static readonly HashSet<string> _qlToi = new(StringComparer.OrdinalIgnoreCase)
            { "cuatoi", "ds", "hoso", "chon-ns", "chon-duan", "cauhinh", "bangiao", "nhan", "thuhoi", "xacnhan", "phanbo-duan", "nhac", "hoso-luu", "hoso-phuchoi", "cauhinh-luu",
              "scan-ngucanh", "xuat-duan", "nhan-duan", "chuyen-thang", "tra-kho", "bao-hong", "kiemke-ghi", "kiemke-dot-ds" };
        private static readonly HashSet<string> _lcLenh = new(StringComparer.OrdinalIgnoreCase)
            { "scan-ngucanh", "xuat-duan", "nhan-duan", "chuyen-thang", "tra-kho", "bao-hong", "kiemke-ghi", "kiemke-dot-ds", "kiemke-dot-luu", "canhbao", "qr-ma", "qr-doimoi", "scan-congkhai" };

        private IActionResult QuanLyGoi(HashSet<string> cho, string lenh, System.Text.Json.JsonElement? r)
        {
            if (string.IsNullOrWhiteSpace(lenh) || !cho.Contains(lenh))
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Chức năng không hợp lệ."));
            var nguoi = SpJsonCong.NguoiDung(this);
            if (nguoi.Length == 0) return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Vui lòng đăng nhập."));
            var sp = lenh.StartsWith("nhucau-", StringComparison.OrdinalIgnoreCase) ? "sp_TS_NHUCAU" : _lcLenh.Contains(lenh) ? "sp_TS_LUANCHUYEN" : "sp_TS_QUANLY";
            return SpJsonCong.Goi(this, sp, lenh.ToLowerInvariant(), r, nguoi);
        }

        [HttpPost, Route("ql-doc/{lenh}")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult QuanLyDoc(string lenh, [FromBody] System.Text.Json.JsonElement? r) => QuanLyGoi(_qlDoc, lenh, r);

        [HttpPost, Route("ql-toi/{lenh}")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult QuanLyToi(string lenh, [FromBody] System.Text.Json.JsonElement? r) => QuanLyGoi(_qlToi, lenh, r);
    }
}
