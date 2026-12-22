using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.DependencyInjection;
using MODELS.COMMON;
using Newtonsoft.Json.Linq;
using System;
using System.IO;
using System.Linq;
using System.Threading.Tasks;

namespace BE.Controllers.NHOMCHUCNANGQUANLYHETHONG
{
    // 13/12/2026 — ĐỒNG BỘ THÔNG BÁO CÁ NHÂN SANG TELEGRAM 1-1 (BE/Helper/TelegramThongBao.cs, DOCUMENTS/ClaudeMemory/telegram-thongbao-1312.md)
    //  - telegram-cauhinh-* / dangnhap / dangxuat / thulai : admin, ceo hoặc chức năng SYS_MENU «cauhinhhethong_telegramcontroller» (admin bật / tắt).
    //    Bí mật (API Hash, phiên) KHÔNG bao giờ trả về trình duyệt; mã OTP / mật khẩu 2 lớp chỉ chuyển thẳng cho Telegram, không ghi log / DB.
    //  - telegram-nguoinhan : người nhận do QUẢN TRỊ quản lý (chủ dự án 13/12: không để nhân viên tự khai) — danh sách mọi tài khoản đang hoạt động,
    //    số mặc định = SĐT hồ sơ, sửa tên / số / bật tắt nhận, tra lại; dịch vụ nền tự đồng bộ danh bạ (SYS_TELEGRAM_CONFIG.TuDongBo).
    //  - telegram-lienket : «Gửi thử cho tôi» của người quản trị (cũng chỉ quản trị).
    public partial class CauHinhHeThongController
    {
        private bool TgQuanTri => global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.LaQuanTriHoacCeo(HttpContext)
                               || global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.Co(HttpContext, TelegramKetNoi.MA_QUYEN);
        private TelegramKetNoi Tg => HttpContext.RequestServices.GetRequiredService<TelegramKetNoi>();
        private async Task<JObject> TgBody()
        {
            using var sr = new StreamReader(Request.Body, System.Text.Encoding.UTF8);
            var s = await sr.ReadToEndAsync();
            try { return string.IsNullOrWhiteSpace(s) ? new JObject() : JObject.Parse(s); } catch { return new JObject(); }
        }
        private async Task<IActionResult> TgBat(Func<JObject, Task<object>> f, bool quanTri = true)
        {
            try
            {
                if (quanTri && !TgQuanTri) throw new Exception("Chỉ admin, ceo hoặc người được phân chức năng «Cấu hình hệ thống · Telegram» mới dùng được.");
                return Ok(new ApiOkResponse(await f(await TgBody())));
            }
            catch (Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }
        private static string TgS(JToken? t, string k) => t?[k]?.Type is JTokenType.String or JTokenType.Integer or JTokenType.Float or JTokenType.Boolean ? t[k]!.ToString().Trim() : "";
        private static bool TgB(JToken? t, string k, bool md = false) => t?[k]?.Type == JTokenType.Boolean ? t[k]!.Value<bool>() : md;
        private string TgNguoi => (HttpContext.User?.Identity?.Name ?? "").Trim();

        [HttpPost, Route("telegram-cauhinh-doc")][AttributePermission(Action = ActionType.NONE)]
        public Task<IActionResult> TelegramCauHinhDoc() => TgBat(_ => Task.FromResult<object>(TgDoc()));

        private object TgDoc()
        {
            using var cn = Tg.Mo();
            var c = TelegramKetNoi.Ds(cn, @"SELECT IsEnabled, ApiId, CASE WHEN NULLIF(ApiHash, N'') IS NULL THEN 0 ELSE 1 END CoApiHash, AppTitle, ShortName, AppUrl, PhoneNumber,
                    DefaultGroupId, CASE WHEN SessionData IS NULL THEN 0 ELSE 1 END CoPhien, ConnectionStatus, LastConnectedAt, LoaiNhac, SoTinPhut, TuXoaSauNgay, SoMucMoiTin, ChoDocPhut, GuiTu, LoiCuoi, TamDungDen, NguoiSua, NgaySua, GuiBuNgay, GuiBuYeuCau, GuiBuLuc, GuiBuKetQua
                FROM dbo.SYS_TELEGRAM_CONFIG WHERE Id = 1").FirstOrDefault();
            return new
            {
                CauHinh = c,
                DangCho = Tg.DangCho,
                ThongKe = TelegramKetNoi.Ds(cn, @"SELECT
                    (SELECT COUNT(*) FROM dbo.HT_TELEGRAM_HANGDOI WHERE TrangThai IN ('CHO', 'DANGGUI')) Cho,
                    (SELECT COUNT(*) FROM dbo.HT_TELEGRAM_HANGDOI WHERE TrangThai = 'DAGUI' AND GuiLuc >= DATEADD(DAY, -1, GETDATE())) DaGui24h,
                    (SELECT COUNT(*) FROM dbo.HT_TELEGRAM_HANGDOI WHERE TrangThai = 'LOI' AND NgayTao >= DATEADD(DAY, -7, GETDATE())) Loi7Ngay,
                    (SELECT COUNT(*) FROM dbo.HT_TELEGRAM_HANGDOI WHERE TrangThai = 'BOQUA' AND NgayTao >= DATEADD(DAY, -7, GETDATE())) BoQua7Ngay,
                    (SELECT COUNT(*) FROM dbo.HT_TAIKHOAN_TELEGRAM WHERE IsTelegramContactSynced = 1) DaDongBo,
                    (SELECT COUNT(*) FROM dbo.HT_TAIKHOAN_TELEGRAM WHERE NULLIF(TelegramUsername, N'') IS NOT NULL OR NULLIF(TelegramPhone, N'') IS NOT NULL) DaKhaiBao").FirstOrDefault(),
                NhatKy = TelegramKetNoi.Ds(cn, @"SELECT TOP 60 q.Id, q.NgayTao, q.GuiLuc, q.Nguon, q.LoaiNhac, LEFT(q.Title, 160) Title, q.TrangThai, q.GuiToi, q.SoLanThu, q.Loi, q.TelegramMsgId, q.XoaYeuCauLuc, q.XoaLuc, q.XoaNguoi, q.XoaLoi,
                        t.UserName, LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) HoTen
                    FROM dbo.HT_TELEGRAM_HANGDOI q LEFT JOIN dbo.TAIKHOAN t ON t.Id = q.RecipientUserId WHERE q.TrangThai <> 'GOP' ORDER BY q.Id DESC")   // GOP = mục đã gộp vào tin gửi bù
            };
        }

        [HttpPost, Route("telegram-cauhinh-luu")][AttributePermission(Action = ActionType.NONE)]
        public Task<IActionResult> TelegramCauHinhLuu() => TgBat(m =>
        {
            using var cn = Tg.Mo();
            var apiId = int.TryParse(TgS(m, "ApiId"), out var a) && a > 0 ? a : throw new Exception("API ID phải là số dương.");
            var hash = TgS(m, "ApiHash");
            if (hash != "" && !System.Text.RegularExpressions.Regex.IsMatch(hash, "^[0-9a-fA-F]{32}$")) throw new Exception("API Hash là chuỗi 32 ký tự hex (lấy ở my.telegram.org › API development tools).");
            var sdt = TelegramKetNoi.ChuanSdt(TgS(m, "PhoneNumber"));
            if (sdt == "") throw new Exception("Số điện thoại tài khoản gửi không hợp lệ (dạng +84…).");
            long? nhom = null;   // nguyên tắc 13/12: thông báo của ai nhắn riêng người đó — không gửi nhóm chung (cột DefaultGroupId giữ theo đặc tả, luôn trống)
            var loai = string.Join(",", TgS(m, "LoaiNhac").Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries)
                                     .Where(x => System.Text.RegularExpressions.Regex.IsMatch(x, "^[A-Za-z0-9_]{2,50}$")).Select(x => x.ToUpperInvariant()).Distinct());
            if (loai == "") loai = "NHAC,NHACNGAY,TAICHINH,GIAOVIEC,TBNHANH,HETHONG";
            var soTin = int.TryParse(TgS(m, "SoTinPhut"), out var st) ? Math.Clamp(st, 1, 60) : 20;
            var appUrl = TgS(m, "AppUrl"); if (appUrl != "" && !Uri.TryCreate(appUrl, UriKind.Absolute, out _)) throw new Exception("Địa chỉ phần mềm (AppUrl) không hợp lệ.");
            var xoaHash = TgB(m, "XoaApiHash");
            TelegramKetNoi.Chay(cn, @"UPDATE dbo.SYS_TELEGRAM_CONFIG SET
                    GuiTu = CASE WHEN IsEnabled = 0 AND @bat = 1 THEN GETDATE() ELSE GuiTu END,
                    IsEnabled = @bat, ApiId = @id, AppTitle = @t, ShortName = @sn, AppUrl = @u, PhoneNumber = @p, DefaultGroupId = @g, LoaiNhac = @l, SoTinPhut = @s, TuXoaSauNgay = @xn, SoMucMoiTin = @sm, ChoDocPhut = @cd,
                    ApiHash = CASE WHEN @xoa = 1 THEN NULL WHEN @h IS NOT NULL THEN @h ELSE ApiHash END,
                    SessionData = CASE WHEN @xoa = 1 OR PhoneNumber <> @p OR ApiId <> @id THEN NULL ELSE SessionData END,
                    ConnectionStatus = CASE WHEN @xoa = 1 OR PhoneNumber <> @p OR ApiId <> @id THEN N'Disconnected' ELSE ConnectionStatus END,
                    TamDungDen = NULL, NguoiSua = @n, NgaySua = GETDATE()
                WHERE Id = 1",
                ("@bat", TgB(m, "IsEnabled")), ("@id", apiId), ("@t", TelegramKetNoi.Cat(TgS(m, "AppTitle"), 100)), ("@sn", TelegramKetNoi.Cat(TgS(m, "ShortName"), 50)),
                ("@u", TelegramKetNoi.Cat(appUrl == "" ? "https://smart.sjob.vn" : appUrl, 255)), ("@p", sdt), ("@g", nhom), ("@l", TelegramKetNoi.Cat(loai, 500)), ("@s", soTin), ("@xn", int.TryParse(TgS(m, "TuXoaSauNgay"), out var xn) ? Math.Clamp(xn, 0, 365) : 5),
                ("@sm", int.TryParse(TgS(m, "SoMucMoiTin"), out var sm) ? Math.Clamp(sm, 1, 20) : 5), ("@cd", int.TryParse(TgS(m, "ChoDocPhut"), out var cd) ? Math.Clamp(cd, 0, 120) : 5),
                ("@xoa", xoaHash), ("@h", hash == "" ? null : TelegramKetNoi.MaHoaChuoi(hash.ToLowerInvariant())), ("@n", TgNguoi));
            return Task.FromResult<object>(TgDoc());
        });

        [HttpPost, Route("telegram-dangnhap")][AttributePermission(Action = ActionType.NONE)]
        public Task<IActionResult> TelegramDangNhap() => TgBat(async m => await Tg.DangNhap(TgS(m, "Buoc"), TgS(m, "GiaTri")));

        [HttpPost, Route("telegram-dangxuat")][AttributePermission(Action = ActionType.NONE)]
        public Task<IActionResult> TelegramDangXuat() => TgBat(async _ => { await Tg.DangXuat(); return TgDoc(); });

        [HttpPost, Route("telegram-thulai")][AttributePermission(Action = ActionType.NONE)]
        public Task<IActionResult> TelegramThuLai() => TgBat(m =>
        {
            using var cn = Tg.Mo();
            var id = long.TryParse(TgS(m, "Id"), out var i) ? i : 0;
            var so = TelegramKetNoi.Chay(cn, "UPDATE dbo.HT_TELEGRAM_HANGDOI SET TrangThai = 'CHO', ThuLaiLuc = NULL, SoLanThu = 0, Loi = NULL WHERE TrangThai = 'LOI' AND (@i = 0 OR Id = @i) AND NgayTao >= DATEADD(DAY, -7, GETDATE())", ("@i", id));
            return Task.FromResult<object>(new { SoDong = so });
        });

        /// <summary>Liên kết Telegram của chính mình (mọi tài khoản). Lenh: "" đọc · LUU · THU (gửi thử cho tôi).</summary>
        [HttpPost, Route("telegram-lienket")][AttributePermission(Action = ActionType.NONE)]
        public Task<IActionResult> TelegramLienKet() => TgBat(m =>
        {
            using var cn = Tg.Mo();
            var tk = TelegramKetNoi.Ds(cn, @"SELECT TOP 1 t.Id, t.SoDienThoai, ns.SoDienThoai SdtHoSo FROM dbo.TAIKHOAN t LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = t.NhanSuId
                                             WHERE t.UserName = @u AND ISNULL(t.IsDeleted, 0) = 0", ("@u", TgNguoi)).FirstOrDefault() ?? throw new Exception("Không xác định được tài khoản.");
            var me = (Guid)tk["Id"]!;
            var lenh = TgS(m, "Lenh").ToUpperInvariant();
            if (lenh == "THU")
            {
                var gan = TelegramKetNoi.Ds(cn, "SELECT COUNT(*) N FROM dbo.HT_TELEGRAM_HANGDOI WHERE Nguon = 'THU' AND RecipientUserId = @t AND NgayTao >= DATEADD(MINUTE, -2, GETDATE())", ("@t", me)).First();
                if (Convert.ToInt32(gan["N"]) > 0) throw new Exception("Vừa gửi thử — đợi 2 phút rồi thử lại.");
                TelegramKetNoi.Chay(cn, @"INSERT dbo.HT_TELEGRAM_HANGDOI (Nguon, LoaiNhac, RecipientUserId, Title, Body, ActionUrl)
                    VALUES ('THU', N'THU', @t, N'Gửi thử từ SmartBee', N'Nếu bạn đọc được tin này, thông báo cá nhân trên SmartBee sẽ được gửi kèm qua Telegram.', N'/Home/Index')", ("@t", me));
            }
            var lk = TelegramKetNoi.Ds(cn, "SELECT TelegramUsername, TelegramPhone, IsTelegramContactSynced, NhanThongBao, LoiDongBo, DongBoLuc FROM dbo.HT_TAIKHOAN_TELEGRAM WHERE TaiKhoanId = @t", ("@t", me)).FirstOrDefault();
            var cfg = TelegramKetNoi.Ds(cn, "SELECT IsEnabled, CASE WHEN SessionData IS NULL OR NULLIF(ApiHash, N'') IS NULL THEN 0 ELSE 1 END SanSang, CASE WHEN DefaultGroupId IS NULL THEN 0 ELSE 1 END CoNhom FROM dbo.SYS_TELEGRAM_CONFIG WHERE Id = 1").FirstOrDefault();
            var sdtHs = Convert.ToString(tk["SdtHoSo"]);
            return Task.FromResult<object>(new
            {
                Bat = cfg != null && Convert.ToBoolean(cfg["IsEnabled"]),
                SanSang = cfg != null && Convert.ToInt32(cfg["SanSang"]) == 1,
                CoNhom = cfg != null && Convert.ToInt32(cfg["CoNhom"]) == 1,
                QuanTri = TgQuanTri,
                Username = lk?["TelegramUsername"], Phone = lk?["TelegramPhone"], PhoneHoSo = TelegramKetNoi.ChuanSdt(sdtHs),
                NhanThongBao = lk == null || Convert.ToBoolean(lk["NhanThongBao"]),
                DaDongBo = lk != null && Convert.ToBoolean(lk["IsTelegramContactSynced"]),
                LoiDongBo = lk?["LoiDongBo"], DongBoLuc = lk?["DongBoLuc"],
                GanDay = TelegramKetNoi.Ds(cn, "SELECT TOP 5 NgayTao, GuiLuc, LEFT(Title, 120) Title, TrangThai, GuiToi, Loi FROM dbo.HT_TELEGRAM_HANGDOI WHERE RecipientUserId = @t ORDER BY Id DESC", ("@t", me))
            });
        });

        /// <summary>Người nhận Telegram (chỉ quản trị). Lenh: "" / DS danh sách · LUU (TaiKhoanId, Username, Phone, NhanThongBao) · NHAN (Ids, NhanThongBao, LyDo — tắt = NGOẠI LỆ không nhắn) · TRALAI (TaiKhoanId hoặc trống = mọi người chưa tìm thấy).</summary>
        [HttpPost, Route("telegram-nguoinhan")][AttributePermission(Action = ActionType.NONE)]
        public Task<IActionResult> TelegramNguoiNhan() => TgBat(m =>
        {
            using var cn = Tg.Mo();
            var lenh = TgS(m, "Lenh").ToUpperInvariant();
            const string DOI = "ISNULL(TelegramUsername, N'') <> ISNULL(@ten, N'') OR ISNULL(TelegramPhone, N'') <> ISNULL(@sdt, N'')";
            if (lenh == "LUU")
            {
                var t = Guid.TryParse(TgS(m, "TaiKhoanId"), out var g) ? g : throw new Exception("Thiếu tài khoản.");
                var tenVao = TgS(m, "Username"); var ten = TelegramKetNoi.ChuanTen(tenVao);
                if (tenVao != "" && ten == "") throw new Exception("Tên Telegram không hợp lệ (5–32 ký tự chữ, số, gạch dưới; không cần @).");
                var sdtVao = TgS(m, "Phone"); var sdt = TelegramKetNoi.ChuanSdt(sdtVao);
                if (sdtVao != "" && sdt == "") throw new Exception("Số điện thoại Telegram không hợp lệ (dạng 09… hoặc +84…).");
                TelegramKetNoi.Chay(cn, @"IF NOT EXISTS (SELECT 1 FROM dbo.HT_TAIKHOAN_TELEGRAM WHERE TaiKhoanId = @t) INSERT dbo.HT_TAIKHOAN_TELEGRAM (TaiKhoanId) VALUES (@t);
                    UPDATE dbo.HT_TAIKHOAN_TELEGRAM SET
                        TelegramUserId = CASE WHEN " + DOI + @" THEN NULL ELSE TelegramUserId END,
                        TelegramAccessHash = CASE WHEN " + DOI + @" THEN NULL ELSE TelegramAccessHash END,
                        IsTelegramContactSynced = CASE WHEN " + DOI + @" THEN 0 ELSE IsTelegramContactSynced END,
                        LoiDongBo = CASE WHEN " + DOI + @" THEN NULL ELSE LoiDongBo END,
                        DongBoLuc = CASE WHEN " + DOI + @" THEN NULL ELSE DongBoLuc END,
                        NgoaiLeNguoi = CASE WHEN @nhan = 1 THEN NULL WHEN NhanThongBao = 1 THEN @n ELSE NgoaiLeNguoi END,
                        NgoaiLeLuc = CASE WHEN @nhan = 1 THEN NULL WHEN NhanThongBao = 1 THEN GETDATE() ELSE NgoaiLeLuc END,
                        NgoaiLeLyDo = CASE WHEN @nhan = 1 THEN NULL ELSE NgoaiLeLyDo END,
                        TelegramUsername = @ten, TelegramPhone = @sdt, NhanThongBao = @nhan, NgaySua = GETDATE(), NguoiSua = @n
                    WHERE TaiKhoanId = @t",
                    ("@t", t), ("@ten", ten == "" ? null : ten), ("@sdt", sdt == "" ? null : sdt), ("@nhan", TgB(m, "NhanThongBao", true)), ("@n", TgNguoi));
            }
            else if (lenh == "NGAYXOA")   // bản 7b: số ngày tự xoá riêng (SoNgay trống = theo mặc định chung; 0 = không tự xoá)
            {
                var ids = string.Join(",", (m["Ids"] as JArray ?? new JArray()).Select(x => Guid.TryParse(x.ToString(), out var g) ? g.ToString() : null).Where(x => x != null));
                if (ids == "") throw new Exception("Chưa chọn người.");
                int? ngay = int.TryParse(TgS(m, "SoNgay"), out var sn) ? Math.Clamp(sn, 0, 365) : null;
                TelegramKetNoi.Chay(cn, @"INSERT dbo.HT_TAIKHOAN_TELEGRAM (TaiKhoanId) SELECT CAST(value AS uniqueidentifier) FROM STRING_SPLIT(@ids, ',') v
                        WHERE @ng IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.HT_TAIKHOAN_TELEGRAM x WHERE x.TaiKhoanId = CAST(v.value AS uniqueidentifier));
                    UPDATE dbo.HT_TAIKHOAN_TELEGRAM SET TuXoaSauNgay = @ng, NgaySua = GETDATE(), NguoiSua = @n WHERE TaiKhoanId IN (SELECT CAST(value AS uniqueidentifier) FROM STRING_SPLIT(@ids, ','))",
                    ("@ids", ids), ("@ng", ngay), ("@n", TgNguoi));
            }
            else if (lenh == "NHAN")
            {
                var ids = string.Join(",", (m["Ids"] as JArray ?? new JArray()).Select(x => Guid.TryParse(x.ToString(), out var g) ? g.ToString() : null).Where(x => x != null));
                if (ids == "") throw new Exception("Chưa chọn người.");
                TelegramKetNoi.Chay(cn, @"INSERT dbo.HT_TAIKHOAN_TELEGRAM (TaiKhoanId) SELECT CAST(value AS uniqueidentifier) FROM STRING_SPLIT(@ids, ',') v
                        WHERE NOT EXISTS (SELECT 1 FROM dbo.HT_TAIKHOAN_TELEGRAM x WHERE x.TaiKhoanId = CAST(v.value AS uniqueidentifier));
                    UPDATE dbo.HT_TAIKHOAN_TELEGRAM SET
                        NgoaiLeLyDo = CASE WHEN @nhan = 1 THEN NULL WHEN @ly IS NOT NULL THEN @ly ELSE NgoaiLeLyDo END,
                        NgoaiLeNguoi = CASE WHEN @nhan = 1 THEN NULL WHEN NhanThongBao = 1 OR @ly IS NOT NULL THEN @n ELSE NgoaiLeNguoi END,
                        NgoaiLeLuc = CASE WHEN @nhan = 1 THEN NULL WHEN NhanThongBao = 1 OR @ly IS NOT NULL THEN GETDATE() ELSE NgoaiLeLuc END,
                        NhanThongBao = @nhan, NgaySua = GETDATE(), NguoiSua = @n
                    WHERE TaiKhoanId IN (SELECT CAST(value AS uniqueidentifier) FROM STRING_SPLIT(@ids, ','));
                    IF @nhan = 0 UPDATE dbo.HT_TELEGRAM_HANGDOI SET TrangThai = 'BOQUA', Loi = N'Ngoại lệ — quản trị đặt không nhắn người này', GuiLuc = GETDATE()
                        WHERE TrangThai = 'CHO' AND RecipientUserId IN (SELECT CAST(value AS uniqueidentifier) FROM STRING_SPLIT(@ids, ','));",
                    ("@ids", ids), ("@nhan", TgB(m, "NhanThongBao", true)), ("@ly", TgS(m, "LyDo") == "" ? null : TelegramKetNoi.Cat(TgS(m, "LyDo"), 300)), ("@n", TgNguoi));
            }
            else if (lenh == "GUI")   // bản 11: admin chọn / bỏ gửi Telegram (quyền riêng «Thông báo · Nhận qua Telegram», cùng nguồn với /VaiTro + hồ sơ nhân sự)
            {
                var ids = string.Join(",", (m["Ids"] as JArray ?? new JArray()).Select(x => Guid.TryParse(x.ToString(), out var g) ? g.ToString() : null).Where(x => x != null));
                if (ids == "") throw new Exception("Chưa chọn người.");
                TelegramKetNoi.Chay(cn, "EXEC dbo.sp_HT_Telegram_ChonGui @iNguoi = @n, @iDs = @ids, @iGui = @g, @iIm = 1", ("@n", TgNguoi), ("@ids", ids), ("@g", TgB(m, "Gui", true)));
            }
            else if (lenh == "TRALAI")
            {
                Guid? t = Guid.TryParse(TgS(m, "TaiKhoanId"), out var g) ? g : null;
                TelegramKetNoi.Chay(cn, "UPDATE dbo.HT_TAIKHOAN_TELEGRAM SET LoiDongBo = NULL, DongBoLuc = NULL WHERE IsTelegramContactSynced = 0 AND (@t IS NULL OR TaiKhoanId = @t)", ("@t", t));
            }
            return Task.FromResult<object>(new
            {
                TuXoaMacDinh = TelegramKetNoi.Ds(cn, "SELECT TuXoaSauNgay FROM dbo.SYS_TELEGRAM_CONFIG WHERE Id = 1").Select(x => Convert.ToInt32(x["TuXoaSauNgay"])).FirstOrDefault(5),
                TuDongBo = TelegramKetNoi.Ds(cn, "SELECT TuDongBo FROM dbo.SYS_TELEGRAM_CONFIG WHERE Id = 1").Select(x => Convert.ToBoolean(x["TuDongBo"])).FirstOrDefault(),
                Ds = TelegramKetNoi.Ds(cn, @"SELECT t.Id, t.UserName, LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) HoTen, pb.Ten PhongBan,
                        NULLIF(ns.SoDienThoai, N'') SdtHoSo, NULLIF(ht.TelegramUsername, N'') TenHoSo, CAST(CASE WHEN ns.Id IS NULL THEN 0 ELSE 1 END AS bit) CoHoSo,   -- 14/12: tên Telegram khai ở hồ sơ nhân sự
                        lk.TelegramUsername, lk.TelegramPhone, ISNULL(lk.NhanThongBao, 1) NhanThongBao, CAST(CASE WHEN dg.TaiKhoanId IS NULL THEN 0 ELSE 1 END AS bit) DuocGui, ISNULL(lk.IsTelegramContactSynced, 0) DaDongBo,
                        lk.LoiDongBo, lk.DongBoLuc, ISNULL(lk.DaKhoa, 0) DaKhoa, lk.KhoaLuc, lk.XoaLichSuLuc, lk.XoaLichSuLoi, lk.NgoaiLeLyDo, lk.NgoaiLeNguoi, lk.NgoaiLeLuc, lk.XoaLichSuYeuCau, lk.TuXoaSauNgay,
                        (SELECT COUNT(*) FROM dbo.HT_TELEGRAM_HANGDOI q2 WHERE q2.RecipientUserId = t.Id AND q2.TrangThai = 'DAGUI' AND q2.XoaLuc IS NULL) SoTinConLai,
                        (SELECT MAX(q.GuiLuc) FROM dbo.HT_TELEGRAM_HANGDOI q WHERE q.RecipientUserId = t.Id AND q.TrangThai = 'DAGUI') GuiCuoi
                    FROM dbo.TAIKHOAN t
                    OUTER APPLY (SELECT TOP 1 n.Id, n.SoDienThoai FROM dbo.THONGTINNHANSU n WHERE ISNULL(n.IsDeleted, 0) = 0 AND (n.Id = t.NhanSuId OR (t.NhanSuId IS NULL AND n.MaNhanSu IN (t.MaNV, t.UserName))) ORDER BY CASE WHEN n.Id = t.NhanSuId THEN 0 ELSE 1 END) ns   -- số mặc định = SĐT hồ sơ ThongTinNhanSu (NhanSuId, thiếu thì mã NV), KHÔNG lấy TAIKHOAN.SoDienThoai
                    LEFT JOIN dbo.HT_TAIKHOAN_TELEGRAM lk ON lk.TaiKhoanId = t.Id
                    LEFT JOIN dbo.HR_NHANSU_TELEGRAM ht ON ht.NhanSuId = ns.Id
                    LEFT JOIN dbo.fn_HT_Telegram_DuocGui() dg ON dg.TaiKhoanId = t.Id   -- bản 11: mặc định không gửi, admin chọn
                    OUTER APPLY (SELECT TOP 1 p.TenGoi Ten FROM dbo.DM_PHONGBAN p WHERE p.Id = t.PhongBanId) pb
                    WHERE (ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 AND ISNULL(lk.DaKhoa, 0) = 0)
                       OR (lk.DaKhoa = 1 AND EXISTS (SELECT 1 FROM dbo.HT_TELEGRAM_HANGDOI q WHERE q.RecipientUserId = t.Id AND q.TrangThai = 'DAGUI'))   -- người nghỉ: chỉ hiện ai từng được nhắn
                    ORDER BY ISNULL(lk.DaKhoa, 0), CASE WHEN dg.TaiKhoanId IS NULL THEN 1 ELSE 0 END, ISNULL(lk.IsTelegramContactSynced, 0), pb.Ten, t.Ten, t.HoLot")
            });
        });

        /// <summary>Bản 6: quản trị xoá tin 1-1 tự động bất cứ lúc nào (hai bên). Lenh TIN (Ids dòng nhật ký) · NGUOI (TaiKhoanIds — toàn bộ lịch sử). Dịch vụ nền xoá trong vòng ~30 giây.</summary>
        [HttpPost, Route("telegram-xoa")][AttributePermission(Action = ActionType.NONE)]
        public Task<IActionResult> TelegramXoa() => TgBat(m =>
        {
            using var cn = Tg.Mo();
            var lenh = TgS(m, "Lenh").ToUpperInvariant(); int so;
            if (lenh == "TIN")
            {
                var ids = string.Join(",", (m["Ids"] as JArray ?? new JArray()).Select(x => long.TryParse(x.ToString(), out var v) && v > 0 ? v.ToString() : null).Where(x => x != null));
                if (ids == "") throw new Exception("Chưa chọn tin.");
                so = TelegramKetNoi.Chay(cn, @"UPDATE dbo.HT_TELEGRAM_HANGDOI SET XoaYeuCauLuc = GETDATE(), XoaNguoi = @n, XoaLoi = NULL
                    WHERE Id IN (SELECT CAST(value AS bigint) FROM STRING_SPLIT(@ids, ',')) AND TrangThai = 'DAGUI' AND TelegramMsgId IS NOT NULL AND XoaLuc IS NULL", ("@ids", ids), ("@n", TgNguoi));
            }
            else if (lenh == "NGUOI")
            {
                var ids = string.Join(",", (m["Ids"] as JArray ?? new JArray()).Select(x => Guid.TryParse(x.ToString(), out var g) ? g.ToString() : null).Where(x => x != null));
                if (ids == "") throw new Exception("Chưa chọn người.");
                so = TelegramKetNoi.Chay(cn, @"UPDATE dbo.HT_TAIKHOAN_TELEGRAM SET XoaLichSuYeuCau = GETDATE(), XoaLichSuNguoi = @n, XoaLichSuLoi = NULL
                    WHERE TaiKhoanId IN (SELECT CAST(value AS uniqueidentifier) FROM STRING_SPLIT(@ids, ','))
                      AND (TelegramUserId IS NOT NULL OR EXISTS (SELECT 1 FROM dbo.HT_TELEGRAM_HANGDOI q WHERE q.RecipientUserId = TaiKhoanId AND q.TrangThai = 'DAGUI' AND q.XoaLuc IS NULL))", ("@ids", ids), ("@n", TgNguoi));
            }
            else throw new Exception("Lệnh không hợp lệ.");
            return Task.FromResult<object>(new { SoDong = so });
        });

        /// <summary>Bản 8: gửi bù mọi thông báo nhắc nhở / tin nhắn nội bộ chưa đọc trong N ngày (dịch vụ nền gộp mỗi người vài tin, không gửi lại cái đã gửi).</summary>
        [HttpPost, Route("telegram-guibu")][AttributePermission(Action = ActionType.NONE)]
        public Task<IActionResult> TelegramGuiBu() => TgBat(m =>
        {
            var n = m.TryGetValue("Ngay", StringComparison.OrdinalIgnoreCase, out var v) && int.TryParse(v.ToString(), out var x) ? Math.Clamp(x, 1, 365) : 30;
            using var cn = Tg.Mo();
            TelegramKetNoi.Chay(cn, "UPDATE dbo.SYS_TELEGRAM_CONFIG SET GuiBuNgay = @d, GuiBuYeuCau = GETDATE(), GuiBuNguoi = @n WHERE Id = 1", ("@d", n), ("@n", TgNguoi));
            return Task.FromResult<object>(new { Ngay = n });
        });

        /// <summary>Bản 9 (chủ dự án 13/12): danh bạ tài khoản Telegram công ty → quản trị gắn vào nhân sự → nhắn thẳng tài khoản Telegram (không qua số điện thoại).
        /// Lenh: DS · DONGBO (đọc lại danh bạ ngay) · GAN (TelegramUserId, TaiKhoanId) · BOGAN (TelegramUserId) · GANGOIY (gắn mọi gợi ý trùng SĐT hồ sơ).</summary>
        [HttpPost, Route("telegram-danhba")][AttributePermission(Action = ActionType.NONE)]
        public Task<IActionResult> TelegramDanhBa() => TgBat(m =>
        {
            using var cn = Tg.Mo();
            var lenh = TgS(m, "Lenh").ToUpperInvariant();
            const string GOIY = @"OUTER APPLY (SELECT TOP 1 tk.Id, tk.UserName, LTRIM(CONCAT(tk.HoLot, N' ', tk.Ten)) HoTen
                    FROM dbo.TAIKHOAN tk JOIN dbo.THONGTINNHANSU n ON n.Id = tk.NhanSuId AND ISNULL(n.IsDeleted, 0) = 0
                    WHERE d.TaiKhoanId IS NULL AND ISNULL(tk.IsDeleted, 0) = 0 AND ISNULL(tk.IsActived, 1) = 1 AND LEN(d.SoDienThoai) >= 9
                      AND RIGHT(REPLACE(REPLACE(REPLACE(REPLACE(n.SoDienThoai, N' ', N''), N'.', N''), N'-', N''), N'+', N''), 9)
                        = RIGHT(REPLACE(d.SoDienThoai, N'+', N''), 9)
                      AND NOT EXISTS (SELECT 1 FROM dbo.HT_TELEGRAM_DANHBA d2 WHERE d2.TaiKhoanId = tk.Id)) gy";
            const string GANSQL = @"
                IF NOT EXISTS (SELECT 1 FROM dbo.HT_TELEGRAM_DANHBA WHERE TelegramUserId = @u) THROW 51000, N'Không có liên hệ này trong danh bạ — bấm «Đồng bộ danh bạ».', 1;
                IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE Id = @t AND ISNULL(IsDeleted, 0) = 0) THROW 51000, N'Không tìm thấy tài khoản.', 1;
                IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN t JOIN dbo.THONGTINNHANSU n ON ISNULL(n.IsDeleted, 0) = 0 AND (n.Id = t.NhanSuId OR (t.NhanSuId IS NULL AND n.MaNhanSu IN (t.MaNV, t.UserName))) WHERE t.Id = @t)
                    THROW 51000, N'Tài khoản này không có hồ sơ nhân sự (Thông tin nhân sự) — chỉ người có hồ sơ mới đồng bộ danh bạ Telegram.', 1;   -- 14/12
                UPDATE dbo.HT_TELEGRAM_DANHBA SET TaiKhoanId = NULL, GanNguoi = @n, GanLuc = GETDATE() WHERE TaiKhoanId = @t AND TelegramUserId <> @u;   -- một người một liên hệ
                UPDATE dbo.HT_TELEGRAM_DANHBA SET TaiKhoanId = @t, GanNguoi = @n, GanLuc = GETDATE() WHERE TelegramUserId = @u;
                IF NOT EXISTS (SELECT 1 FROM dbo.HT_TAIKHOAN_TELEGRAM WHERE TaiKhoanId = @t) INSERT dbo.HT_TAIKHOAN_TELEGRAM (TaiKhoanId) VALUES (@t);
                UPDATE lk SET TelegramUserId = d.TelegramUserId, TelegramAccessHash = d.TelegramAccessHash, TelegramTen = d.TelegramTen, TelegramTenLuc = GETDATE(),
                    IsTelegramContactSynced = 1, LoiDongBo = NULL, DongBoLuc = GETDATE(), NguonLienKet = N'DANHBA', NgaySua = GETDATE(), NguoiSua = @n
                FROM dbo.HT_TAIKHOAN_TELEGRAM lk JOIN dbo.HT_TELEGRAM_DANHBA d ON d.TelegramUserId = @u WHERE lk.TaiKhoanId = @t;";
            if (lenh == "DONGBO")
            {
                TelegramKetNoi.Chay(cn, "UPDATE dbo.SYS_TELEGRAM_CONFIG SET DanhBaYeuCau = GETDATE() WHERE Id = 1");
                return Task.FromResult<object>(new { DaYeuCau = true });
            }
            if (lenh == "GAN")
            {
                if (!long.TryParse(TgS(m, "TelegramUserId"), out var u) || !Guid.TryParse(TgS(m, "TaiKhoanId"), out var t)) throw new Exception("Chọn liên hệ và người cần gắn.");
                TelegramKetNoi.Chay(cn, GANSQL, ("@u", u), ("@t", t), ("@n", TgNguoi));
            }
            else if (lenh == "GANGOIY")
            {
                var ds = TelegramKetNoi.Ds(cn, "SELECT d.TelegramUserId, gy.Id FROM dbo.HT_TELEGRAM_DANHBA d " + GOIY + " WHERE d.ConTrongDanhBa = 1 AND gy.Id IS NOT NULL");
                var daGan = new HashSet<Guid>();
                foreach (var d in ds) { var t = (Guid)d["Id"]!; if (!daGan.Add(t)) continue; TelegramKetNoi.Chay(cn, GANSQL, ("@u", Convert.ToInt64(d["TelegramUserId"])), ("@t", t), ("@n", TgNguoi)); }
            }
            else if (lenh == "BOGAN")
            {
                if (!long.TryParse(TgS(m, "TelegramUserId"), out var u)) throw new Exception("Thiếu liên hệ.");
                TelegramKetNoi.Chay(cn, @"DECLARE @t uniqueidentifier = (SELECT TaiKhoanId FROM dbo.HT_TELEGRAM_DANHBA WHERE TelegramUserId = @u);
                    UPDATE dbo.HT_TELEGRAM_DANHBA SET TaiKhoanId = NULL, GanNguoi = @n, GanLuc = GETDATE() WHERE TelegramUserId = @u;
                    -- bỏ gắn: người đó quay về tự tìm theo SĐT hồ sơ
                    UPDATE dbo.HT_TAIKHOAN_TELEGRAM SET TelegramUserId = NULL, TelegramAccessHash = NULL, IsTelegramContactSynced = 0, NguonLienKet = NULL, DongBoLuc = NULL, NgaySua = GETDATE(), NguoiSua = @n
                    WHERE TaiKhoanId = @t AND TelegramUserId = @u;", ("@u", u), ("@n", TgNguoi));
            }
            else if (lenh != "DS") throw new Exception("Lệnh không hợp lệ.");
            return Task.FromResult<object>(new
            {
                CauHinh = TelegramKetNoi.Ds(cn, "SELECT DanhBaLuc, DanhBaYeuCau, DanhBaKetQua FROM dbo.SYS_TELEGRAM_CONFIG WHERE Id = 1").FirstOrDefault(),
                Ds = TelegramKetNoi.Ds(cn, @"SELECT CAST(d.TelegramUserId AS varchar(20)) TelegramUserId, d.TelegramTen, d.TenDanhBa, d.SoDienThoai, d.ConTrongDanhBa, d.TaiKhoanId, d.GanLuc, d.GanNguoi,
                        t.UserName, LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) HoTen, gy.Id GoiYId, gy.UserName GoiYUserName, gy.HoTen GoiYHoTen
                    FROM dbo.HT_TELEGRAM_DANHBA d LEFT JOIN dbo.TAIKHOAN t ON t.Id = d.TaiKhoanId " + GOIY + @"
                    ORDER BY CASE WHEN d.TaiKhoanId IS NULL AND gy.Id IS NOT NULL THEN 0 WHEN d.TaiKhoanId IS NULL THEN 1 ELSE 2 END, d.ConTrongDanhBa DESC, d.TenDanhBa")
            });
        });

        [HttpPost, Route("telegram-tudongbo")][AttributePermission(Action = ActionType.NONE)]
        public Task<IActionResult> TelegramTuDongBo() => TgBat(m =>
        {
            using var cn = Tg.Mo();
            TelegramKetNoi.Chay(cn, "UPDATE dbo.SYS_TELEGRAM_CONFIG SET TuDongBo = @b, NguoiSua = @n, NgaySua = GETDATE() WHERE Id = 1", ("@b", TgB(m, "Bat", true)), ("@n", TgNguoi));
            return Task.FromResult<object>(new { TuDongBo = TgB(m, "Bat", true) });
        });
    }
}
