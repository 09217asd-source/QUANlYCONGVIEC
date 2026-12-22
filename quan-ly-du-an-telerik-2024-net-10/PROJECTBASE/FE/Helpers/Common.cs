using FE.Models;
using System.Collections.Concurrent;

namespace FE.Helpers
{
    public static class Common
    {
        // ===== QUYỀN THEO PHÂN HỆ =====
        // Mỗi phân hệ (Kế toán, Lương, Quản lý dự án) xét quyền theo MỘT controller duy nhất của phân hệ cho toàn bộ chức năng bên trong,
        // kể cả màn hình/thao tác thuộc controller khác. Ngữ cảnh phân hệ: tham số ?sbph=ketoan|luong|duan (cửa sổ phân hệ tự gắn),
        // header X-SB-PH (layout gắn cho mọi AJAX khi trang có sbph) hoặc Referer chứa sbph. Chỉ áp cho controller THUỘC phân hệ (danh sách dưới).
        private static Dictionary<string, (string Goc, string[] Ten, string[] TienTo)> _phanHe => MODELS.COMMON.PhanHeQuyen.DanhSach;   // dùng chung với BE (CORE/MODELS/COMMON/PhanHeQuyen.cs)
        public static string? PhanHeTuYeuCau(Microsoft.AspNetCore.Http.HttpRequest? rq)
        {
            if (rq == null) return null;
            string? v = rq.Query["sbph"].FirstOrDefault();
            if (string.IsNullOrWhiteSpace(v)) v = rq.Headers["X-SB-PH"].FirstOrDefault();
            if (string.IsNullOrWhiteSpace(v))
            {
                var r = rq.Headers["Referer"].FirstOrDefault();
                if (!string.IsNullOrEmpty(r) && Uri.TryCreate(r, UriKind.Absolute, out var u) && string.Equals(u.Host, rq.Host.Host, StringComparison.OrdinalIgnoreCase))
                    v = Microsoft.AspNetCore.WebUtilities.QueryHelpers.ParseQuery(u.Query).TryGetValue("sbph", out var q) ? q.FirstOrDefault() : null;
            }
            return !string.IsNullOrWhiteSpace(v) && _phanHe.ContainsKey(v.Trim()) ? v.Trim().ToLowerInvariant() : null;
        }
        // 07/12/2026 — «DỰ ÁN CỦA TÔI» (sb-duan-cuatoi.js): popup kế hoạch chi phí / hồ sơ mở từ màn này mang X-SB-DACT = DuAnId
        // (header AJAX do _Layout gắn khi window.sbDactId có giá trị, hoặc ?sbdact= trên trang nhúng). FE chỉ CHUYỂN TIẾP cho BE;
        // BE (BE/Helper/DaCuaToiQuyen.cs) tự kiểm quyền dự án + phạm vi từng lệnh, nên sửa header cũng không vượt quyền.
        public const string HEADER_DACT = "X-SB-DACT";
        // 12/12/2026 — ĐA ĐƠN VỊ B3b-2: «làm việc cho đơn vị phụ» (cookie sbDonViTinh do sb-nsdonvi.js đặt, thanh báo ở site.js).
        // FE chỉ CHUYỂN TIẾP X-SB-DVTINH cho BE; BE (DonViSessionInterceptor / KetNoiSql) chỉ đặt SESSION_CONTEXT('DonViTinh')
        // khi tài khoản đang «xem tất cả» hoặc đang chọn đúng đơn vị đó — sửa cookie cũng không vượt quyền.
        public const string HEADER_DVTINH = "X-SB-DVTINH";
        public static string? DonViTinhTuYeuCau(Microsoft.AspNetCore.Http.HttpRequest? rq)
        {
            if (rq == null) return null;
            string? v = rq.Headers[HEADER_DVTINH].FirstOrDefault();
            if (string.IsNullOrWhiteSpace(v)) v = rq.Cookies["sbDonViTinh"];
            return Guid.TryParse(v, out var g) && g != Guid.Empty ? g.ToString() : null;
        }
        public static string? DaCuaToiTuYeuCau(Microsoft.AspNetCore.Http.HttpRequest? rq)
        {
            if (rq == null) return null;
            string? v = rq.Headers[HEADER_DACT].FirstOrDefault();
            if (string.IsNullOrWhiteSpace(v)) v = rq.Query["sbdact"].FirstOrDefault();
            return Guid.TryParse(v, out var g) && g != Guid.Empty ? g.ToString() : null;
        }
        // Trả controller cần xét quyền: controller gốc của phân hệ nếu đang trong phân hệ và controller thuộc phân hệ; ngược lại giữ nguyên.
        public static string ControllerXetQuyen(string controller, Microsoft.AspNetCore.Http.HttpRequest? rq)
        {
            var ph = PhanHeTuYeuCau(rq);
            if (ph == null || string.IsNullOrWhiteSpace(controller)) return controller;
            var c = controller.Trim().ToLowerInvariant(); var ten = c.EndsWith("controller") ? c[..^"controller".Length] : c;
            var cfg = _phanHe[ph];
            return cfg.Ten.Contains(ten) || cfg.TienTo.Any(t => ten.StartsWith(t)) ? cfg.Goc : controller;
        }

