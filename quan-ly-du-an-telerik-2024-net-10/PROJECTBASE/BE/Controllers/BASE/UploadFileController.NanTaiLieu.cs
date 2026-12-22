using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.BASE;
using MODELS.COMMON;
using REPONSITORY.HETHONG.NANTAILIEU;

namespace BE.Controllers.BASE
{
    /* 06/12/2026 — CHỈNH SỬA & LƯU TỆP TÀI LIỆU (ẢNH + PDF NHIỀU TRANG) ngay trong trình xem tệp chung.
       Lõi: REPONSITORY.HETHONG.NANTAILIEU.NanTaiLieu (OpenCvSharp4 + Docnet.Core + PdfSharpCore).
       Quyền (không tạo quyền mới): quản trị / ceo / người được CEO uỷ quyền hồ sơ, hoặc người tạo bản ghi chứa tệp (vw_HT_HOSO_TEP) — IHoSoTepDbService.SuaDuocTepDuongDan.
       Người khác chỉ xem (FE không hiện nút «Chỉnh sửa»; mọi lệnh ở đây kiểm lại).
       Lưu đè: bản đang dùng được chép vào Files/_PhienBanTep/<mã>/vN.ext + lichsu.json (ai / lúc / lý do) → «Phiên bản» → phục hồi theo lần (không mất gì).
       Tệp chỉ nằm trong wwwroot BE (đường dẫn «Files/…»); tệp lưu trong DB / ổ FE chưa hỗ trợ. */
    public partial class UploadFileController
    {
        public class NanYeuCau
        {
            public string? File { get; set; }
            public int Trang { get; set; }
            public double[]? Goc { get; set; }
            public int Xoay { get; set; }
            public string? CheDo { get; set; }
            /// <summary>Lưu: danh sách chỉnh từng trang.</summary>
            public List<ChinhTrang>? DsTrang { get; set; }
            /// <summary>Lưu: «DE» = lưu đè (giữ bản cũ làm phiên bản) · «TAI» = trả nội dung để tải về, không ghi máy chủ.</summary>
            public string? Kieu { get; set; }
            /// <summary>Tải về: «goc» (cùng định dạng) · «pdf» · «jpg».</summary>
            public string? DinhDang { get; set; }
            public string? LyDo { get; set; }
            public int PhienBan { get; set; }
        }

        private static readonly string _khoNan = Path.Combine(Path.GetTempPath(), "smartbee-nan");

