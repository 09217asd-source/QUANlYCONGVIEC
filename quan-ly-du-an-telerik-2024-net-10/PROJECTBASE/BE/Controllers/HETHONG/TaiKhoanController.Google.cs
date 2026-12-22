using BE.Helper;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using System.IdentityModel.Tokens.Jwt;

namespace BE.Controllers.HETHONG
{
    /// <summary>
    /// 12/12/2026 — «Đăng nhập với Google» + liên kết tài khoản (BE/Helper/GoogleDangNhap.cs, DOCUMENTS/HeThong/dangnhap_google_chanphien_12-12.sql).
    /// Không tự tạo tài khoản từ Google; tài khoản khoá / nghỉ việc bị chặn ở đăng nhập Google, liên kết và mỗi request (KiemPhienTaiKhoan).
    /// Quyền: lệnh của chính mình = NONE (lấy tài khoản từ token, không nhận Id); quản trị liên kết = quyền màn Tài khoản (Xem / Cập nhật) sẵn có;
    /// cấu hình = chỉ admin / ceo thật (không «làm thay»).
    /// </summary>
    public partial class TaiKhoanController
    {
        public class GoogleMaRequest { public string? Code { get; set; } public string? RedirectUri { get; set; } public string? CodeVerifier { get; set; } public string? Nonce { get; set; } }
        public class GooglePhieuRequest { public string? Phieu { get; set; } }
        public class GoogleHuyRequest { public Guid? TaiKhoanId { get; set; } public string? LyDo { get; set; } }
        public class GoogleCauHinhRequest { public bool Bat { get; set; } public string? ClientId { get; set; } public string? ClientSecret { get; set; } public string? Hd { get; set; } public bool ChanPhienKhoa { get; set; } = true; }