        // 06/12/2026 — UỶ QUYỀN «LÀM THAY»: cookie sb_lamthay = "<TAIKHOAN.Id người thật>|<TAIKHOAN.Id người uỷ quyền>|<tên>" (HttpOnly, đặt ở
        // TaiKhoanController.UyQuyen.cs sau khi BE xác nhận). Mọi lệnh gọi BE gửi header X-SB-LAMTHAY = Id người uỷ quyền; BE kiểm lại uỷ quyền
        // mỗi lệnh (BE/Helper/UyQuyenLamThay.cs) nên sửa cookie cũng không vượt quyền. Cookie của người khác (cùng trình duyệt) bị bỏ qua.
        public const string COOKIE_LAMTHAY = "sb_lamthay";
        public const string HEADER_LAMTHAY = "X-SB-LAMTHAY";
        public static (Guid Id, string Ten)? LamThay(Microsoft.AspNetCore.Http.HttpContext? ctx, string? userId)
        {
            try
            {
                if (ctx == null || string.IsNullOrWhiteSpace(userId) || ctx.Items.ContainsKey("sb_khonglamthay")) return null;
                var v = ctx.Request.Cookies[COOKIE_LAMTHAY];
                if (string.IsNullOrWhiteSpace(v)) return null;
                var p = v.Split('|');
                if (p.Length < 2 || !string.Equals(p[0], userId.Trim(), StringComparison.OrdinalIgnoreCase) || !Guid.TryParse(p[1], out var id)) return null;
                return (id, p.Length > 2 ? Uri.UnescapeDataString(p[2]) : "");
            }
            catch { return null; }
        }

