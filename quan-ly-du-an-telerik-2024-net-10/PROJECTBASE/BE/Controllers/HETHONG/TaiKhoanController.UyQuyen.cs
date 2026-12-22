using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using REPONSITORY.HETHONG.UYQUYEN;
using System.IdentityModel.Tokens.Jwt;

namespace BE.Controllers.HETHONG
{
    // 06/12/2026 — UỶ QUYỀN TÀI KHOẢN: mọi tài khoản dùng được (không thêm quyền mới → ActionType.NONE, kiểm theo người đăng nhập trong SP).
    // Người đăng nhập luôn lấy từ token (claim "name"), không nhận từ trình duyệt. Khi đang «làm thay» các lệnh uyquyen-* bị
    // UyQuyenLamThayMiddleware chặn → không uỷ quyền tiếp / sửa uỷ quyền bằng danh tính người khác.
    // Thiết kế: DOCUMENTS/HeThong/UyQuyen_TaiKhoan_06-12.md · SQL DOCUMENTS/HeThong/uyquyen_taikhoan_06-12.sql
    public partial class TaiKhoanController
    {
        public class UyQuyenIdRequest { public Guid? Id { get; set; } public string? LyDo { get; set; } public string? Loai { get; set; } public string? TuKhoa { get; set; } }