        private Guid? IdNguoiThat()
        {
            var v = HttpContext.User?.Claims.FirstOrDefault(c => c.Type == JwtRegisteredClaimNames.Name)?.Value;
            return Guid.TryParse(v, out var g) ? g : null;
        }
        private string TenNguoi() => HttpContext.User?.Identity?.Name ?? "";
        private IActionResult Loi(string m) => Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.NotImplemented, m));

        /// <summary>Trang đăng nhập hỏi: có hiện nút Google không (không trả Secret).</summary>
        [HttpPost, Route("google-cauhinh"), AllowAnonymous]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GoogleCauHinh()
        {
            var ch = GoogleDangNhap.DocCauHinh(HttpContext);
            return Ok(new ApiOkResponse(new { Bat = ch.CoTheDung, ClientId = ch.CoTheDung ? ch.ClientId : null, Hd = ch.CoTheDung ? ch.Hd : null }));
        }

        /// <summary>Bước cổng: đổi mã Google → phiếu đăng nhập (120 giây, một lần, gắn tên miền).</summary>
        [HttpPost, Route("google-xacthuc"), AllowAnonymous]
        [AttributePermission(Action = ActionType.NONE)]
        public async Task<IActionResult> GoogleXacThuc(GoogleMaRequest r)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(r?.Code) || string.IsNullOrWhiteSpace(r.CodeVerifier) || string.IsNullOrWhiteSpace(r.Nonce) || !GoogleDangNhap.RedirectHopLe(r.RedirectUri))
                    throw new Exception("Yêu cầu đăng nhập Google không hợp lệ.");
                var dt = await GoogleDangNhap.DoiMaAsync(GoogleDangNhap.DocCauHinh(HttpContext), r.Code!, r.RedirectUri!, r.CodeVerifier!, r.Nonce!);
                return Ok(new ApiOkResponse(new { Phieu = GoogleDangNhap.KyPhieu(HttpContext, dt), dt.Email }));
            }
            catch (Exception ex) { LogError("google-xacthuc", ex); return Loi(ex.Message); }
        }

        /// <summary>Đăng nhập bằng phiếu: tìm tài khoản đã liên kết → kiểm còn hoạt động → cấp JWT như đăng nhập mật khẩu.</summary>
        [HttpPost, Route("google-dangnhap"), AllowAnonymous]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GoogleDangNhapPhieu(GooglePhieuRequest r)
        {
            string? sub = null, email = null;
            try
            {
                if (!GoogleDangNhap.DocCauHinh(HttpContext).CoTheDung) throw new Exception("Đăng nhập Google chưa được bật trên hệ thống.");
                var dt = GoogleDangNhap.KiemPhieu(HttpContext, r?.Phieu); sub = dt.Sub; email = dt.Email;
                var tk = GoogleDangNhap.ChaySp(HttpContext, "dbo.sp_HT_Google_Tim", ("@iSub", dt.Sub)).FirstOrDefault();
                if (tk == null)
                {
                    GoogleDangNhap.ChaySp(HttpContext, "dbo.sp_HT_Google_GhiLog", ("@iHanhDong", "TUCHOI"), ("@iSub", sub), ("@iEmail", email), ("@iGhiChu", "Chưa liên kết"));
                    throw new Exception("Tài khoản Google này chưa được liên kết với nhân sự nào trên hệ thống. Vui lòng đăng nhập bằng tài khoản nội bộ được cấp để thực hiện liên kết.");
                }
                var id = tk.Value<Guid>("TaiKhoanId");
                var kq = KiemPhienTaiKhoanMiddleware.Kiem(HttpContext, id, boQuaNho: true);
                if (KiemPhienTaiKhoanMiddleware.BiChan(kq))   // khoá luôn bị chặn trong DangNhapTheoTaiKhoan; nghỉ việc theo công tắc chặn phiên
                {
                    GoogleDangNhap.ChaySp(HttpContext, "dbo.sp_HT_Google_GhiLog", ("@iTaiKhoanId", id), ("@iHanhDong", "TUCHOI"), ("@iSub", sub), ("@iEmail", email), ("@iGhiChu", kq.LyDo));
                    throw new Exception(KiemPhienTaiKhoanMiddleware.THONG_DIEP);
                }
                var kqDn = _service.DangNhapTheoTaiKhoan(id);
                if (kqDn.Error) throw new Exception(kqDn.Message);
                GoogleDangNhap.ChaySp(HttpContext, "dbo.sp_HT_Google_GhiLog", ("@iTaiKhoanId", id), ("@iHanhDong", "DANGNHAP"), ("@iSub", sub), ("@iEmail", email), ("@iNguoi", kqDn.Data.UserName));
                log4net.GlobalContext.Properties["UserName"] = kqDn.Data.UserName;
                LogInfo(kqDn.Data.UserName + " / Login Google", new Exception(email));
                return Ok(new ApiOkResponse(kqDn.Data));
            }
            catch (Exception ex) { LogError("google-dangnhap " + email, ex); return Loi(ex.Message); }
        }

        /// <summary>Liên kết Google vào tài khoản ĐANG đăng nhập (người thật, không «làm thay»).</summary>
        [HttpPost, Route("google-lienket")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GoogleLienKet(GooglePhieuRequest r)
        {
            try
            {
                if (HttpContext.Items[UyQuyenLamThayMiddleware.KHOA] != null) throw new Exception("Không liên kết Google khi đang làm thay — dùng tài khoản của bạn.");
                var id = IdNguoiThat() ?? throw new Exception("Vui lòng đăng nhập.");
                var dt = GoogleDangNhap.KiemPhieu(HttpContext, r?.Phieu);
                var kq = KiemPhienTaiKhoanMiddleware.Kiem(HttpContext, id, boQuaNho: true);
                if (KiemPhienTaiKhoanMiddleware.BiChan(kq)) throw new Exception(KiemPhienTaiKhoanMiddleware.THONG_DIEP);
                var lk = GoogleDangNhap.ChaySp(HttpContext, "dbo.sp_HT_Google_LienKet", ("@iTaiKhoanId", id), ("@iSub", dt.Sub), ("@iEmail", dt.Email), ("@iNguoi", TenNguoi())).FirstOrDefault();
                if (lk?.Value<string>("KetQua") != "OK") throw new Exception(lk?.Value<string>("ThongBao") ?? "Không liên kết được.");
                return Ok(new ApiOkResponse(new { dt.Email }));
            }
            catch (Exception ex) { LogError("google-lienket", ex); return Loi(ex.Message); }
        }

        [HttpPost, Route("google-trangthai")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GoogleTrangThai()
        {
            try
            {
                var id = IdNguoiThat() ?? throw new Exception("Vui lòng đăng nhập.");
                var r = GoogleDangNhap.ChaySp(HttpContext, "dbo.sp_HT_Google_TrangThai", ("@iTaiKhoanId", id)).FirstOrDefault();
                var bat = GoogleDangNhap.DocCauHinh(HttpContext).CoTheDung;
                if (r == null) return Ok(new ApiOkResponse(new { Bat = false, DaLienKet = false }));
                r["Bat"] = bat;
                return Ok(new ApiOkResponse(GoogleDangNhap.Thuong(r)));
            }
            catch (Exception) { return Ok(new ApiOkResponse(new { Bat = false, DaLienKet = false })); }   // thiếu SQL → coi như tắt
        }

        [HttpPost, Route("google-huy")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GoogleHuy()
        {
            try
            {
                if (HttpContext.Items[UyQuyenLamThayMiddleware.KHOA] != null) throw new Exception("Không huỷ liên kết khi đang làm thay.");
                var id = IdNguoiThat() ?? throw new Exception("Vui lòng đăng nhập.");
                GoogleDangNhap.ChaySp(HttpContext, "dbo.sp_HT_Google_Huy", ("@iTaiKhoanId", id), ("@iNguoi", TenNguoi()), ("@iLyDo", "Tự huỷ"), ("@iAdmin", false));
                return Ok(new ApiOkResponse(true));
            }
            catch (Exception ex) { LogError("google-huy", ex); return Loi(ex.Message); }
        }

        // ---------------- quản trị liên kết (quyền màn Tài khoản sẵn có) ----------------
        [HttpPost, Route("google-ds")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult GoogleDs()
        {
            try { return Ok(new ApiOkResponse(GoogleDangNhap.ChaySp(HttpContext, "dbo.sp_HT_Google_Ds").Select(GoogleDangNhap.Thuong).ToList())); }
            catch (Exception ex) { LogError("google-ds", ex); return Loi("Chưa đọc được danh sách liên kết Google."); }
        }

        [HttpPost, Route("google-huy-admin")]
        [AttributePermission(Action = ActionType.CAPNHAT)]
        public IActionResult GoogleHuyAdmin(GoogleHuyRequest r)
        {
            try
            {
                if (r?.TaiKhoanId == null || r.TaiKhoanId == Guid.Empty) throw new Exception("Thiếu tài khoản.");
                GoogleDangNhap.ChaySp(HttpContext, "dbo.sp_HT_Google_Huy", ("@iTaiKhoanId", r.TaiKhoanId), ("@iNguoi", TenNguoi()), ("@iLyDo", string.IsNullOrWhiteSpace(r.LyDo) ? "Quản trị huỷ" : r.LyDo), ("@iAdmin", true));
                return Ok(new ApiOkResponse(true));
            }
            catch (Exception ex) { LogError("google-huy-admin", ex); return Loi(ex.Message); }
        }

        // ---------------- cấu hình: chỉ admin / ceo thật ----------------
        [HttpPost, Route("google-cauhinh-doc")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GoogleCauHinhDoc()
        {
            if (!AttributePermission.LaAdminCeoThat(HttpContext)) return Loi("Chỉ admin / ceo cấu hình đăng nhập Google.");
            var ch = GoogleDangNhap.DocCauHinh(HttpContext);
            return Ok(new ApiOkResponse(new
            {
                ch.Bat, ch.ClientId, ch.Hd, ch.ChanPhienKhoa, ch.NgaySua, ch.NguoiSua, ch.SoLienKet, ch.TuMayChu,
                CoSecret = !string.IsNullOrWhiteSpace(ch.Secret)
            }));
        }

        [HttpPost, Route("google-cauhinh-luu")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult GoogleCauHinhLuu(GoogleCauHinhRequest r)
        {
            try
            {
                if (!AttributePermission.LaAdminCeoThat(HttpContext)) throw new Exception("Chỉ admin / ceo cấu hình đăng nhập Google.");
                if (r == null) throw new Exception("Thiếu dữ liệu.");
                var id = (r.ClientId ?? "").Trim();
                if (id.Length > 0 && !id.EndsWith(".apps.googleusercontent.com", StringComparison.OrdinalIgnoreCase)) throw new Exception("Client ID phải có dạng …apps.googleusercontent.com.");
                string? secMa = null;
                if (!string.IsNullOrWhiteSpace(r.ClientSecret))
                    secMa = HttpContext.RequestServices.GetRequiredService<ENCRYPT.IEncryptDecrypt>().EncryptText(r.ClientSecret.Trim());
                var cu = GoogleDangNhap.DocCauHinh(HttpContext);
                if (r.Bat && (id.Length == 0 || (secMa == null && string.IsNullOrWhiteSpace(cu.Secret))))
                    throw new Exception("Cần Client ID và Client Secret trước khi bật.");
                GoogleDangNhap.ChaySp(HttpContext, "dbo.sp_HT_DangNhapGoogle_CauHinh_Luu", ("@iNguoi", TenNguoi()), ("@iBat", r.Bat), ("@iClientId", id),
                    ("@iSecretMaHoa", secMa), ("@iHd", r.Hd), ("@iChanPhienKhoa", r.ChanPhienKhoa));
                GoogleDangNhap.XoaNhoCauHinh(HttpContext);
                return Ok(new ApiOkResponse(true));
            }
            catch (Exception ex) { LogError("google-cauhinh-luu", ex); return Loi(ex.Message); }
        }

        [HttpPost, Route("google-cauhinh-kiemtra")]
        [AttributePermission(Action = ActionType.NONE)]
        public async Task<IActionResult> GoogleCauHinhKiemTra(GoogleCauHinhRequest r)
        {
            if (!AttributePermission.LaAdminCeoThat(HttpContext)) return Loi("Chỉ admin / ceo cấu hình đăng nhập Google.");
            var cu = GoogleDangNhap.DocCauHinh(HttpContext);
            var id = string.IsNullOrWhiteSpace(r?.ClientId) ? cu.ClientId : r.ClientId.Trim();
            var sec = string.IsNullOrWhiteSpace(r?.ClientSecret) ? cu.Secret : r.ClientSecret.Trim();
            if (string.IsNullOrWhiteSpace(id) || string.IsNullOrWhiteSpace(sec)) return Loi("Nhập Client ID và Client Secret để kiểm tra.");
            var (dung, tb) = await GoogleDangNhap.KiemTraAsync(id!, sec!);
            return Ok(new ApiOkResponse(new { Dung = dung, ThongBao = tb }));
        }
    }
}