        // Tài khoản ceo: dùng cho các đặc quyền NGHIỆP VỤ điều hành (duyệt, quản lý…), KHÔNG còn toàn quyền mặc định (07/12/2026).
        // 12/12/2026 chủ dự án: «Nếu người dùng chưa đổi giao diện, tuỳ theo giới tính, độ tuổi, tự động chọn bộ giao diện».
        // Đọc giới tính (0 Nam · 1 Nữ · 2 Khác) + ngày sinh từ thông tin đăng nhập đã lưu đệm (<user>_info, như Header). Chỉ là GỢI Ý mặc định:
        // _Layout chỉ dùng khi tài khoản chưa tự chọn màu (dấu «SmartBee.UI:<user>:theme-tuchon»); bấm chọn màu là giữ lựa chọn đó. Không đọc được → "" (giữ emerald).
        // 12/12/2026 chủ dự án: «làm thêm các bộ màu tự động bật theo các ngày lễ của Việt Nam». Âm lịch theo giờ Việt Nam
        // (cùng thuật toán sóc + kinh độ mặt trời của thẻ «Ngày lễ» trong site.js). Trả (khoá theme, tên lễ) hoặc ("", "").
        // _Layout áp TẠM (không ghi đè bộ màu đã chọn); mỗi người tắt được ở menu tài khoản › Giao diện › «Màu ngày lễ».
        // 12/12/2026 tối chủ dự án: «trong vòng cách đó 15 ngày và sau 5 ngày thì giao diện tự động đổi theo sự kiện này. Ngay ngày sự kiện thì
        // chọn cả ngày. Số ngày này được admin cấu hình trong cấu hình» → khoá Cấu hình chung THEME_NGAYLE {Truoc, Sau} (mặc định 15 / 5, đọc qua
        // NgayLeKhoang). Ngày lễ CHÍNH (LeChinh) luôn áp cả ngày; quanh đó xét từng ngày gần nhất: hai dịp chồng nhau (Noel ↔ Tết Dương lịch,
        // Giỗ Tổ ↔ 30/4…) → ngày lễ chính hôm nay thắng, rồi dịp gần hôm nay hơn, bằng nhau thì dịp sắp tới.
        // Cùng tối, chủ dự án: «Giao diện sẽ xuất hiện mỗi ngày, một lát rồi dẫn ngã về giao diện mặc định hay đã chọn, chỉ duy nhất đúng ngày sự kiện
        // thì hiện cả ngày» → Chinh = true chỉ ngày lễ chính (áp cả ngày); các ngày trước / sau _Layout chỉ hiện màu lễ Giay giây (THEME_NGAYLE.Giay,
        // mặc định 15) ở lần mở đầu tiên trong ngày rồi tự về màu của người dùng.
        public static (string Khoa, string Ten, bool Chinh) ThemeNgayLe(DateTime ngay) { var k = NgayLeKhoang(); return ThemeNgayLe(ngay, k.Truoc, k.Sau); }
        private static readonly ConcurrentDictionary<string, (string, string, bool)> _leNgay = new();
        public static (string Khoa, string Ten, bool Chinh) ThemeNgayLe(DateTime ngay, int truoc, int sau)
        {
            truoc = Math.Clamp(truoc, 0, 45); sau = Math.Clamp(sau, 0, 45);
            var khoa = ngay.ToString("yyyyMMdd") + "|" + truoc + "|" + sau;
            if (_leNgay.TryGetValue(khoa, out var daTinh)) return daTinh;
            (string, string, bool) kq = ("", "", false);
            try
            {
                for (int d = 0; d <= Math.Max(truoc, sau) && kq.Item1 == ""; d++)
                {
                    if (d <= truoc) { var l = LeChinh(ngay.Date.AddDays(d)); if (l.Khoa != "") kq = (l.Khoa, d == 0 ? l.Ten : "Đón " + l.Ten, d == 0); }   // sắp tới (d = 0: chính hôm nay)
                    if (kq.Item1 == "" && d > 0 && d <= sau) { var l = LeChinh(ngay.Date.AddDays(-d)); if (l.Khoa != "") kq = (l.Khoa, l.Ten, false); }   // vừa qua
                }
            }
            catch { }
            if (_leNgay.Count > 400) _leNgay.Clear();
            _leNgay[khoa] = kq;
            return kq;
        }
        /// <summary>Ngày lễ chính (cả ngày) — khoá theme + tên; không phải ngày lễ → ("", "").</summary>
        public static (string Khoa, string Ten) LeChinh(DateTime ngay)
        {
            int d = ngay.Day, m = ngay.Month;
            var a = AmLich(ngay);
            if (a.Thang == 1 && a.Nhuan == 0 && a.Ngay <= 3) return ("le-tet", "Tết Nguyên Đán");
            if (m == 1 && d == 1) return ("le-namoi", "Tết Dương lịch");
            if (a.Thang == 3 && a.Nhuan == 0 && a.Ngay == 10) return ("le-codo", "Giỗ Tổ Hùng Vương");
            if ((m == 4 && d == 30) || (m == 5 && d == 1)) return ("le-codo", "Giải phóng miền Nam 30/4 – Quốc tế Lao động 1/5");
            if (m == 9 && (d == 1 || d == 2)) return ("le-codo", "Quốc khánh 2/9");
            if (a.Thang == 8 && a.Nhuan == 0 && a.Ngay == 15) return ("le-trungthu", "Tết Trung thu");
            if ((m == 3 && d == 8) || (m == 10 && d == 20)) return ("le-phunu", m == 3 ? "Quốc tế Phụ nữ 8/3" : "Phụ nữ Việt Nam 20/10");
            if (m == 11 && d == 20) return ("le-nhagiao", "Nhà giáo Việt Nam 20/11");
            if (m == 12 && (d == 24 || d == 25)) return ("le-giangsinh", "Giáng sinh");
            return ("", "");
        }
        // Số ngày trước / sau lấy từ BE api/cauhinhhethong/ngayle-doc (khoá THEME_NGAYLE, mọi người đăng nhập đọc được), nhớ 10 phút cho cả máy chủ.
        // Lưu ở Cấu hình chung → NgayLeKhoangXoa() để trang kế tiếp đọc ngay. BE chưa có / lỗi → 15 / 5 (thử lại sau 2 phút).
        public const string KHOA_NGAYLE = "THEME_NGAYLE";
        private static (int Truoc, int Sau, int Giay, DateTime Het)? _leKhoang;
        public static void NgayLeKhoangXoa() { _leKhoang = null; _leNgay.Clear(); }
        public static (int Truoc, int Sau, int Giay) NgayLeKhoang()
        {
            var c = _leKhoang;
            if (c.HasValue && c.Value.Het > DateTime.Now) return (c.Value.Truoc, c.Value.Sau, c.Value.Giay);
            int truoc = 15, sau = 5, giay = 15; bool duoc = false;
            try
            {
                var ctx = _ngCanh?.HttpContext; var u = ctx?.User?.Identity?.Name;
                var token = string.IsNullOrWhiteSpace(u) ? "" : Token(new InMemoryCache().Get<string>(u.Trim() + "_info") ?? new InMemoryCache().Get<string>(u.Trim().ToLowerInvariant() + "_info"));
                if (string.IsNullOrWhiteSpace(token)) return c.HasValue ? (c.Value.Truoc, c.Value.Sau, c.Value.Giay) : (truoc, sau, giay);   // chưa đăng nhập (trang Đăng nhập): không ghi nhớ
                {
                    using var client = TaoClient();
                    client.Timeout = TimeSpan.FromSeconds(3);
                    client.BaseAddress = new Uri(CauHinh("BEUrl"));
                    client.DefaultRequestHeaders.Authorization = new System.Net.Http.Headers.AuthenticationHeaderValue("Bearer", token);
                    var rs = client.PostAsync("api/cauhinhhethong/ngayle-doc", new StringContent("{}", System.Text.Encoding.UTF8, "application/json")).GetAwaiter().GetResult();
                    if (rs.IsSuccessStatusCode)
                    {
                        var j = Newtonsoft.Json.Linq.JObject.Parse(rs.Content.ReadAsStringAsync().GetAwaiter().GetResult());
                        var dl = j["Result"] ?? j["result"] ?? j["Data"] ?? j["data"];   // BE ApiOkResponse → «Result»
                        if (dl != null && dl.Type == Newtonsoft.Json.Linq.JTokenType.Object)
                        {
                            truoc = (int?)(dl["Truoc"] ?? dl["truoc"]) ?? 15; sau = (int?)(dl["Sau"] ?? dl["sau"]) ?? 5; giay = (int?)(dl["Giay"] ?? dl["giay"]) ?? 15; duoc = true;
                        }
                    }
                }
            }
            catch { }
            truoc = Math.Clamp(truoc, 0, 45); sau = Math.Clamp(sau, 0, 45); giay = Math.Clamp(giay, 3, 120);
            _leKhoang = (truoc, sau, giay, DateTime.Now.AddMinutes(duoc ? 10 : 2));
            return (truoc, sau, giay);
        }
        // Dương → âm lịch Việt Nam (múi giờ +7). Hồ Ngọc Đức, dùng chung công thức với site.js (sbNgayLe).
        public static (int Ngay, int Thang, int Nam, int Nhuan) AmLich(DateTime ngay)
        {
            const double TZ = 7.0 / 24;
            static long Jd(int dd, int mm, int yy) { long a = (14 - mm) / 12, y = yy + 4800 - a, mo = mm + 12 * a - 3; return dd + (153 * mo + 2) / 5 + 365 * y + y / 4 - y / 100 + y / 400 - 32045; }
            static long Soc(long k)
            {
                double T = k / 1236.85, T2 = T * T, T3 = T2 * T, dr = Math.PI / 180;
                double Jd1 = 2415020.75933 + 29.53058868 * k + 0.0001178 * T2 - 0.000000155 * T3 + 0.00033 * Math.Sin((166.56 + 132.87 * T - 0.009173 * T2) * dr);
                double M = 359.2242 + 29.10535608 * k - 0.0000333 * T2 - 0.00000347 * T3, Mpr = 306.0253 + 385.81691806 * k + 0.0107306 * T2 + 0.00001236 * T3, F = 21.2964 + 390.67050646 * k - 0.0016528 * T2 - 0.00000239 * T3;
                double C1 = (0.1734 - 0.000393 * T) * Math.Sin(M * dr) + 0.0021 * Math.Sin(2 * dr * M) - 0.4068 * Math.Sin(Mpr * dr) + 0.0161 * Math.Sin(dr * 2 * Mpr) - 0.0004 * Math.Sin(dr * 3 * Mpr)
                    + 0.0104 * Math.Sin(dr * 2 * F) - 0.0051 * Math.Sin(dr * (M + Mpr)) - 0.0074 * Math.Sin(dr * (M - Mpr)) + 0.0004 * Math.Sin(dr * (2 * F + M)) - 0.0004 * Math.Sin(dr * (2 * F - M))
                    - 0.0006 * Math.Sin(dr * (2 * F + Mpr)) + 0.0010 * Math.Sin(dr * (2 * F - Mpr)) + 0.0005 * Math.Sin(dr * (2 * Mpr + M));
                double deltat = T < -11 ? 0.001 + 0.000839 * T + 0.0002261 * T2 - 0.00000845 * T3 - 0.000000081 * T * T3 : -0.000278 + 0.000265 * T + 0.000262 * T2;
                return (long)Math.Floor(Jd1 + C1 - deltat + 0.5 + TZ);
            }
            static int Cung(long jdn)
            {
                double T = (jdn - 0.5 - TZ - 2451545.0) / 36525, T2 = T * T, dr = Math.PI / 180;
                double M = 357.52910 + 35999.05030 * T - 0.0001559 * T2 - 0.00000048 * T * T2, L0 = 280.46645 + 36000.76983 * T + 0.0003032 * T2;
                double DL = (1.914600 - 0.004817 * T - 0.000014 * T2) * Math.Sin(dr * M) + (0.019993 - 0.000101 * T) * Math.Sin(dr * 2 * M) + 0.000290 * Math.Sin(dr * 3 * M);
                double L = (L0 + DL) * dr; L -= Math.PI * 2 * Math.Floor(L / (Math.PI * 2));
                return (int)Math.Floor(L / Math.PI * 6);
            }
            static long Thang11(int yy) { long off = Jd(31, 12, yy) - 2415021, k = (long)Math.Floor(off / 29.530588853); long nm = Soc(k); return Cung(nm) >= 9 ? Soc(k - 1) : nm; }
            static int Nhuan(long a11) { long k = (long)Math.Floor((a11 - 2415021.076998695) / 29.530588853 + 0.5); int i = 1, last; int arc = Cung(Soc(k + i)); do { last = arc; i++; arc = Cung(Soc(k + i)); } while (arc != last && i < 14); return i - 1; }
            int dd0 = ngay.Day, mm0 = ngay.Month, yy0 = ngay.Year;
            long dayNumber = Jd(dd0, mm0, yy0), kk = (long)Math.Floor((dayNumber - 2415021.076998695) / 29.530588853), monthStart = Soc(kk + 1);
            if (monthStart > dayNumber) monthStart = Soc(kk);
            long a11 = Thang11(yy0), b11 = a11; int lunarYear;
            if (a11 >= monthStart) { lunarYear = yy0; a11 = Thang11(yy0 - 1); } else { lunarYear = yy0 + 1; b11 = Thang11(yy0 + 1); }
            int lunarDay = (int)(dayNumber - monthStart + 1), diff = (int)((monthStart - a11) / 29), leap = 0, lunarMonth = diff + 11;
            if (b11 - a11 > 365) { int leapDiff = Nhuan(a11); if (diff >= leapDiff) { lunarMonth = diff + 10; if (diff == leapDiff) leap = 1; } }
            if (lunarMonth > 12) lunarMonth -= 12;
            if (lunarMonth >= 11 && diff < 4) lunarYear -= 1;
            return (lunarDay, lunarMonth, lunarYear, leap);
        }
        public static string GoiYTheme(string? userName)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(userName)) return "";
                var json = new InMemoryCache().Get<string>(userName + "_info");
                if (string.IsNullOrEmpty(json)) return "";
                var tk = Newtonsoft.Json.JsonConvert.DeserializeObject<MODELS.HETHONG.MODELTaiKhoan>(json);
                if (tk == null) return "";
                int tuoi = 35;   // thiếu ngày sinh → tính như nhóm 30–44
                if (tk.NgaySinh.HasValue && tk.NgaySinh.Value.Year > 1900)
                {
                    var hom = DateTime.Today; tuoi = hom.Year - tk.NgaySinh.Value.Year;
                    if (tk.NgaySinh.Value.Date > hom.AddYears(-tuoi)) tuoi--;
                }
                // 16/12/2026 (chủ dự án «mặc định màu theo giới tính, nếu có thể dùng AI phân biệt»): hồ sơ chưa ghi giới tính → đoán theo họ tên
                // (đệm «Thị» / «Văn», tên thường gặp) ngay trên máy chủ, KHÔNG gửi tên ra dịch vụ AI bên ngoài; không chắc thì giữ màu chung
                if (tk.GioiTinh != 0 && tk.GioiTinh != 1) tk.GioiTinh = DoanGioiTinh(tk.HoLot, tk.Ten);
                if (tk.GioiTinh == 1) return tuoi < 30 ? "hong-phan" : tuoi < 45 ? "oai-huong" : tuoi < 55 ? "dao" : "bac-ha";
                if (tk.GioiTinh == 0) return tuoi < 30 ? "indigo" : tuoi < 45 ? "emerald" : "ocean";
                return "emerald";
            }
            catch { return ""; }
        }
        /// <summary>16/12/2026 — đoán giới tính theo họ tên tiếng Việt (chỉ để gợi ý màu giao diện, không ghi vào hồ sơ): 1 nữ, 0 nam, null không chắc.
        /// Cùng quy tắc với <c>SBQrGiaoDien.doanGioiTinh</c> (wwwroot/js/sb-qr-giaodien.js).</summary>
        public static int? DoanGioiTinh(string? hoLot, string? ten)
        {
            var tu = ((hoLot ?? "") + " " + (ten ?? "")).Trim().ToLowerInvariant().Normalize(System.Text.NormalizationForm.FormC)
                .Split(' ', StringSplitOptions.RemoveEmptyEntries);
            if (tu.Length == 0) return null;
            var dem = tu.Length > 2 ? tu.Skip(1).Take(tu.Length - 2).ToArray() : Array.Empty<string>();
            if (dem.Contains("thị")) return 1;
            if (dem.Contains("văn")) return 0;
            var t = tu[^1];
            if (TEN_NU.Contains(t)) return 1;
            if (TEN_NAM.Contains(t)) return 0;
            return null;
        }
        static readonly HashSet<string> TEN_NU = new() { "lan", "hoa", "hương", "mai", "linh", "trang", "thảo", "hà", "nga", "nhung", "hằng", "phương", "yến", "oanh", "vy", "vi", "my", "mỹ", "nhi", "trinh", "diễm", "hạnh", "huyền", "loan", "thúy", "thủy", "tuyết", "ngân", "giang", "hiền", "liên", "ly", "lý", "duyên", "quyên", "thư", "uyên", "vân", "nguyệt", "hồng", "dung", "chi", "trâm", "nhàn", "thơ", "huệ", "cúc", "đào", "hậu", "thắm", "xuyến" };
        static readonly HashSet<string> TEN_NAM = new() { "hùng", "dũng", "tuấn", "cường", "long", "phong", "thắng", "hoàng", "sơn", "nam", "quân", "đức", "trung", "kiên", "hiếu", "khoa", "tài", "toàn", "vinh", "việt", "thành", "tiến", "hưng", "huy", "đạt", "lực", "mạnh", "hải", "hiệp", "tùng", "phúc", "quang", "thịnh", "tú", "bình", "lâm", "trí", "nghĩa", "danh", "duy", "tân", "tín", "nhân", "phát", "lộc", "khải", "kiệt" };
        public static bool LaCeo(string? userName) => string.Equals((userName ?? "").Trim(), "ceo", StringComparison.OrdinalIgnoreCase);
        // 07/12/2026 chủ dự án: «admin thì được điều chỉnh lại toàn quyền hệ thống, bỏ quyền của ceo ra» — CHỈ admin TOÀN QUYỀN mọi chức năng
        // (trước đó là ceo). ceo theo vai trò «Điều hành (CEO)» ± quyền riêng như mọi người.
        // 12/12/2026 chủ dự án «hieutc cho quyền admin luôn» → «Có, sửa code»: toàn quyền = tài khoản admin HOẶC người admin phân công chức năng SYS_MENU
        // «Hệ thống · Toàn quyền như admin» (hethong_toanquyencontroller — vai trò «Quản trị» có sẵn) ở /VaiTro. Đọc bộ nhớ quyền FE «<user>_role»
        // (BE trả từ sp_HT_UYQUYEN_QuyenHieuLuc, hạn chế riêng «qr:» thắng); chưa nạp quyền → coi như không (GetPhanQuyen nạp trước khi gọi).
        public const string MA_TOANQUYEN = "hethong_toanquyencontroller";
        public static bool LaToanQuyen(string? userName)
        {
            var u = (userName ?? "").Trim();
            if (u.Length == 0) return false;
            if (string.Equals(u, "admin", StringComparison.OrdinalIgnoreCase)) return true;
            try
            {
                var ds = DocNho.Doi<List<MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen>>(new InMemoryCache().Get<string>(u + "_role"));
                if (ds == null) return false;
                return ds.Any(x => x?.ControllerName != null && x.IsXem && x.ControllerName.Equals(MA_TOANQUYEN, StringComparison.OrdinalIgnoreCase))
                    && !ds.Any(x => x?.ControllerName != null && x.IsXem && x.ControllerName.Equals("qr:" + MA_TOANQUYEN, StringComparison.OrdinalIgnoreCase));
            }
            catch { return false; }
        }
        /// <summary>12/12/2026 P1-1 — tài khoản được admin phân công chức năng SYS_MENU <paramref name="ma"/> (Xem) ĐÚNG theo phân quyền
        /// (bộ nhớ quyền «&lt;user&gt;_role»; hạn chế «qr:» thắng; không tự cho admin). Dùng thay so tên "ceo": <c>LaCeo(u) || CoChucNang(u, ma)</c>.</summary>
        public static bool CoChucNang(string? userName, string ma)
        {
            var u = (userName ?? "").Trim();
            if (u.Length == 0 || string.IsNullOrWhiteSpace(ma)) return false;
            try
            {
                var ds = DocNho.Doi<List<MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen>>(new InMemoryCache().Get<string>(u + "_role"));
                if (ds == null) return false;
                return ds.Any(x => x?.ControllerName != null && x.IsXem && x.ControllerName.Equals(ma, StringComparison.OrdinalIgnoreCase))
                    && !ds.Any(x => x?.ControllerName != null && x.IsXem && x.ControllerName.Equals("qr:" + ma, StringComparison.OrdinalIgnoreCase));
            }
            catch { return false; }
        }
        public static bool CeoHoacCo(string? userName, string ma) => LaCeo(userName) || CoChucNang(userName, ma);
        // 12/12/2026 P1-5 — tab trong màn = dòng SYS_MENU con (Controller 'tab'): hiện khi toàn quyền như admin hoặc được cấp Xem dòng đó (cấp sẵn theo màn cha, admin thu hẹp ở /VaiTro).
        public static bool CoTab(string? userName, string ma) => LaToanQuyen(userName) || CoChucNang(userName, ma);
        public static MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen ToanQuyenCeo(MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen q, string? userName)
        {
            if (q == null) q = new MODELS.HETHONG.TAIKHOAN.Dtos.MODELPhanQuyen();
            if (!LaToanQuyen(userName)) return q;
            q.IsXem = q.IsThem = q.IsCapNhat = q.IsXoa = q.IsDuyet = q.IsThongKe = true;
            return q;
        }

        public static int SessionTime = 15;

        // Cấu hình đọc một lần, tự nạp lại khi sửa appsettings.json
        /// <summary>Cấu hình đọc một lần cho cả chương trình; màn hình không mở lại tệp cấu hình</summary>
        public static IConfigurationRoot CauHinhGoc => _cauHinh;
        private static readonly IConfigurationRoot _cauHinh = new ConfigurationBuilder().AddJsonFile("appsettings.json", false, true).Build();
        public static string CauHinh(string khoa) => _cauHinh[khoa] ?? "";

        /// <summary>12/12/2026 — địa chỉ TRÌNH DUYỆT dùng để mở tệp «Files/…» (thay BEFileUrl): chính FE (đường /Files/… chuyển tiếp sang BE kèm
        /// mã đăng nhập — HomeController.TepBE.cs), kết thúc bằng «/». appsettings FE "TepQuaFE": false → quay về link thẳng BEFileUrl như cũ.
        /// Máy chủ tự gọi BE (tải tệp, bộ xem tài liệu ngoài) vẫn dùng CauHinh("BEFileUrl").</summary>
        public static string TepTrinhDuyet(Microsoft.AspNetCore.Http.HttpRequest? r = null)
        {
            if (string.Equals((CauHinh("TepQuaFE") ?? "").Trim(), "false", StringComparison.OrdinalIgnoreCase)) return CauHinh("BEFileUrl");
            r ??= _ngCanh?.HttpContext?.Request;
            if (r == null || !r.Host.HasValue) return "/";
            return r.Scheme + "://" + r.Host.Value + (r.PathBase.HasValue ? r.PathBase.Value!.TrimEnd('/') : "") + "/";
        }
        private static Microsoft.AspNetCore.Http.IHttpContextAccessor? _ngCanh;
        /// <summary>Gọi một lần lúc khởi động (Program.cs) để TepTrinhDuyet() biết yêu cầu hiện tại khi không truyền r.</summary>
        public static void GanNgCanh(Microsoft.AspNetCore.Http.IHttpContextAccessor a) => _ngCanh = a;

        // Mọi lệnh gọi BE đều cần token: đọc một lần cho mỗi phiên, không dựng lại cả hồ sơ tài khoản
        public static string Token(string? thongTin) => string.IsNullOrWhiteSpace(thongTin) ? "" : DocNho.Doi<MODELS.HETHONG.MODELTaiKhoan>(thongTin)?.Token ?? "";

        // Giữ kết nối tới BE để dùng lại: mỗi lần gọi không phải bắt tay TCP, TLS từ đầu
        private static readonly SocketsHttpHandler _ketNoi = new() { PooledConnectionLifetime = TimeSpan.FromMinutes(15), PooledConnectionIdleTimeout = TimeSpan.FromSeconds(100), UseCookies = false, MaxConnectionsPerServer = 100 };
        public static HttpClient TaoClient() => new(_ketNoi, disposeHandler: false);

        /// <summary>06/12/2026 — gắn X-SB-Host (tên miền người dùng đang mở) vào lệnh gọi BE nếu chưa có: BE chọn CSDL theo tên miền CHỈ từ header này
        /// (không có header → CSDL mặc định appsettings). host null → lấy từ yêu cầu hiện tại (nếu có).</summary>
        public static void GanTenMien(System.Net.Http.Headers.HttpHeaders headers, string? host = null)
        {
            try
            {
                host ??= new Microsoft.AspNetCore.Http.HttpContextAccessor().HttpContext?.Request.Host.Host;
                if (!string.IsNullOrWhiteSpace(host) && !headers.Contains("X-SB-Host")) headers.TryAddWithoutValidation("X-SB-Host", host);
            }
            catch { }
        }

        private static readonly ConcurrentDictionary<string, (DateTime Luc, Task<System.Net.HttpStatusCode> Viec)> _phien = new();

        /// <summary>Hỏi BE phiên còn hiệu lực không; kết quả tốt dùng lại trong 1 phút, mạng chập chờn thì thử lại trước khi báo lỗi</summary>
        public static System.Net.HttpStatusCode HoiPhien(string token)
        {
            var nay = DateTime.UtcNow;
            if (_phien.TryGetValue(token, out var x) && nay - x.Luc < TimeSpan.FromMinutes(1) && !x.Viec.IsFaulted && !(x.Viec.IsCompletedSuccessfully && (int)x.Viec.Result >= 400)) return x.Viec.GetAwaiter().GetResult();
            foreach (var k in _phien.Where(p => nay - p.Value.Luc > TimeSpan.FromMinutes(5)).Select(p => p.Key).ToList()) _phien.TryRemove(k, out _);
            var viec = Hoi(token);
            _phien[token] = (nay, viec);
            return viec.GetAwaiter().GetResult();
        }

        /// <summary>Vừa đăng nhập xong, phiên chắc chắn còn hạn: lệnh đầu tiên khỏi chờ hỏi lại</summary>
        public static void DaHoiPhien(string token)
        {
            if (!string.IsNullOrEmpty(token)) _phien[token] = (DateTime.UtcNow, Task.FromResult(System.Net.HttpStatusCode.OK));
        }

        private static async Task<System.Net.HttpStatusCode> Hoi(string token)
        {
            for (var lan = 1; ; lan++)
                try
                {
                    using var client = TaoClient();
                    client.Timeout = TimeSpan.FromMinutes(1);
                    client.BaseAddress = new Uri(CauHinh("BEUrl"));
                    client.DefaultRequestHeaders.Authorization = new System.Net.Http.Headers.AuthenticationHeaderValue("Bearer", token);
                    using var r = await client.PostAsJsonAsync(FE.Constants.URL_API.PING, new { }).ConfigureAwait(false);
                    return r.StatusCode;
                }
                catch (HttpRequestException) when (lan < 3) { await Task.Delay(150 * lan).ConfigureAwait(false); }
        }
    }

    /// <summary>Vừa đăng nhập xong thì gọi sẵn dữ liệu trang đầu trong lúc trình duyệt chạy hiệu ứng; mỗi kết quả dùng một lần, quá 60 giây thì bỏ</summary>
    public static class MoTruoc
    {
        private static readonly ConcurrentDictionary<string, (DateTime Luc, Task<ResponseData> Viec)> _ds = new();
        private static readonly TimeSpan _han = TimeSpan.FromSeconds(60);

        public static Task<ResponseData>? Them(string token, string action, Func<ResponseData> goi)
        {
            if (string.IsNullOrEmpty(token)) return null;
            foreach (var x in _ds.Where(x => DateTime.UtcNow - x.Value.Luc > _han).Select(x => x.Key).ToList()) _ds.TryRemove(x, out _);
            var viec = Task.Run(goi);
            _ds[token + "|" + action] = (DateTime.UtcNow, viec);
            return viec;
        }

        /// <summary>Lệnh đang chạy dở thì giữ lại cho lần gọi sau, không chạy lại từ đầu</summary>
        public static void Giu(string token, string action, Task<ResponseData> viec)
        {
            if (!string.IsNullOrEmpty(token)) _ds[token + "|" + action] = (DateTime.UtcNow, viec);
        }

        public static Task<ResponseData>? Lay(string token, string action) =>
            !string.IsNullOrEmpty(token) && _ds.TryRemove(token + "|" + action, out var x) && DateTime.UtcNow - x.Luc <= _han ? x.Viec : null;
    }

    /// <summary>Dữ liệu BE trả về, giữ nguyên chữ JSON: không dựng cây rồi viết lại, chỗ nào cần mới đổi sang đối tượng</summary>
    [System.Text.Json.Serialization.JsonConverter(typeof(DuLieuThoJson))]
    public sealed class DuLieuTho : Newtonsoft.Json.Linq.JRaw
    {
        private readonly string _chu;
        public DuLieuTho(string chu) : base(chu) => _chu = chu;
        public override string ToString() => _chu;
    }

    public sealed class DuLieuThoJson : System.Text.Json.Serialization.JsonConverter<DuLieuTho>
    {
        public override DuLieuTho? Read(ref System.Text.Json.Utf8JsonReader reader, Type typeToConvert, System.Text.Json.JsonSerializerOptions options) => throw new NotSupportedException();
        public override void Write(System.Text.Json.Utf8JsonWriter writer, DuLieuTho value, System.Text.Json.JsonSerializerOptions options) => writer.WriteRawValue(value.ToString());
    }

    /// <summary>Đọc kết quả BE và nhớ ngắn các lệnh tra cứu (danh mục chọn, thông tin người dùng): nhiều ô chọn cùng danh mục chỉ gọi một lần</summary>
    public static class DocNho
    {
        private static readonly TimeSpan _han = TimeSpan.FromSeconds(45);
        private static readonly System.Text.RegularExpressions.Regex _traCuu = new(@"combo-?box|/get-by-?user-?name$|/is-truongphong$|/get-lanh-dao-by-username$|^nhomquyen/get-all$", System.Text.RegularExpressions.RegexOptions.IgnoreCase | System.Text.RegularExpressions.RegexOptions.Compiled);
        private static readonly System.Text.RegularExpressions.Regex _ghi = new(@"insert|update|delete|create|save|import|approve|assign|move|change|reset|post-|luu|xoa|them|sua|duyet|gui|chot|xac-nhan|giao|chuyen|cap-nhat|dong-bo", System.Text.RegularExpressions.RegexOptions.IgnoreCase | System.Text.RegularExpressions.RegexOptions.Compiled);
        private static readonly ConcurrentDictionary<string, (DateTime Luc, Task<ResponseData> Viec)> _ds = new();
        private static DateTime _don = DateTime.UtcNow;

        public static Task<ResponseData> Lay<T>(string token, string action, T model, Func<Task<ResponseData>> goi)
        {
            if (string.IsNullOrEmpty(token)) return goi();
            if (!_traCuu.IsMatch(action))
            {
                // Vừa ghi dữ liệu thì các danh mục của phiên này đọc lại
                if (_ghi.IsMatch(action)) return GoiRoiBo(token, goi);
                return goi();
            }
            var nay = DateTime.UtcNow; var khoa = token + "|" + action + "|" + System.Text.Json.JsonSerializer.Serialize(model);
            if (_ds.TryGetValue(khoa, out var x) && nay - x.Luc < _han && !x.Viec.IsFaulted && !(x.Viec.IsCompletedSuccessfully && !x.Viec.Result.Status)) return SaoChep(x.Viec);
            if (nay - _don > TimeSpan.FromMinutes(2)) { _don = nay; foreach (var k in _ds.Where(p => nay - p.Value.Luc > _han).Select(p => p.Key).ToList()) _ds.TryRemove(k, out _); }
            var viec = goi(); _ds[khoa] = (nay, viec); return SaoChep(viec);
        }
        private static async Task<ResponseData> GoiRoiBo(string token, Func<Task<ResponseData>> goi)
        {
            try { return await goi().ConfigureAwait(false); }
            finally { foreach (var k in _ds.Keys.Where(k => k.StartsWith(token + "|", StringComparison.Ordinal)).ToList()) _ds.TryRemove(k, out _); }
        }
        // Mỗi nơi gọi một bản riêng để không sửa lẫn nhau
        private static async Task<ResponseData> SaoChep(Task<ResponseData> viec) { var x = await viec.ConfigureAwait(false); return new ResponseData { Status = x.Status, Message = x.Message, Data = x.Data }; }

        // Cùng một chuỗi đã nhớ thì không dịch lại; đối tượng chỉ để đọc
        private static readonly System.Runtime.CompilerServices.ConditionalWeakTable<string, ConcurrentDictionary<Type, object?>> _doi = new();
        public static T? Doi<T>(string? json) where T : class => string.IsNullOrWhiteSpace(json) ? null : (T?)_doi.GetOrCreateValue(json).GetOrAdd(typeof(T), _ => Newtonsoft.Json.JsonConvert.DeserializeObject<T>(json));

        public static T BanRieng<T>(T x) where T : class => Newtonsoft.Json.JsonConvert.DeserializeObject<T>(Newtonsoft.Json.JsonConvert.SerializeObject(x))!;

        public static ResponseData DocKetQua(byte[] noiDung)
        {
            var kq = new ResponseData(); bool thanhCong = false; var ma = 0; object? duLieu = null; string? tin = null;
            try
            {
                using var d = System.Text.Json.JsonDocument.Parse(noiDung);
                foreach (var p in d.RootElement.EnumerateObject())
                    switch (p.Name.ToLowerInvariant())
                    {
                        case "success": thanhCong = p.Value.ValueKind == System.Text.Json.JsonValueKind.True; break;
                        case "statuscode": ma = p.Value.ValueKind == System.Text.Json.JsonValueKind.Number ? p.Value.GetInt32() : 0; break;
                        case "message": tin = p.Value.ValueKind == System.Text.Json.JsonValueKind.String ? p.Value.GetString() : null; break;
                        case "result":
                            duLieu = p.Value.ValueKind switch
                            {
                                System.Text.Json.JsonValueKind.Object or System.Text.Json.JsonValueKind.Array => new DuLieuTho(p.Value.GetRawText()),
                                System.Text.Json.JsonValueKind.Null or System.Text.Json.JsonValueKind.Undefined => null,
                                _ => Newtonsoft.Json.JsonConvert.DeserializeObject<object>(p.Value.GetRawText())
                            };
                            break;
                    }
            }
            catch (System.Text.Json.JsonException)
            {
                // BE trả dạng khác chuẩn: đọc theo cách cũ
                var x = Newtonsoft.Json.JsonConvert.DeserializeObject<MODELS.BASE.MODELAPIBasic>(System.Text.Encoding.UTF8.GetString(noiDung));
                if (x != null) { thanhCong = x.Success; ma = x.StatusCode; tin = x.Message; duLieu = x.Result; }
            }
            kq.Message = tin!; kq.Data = duLieu!;
            if (!thanhCong || ma != Convert.ToInt32(MODELS.COMMON.StatusCode.Success)) kq.Status = false;
            return kq;
        }
    }
}
