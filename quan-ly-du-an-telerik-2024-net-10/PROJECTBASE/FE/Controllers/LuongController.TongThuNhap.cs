using Microsoft.AspNetCore.Mvc;

namespace FE.Controllers
{
    // 06/12/2026 — «Chấm công – Thu nhập › Tổng thu nhập» trong phân hệ Lương (theo ảnh mẫu chủ dự án).
    // Quyền: dùng chung quyền phân hệ Lương (?sbph=luong → LuongController / Payroll), không tạo quyền mới.
    // Dữ liệu: /Luong/TncnApi/tong-thu-nhap (kiểm quyền xem) → BE api/thuetncn/tong-thu-nhap → sp_HR_Luong_TongThuNhap (chỉ đọc).
    // Lối vào: hub /Luong (③ Tổng hợp · Phát hành), menu cửa sổ Lương (sb-luong.js), phân hệ Nhân sự nhóm «03. Chấm công – Thu nhập»
    // (sb-phanhe-ts-ns.js); trên màn có tab sang Chấm công · Tiền lương (Sổ lương) · Tiền công · Bảo hiểm.
    // Tham số URL: tu, den (yyyy-MM-dd), dt (NS01…), pb, ns, bang (phong|nhom|canhan).
    public partial class LuongController
    {
        [HttpGet]
        public IActionResult TongThuNhap()
        {
            if (string.IsNullOrWhiteSpace(Request.Query["sbph"]))
                return Redirect(Request.PathBase + Request.Path + Request.QueryString.Add("sbph", "luong"));
            return View("~/Views/Luong/TongThuNhap.cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());
        }

        // 06/12/2026 — tab «Chấm công» (ảnh mẫu 2): bảng công tháng Vào/Ra từng ngày + 6 thẻ. DÙNG LẠI bảng công tháng sẵn có
        // (/ChamCongNhanVien/ChamNhanhApi/bc-thang → sp_CL_CHAMNHANH → HR_CONG_THANG, cùng nguồn chốt 3 cấp; phạm vi người xem kiểm trong SP).
        // Sửa ô / duyệt / chốt vẫn ở cửa sổ Chấm công nhanh › Bảng công (nút «Duyệt · chốt công»). Không SQL mới.
        [HttpGet]
        public IActionResult ChamCongThang()
        {
            if (string.IsNullOrWhiteSpace(Request.Query["sbph"]))
                return Redirect(Request.PathBase + Request.Path + Request.QueryString.Add("sbph", "luong"));
            return View("~/Views/Luong/ChamCongThang.cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());
        }

        // 11/12/2026 — «Mô tả smartbee» hình 45: Tiền lương › NHẬP GIỜ CÔNG OT (+ hình 42 «Duyệt OT»). Chỉ đọc giờ OT khai ở việc con theo luồng
        // Quản lý công việc (duyệt / sửa vẫn ở popup công việc — không tạo luồng duyệt mới). Dữ liệu /Luong/TncnApi/ot-ds (quyền xem phân hệ Lương)
        // → sp_HR_OT_DanhSach (DOCUMENTS/NhanSu/Luong/luong_giocong_ot_11-12.sql). Tham số URL: thang (yyyy-MM), tt (DUYET|CHO).
        [HttpGet]
        public IActionResult GioOT()
        {
            if (string.IsNullOrWhiteSpace(Request.Query["sbph"]))
                return Redirect(Request.PathBase + Request.Path + Request.QueryString.Add("sbph", "luong"));
            ViewBag.CcTnTab = "tienluong";
            return View("~/Views/Luong/GioOT.cshtml", GetPhanQuyen() ?? new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen());
        }
    }
}