        private IUyQuyenService UqSvc => HttpContext.RequestServices.GetRequiredService<IUyQuyenService>();
        private Guid NguoiThat()
        {
            if (HttpContext.Items[UyQuyenLamThayMiddleware.KHOA] != null) throw new UyQuyenException("Đang làm thay — thoát chế độ làm thay để quản lý uỷ quyền.");
            var v = User.Claims.FirstOrDefault(c => c.Type == JwtRegisteredClaimNames.Name)?.Value;
            return Guid.TryParse(v, out var g) ? g : throw new UyQuyenException("Vui lòng đăng nhập.");
        }
        private IActionResult UqChay(Func<object?> viec, string ten)
        {
            try { return Ok(new ApiOkResponse(viec() ?? "")); }
            catch (UyQuyenException ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.BadRequest, ex.Message)); }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity?.Name, "Lỗi " + ten), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Lỗi hệ thống khi xử lý uỷ quyền."));
            }
        }

        [HttpPost, Route("uyquyen-danh-sach")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult UyQuyenDanhSach(UyQuyenIdRequest r) => UqChay(() => UqSvc.DanhSach(NguoiThat(), r?.Loai ?? "CAP"), "UyQuyenDanhSach");

        [HttpPost, Route("uyquyen-chi-tiet")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult UyQuyenChiTiet(UyQuyenIdRequest r) => UqChay(() => UqSvc.ChiTiet(NguoiThat(), r?.Id ?? Guid.Empty), "UyQuyenChiTiet");

        [HttpPost, Route("uyquyen-luu")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult UyQuyenLuu(UyQuyenLuuRequest r) => UqChay(() =>
        {
            if (r == null) throw new UyQuyenException("Thiếu thông tin uỷ quyền.");
            return UqSvc.Luu(NguoiThat(), r);
        }, "UyQuyenLuu");

        [HttpPost, Route("uyquyen-thu-hoi")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult UyQuyenThuHoi(UyQuyenIdRequest r) => UqChay(() => UqSvc.ThuHoi(NguoiThat(), r?.Id ?? Guid.Empty, r?.LyDo), "UyQuyenThuHoi");

        [HttpPost, Route("uyquyen-quyen-cua-toi")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult UyQuyenQuyenCuaToi() => UqChay(() => UqSvc.QuyenCuaToi(NguoiThat()), "UyQuyenQuyenCuaToi");

        [HttpPost, Route("uyquyen-tai-khoan")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult UyQuyenTaiKhoan(UyQuyenIdRequest r) => UqChay(() => UqSvc.TaiKhoan(NguoiThat(), r?.TuKhoa), "UyQuyenTaiKhoan");

        [HttpPost, Route("uyquyen-nhat-ky")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult UyQuyenNhatKy(UyQuyenIdRequest r) => UqChay(() => UqSvc.NhatKy(NguoiThat(), r?.Id), "UyQuyenNhatKy");

        /// <summary>Bật «làm thay cho X»: kiểm uỷ quyền (đọc mới, không dùng bộ nhớ) + ghi nhật ký BATDAU. FE lưu lựa chọn rồi gửi header X-SB-LAMTHAY.</summary>
        [HttpPost, Route("uyquyen-bat-lam-thay")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult UyQuyenBatLamThay(UyQuyenIdRequest r) => UqChay(() =>
        {
            var that = NguoiThat(); var cho = r?.Id ?? Guid.Empty;
            UyQuyenService.XoaNho(that);
            var lt = UqSvc.KiemLamThay(that, cho) ?? throw new UyQuyenException("Bạn không được uỷ quyền làm thay cho tài khoản này (cần uỷ quyền toàn bộ + cho làm thay, còn hạn).");
            UqSvc.GhiNhatKy(lt.UyQuyenId, that, User.Identity?.Name, cho, lt.LamThayChoUser, "BATDAU", "/api/taikhoan/uyquyen-bat-lam-thay", null, HttpContext.Connection.RemoteIpAddress?.ToString());
            return new { NguoiUyQuyenId = cho.ToString(), lt.LamThayChoUser, lt.LamThayChoTen, lt.DenNgay };
        }, "UyQuyenBatLamThay");

        [HttpPost, Route("uyquyen-tat-lam-thay")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult UyQuyenTatLamThay(UyQuyenIdRequest r) => UqChay(() =>
        {
            var that = NguoiThat(); var cho = r?.Id ?? Guid.Empty;
            if (cho != Guid.Empty) UqSvc.GhiNhatKy(null, that, User.Identity?.Name, cho, null, "KETTHUC", "/api/taikhoan/uyquyen-tat-lam-thay", null, HttpContext.Connection.RemoteIpAddress?.ToString());
            return true;
        }, "UyQuyenTatLamThay");

        /// <summary>Hồ sơ tài khoản người ĐƯỢC LÀM THAY (FE GetUser() dùng cho màn «của tôi»). Chỉ trả khi lệnh đang làm thay hợp lệ
        /// (middleware đã kiểm uỷ quyền và đặt Items[KHOA]); không trả token / ảnh chữ ký. Tên bắt đầu «get-» để middleware cho qua.</summary>
        [HttpPost, Route("get-lam-thay-thong-tin")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GetLamThayThongTin() => UqChay(() =>
        {
            if (HttpContext.Items[UyQuyenLamThayMiddleware.KHOA] is not UyQuyenLamThay lt) throw new UyQuyenException("Không ở chế độ làm thay.");
            var r = _service.GetById(new MODELS.GetByIdRequest { Id = lt.LamThayChoId });
            if (r == null || r.Error || r.Data == null) throw new UyQuyenException(r?.Message ?? "Không tìm thấy tài khoản được làm thay.");
            r.Data.Token = null; r.Data.AnhChuKy = null;
            return r.Data;
        }, "GetLamThayThongTin");

        /// <summary>06/12/2026: get-phan-quyen / get-list-menu chỉ trả của CHÍNH người gọi (ceo/admin vẫn xem được người khác);
        /// đang làm thay → get-phan-quyen trả quyền làm thay để FE hiện nút đúng.</summary>
        private Guid? UqChiCuaMinh(Guid? yeuCau)
        {
            var v = User.Claims.FirstOrDefault(c => c.Type == JwtRegisteredClaimNames.Name)?.Value;
            if (!Guid.TryParse(v, out var minh)) return yeuCau;
            // Đang làm thay (danh tính đã đổi sang X): luôn chỉ của X — kể cả khi X là ceo/admin (không mượn quyền xem người khác)
            if (HttpContext.Items[UyQuyenLamThayMiddleware.KHOA] != null) return minh;
            var ten = (User.Identity?.Name ?? "").Trim().ToLowerInvariant();
            if (yeuCau.HasValue && yeuCau.Value != minh && !global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.CeoHoacCo(HttpContext, "taikhoan_uyquyenquantricontroller") && !global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.LaToanQuyenAdmin(HttpContext)) return minh;   // 12/12/2026: + «Toàn quyền như admin»
            return yeuCau;
        }
    }
}