        /// <summary>Đường dẫn thật trong wwwroot + đường dẫn tương đối chuẩn hoá; lỗi → thông báo.</summary>
        private (string? That, string? TuongDoi, string? Loi) TepNan(string? file)
        {
            var goc = Path.GetFullPath(_webHostEnvironment.WebRootPath).TrimEnd(Path.DirectorySeparatorChar) + Path.DirectorySeparatorChar;
            var tg = (file ?? "").Trim().Replace('\\', '/').TrimStart('~').TrimStart('/');
            if (tg.StartsWith("wwwroot/", StringComparison.OrdinalIgnoreCase)) tg = tg.Substring(8);
            if (tg.Length == 0) return (null, null, "Chưa chọn tệp.");
            string duong;
            try { duong = Path.GetFullPath(Path.Combine(goc, tg)); } catch { return (null, null, "Đường dẫn tệp không hợp lệ."); }
            if (!duong.StartsWith(goc, StringComparison.OrdinalIgnoreCase)) return (null, null, "Đường dẫn tệp không hợp lệ.");
            if (tg.StartsWith(NanTaiLieu.THU_MUC_PHIENBAN + "/", StringComparison.OrdinalIgnoreCase)) return (null, null, "Không chỉnh sửa trực tiếp bản lưu phiên bản.");
            try { MODELS.COMMON.KhoTepDoc.KhoiPhucTaiCho(duong); } catch { }   // 16/12/2026: tệp đã tối ưu (kho tệp thông minh) → trả tệp về chỗ cũ trước khi chỉnh sửa
            var tep = TimTep(duong);
            if (tep == null) return (null, null, "Không tìm thấy tệp trên máy chủ.");
            if (!NanTaiLieu.HoTro(tep.Name)) return (null, null, "Chỉ chỉnh sửa được ảnh JPG / PNG và tệp PDF.");
            if (tep.Length > NanTaiLieu.TOI_DA) return (null, null, "Tệp lớn hơn 60 MB — chưa chỉnh sửa trực tuyến được.");
            return (tep.FullName, tep.FullName.Substring(goc.Length).Replace('\\', '/'), null);
        }
        private bool SuaDuoc(string tuongDoi) => HttpContext.RequestServices.GetRequiredService<REPONSITORY.DUAN.HOSODUAN.IHoSoTepDbService>().SuaDuocTepDuongDan(tuongDoi);
        private IActionResult NanLoi(string tin) => Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, tin));
        private IActionResult NanXong(object duLieu) => Ok(new ApiOkResponse(duLieu));
        private IActionResult NanThu(string ten, Func<IActionResult> f)
        {
            try { return f(); }
            catch (ArgumentException ex) { return NanLoi(ex.Message); }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity?.Name, "Lỗi " + ten), ex);
                var tv = ex is TypeInitializationException or DllNotFoundException || ex.InnerException is DllNotFoundException ? NanTaiLieu.KiemThuVien() : null;
                return NanLoi(tv ?? "Không xử lý được tệp: " + ex.Message);
            }
        }

        /// <summary>Có hiện nút «Chỉnh sửa» không (nhẹ — không nạp OpenCV).</summary>
        [HttpPost, Route("nan-quyen")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult NanQuyen(NanYeuCau r) => NanThu("NanQuyen", () =>
        {
            var (that, tg, loi) = TepNan(r?.File);
            if (loi != null) return NanXong(new { SuaDuoc = false, Ly = loi });
            return NanXong(new { SuaDuoc = SuaDuoc(tg!), File = tg });
        });

        /// <summary>Mở tệp để chỉnh: số trang, loại, phiên bản cũ.</summary>
        [HttpPost, Route("nan-mo")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult NanMo(NanYeuCau r) => NanThu("NanMo", () =>
        {
            var (that, tg, loi) = TepNan(r?.File); if (loi != null) return NanLoi(loi);
            if (!SuaDuoc(tg!)) return NanLoi("Chỉ người tải tệp lên (người tạo hồ sơ chứa tệp), CEO hoặc người được uỷ quyền mới chỉnh sửa được tệp này — bạn vẫn xem được.");
            var tv = NanTaiLieu.KiemThuVien(); if (tv != null) return NanLoi(tv);
            var so = NanTaiLieu.SoTrang(that!);
            if (so > NanTaiLieu.TOI_DA_TRANG) return NanLoi("Tài liệu quá " + NanTaiLieu.TOI_DA_TRANG + " trang — chưa chỉnh sửa trực tuyến được.");
            var fi = new FileInfo(that!);
            return NanXong(new { File = tg, Ten = fi.Name, Loai = NanTaiLieu.LaPdf(that!) ? "pdf" : "anh", SoTrang = so, KichThuoc = fi.Length, Sua = fi.LastWriteTimeUtc.Ticks,
                PhienBan = NanTaiLieu.DsPhienBan(_webHostEnvironment.WebRootPath, tg!).OrderByDescending(x => x.PhienBan) });
        });

        /// <summary>Ảnh một trang (JPEG, cạnh dài 1600) để kéo 4 góc — có bộ nhớ đệm theo tệp + lần sửa.</summary>
        [HttpGet, Route("nan-trang")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult NanTrang(string file, int trang)
        {
            try
            {
                var (that, tg, loi) = TepNan(file); if (loi != null) return Content400(loi);
                if (!SuaDuoc(tg!)) return new ContentResult { StatusCode = 403, Content = "Bạn không có quyền chỉnh sửa tệp này.", ContentType = "text/plain; charset=utf-8" };
                var fi = new FileInfo(that!);
                var khoa = Convert.ToHexString(System.Security.Cryptography.SHA256.HashData(System.Text.Encoding.UTF8.GetBytes(that!.ToLowerInvariant() + "|" + fi.Length + "|" + fi.LastWriteTimeUtc.Ticks + "|" + trang)))[..40];
                var ban = Path.Combine(_khoNan, khoa + ".jpg");
                if (!System.IO.File.Exists(ban))
                {
                    Directory.CreateDirectory(_khoNan);
                    using var m = NanTaiLieu.DocTrang(that, trang, NanTaiLieu.CANH_XEM);
                    var tam = ban + "." + Guid.NewGuid().ToString("N")[..6];
                    System.IO.File.WriteAllBytes(tam, NanTaiLieu.MaHoa(m, ".jpg", 88)); System.IO.File.Move(tam, ban, true);
                    foreach (var t in new DirectoryInfo(_khoNan).GetFiles()) if (t.LastWriteTimeUtc < DateTime.UtcNow.AddDays(-2)) try { t.Delete(); } catch { }
                }
                Response.Headers["Cache-Control"] = "private,max-age=600";
                return PhysicalFile(ban, "image/jpeg");
            }
            catch (ArgumentException ex) { return Content400(ex.Message); }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / {1}", HttpContext.User.Identity?.Name, "Lỗi NanTrang"), ex);
                return Content400(NanTaiLieu.KiemThuVien() ?? "Không đọc được trang tài liệu.");
            }
        }

        /// <summary>Tự nhận 4 góc tài liệu trên một trang.</summary>
        [HttpPost, Route("nan-goc")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult NanGoc(NanYeuCau r) => NanThu("NanGoc", () =>
        {
            var (that, tg, loi) = TepNan(r?.File); if (loi != null) return NanLoi(loi);
            if (!SuaDuoc(tg!)) return NanLoi("Bạn không có quyền chỉnh sửa tệp này.");
            using var m = NanTaiLieu.DocTrang(that!, r!.Trang, NanTaiLieu.CANH_XEM);
            var (goc, tuNhan) = NanTaiLieu.TimGoc(m);
            return NanXong(new { Trang = r.Trang, Goc = goc, TuNhan = tuNhan, Rong = m.Width, Cao = m.Height });
        });

        /// <summary>Xem trước kết quả sau khi nắn (JPEG base64).</summary>
        [HttpPost, Route("nan-xem-truoc")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult NanXemTruoc(NanYeuCau r) => NanThu("NanXemTruoc", () =>
        {
            var (that, tg, loi) = TepNan(r?.File); if (loi != null) return NanLoi(loi);
            if (!SuaDuoc(tg!)) return NanLoi("Bạn không có quyền chỉnh sửa tệp này.");
            var b = NanTaiLieu.XemTruoc(that!, new ChinhTrang { Trang = r!.Trang, Goc = r.Goc, Xoay = r.Xoay, CheDo = r.CheDo });
            return NanXong(new { Anh = Convert.ToBase64String(b) });
        });

        /// <summary>Lưu: «DE» ghi đè tệp (bản cũ thành phiên bản) · «TAI» trả tệp đã sửa để tải về.</summary>
        [HttpPost, Route("nan-luu")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult NanLuu(NanYeuCau r) => NanThu("NanLuu", () =>
        {
            var (that, tg, loi) = TepNan(r?.File); if (loi != null) return NanLoi(loi);
            if (!SuaDuoc(tg!)) return NanLoi("Chỉ người tải tệp lên (người tạo hồ sơ chứa tệp), CEO hoặc người được uỷ quyền mới lưu được tệp này.");
            var ds = (r!.DsTrang ?? new List<ChinhTrang>()).Where(x => x != null).ToList();
            var duoiGoc = Path.GetExtension(that!).ToLowerInvariant();
            var nguoi = HttpContext.User.Identity?.Name;
            if (string.Equals(r.Kieu, "TAI", StringComparison.OrdinalIgnoreCase))
            {
                var dd = (r.DinhDang ?? "goc").ToLowerInvariant();
                var duoi = dd == "pdf" ? ".pdf" : dd == "jpg" ? ".jpg" : duoiGoc;
                var b = NanTaiLieu.ApDung(that!, ds, duoi, r.Trang);
                var ten = Path.GetFileNameWithoutExtension(that!) + "_da-chinh" + (duoi == ".pdf" || !NanTaiLieu.LaPdf(that!) ? "" : "_trang" + (r.Trang + 1)) + duoi;
                return NanXong(new { Ten = ten, LoaiFile = duoi == ".pdf" ? "application/pdf" : duoi == ".png" ? "image/png" : "image/jpeg", NoiDungBase64 = Convert.ToBase64String(b) });
            }
            if (!ds.Any(x => x.CoChinh)) return NanLoi("Chưa có chỉnh sửa nào để lưu.");
            var lyDo = string.IsNullOrWhiteSpace(r.LyDo) ? "Chỉnh sửa (nắn / xoay / làm nét)" : r.LyDo.Trim();
            if (lyDo.Length > 500) lyDo = lyDo[..500];
            // tính kết quả TRƯỚC (lỗi thì không đụng tệp), rồi mới chép bản cũ và ghi đè
            var moi = NanTaiLieu.ApDung(that!, ds, duoiGoc, 0);
            var v = NanTaiLieu.LuuPhienBan(_webHostEnvironment.WebRootPath, tg!, that!, nguoi, lyDo);
            var tam = that + "." + Guid.NewGuid().ToString("N")[..8] + ".tam";
            System.IO.File.WriteAllBytes(tam, moi); System.IO.File.Move(tam, that!, true);
            NanGhi(nguoi, "Chỉnh sửa tệp " + tg + " — bản cũ v" + v);
            return NanXong(new { PhienBanCu = v, KichThuoc = moi.LongLength, SoTrang = NanTaiLieu.SoTrang(that!) });
        });

        [HttpPost, Route("nan-phien-ban")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult NanPhienBan(NanYeuCau r) => NanThu("NanPhienBan", () =>
        {
            var (that, tg, loi) = TepNan(r?.File); if (loi != null) return NanLoi(loi);
            if (!SuaDuoc(tg!)) return NanLoi("Bạn không có quyền xem phiên bản của tệp này.");
            return NanXong(NanTaiLieu.DsPhienBan(_webHostEnvironment.WebRootPath, tg!).OrderByDescending(x => x.PhienBan));
        });

        [HttpPost, Route("nan-phuc-hoi")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult NanPhucHoi(NanYeuCau r) => NanThu("NanPhucHoi", () =>
        {
            var (that, tg, loi) = TepNan(r?.File); if (loi != null) return NanLoi(loi);
            if (!SuaDuoc(tg!)) return NanLoi("Bạn không có quyền phục hồi tệp này.");
            var v = NanTaiLieu.PhucHoi(_webHostEnvironment.WebRootPath, tg!, that!, r!.PhienBan, HttpContext.User.Identity?.Name);
            NanGhi(HttpContext.User.Identity?.Name, "Phục hồi tệp " + tg + " về v" + r.PhienBan + " — bản đang dùng lưu thành v" + v);
            return NanXong(new { PhienBanCu = v });
        });

        private void NanGhi(string? nguoi, string tin) => LogWarn(string.Format("{0} / {1}", nguoi, tin));   // nhật ký log4net (lịch sử chi tiết ở lichsu.json của tệp)
    }
}
