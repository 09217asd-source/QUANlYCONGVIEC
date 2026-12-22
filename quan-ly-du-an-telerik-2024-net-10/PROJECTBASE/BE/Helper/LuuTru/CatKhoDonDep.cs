using System.Data;
using System.Diagnostics;
using System.Globalization;
using System.IO.Compression;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using System.Text.RegularExpressions;
using Microsoft.Data.SqlClient;
using Microsoft.Data.Sqlite;
using Microsoft.AspNetCore.Http.Features;
using Microsoft.Net.Http.Headers;
using Microsoft.AspNetCore.WebUtilities;

namespace BE.Helper.LuuTru
{
    /// <summary>
    /// 15/12/2026 — «CẤT KHO · DỌN · PHỤC HỒI» cho màn «Kho lưu trữ &amp; Hiệu năng máy chủ».
    /// Chủ dự án: «cái nào xoá được thì cho admin xoá luôn» · «cái nào cất kho thì cho admin cất kho và xoá luôn khi cất» ·
    /// «cho phép đóng gói tuần tự từng năm cũ nhất» · «đóng gói khi nào cần lưu kho và xoá trên máy chủ, khi nào cần thì phục hồi lại».
    /// Thiết kế: DOCUMENTS/HeThong/ThietKe_LuuTru_DiDong_GiamSatMayChu_15-12.md (mục 10).
    ///
    /// MỤC (không đụng số liệu nghiệp vụ / lương / chấm công / KPI):
    ///   LOG      dbo.Log (nhật ký lỗi + gọi API)              — THEO NĂM, năm cũ nhất trước
    ///   JOB      dbo.HT_JOB_NHATKY (nhật ký job nền)           — THEO NĂM
    ///   CHUPANH  dbo.HT_QUYEN_CHUPANH (ảnh chụp quyền)         — THEO NĂM
    ///   TEP      tệp đính kèm wwwroot/Files/&lt;thư mục&gt;/…        — THEO NĂM (ngày sửa tệp), admin chọn thư mục; tệp hệ thống / mẫu không cất
    ///   BK       bảng sao lưu tay dbo._bk_*                   — chọn từng bảng, cũ hơn N ngày (≥ 7)
    ///   TEMP     wwwroot/Files/Temp/UploadFile/* tải lên dở    — CHỈ XOÁ (rác)
    /// Một năm chỉ cất được khi cả năm đã qua và cũ hơn số ngày giữ lại (mặc định 90, tối thiểu 30) — năm đang chạy không cất.
    /// Theo thứ tự: chỉ cất được NĂM CŨ NHẤT còn dữ liệu; «Cất lần lượt» chạy từ năm cũ nhất tới năm đủ điều kiện mới nhất, mỗi năm một gói,
    /// lỗi ở năm nào thì dừng (năm sau không làm).
    ///
    /// Mỗi lần cất: chốt tập (khoảng ngày + Id lớn nhất) → Archive_&lt;MỤC&gt;_Nam_&lt;yyyy&gt;_&lt;thời gian&gt;.zip (manifest.json + data.sqlite | attachments/)
    /// → mở lại gói kiểm SHA-256 + số dòng / số tệp + dung lượng → xoá đúng tập đã chốt (lô 2.000 dòng; tệp từng cái) → lịch sử HT_LUUTRU_LICHSU.
    /// PHỤC HỒI: gói còn trên máy chủ hoặc tải lên lại → nạp bảng tạm → chèn dòng CHƯA CÓ (theo Id; bảng không Id: từ chối nếu năm đó đã có dữ liệu);
    /// bảng _bk_ đã xoá → tạo lại đúng kiểu cột; tệp → giải nén về đúng chỗ cũ, tệp đã có thì bỏ qua (giữ ngày sửa gốc).
    /// </summary>
    public sealed class CatKhoDonDep
    {
        public sealed record Muc(string Ma, string Ten, string Loai, string? Bang, string? CotNgay, string? CotId, string MoTa);

        public static readonly Muc[] MUC =
        {
            new("LOG", "Nhật ký hệ thống (bảng Log)", "BANG", "Log", "Date", "Id", "Nhật ký lỗi và lời gọi API của BE. Màn Nhật ký chỉ cần dữ liệu gần đây."),
            new("JOB", "Nhật ký job nền", "BANG", "HT_JOB_NHATKY", "BatDau", "Id", "Lượt chạy job nền (nhắc việc, sao lưu, lương tự động…)."),
            new("CHUPANH", "Ảnh chụp quyền", "BANG", "HT_QUYEN_CHUPANH", "NgayChup", null, "Bản chụp quyền dùng để so trước – sau mỗi đợt đổi quyền."),
            new("TEP", "Tệp đính kèm", "TEP", null, null, null, "Tệp người dùng tải lên (công việc, hồ sơ, chấm công…). Cất xong, tệp năm đó không mở được tới khi phục hồi."),
            new("BK", "Bảng sao lưu tay _bk_*", "BK", null, null, null, "Bảng sao lưu tạo khi sửa dữ liệu PROD (tên có ngày). Cất vào gói rồi xoá bảng."),
            new("TEMP", "Tệp tải lên dở (Files/Temp)", "TEMP", null, null, null, "Thư mục tạm của lần tải tệp bị bỏ dở — rác, chỉ xoá."),
        };
        /// <summary>Thư mục trong wwwroot/Files KHÔNG cất (tệp hệ thống, mẫu, logo, tạm).</summary>
        public static readonly HashSet<string> TEP_HE_THONG = new(StringComparer.OrdinalIgnoreCase) { "Temp", "mau", "HOSOMAU_BIEUMAU", "logo", "BARCODE", "HINHANH", "LuuTru", MODELS.COMMON.KhoTepDoc.THU_MUC_KHOI };
        public const int GIU_NGAY_MAC_DINH = 90, GIU_NGAY_TOI_THIEU = 30;

        private readonly string? _chuoi;
        private readonly string _wwwroot;
        public string ThuMucGoi { get; }
        private readonly string _lichSuTep;
        public CatKhoDonDep(string? chuoi, string wwwroot, string contentRoot, IConfiguration cfg)
        {
            _chuoi = chuoi; _wwwroot = Path.GetFullPath(wwwroot);
            var tm = cfg["LuuTru:ThuMucGoi"];
            ThuMucGoi = string.IsNullOrWhiteSpace(tm) ? Path.Combine(contentRoot, "App_Data", "LuuTru", "Goi") : tm;
            _lichSuTep = Path.Combine(contentRoot, "App_Data", "LuuTru", "lichsu.jsonl");
        }

        private SqlConnection Mo()
        {
            if (string.IsNullOrEmpty(_chuoi)) throw new InvalidOperationException("Chưa có chuỗi kết nối CSDL.");
            var k = new SqlConnection(_chuoi); k.Open(); return k;   // như job: không SESSION_CONTEXT — dữ liệu kỹ thuật mọi đơn vị
        }
        private static Muc LayMuc(string? ma) => MUC.FirstOrDefault(m => m.Ma.Equals(ma ?? "", StringComparison.OrdinalIgnoreCase)) ?? throw new InvalidOperationException("Mục không hợp lệ.");
        internal static string Q(string ten) => "[" + ten.Replace("]", "]]") + "]";
        private static int GiuNgay(int? n) => Math.Max(GIU_NGAY_TOI_THIEU, n ?? GIU_NGAY_MAC_DINH);
        /// <summary>Năm Y cất được khi 01/01/(Y+1) ≤ hôm nay − số ngày giữ.</summary>
        private static bool NamDuDieuKien(int y, int giu) => new DateTime(y + 1, 1, 1) <= DateTime.Today.AddDays(-giu);

        // ===================================================== XEM =====================================================
        public async Task<object> XemAsync(int? giuNgay, int? bkNgay, bool tinhLai, CancellationToken huy)
        {
            var giu = GiuNgay(giuNgay); var bkN = Math.Max(7, bkNgay ?? 30);
            var ds = new List<object>();
            using var k = Mo();
            foreach (var m in MUC)
            {
                try
                {
                    switch (m.Loai)
                    {
                        case "BANG":
                            {
                                var nam = await DemTheoNamAsync(k, m, huy);
                                ds.Add(new { m.Ma, m.Ten, m.Loai, m.MoTa, GiuNgay = giu, Nam = nam.Select(n => new { n.Nam, SoDong = n.SoDong, n.KichThuoc, DuDieuKien = NamDuDieuKien(n.Nam, giu) }) });
                                break;
                            }
                        case "TEP":
                            {
                                var tk = ThongKeTep(tinhLai);
                                ds.Add(new
                                {
                                    m.Ma, m.Ten, m.Loai, m.MoTa, GiuNgay = giu, tk.Luc,
                                    ThuMuc = tk.ThuMuc.OrderByDescending(x => x.Value.Sum(v => v.Value.kt)).Select(x => new { Ten = x.Key, SoTep = x.Value.Sum(v => v.Value.so), KichThuoc = x.Value.Sum(v => v.Value.kt) }),
                                    Nam = tk.ThuMuc.SelectMany(x => x.Value.Select(v => (Nam: v.Key, ThuMuc: x.Key, v.Value.so, v.Value.kt)))
                                        .GroupBy(x => x.Nam).OrderBy(g => g.Key)
                                        .Select(g => new
                                        {
                                            Nam = g.Key, SoTep = g.Sum(x => x.so), KichThuoc = g.Sum(x => x.kt), DuDieuKien = NamDuDieuKien(g.Key, giu),
                                            TheoThuMuc = g.OrderByDescending(x => x.kt).Select(x => new { x.ThuMuc, SoTep = x.so, KichThuoc = x.kt })
                                        }),
                                    HeThong = TEP_HE_THONG
                                });
                                break;
                            }
                        case "BK":
                            {
                                var bk = await DsBkAsync(k, bkN, huy);
                                ds.Add(new { m.Ma, m.Ten, m.Loai, m.MoTa, SoNgay = bkN, SoDong = bk.Sum(b => b.SoDong), KichThuoc = bk.Sum(b => b.KichThuoc), Bang = bk });
                                break;
                            }
                        default:
                            {
                                var t = QuetTemp(2);
                                ds.Add(new { m.Ma, m.Ten, m.Loai, m.MoTa, SoNgay = 2, SoTep = t.so, KichThuoc = t.kt, SoThuMuc = t.ds.Count });
                                break;
                            }
                    }
                }
                catch (Exception ex) { ds.Add(new { m.Ma, m.Ten, m.Loai, m.MoTa, Loi = ex.Message }); }
            }
            return new { Muc = ds, ThuMucGoi, TrongDia = DiaTrong(ThuMucGoi), DangChay = _tacVu is { Xong: false } ? _tacVu.Ma : null, NamHienTai = DateTime.Today.Year };
        }

        private sealed record NamBang(int Nam, long SoDong, long KichThuoc);
        private static async Task<List<NamBang>> DemTheoNamAsync(SqlConnection k, Muc m, CancellationToken huy)
        {
            var ds = new List<NamBang>();
            using var c = new SqlCommand($@"SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
IF OBJECT_ID('dbo.{m.Bang}','U') IS NULL RETURN;
DECLARE @tong bigint = (SELECT SUM(row_count) FROM sys.dm_db_partition_stats WHERE object_id = OBJECT_ID('dbo.{m.Bang}') AND index_id < 2);
DECLARE @kt bigint = (SELECT SUM(reserved_page_count) * 8192 FROM sys.dm_db_partition_stats WHERE object_id = OBJECT_ID('dbo.{m.Bang}'));
SELECT YEAR({Q(m.CotNgay!)}), COUNT_BIG(*), CASE WHEN ISNULL(@tong,0) = 0 THEN 0 ELSE @kt * COUNT_BIG(*) / @tong END
FROM dbo.{Q(m.Bang!)} WHERE {Q(m.CotNgay!)} IS NOT NULL GROUP BY YEAR({Q(m.CotNgay!)}) ORDER BY 1;", k) { CommandTimeout = 300 };
            using var r = await c.ExecuteReaderAsync(huy);
            while (await r.ReadAsync(huy)) ds.Add(new NamBang(r.GetInt32(0), r.GetInt64(1), r.GetInt64(2)));
            return ds;
        }

        public sealed record BangBk(string Ten, DateTime? Ngay, long SoDong, long KichThuoc);
        private static readonly Regex _ngayBk = new(@"(20\d{2})(\d{2})(\d{2})", RegexOptions.Compiled);
        private static async Task<List<BangBk>> DsBkAsync(SqlConnection k, int n, CancellationToken huy)
        {
            var ds = new List<BangBk>();
            using var c = new SqlCommand(@"SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
SELECT t.name, t.create_date, ISNULL(SUM(CASE WHEN p.index_id<2 THEN p.row_count END),0), ISNULL(SUM(p.reserved_page_count),0)*8192
FROM sys.tables t LEFT JOIN sys.dm_db_partition_stats p ON p.object_id=t.object_id
WHERE t.schema_id=1 AND t.name LIKE '[_]bk[_]%' GROUP BY t.name, t.create_date", k) { CommandTimeout = 120 };
            using var r = await c.ExecuteReaderAsync(huy);
            var moc = DateTime.Today.AddDays(-n);
            while (await r.ReadAsync(huy))
            {
                var ten = r.GetString(0); DateTime ngay = r.GetDateTime(1);
                var mm = _ngayBk.Matches(ten).LastOrDefault();
                if (mm != null && DateTime.TryParseExact(mm.Value, "yyyyMMdd", null, DateTimeStyles.None, out var d) && d <= DateTime.Today.AddDays(1)) ngay = d;
                if (ngay < moc) ds.Add(new BangBk(ten, ngay, r.GetInt64(2), r.GetInt64(3)));
            }
            return ds.OrderBy(b => b.Ngay).ThenBy(b => b.Ten).ToList();
        }

        // ---------- tệp đính kèm ----------
        private string GocFiles => Path.Combine(_wwwroot, "Files");
        private sealed record TkTep(DateTime Luc, Dictionary<string, Dictionary<int, (long so, long kt)>> ThuMuc);
        private static TkTep? _tkTep;
        private TkTep ThongKeTep(bool tinhLai)
        {
            var c = _tkTep;
            if (!tinhLai && c != null && (DateTime.Now - c.Luc).TotalMinutes < 10) return c;
            var kq = new Dictionary<string, Dictionary<int, (long so, long kt)>>(StringComparer.OrdinalIgnoreCase);
            if (Directory.Exists(GocFiles))
                foreach (var d in new DirectoryInfo(GocFiles).EnumerateDirectories())
                {
                    if (TEP_HE_THONG.Contains(d.Name) || (d.Attributes & FileAttributes.ReparsePoint) != 0) continue;
                    var nam = new Dictionary<int, (long so, long kt)>();
                    foreach (var f in DuyetTep(d.FullName))
                    {
                        var y = f.LastWriteTime.Year; var x = nam.GetValueOrDefault(y);
                        nam[y] = (x.so + 1, x.kt + f.Length);
                    }
                    if (nam.Count > 0) kq[d.Name] = nam;
                }
            return _tkTep = new TkTep(DateTime.Now, kq);
        }
        private static IEnumerable<FileInfo> DuyetTep(string thuMuc) =>
            new DirectoryInfo(thuMuc).EnumerateFiles("*", new EnumerationOptions { RecurseSubdirectories = true, IgnoreInaccessible = true, AttributesToSkip = FileAttributes.ReparsePoint | FileAttributes.System });

        /// <summary>16/12/2026: tệp đánh dấu của kho tệp thông minh («x.pdf.sbz») — nội dung nằm ở Files/__khotep.</summary>
        private static bool LaDauKhoTep(FileInfo f, out MODELS.COMMON.KhoTepDoc.DauTep? dau)
        {
            dau = null;
            if (!f.Name.EndsWith(MODELS.COMMON.KhoTepDoc.DUOI_DAU, StringComparison.OrdinalIgnoreCase)) return false;
            dau = MODELS.COMMON.KhoTepDoc.DocDau(f.FullName.Substring(0, f.FullName.Length - MODELS.COMMON.KhoTepDoc.DUOI_DAU.Length));
            return dau != null;
        }
        private string ThuMucTemp => Path.Combine(GocFiles, "Temp", "UploadFile");
        private (long so, long kt, List<DirectoryInfo> ds) QuetTemp(int n)
        {
            var ds = new List<DirectoryInfo>(); long so = 0, kt = 0;
            if (!Directory.Exists(ThuMucTemp)) return (0, 0, ds);
            var moc = DateTime.Now.AddDays(-n);
            foreach (var d in new DirectoryInfo(ThuMucTemp).EnumerateDirectories())
            {
                if ((d.Attributes & FileAttributes.ReparsePoint) != 0 || !MODELS.COMMON.DuongTepAnToan.LaThuMucTam(d.Name)) continue;
                var tep = DuyetTep(d.FullName).ToList();
                var moi = tep.Count == 0 ? d.LastWriteTime : tep.Max(f => f.LastWriteTime);
                if (moi >= moc) continue;
                ds.Add(d); so += tep.Count; kt += tep.Sum(f => f.Length);
            }
            return (so, kt, ds);
        }

        internal static long? DiaTrong(string thuMuc) { try { Directory.CreateDirectory(thuMuc); return new DriveInfo(Path.GetPathRoot(Path.GetFullPath(thuMuc))!).AvailableFreeSpace; } catch { return null; } }

        // ===================================================== TÁC VỤ NỀN =====================================================
        public sealed class TacVu
        {
            public string Ma { get; init; } = ""; public string Nguoi { get; init; } = ""; public DateTime BatDau { get; init; } = DateTime.Now;
            public bool Xong { get; set; } public bool Loi { get; set; } public int PhanTram { get; set; }
            public List<string> NhatKy { get; } = new(); public List<object> KetQua { get; } = new();
            public void Ghi(string s) { lock (NhatKy) NhatKy.Add(DateTime.Now.ToString("HH:mm:ss") + "  " + s); }
        }
        private static TacVu? _tacVu;
        private static readonly object _khoa = new();
        public object? TienDo(int tu)
        {
            var t = _tacVu; if (t == null) return null;
            string[] dong; lock (t.NhatKy) dong = t.NhatKy.Skip(Math.Max(0, tu)).ToArray();
            return new { t.Ma, t.Nguoi, t.BatDau, t.Xong, t.Loi, t.PhanTram, Tu = tu, NhatKy = dong, Tong = t.NhatKy.Count, t.KetQua };
        }

        public sealed class YeuCau
        {
            public string? Ma { get; set; } public int? Nam { get; set; } public bool LanLuot { get; set; } public int? GiuNgay { get; set; }
            public int? SoNgay { get; set; } public List<string>? Bang { get; set; } public List<string>? ThuMuc { get; set; }
            public string? XacNhan { get; set; } public string? Goi { get; set; }
        }

        private TacVu Chay(string ma, string nguoi, string? ip, string moTa, Func<TacVu, Task> viec)
        {
            var t = new TacVu { Ma = ma, Nguoi = nguoi };
            lock (_khoa)
            {
                if (_tacVu is { Xong: false }) throw new InvalidOperationException("Đang chạy «" + _tacVu.Ma + "» của " + _tacVu.Nguoi + " — chờ xong rồi chạy tiếp.");
                _tacVu = t;
            }
            t.Ghi($"{nguoi} ({ip}) bắt đầu: {moTa}");
            _ = Task.Run(async () =>
            {
                var sw = Stopwatch.StartNew();
                try { await viec(t); t.PhanTram = 100; t.Ghi($"XONG trong {sw.Elapsed.TotalSeconds:0} giây."); }
                catch (Exception ex) { t.Loi = true; t.Ghi("LỖI — dừng: " + ex.Message); await GhiLichSuAsync(nguoi, ip, ma, null, null, "LOI", 0, 0, null, ex.Message); }
                finally { t.Xong = true; _tkTep = null; }
            });
            return t;
        }

        /// <summary>CẤT + XOÁ. Bảng / tệp theo năm: chỉ năm cũ nhất; LanLuot = mọi năm đủ điều kiện, cũ → mới.</summary>
        public async Task<TacVu> CatAsync(YeuCau yc, string nguoi, string? ip, CancellationToken huy)
        {
            var m = LayMuc(yc.Ma);
            if (!string.Equals((yc.XacNhan ?? "").Trim(), "XOA", StringComparison.Ordinal)) throw new InvalidOperationException("Gõ đúng chữ XOA để xác nhận cất kho và xoá trên máy chủ.");
            var giu = GiuNgay(yc.GiuNgay);
            if (m.Loai == "TEMP")
                return Chay(m.Ma, nguoi, ip, m.Ten + " — cũ hơn 2 ngày", t => DonTempAsync(t, 2, nguoi, ip));
            if (m.Loai == "BK")
            {
                var n = Math.Max(7, yc.SoNgay ?? 30);
                if (yc.Bang == null || yc.Bang.Count == 0) throw new InvalidOperationException("Chọn ít nhất một bảng _bk_.");
                var chon = yc.Bang;
                return Chay(m.Ma, nguoi, ip, $"{m.Ten} — {chon.Count} bảng", t => CatBkAsync(t, n, chon, nguoi, ip));
            }
            // theo năm
            List<int> conNam;
            List<string>? thuMuc = null;
            if (m.Loai == "TEP")
            {
                var tk = ThongKeTep(true);
                thuMuc = (yc.ThuMuc ?? new()).Where(x => tk.ThuMuc.ContainsKey(x) && !TEP_HE_THONG.Contains(x)).Distinct(StringComparer.OrdinalIgnoreCase).ToList();
                if (thuMuc.Count == 0) throw new InvalidOperationException("Chọn ít nhất một thư mục tệp.");
                conNam = thuMuc.SelectMany(x => tk.ThuMuc[x].Keys).Distinct().OrderBy(x => x).ToList();
            }
            else { using var k = Mo(); conNam = (await DemTheoNamAsync(k, m, huy)).Select(x => x.Nam).OrderBy(x => x).ToList(); }
            var du = conNam.Where(y => NamDuDieuKien(y, giu)).ToList();
            if (du.Count == 0) throw new InvalidOperationException($"Chưa có năm nào đủ điều kiện (cả năm đã qua và cũ hơn {giu} ngày).");
            List<int> lam;
            if (yc.LanLuot) lam = du;
            else
            {
                var nam = yc.Nam ?? du[0];
                if (nam != conNam[0]) throw new InvalidOperationException($"Phải cất lần lượt từ năm cũ nhất — năm cũ nhất còn dữ liệu là {conNam[0]}.");
                lam = new() { nam };
            }
            if (m.Ma == "LOG") await KiemSoDoDonViAsync(lam, huy);
            var moTa = $"{m.Ten} — năm {string.Join(", ", lam)}" + (thuMuc != null ? $" (thư mục: {string.Join(", ", thuMuc)})" : "") + $", giữ {giu} ngày gần nhất";
            return Chay(m.Ma, nguoi, ip, moTa, async t =>
            {
                for (int i = 0; i < lam.Count; i++)
                {
                    t.Ghi($"——— Năm {lam[i]} ({i + 1}/{lam.Count}) ———");
                    int tu = i * 100 / lam.Count, den = (i + 1) * 100 / lam.Count;
                    if (m.Loai == "TEP") await CatTepNamAsync(t, lam[i], thuMuc!, nguoi, ip, tu, den);
                    else await CatBangNamAsync(t, m, lam[i], nguoi, ip, tu, den);
                }
            });
        }

        /// <summary>15/12/2026 — bảng Log là nguồn đo «Sử dụng theo đơn vị» (DonViSuDungApi.cs): chỉ cất năm mà mọi ngày có nhật ký đã chốt số đo.
        /// Chưa chạy SQL đo sử dụng (thiếu thủ tục) thì không chặn.</summary>
        private async Task KiemSoDoDonViAsync(List<int> nams, CancellationToken huy)
        {
            using var k = Mo();
            using (var c0 = new SqlCommand("SELECT OBJECT_ID('dbo.sp_HT_DonVi_SuDung')", k))
                if (await c0.ExecuteScalarAsync(huy) is DBNull or null) return;
            foreach (var nam in nams)
            {
                using var c = new SqlCommand("dbo.sp_HT_DonVi_SuDung", k) { CommandType = System.Data.CommandType.StoredProcedure, CommandTimeout = 300 };
                c.Parameters.AddWithValue("@Lenh", "NAMCHOT"); c.Parameters.AddWithValue("@Nam", nam);
                var n = Convert.ToInt32(await c.ExecuteScalarAsync(huy) ?? 0);
                if (n > 0) throw new InvalidOperationException($"Năm {nam} còn {n} ngày nhật ký chưa chốt số đo «Sử dụng theo đơn vị» (dùng để tính phí đơn vị thuê) — chờ job đêm chốt xong, hoặc bấm «Chốt số đo» ở màn Sử dụng theo đơn vị, rồi cất lại.");
            }
        }

        private static int PT(int tu, int den, double tl) => tu + (int)((den - tu) * Math.Clamp(tl, 0, 1));

        /// <summary>Bảng kỹ thuật một năm: chốt tập → gói → kiểm → xoá theo lô.</summary>
        private async Task CatBangNamAsync(TacVu t, Muc m, int nam, string nguoi, string? ip, int pTu, int pDen)
        {
            DateTime tu = new(nam, 1, 1), den = new(nam + 1, 1, 1);
            using var k = Mo();
            long? maxId = null;
            if (m.CotId != null)
            {
                using var c = new SqlCommand($"SELECT MAX({Q(m.CotId)}) FROM dbo.{Q(m.Bang!)} WHERE {Q(m.CotNgay!)} >= @tu AND {Q(m.CotNgay!)} < @den", k) { CommandTimeout = 300 };
                c.Parameters.AddWithValue("@tu", tu); c.Parameters.AddWithValue("@den", den);
                var v = await c.ExecuteScalarAsync();
                if (v == null || v is DBNull) { t.Ghi($"Năm {nam}: không còn dòng nào."); return; }
                maxId = Convert.ToInt64(v);
            }
            var dk = $"{Q(m.CotNgay!)} >= @tu AND {Q(m.CotNgay!)} < @den" + (maxId != null ? $" AND {Q(m.CotId!)} <= @maxId" : "");
            void Tham(SqlCommand c) { c.Parameters.AddWithValue("@tu", tu); c.Parameters.AddWithValue("@den", den); if (maxId != null) c.Parameters.AddWithValue("@maxId", maxId.Value); }
            var dkChu = $"{m.CotNgay} >= {tu:yyyy-MM-dd} AND {m.CotNgay} < {den:yyyy-MM-dd}" + (maxId != null ? $" AND {m.CotId} <= {maxId}" : "");

            var goi = new GoiCatKho(ThuMucGoi, m.Ma, nam, nguoi);
            long daXuat;
            try { daXuat = await goi.XuatBangAsync(k, m.Bang!, dk, Tham, t, pTu, PT(pTu, pDen, .45)); }
            catch { goi.Huy(); throw; }
            if (daXuat == 0) { goi.Huy(); t.Ghi($"Năm {nam}: không còn dòng nào."); return; }
            var tt = goi.DongGoiBang(new() { ["muc"] = m.Ma, ["loai"] = "BANG", ["bang"] = m.Bang, ["nam"] = nam, ["cot_ngay"] = m.CotNgay, ["cot_id"] = m.CotId, ["dieu_kien"] = dkChu }, t);

            long daXoa = 0;
            while (true)
            {
                using var c = new SqlCommand($"DELETE TOP (2000) FROM dbo.{Q(m.Bang!)} WHERE {dk}; SELECT @@ROWCOUNT;", k) { CommandTimeout = 300 };
                Tham(c);
                var so = Convert.ToInt64(await c.ExecuteScalarAsync());
                if (so == 0) break;
                daXoa += so;
                t.PhanTram = PT(pTu, pDen, .55 + .4 * daXoa / daXuat);
                if (daXoa % 20000 < 2000) t.Ghi($"Đã xoá {daXoa:N0} / {daXuat:N0} dòng…");
                await Task.Delay(150);
            }
            t.Ghi($"Năm {nam}: đã xoá {daXoa:N0} dòng (đã cất {daXuat:N0}).");
            if (daXoa != daXuat) t.Ghi("⚠ Số dòng xoá khác số dòng đã cất — gói vẫn giữ đủ dữ liệu đã xuất; kiểm lại.");
            await ReorgAsync(k, m.Bang!, t);
            t.KetQua.Add(new { m.Ma, Nam = nam, SoDong = daXuat, DaXoa = daXoa, tt.Goi, tt.KichThuoc });
            await GhiLichSuAsync(nguoi, ip, m.Ma, nam, tt.Goi, "DA_CAT", daXuat, tt.KichThuoc, tt.Sha256, daXoa == daXuat ? null : $"Xoá {daXoa} ≠ cất {daXuat}");
        }

        /// <summary>Tệp đính kèm một năm (theo ngày sửa tệp) trong các thư mục đã chọn: gói attachments/… → kiểm → xoá tệp + thư mục rỗng.</summary>
        private async Task CatTepNamAsync(TacVu t, int nam, List<string> thuMuc, string nguoi, string? ip, int pTu, int pDen)
        {
            var tep = thuMuc.SelectMany(x => Directory.Exists(Path.Combine(GocFiles, x)) ? DuyetTep(Path.Combine(GocFiles, x)) : Enumerable.Empty<FileInfo>())
                .Where(f => f.LastWriteTime.Year == nam).ToList();
            if (tep.Count == 0) { t.Ghi($"Năm {nam}: không còn tệp nào."); return; }
            long tong = tep.Sum(f => f.Length);
            var trong = DiaTrong(ThuMucGoi);
            if (trong != null && trong < tong + 512L * 1024 * 1024) throw new InvalidOperationException($"Ổ chứa gói còn {trong / 1073741824.0:0.0} GB, cần ≥ {(tong + 512L * 1024 * 1024) / 1073741824.0:0.0} GB.");
            t.Ghi($"Năm {nam}: {tep.Count:N0} tệp, {tong / 1048576.0:N0} MB.");
            Directory.CreateDirectory(ThuMucGoi);
            var ten = $"Archive_TEP_Nam_{nam}_{DateTime.Now:yyyyMMdd-HHmmss}.zip";
            var zip = Path.Combine(ThuMucGoi, ten);
            var danhMuc = new StringBuilder("duong_dan\tkich_thuoc\tngay_sua\n");
            try
            {
                using (var fs = new FileStream(zip, FileMode.CreateNew))
                using (var z = new ZipArchive(fs, ZipArchiveMode.Create))
                {
                    long da = 0;
                    for (int i = 0; i < tep.Count; i++)
                    {
                        var f = tep[i]; var rel = Path.GetRelativePath(_wwwroot, f.FullName).Replace('\\', '/');
                        if (LaDauKhoTep(f, out var dau))
                        {   // 16/12/2026: tệp đã tối ưu (kho tệp thông minh) → đưa NỘI DUNG vào gói dưới tên gốc; xoá đánh dấu xong, khối được dọn khi hết tham chiếu
                            rel = rel.Substring(0, rel.Length - MODELS.COMMON.KhoTepDoc.DUOI_DAU.Length);
                            var goc = f.FullName.Substring(0, f.FullName.Length - MODELS.COMMON.KhoTepDoc.DUOI_DAU.Length);
                            using var vao = MODELS.COMMON.KhoTepDoc.MoKhoi(goc, dau!) ?? throw new InvalidOperationException($"Khối của tệp đã tối ưu {rel} không còn — KHÔNG xoá tệp nào.");
                            var e0 = z.CreateEntry("attachments/" + rel, CompressionLevel.Fastest);
                            e0.LastWriteTime = f.LastWriteTime;
                            using (var ra = e0.Open()) vao.CopyTo(ra);
                        }
                        else
                        z.CreateEntryFromFile(f.FullName, "attachments/" + rel, CompressionLevel.Fastest);   // ảnh / pdf / office đã nén sẵn
                        danhMuc.Append(rel).Append('\t').Append(f.Length).Append('\t').Append(f.LastWriteTime.ToString("o")).Append('\n');
                        da += f.Length;
                        if (i % 200 == 0) t.PhanTram = PT(pTu, pDen, .6 * da / Math.Max(1, tong));
                        if (i > 0 && i % 5000 == 0) t.Ghi($"Đã đóng gói {i:N0} / {tep.Count:N0} tệp…");
                    }
                    var e = z.CreateEntry("attachments_index.tsv", CompressionLevel.Optimal);
                    using (var w = new StreamWriter(e.Open(), new UTF8Encoding(false))) w.Write(danhMuc.ToString());
                    var mf = z.CreateEntry("manifest.json", CompressionLevel.Optimal);
                    using (var w = new StreamWriter(mf.Open(), new UTF8Encoding(false)))
                        w.Write(GoiCatKho.JsonDep(new Dictionary<string, object?>
                        {
                            ["muc"] = "TEP", ["loai"] = "TEP", ["nam"] = nam, ["thu_muc"] = thuMuc, ["exported_at"] = DateTime.Now.ToString("o"), ["exported_by"] = nguoi,
                            ["schema_version"] = 1, ["attachments_count"] = tep.Count, ["attachments_bytes"] = tong, ["goc"] = "wwwroot", ["may_chu"] = Environment.MachineName,
                        }));
                }
                string sha; using (var f = File.OpenRead(zip)) sha = Convert.ToHexString(SHA256.HashData(f)).ToLowerInvariant();
                await File.WriteAllTextAsync(zip + ".sha256", sha);
                t.Ghi($"Đã đóng gói {ten} ({new FileInfo(zip).Length / 1048576.0:N0} MB).");
                // KIỂM: mở lại, mọi tệp có mục đúng dung lượng
                using (var z = ZipFile.OpenRead(zip))
                {
                    var muc = new Dictionary<string, long>(StringComparer.Ordinal);
                    foreach (var e in z.Entries) if (e.FullName.StartsWith("attachments/")) muc[e.FullName.Substring(12)] = e.Length;
                    foreach (var f in tep)
                    {
                        var rel = Path.GetRelativePath(_wwwroot, f.FullName).Replace('\\', '/');
                        long can = f.Length;
                        if (LaDauKhoTep(f, out var dau)) { rel = rel.Substring(0, rel.Length - MODELS.COMMON.KhoTepDoc.DUOI_DAU.Length); can = dau!.CheDo == MODELS.COMMON.KhoTepDoc.WEBP ? dau.CoLuu : dau.CoGoc; }
                        if (!muc.TryGetValue(rel, out var l) || l != can) throw new InvalidOperationException($"Kiểm gói thất bại ở {rel} — KHÔNG xoá tệp nào.");
                    }
                }
            }
            catch
            {
                try { if (File.Exists(zip)) File.Delete(zip); File.Delete(zip + ".sha256"); } catch { }
                throw;
            }
            t.Ghi("Đã kiểm gói: đủ tệp, đúng dung lượng → bắt đầu xoá trên máy chủ.");
            int xoa = 0, loi = 0;
            for (int i = 0; i < tep.Count; i++)
            {
                try { tep[i].Refresh(); if (tep[i].Exists && tep[i].LastWriteTime.Year == nam) { tep[i].Delete(); xoa++; } }
                catch (Exception ex) { loi++; if (loi <= 5) t.Ghi("Không xoá được " + tep[i].Name + ": " + ex.Message); }
                if (i % 500 == 0) t.PhanTram = PT(pTu, pDen, .6 + .35 * i / tep.Count);
            }
            foreach (var x in thuMuc) XoaThuMucRong(Path.Combine(GocFiles, x), false);
            t.Ghi($"Năm {nam}: đã xoá {xoa:N0} / {tep.Count:N0} tệp" + (loi > 0 ? $", {loi} lỗi (tệp đó vẫn nằm trong gói)" : "") + ".");
            var kt = new FileInfo(zip).Length; var sha2 = File.ReadAllText(zip + ".sha256").Trim();
            t.KetQua.Add(new { Ma = "TEP", Nam = nam, SoTep = tep.Count, DaXoa = xoa, Goi = ten, KichThuoc = kt });
            await GhiLichSuAsync(nguoi, ip, "TEP", nam, ten, "DA_CAT", tep.Count, kt, sha2, $"{string.Join(", ", thuMuc)}; {tong:N0} byte" + (loi > 0 ? $"; {loi} tệp không xoá được" : ""));
        }

        private static void XoaThuMucRong(string thuMuc, bool xoaChinh)
        {
            if (!Directory.Exists(thuMuc)) return;
            foreach (var d in Directory.EnumerateDirectories(thuMuc)) XoaThuMucRong(d, true);
            try { if (xoaChinh && !Directory.EnumerateFileSystemEntries(thuMuc).Any()) Directory.Delete(thuMuc); } catch { }
        }

        private async Task DonTempAsync(TacVu t, int n, string nguoi, string? ip)
        {
            var (so, kt, ds) = QuetTemp(n);
            t.Ghi($"Tìm thấy {ds.Count} thư mục tạm ({so} tệp, {kt / 1048576.0:0.0} MB).");
            int xoa = 0, loi = 0;
            for (int i = 0; i < ds.Count; i++)
            {
                try { Directory.Delete(MODELS.COMMON.DuongTepAnToan.TrongGoc(ThuMucTemp, ds[i].Name), true); xoa++; }
                catch (Exception ex) { loi++; if (loi <= 5) t.Ghi("Không xoá được " + ds[i].Name + ": " + ex.Message); }
                t.PhanTram = (i + 1) * 100 / Math.Max(1, ds.Count);
            }
            t.Ghi($"Đã xoá {xoa} thư mục" + (loi > 0 ? $", {loi} lỗi" : "") + ".");
            t.KetQua.Add(new { Ma = "TEMP", ThuMuc = xoa, SoTep = so, KichThuoc = kt });
            await GhiLichSuAsync(nguoi, ip, "TEMP", null, null, "DA_XOA", so, kt, null, $"{xoa} thư mục tạm");
        }

        /// <summary>Bảng _bk_*: cất từng bảng nguyên vẹn vào một gói → kiểm → DROP TABLE (số dòng phải không đổi).</summary>
        private async Task CatBkAsync(TacVu t, int n, List<string> chon, string nguoi, string? ip)
        {
            using var k = Mo();
            var hopLe = (await DsBkAsync(k, n, CancellationToken.None)).ToDictionary(b => b.Ten, StringComparer.OrdinalIgnoreCase);
            var ds = chon.Distinct(StringComparer.OrdinalIgnoreCase).Where(hopLe.ContainsKey).Select(x => hopLe[x].Ten).ToList();
            if (chon.Count > ds.Count) t.Ghi($"Bỏ {chon.Count - ds.Count} bảng không hợp lệ (không phải _bk_ hoặc chưa đủ {n} ngày).");
            if (ds.Count == 0) throw new InvalidOperationException("Không có bảng _bk_ hợp lệ.");
            var goi = new GoiCatKho(ThuMucGoi, "BK", null, nguoi);
            var soDong = new Dictionary<string, long>();
            try { for (int i = 0; i < ds.Count; i++) soDong[ds[i]] = await goi.XuatBangAsync(k, ds[i], null, null, t, i * 60 / ds.Count, (i + 1) * 60 / ds.Count); }
            catch { goi.Huy(); throw; }
            var tt = goi.DongGoiBang(new() { ["muc"] = "BK", ["loai"] = "BK", ["bang"] = ds }, t);
            int daXoa = 0;
            foreach (var b in ds)
            {
                using (var c = new SqlCommand($"SELECT COUNT_BIG(*) FROM dbo.{Q(b)}", k) { CommandTimeout = 300 })
                {
                    var hien = Convert.ToInt64(await c.ExecuteScalarAsync());
                    if (hien != soDong[b]) { t.Ghi($"⚠ {b}: hiện {hien} dòng ≠ đã cất {soDong[b]} — KHÔNG xoá bảng này."); continue; }
                }
                using (var c = new SqlCommand($"IF OBJECT_ID(@t,'U') IS NOT NULL AND @n LIKE '[_]bk[_]%' DROP TABLE dbo.{Q(b)};", k) { CommandTimeout = 300 })
                { c.Parameters.AddWithValue("@t", "dbo." + Q(b)); c.Parameters.AddWithValue("@n", b); await c.ExecuteNonQueryAsync(); }
                daXoa++;
            }
            t.Ghi($"Đã xoá {daXoa} / {ds.Count} bảng _bk_.");
            t.KetQua.Add(new { Ma = "BK", SoBang = ds.Count, DaXoa = daXoa, SoDong = soDong.Values.Sum(), tt.Goi, tt.KichThuoc });
            await GhiLichSuAsync(nguoi, ip, "BK", null, tt.Goi, "DA_CAT", soDong.Values.Sum(), tt.KichThuoc, tt.Sha256, $"{daXoa}/{ds.Count} bảng: {string.Join(", ", ds.Take(20))}{(ds.Count > 20 ? "…" : "")}");
        }

        private static async Task ReorgAsync(SqlConnection k, string bang, TacVu t)
        {
            try
            {
                using var c = new SqlCommand($"ALTER INDEX ALL ON dbo.{Q(bang)} REORGANIZE; UPDATE STATISTICS dbo.{Q(bang)};", k) { CommandTimeout = 1800 };
                await c.ExecuteNonQueryAsync();
                t.Ghi("Đã sắp xếp lại chỉ mục + thống kê bảng " + bang + ".");
            }
            catch (Exception ex) { t.Ghi("Không sắp xếp lại được chỉ mục (không ảnh hưởng dữ liệu): " + ex.Message); }
        }

        // ===================================================== PHỤC HỒI =====================================================
        public TacVu PhucHoi(YeuCau yc, string nguoi, string? ip)
        {
            if (!string.Equals((yc.XacNhan ?? "").Trim(), "PHUCHOI", StringComparison.Ordinal)) throw new InvalidOperationException("Gõ đúng chữ PHUCHOI để xác nhận.");
            var zip = DuongDanGoi(yc.Goi) ?? throw new InvalidOperationException("Không thấy gói trên máy chủ — tải gói lên trước.");
            var mf = DocManifest(zip);
            var loai = mf.GetValueOrDefault("loai")?.ToString();
            return Chay("PHUCHOI", nguoi, ip, "phục hồi " + yc.Goi, async t =>
            {
                if (loai == "TEP") await PhucHoiTepAsync(t, zip, mf, nguoi, ip);
                else if (loai is "BANG" or "BK") await PhucHoiBangAsync(t, zip, mf, loai, nguoi, ip);
                else throw new InvalidOperationException("Gói không rõ loại (manifest.json thiếu «loai»).");
            });
        }

        private static Dictionary<string, object?> DocManifest(string zip)
        {
            using var z = ZipFile.OpenRead(zip);
            var e = z.GetEntry("manifest.json") ?? throw new InvalidOperationException("Gói không có manifest.json.");
            using var s = e.Open();
            var d = JsonSerializer.Deserialize<Dictionary<string, JsonElement>>(s) ?? new();
            return d.ToDictionary(x => x.Key, x => (object?)(x.Value.ValueKind switch
            {
                JsonValueKind.String => (object?)x.Value.GetString(),
                JsonValueKind.Number => x.Value.TryGetInt64(out var n) ? (object)n : x.Value.GetDouble(),   // (object) — không thì long bị đổi thành double
                JsonValueKind.Null => null,
                _ => x.Value.GetRawText(),
            }));
        }
        private static int? NamCua(Dictionary<string, object?> mf) => mf.GetValueOrDefault("nam") is long y ? (int)y : null;

        private async Task PhucHoiTepAsync(TacVu t, string zip, Dictionary<string, object?> mf, string nguoi, string? ip)
        {
            var gocFiles = Path.GetFullPath(GocFiles) + Path.DirectorySeparatorChar;
            var tam = Path.Combine(gocFiles, "Temp") + Path.DirectorySeparatorChar;
            int moi = 0, co = 0, bo = 0; long kt = 0;
            using (var z = ZipFile.OpenRead(zip))
            {
                var ds = z.Entries.Where(e => e.FullName.StartsWith("attachments/") && !e.FullName.EndsWith("/")).ToList();
                t.Ghi($"Gói có {ds.Count:N0} tệp.");
                for (int i = 0; i < ds.Count; i++)
                {
                    var e = ds[i];
                    string dich;
                    try { dich = MODELS.COMMON.DuongTepAnToan.TrongGoc(_wwwroot, e.FullName.Substring(12)); } catch { bo++; continue; }
                    if (!dich.StartsWith(gocFiles, StringComparison.OrdinalIgnoreCase) || dich.StartsWith(tam, StringComparison.OrdinalIgnoreCase)) { bo++; continue; }
                    if (File.Exists(dich)) { co++; continue; }
                    Directory.CreateDirectory(Path.GetDirectoryName(dich)!);
                    e.ExtractToFile(dich, false);   // giữ ngày sửa gốc
                    moi++; kt += e.Length;
                    if (i % 200 == 0) t.PhanTram = i * 100 / ds.Count;
                }
            }
            t.Ghi($"Đã phục hồi {moi:N0} tệp ({kt / 1048576.0:N0} MB); {co:N0} tệp đã có sẵn — giữ nguyên" + (bo > 0 ? $"; bỏ {bo} mục đường dẫn không hợp lệ" : "") + ".");
            t.KetQua.Add(new { Ma = "TEP", Nam = NamCua(mf), PhucHoi = moi, DaCo = co, Goi = Path.GetFileName(zip) });
            await GhiLichSuAsync(nguoi, ip, "TEP", NamCua(mf), Path.GetFileName(zip), "DA_PHUCHOI", moi, kt, null, $"{co} tệp đã có sẵn");
        }

        private async Task PhucHoiBangAsync(TacVu t, string zip, Dictionary<string, object?> mf, string loai, string nguoi, string? ip)
        {
            var lam = Path.Combine(ThuMucGoi, "_ph_" + Guid.NewGuid().ToString("N")[..8]);
            Directory.CreateDirectory(lam);
            var sqlite = Path.Combine(lam, "data.sqlite");
            try
            {
                using (var z = ZipFile.OpenRead(zip)) (z.GetEntry("data.sqlite") ?? throw new InvalidOperationException("Gói không có data.sqlite.")).ExtractToFile(sqlite);
                string sha; using (var f = File.OpenRead(sqlite)) sha = Convert.ToHexString(SHA256.HashData(f)).ToLowerInvariant();
                if (mf.GetValueOrDefault("data_sqlite_sha256") is string s1 && !s1.Equals(sha, StringComparison.OrdinalIgnoreCase))
                    throw new InvalidOperationException("SHA-256 data.sqlite không khớp manifest — gói hỏng, không phục hồi.");
                t.Ghi("Gói hợp lệ (SHA-256 khớp).");
                GoiCatKho.KhoiTao();
                var nam = NamCua(mf);
                var bang = new List<(string ten, long so, string cot)>();
                using var cs = new SqliteConnection($"Data Source={sqlite};Mode=ReadOnly;Pooling=False"); cs.Open();
                using (var c = cs.CreateCommand())
                {
                    c.CommandText = "SELECT b.bang, b.so_dong, c.cot_json FROM __luutru_bang b JOIN __luutru_cot c ON c.bang = b.bang";
                    using var r = c.ExecuteReader();
                    while (r.Read()) bang.Add((r.GetString(0), r.GetInt64(1), r.GetString(2)));
                }
                using var k = Mo();
                long tongMoi = 0;
                for (int bi = 0; bi < bang.Count; bi++)
                {
                    var (ten, so, cotJson) = bang[bi];
                    if (!Regex.IsMatch(ten, @"^[A-Za-z0-9_]+$")) { t.Ghi("Bỏ bảng tên lạ: " + ten); continue; }
                    var cot = JsonSerializer.Deserialize<List<CotGoi>>(cotJson) ?? new();
                    bool tonTai;
                    using (var c = new SqlCommand("SELECT CASE WHEN OBJECT_ID(@t,'U') IS NULL THEN 0 ELSE 1 END", k)) { c.Parameters.AddWithValue("@t", "dbo." + Q(ten)); tonTai = Convert.ToInt32(await c.ExecuteScalarAsync()) == 1; }
                    if (loai == "BK")
                    {
                        if (tonTai) { t.Ghi($"{ten}: bảng đang có trên máy chủ — giữ nguyên, không ghi đè."); continue; }
                        if (cot.Any(x => string.IsNullOrEmpty(x.kieu_day_du))) throw new InvalidOperationException($"{ten}: gói thiếu kiểu cột đầy đủ, không tạo lại được bảng.");
                        var tao = $"CREATE TABLE dbo.{Q(ten)} (" + string.Join(", ", cot.Select(x => Q(x.ten) + " " + x.kieu_day_du + " NULL")) + ")";
                        using (var c = new SqlCommand(tao, k)) await c.ExecuteNonQueryAsync();
                        t.Ghi($"{ten}: đã tạo lại bảng.");
                    }
                    else if (!tonTai) throw new InvalidOperationException($"Bảng {ten} không có trên máy chủ.");

                    // cột đích ghi được (không computed / rowversion) và có trong gói
                    var dich = new List<(string ten, bool idn)>();
                    using (var c = new SqlCommand(@"SELECT c.name, c.is_identity FROM sys.columns c JOIN sys.types ty ON ty.user_type_id = c.user_type_id
WHERE c.object_id = OBJECT_ID(@t) AND c.is_computed = 0 AND ty.name NOT IN ('timestamp','rowversion') ORDER BY c.column_id", k))
                    {
                        c.Parameters.AddWithValue("@t", "dbo." + Q(ten));
                        using var r = await c.ExecuteReaderAsync();
                        while (await r.ReadAsync()) dich.Add((r.GetString(0), r.GetBoolean(1)));
                    }
                    var trongGoi = new HashSet<string>(cot.Select(x => x.ten), StringComparer.OrdinalIgnoreCase);
                    dich = dich.Where(x => trongGoi.Contains(x.ten)).ToList();
                    if (dich.Count == 0) throw new InvalidOperationException($"{ten}: không có cột nào khớp gói.");
                    var dsCot = string.Join(", ", dich.Select(x => Q(x.ten)));
                    bool coIdn = dich.Any(x => x.idn);
                    var cotId = dich.Select(x => x.ten).FirstOrDefault(x => x.Equals("Id", StringComparison.OrdinalIgnoreCase));
                    if (loai == "BANG" && cotId == null && nam != null && mf.GetValueOrDefault("cot_ngay") is string cotNgay)
                    {
                        using var c = new SqlCommand($"SELECT COUNT_BIG(*) FROM dbo.{Q(ten)} WHERE {Q(cotNgay)} >= @tu AND {Q(cotNgay)} < @den", k);
                        c.Parameters.AddWithValue("@tu", new DateTime(nam.Value, 1, 1)); c.Parameters.AddWithValue("@den", new DateTime(nam.Value + 1, 1, 1));
                        if (Convert.ToInt64(await c.ExecuteScalarAsync()) > 0) throw new InvalidOperationException($"{ten}: máy chủ đã có dữ liệu năm {nam} — phục hồi sẽ trùng, dừng.");
                    }
                    // bảng tạm cùng kiểu, KHÔNG identity (UNION ALL bỏ thuộc tính identity)
                    using (var c = new SqlCommand($"IF OBJECT_ID('tempdb..#ph') IS NOT NULL DROP TABLE #ph; SELECT TOP 0 {dsCot} INTO #ph FROM dbo.{Q(ten)} UNION ALL SELECT TOP 0 {dsCot} FROM dbo.{Q(ten)};", k)) await c.ExecuteNonQueryAsync();
                    var bangTam = new DataTable();
                    using (var c = new SqlCommand("SELECT * FROM #ph", k)) using (var r = await c.ExecuteReaderAsync()) bangTam.Load(r);
                    foreach (DataColumn dc in bangTam.Columns) { dc.ReadOnly = false; dc.AllowDBNull = true; dc.MaxLength = -1; }
                    using var bc = new SqlBulkCopy(k) { DestinationTableName = "#ph", BulkCopyTimeout = 0, BatchSize = 5000 };
                    foreach (DataColumn dc in bangTam.Columns) bc.ColumnMappings.Add(dc.ColumnName, dc.ColumnName);
                    long doc = 0;
                    using (var c = cs.CreateCommand())
                    {
                        c.CommandText = $"SELECT {string.Join(", ", dich.Select(x => "\"" + x.ten.Replace("\"", "\"\"") + "\""))} FROM \"{ten}\"";
                        using var r = c.ExecuteReader();
                        while (r.Read())
                        {
                            var row = bangTam.NewRow();
                            for (int i = 0; i < dich.Count; i++) row[i] = r.IsDBNull(i) ? DBNull.Value : GoiCatKho.VeKieu(r.GetValue(i), bangTam.Columns[i].DataType);
                            bangTam.Rows.Add(row);
                            if (++doc % 5000 == 0) { await bc.WriteToServerAsync(bangTam); bangTam.Clear(); t.PhanTram = (int)((bi + Math.Min(1, doc / (double)Math.Max(1, so))) * 90 / bang.Count); }
                        }
                    }
                    if (bangTam.Rows.Count > 0) await bc.WriteToServerAsync(bangTam);
                    if (doc != so) throw new InvalidOperationException($"{ten}: đọc được {doc} dòng ≠ {so} dòng ghi trong gói — dừng, chưa ghi vào bảng thật.");
                    var chen = (coIdn ? $"SET IDENTITY_INSERT dbo.{Q(ten)} ON; " : "")
                        + $"INSERT dbo.{Q(ten)} ({dsCot}) SELECT {dsCot} FROM #ph p"
                        + (cotId != null && loai == "BANG" ? $" WHERE NOT EXISTS (SELECT 1 FROM dbo.{Q(ten)} x WHERE x.{Q(cotId)} = p.{Q(cotId)})" : "")
                        + "; DECLARE @so bigint = @@ROWCOUNT;" + (coIdn ? $" SET IDENTITY_INSERT dbo.{Q(ten)} OFF;" : "") + " DROP TABLE #ph; SELECT @so;";
                    long moi;
                    using (var c = new SqlCommand(chen, k) { CommandTimeout = 3600 }) moi = Convert.ToInt64(await c.ExecuteScalarAsync());
                    tongMoi += moi;
                    t.Ghi($"{ten}: gói {so:N0} dòng → ghi mới {moi:N0}" + (moi < so ? $", {so - moi:N0} dòng đã có sẵn (giữ nguyên)" : "") + ".");
                }
                t.KetQua.Add(new { Ma = mf.GetValueOrDefault("muc"), Nam = nam, PhucHoi = tongMoi, Goi = Path.GetFileName(zip) });
                await GhiLichSuAsync(nguoi, ip, mf.GetValueOrDefault("muc")?.ToString() ?? loai, nam, Path.GetFileName(zip), "DA_PHUCHOI", tongMoi, 0, sha, null);
            }
            finally { SqliteConnection.ClearAllPools(); try { Directory.Delete(lam, true); } catch { } }
        }
        public sealed class CotGoi { public string ten { get; set; } = ""; public string? kieu_goc { get; set; } public string? kieu_sqlite { get; set; } public string? kieu_day_du { get; set; } }

        // ===================================================== GÓI =====================================================
        public object DsGoi()
        {
            var ds = new List<object>();
            if (Directory.Exists(ThuMucGoi))
                foreach (var f in new DirectoryInfo(ThuMucGoi).EnumerateFiles("Archive_*.zip").OrderByDescending(f => f.CreationTime))
                {
                    Dictionary<string, object?>? mf = null; try { mf = DocManifest(f.FullName); } catch { }
                    ds.Add(new
                    {
                        Ten = f.Name, KichThuoc = f.Length, Ngay = f.CreationTime, Sha256 = DocSha(f.FullName),
                        Muc = mf?.GetValueOrDefault("muc"), Nam = mf?.GetValueOrDefault("nam"), Nguoi = mf?.GetValueOrDefault("exported_by"),
                        SoTep = mf?.GetValueOrDefault("attachments_count"), HopLe = mf != null
                    });
                }
            return new { Goi = ds, ThuMucGoi, TrongDia = DiaTrong(ThuMucGoi) };
        }
        private static string? DocSha(string zip) { try { var s = zip + ".sha256"; return File.Exists(s) ? File.ReadAllText(s).Trim() : null; } catch { return null; } }

        private static readonly Regex _tenGoi = new(@"^Archive_[A-Za-z0-9_\-]+\.zip$", RegexOptions.Compiled);
        public string? DuongDanGoi(string? ten)
        {
            if (string.IsNullOrWhiteSpace(ten) || !_tenGoi.IsMatch(ten)) return null;
            var f = Path.Combine(ThuMucGoi, ten);
            return File.Exists(f) ? f : null;
        }

        public async Task<object> XoaGoiAsync(string? ten, string nguoi, string? ip)
        {
            var f = DuongDanGoi(ten) ?? throw new InvalidOperationException("Không thấy gói.");
            File.Delete(f); try { File.Delete(f + ".sha256"); } catch { }
            await GhiLichSuAsync(nguoi, ip, "GOI", null, ten, "XOA_GOI", 0, 0, null, "Xoá gói khỏi máy chủ (đã lưu ngoài)");
            return new { DaXoa = ten };
        }

        /// <summary>Tải gói lên lại (multipart, một tệp Archive_*.zip) → kiểm manifest → để trong thư mục gói, chờ «Phục hồi».</summary>
        public async Task<object> TaiLenAsync(HttpContext ctx, string nguoi, string? ip)
        {
            var feat = ctx.Features.Get<Microsoft.AspNetCore.Http.Features.IHttpMaxRequestBodySizeFeature>();
            if (feat != null && !feat.IsReadOnly) feat.MaxRequestBodySize = null;
            if (!Microsoft.Net.Http.Headers.MediaTypeHeaderValue.TryParse(ctx.Request.ContentType, out var mt) || !mt.MediaType.Equals("multipart/form-data", StringComparison.OrdinalIgnoreCase))
                throw new InvalidOperationException("Cần gửi multipart/form-data.");
            var bien = Microsoft.Net.Http.Headers.HeaderUtilities.RemoveQuotes(mt.Boundary).Value ?? throw new InvalidOperationException("Thiếu boundary.");
            var doc = new Microsoft.AspNetCore.WebUtilities.MultipartReader(bien, ctx.Request.Body) { BodyLengthLimit = null };
            Directory.CreateDirectory(ThuMucGoi);
            string? tenGoi = null, tam = null;
            try
            {
                Microsoft.AspNetCore.WebUtilities.MultipartSection? phan;
                while ((phan = await doc.ReadNextSectionAsync(ctx.RequestAborted)) != null)
                {
                    if (!Microsoft.Net.Http.Headers.ContentDispositionHeaderValue.TryParse(phan.ContentDisposition, out var cd) || !cd.IsFileDisposition()) continue;
                    if (tenGoi != null) throw new InvalidOperationException("Mỗi lần chỉ tải một gói.");
                    var ten = Path.GetFileName(Microsoft.Net.Http.Headers.HeaderUtilities.RemoveQuotes(cd.FileNameStar.HasValue ? cd.FileNameStar : cd.FileName).Value ?? "");
                    ten = Regex.Replace(ten, @"\s*\(\d+\)(?=\.zip$)", "");   // «… (1).zip» do trình duyệt đặt
                    if (!_tenGoi.IsMatch(ten)) throw new InvalidOperationException("Tên tệp phải dạng Archive_….zip (đúng tên gói đã tải về).");
                    if (File.Exists(Path.Combine(ThuMucGoi, ten))) throw new InvalidOperationException("Gói " + ten + " đang có sẵn trên máy chủ — bấm «Phục hồi» ở dòng gói đó.");
                    tenGoi = ten; tam = Path.Combine(ThuMucGoi, "_tailen_" + Guid.NewGuid().ToString("N")[..8] + ".zip");
                    await using var ra = new FileStream(tam, FileMode.CreateNew, FileAccess.Write, FileShare.None, 1 << 16, true);
                    await phan.Body.CopyToAsync(ra, ctx.RequestAborted);
                }
                if (tenGoi == null || tam == null) throw new InvalidOperationException("Chưa chọn tệp gói.");
                var mf = DocManifest(tam);   // không mở được / thiếu manifest → lỗi
                if (!mf.ContainsKey("loai")) throw new InvalidOperationException("manifest.json không đúng gói cất kho.");
                string sha; using (var f = File.OpenRead(tam)) sha = Convert.ToHexString(SHA256.HashData(f)).ToLowerInvariant();
                var dich = Path.Combine(ThuMucGoi, tenGoi);
                File.Move(tam, dich); tam = null;
                await File.WriteAllTextAsync(dich + ".sha256", sha);
                var kt = new FileInfo(dich).Length;
                await GhiLichSuAsync(nguoi, ip, mf.GetValueOrDefault("muc")?.ToString() ?? "GOI", NamCua(mf), tenGoi, "TAI_LEN", 0, kt, sha, null);
                return new { Goi = tenGoi, KichThuoc = kt, Sha256 = sha };
            }
            finally { if (tam != null) try { File.Delete(tam); } catch { } }
        }

        // ===================================================== LỊCH SỬ =====================================================
        public async Task GhiLichSuAsync(string nguoi, string? ip, string ma, int? nam, string? goi, string trangThai, long soDong, long kichThuoc, string? sha, string? chiTiet)
        {
            try
            {
                using var k = Mo();
                using var c = new SqlCommand(@"INSERT dbo.HT_LUUTRU_LICHSU (Ma, Nam, TenGoi, TrangThai, SoDong, KichThuoc, Sha256, ChiTiet, NguoiThucHien, Ip, MayChu)
VALUES (@ma, @nam, @goi, @tt, @so, @kt, @sha, @ct, @ng, @ip, @may)", k);
                c.Parameters.AddWithValue("@ma", ma); c.Parameters.AddWithValue("@nam", (object?)nam ?? DBNull.Value); c.Parameters.AddWithValue("@goi", (object?)goi ?? DBNull.Value);
                c.Parameters.AddWithValue("@tt", trangThai); c.Parameters.AddWithValue("@so", soDong); c.Parameters.AddWithValue("@kt", kichThuoc);
                c.Parameters.AddWithValue("@sha", (object?)sha ?? DBNull.Value); c.Parameters.AddWithValue("@ct", (object?)(chiTiet?.Length > 2000 ? chiTiet[..2000] : chiTiet) ?? DBNull.Value);
                c.Parameters.AddWithValue("@ng", nguoi); c.Parameters.AddWithValue("@ip", (object?)ip ?? DBNull.Value); c.Parameters.AddWithValue("@may", Environment.MachineName);
                await c.ExecuteNonQueryAsync();
            }
            catch
            {
                // chưa chạy SQL bảng lịch sử → ghi tệp trên máy chủ để không mất dấu
                try { Directory.CreateDirectory(Path.GetDirectoryName(_lichSuTep)!); lock (_khoa) File.AppendAllText(_lichSuTep, JsonSerializer.Serialize(new { Luc = DateTime.Now, nguoi, ip, ma, nam, goi, trangThai, soDong, kichThuoc, sha, chiTiet }) + Environment.NewLine); } catch { }
            }
        }

        public async Task<object> LichSuAsync(CancellationToken huy)
        {
            var ds = new List<object>();
            try
            {
                using var k = Mo();
                using var c = new SqlCommand("SELECT TOP 100 Id, Luc, Ma, Nam, TenGoi, TrangThai, SoDong, KichThuoc, ChiTiet, NguoiThucHien FROM dbo.HT_LUUTRU_LICHSU ORDER BY Id DESC", k);
                using var r = await c.ExecuteReaderAsync(huy);
                while (await r.ReadAsync(huy))
                    ds.Add(new
                    {
                        Luc = r.GetDateTime(1), Ma = r.GetString(2), Nam = r.IsDBNull(3) ? (int?)null : r.GetInt32(3), Goi = r.IsDBNull(4) ? null : r.GetString(4),
                        TrangThai = r.GetString(5), SoDong = r.GetInt64(6), KichThuoc = r.GetInt64(7), ChiTiet = r.IsDBNull(8) ? null : r.GetString(8), Nguoi = r.GetString(9)
                    });
            }
            catch (Exception ex) { return new { LichSu = ds, Loi = "Chưa có bảng lịch sử HT_LUUTRU_LICHSU: " + ex.Message }; }
            return new { LichSu = ds };
        }
    }

    /// <summary>Gói bảng: Archive_&lt;MỤC&gt;[_Nam_yyyy]_&lt;thời gian&gt;.zip = manifest.json + data.sqlite (thư mục làm việc tạm cạnh gói, dọn khi xong).</summary>
    internal sealed class GoiCatKho
    {
        private static int _khoiTao;
        public static void KhoiTao() { if (Interlocked.Exchange(ref _khoiTao, 1) == 0) SQLitePCL.Batteries_V2.Init(); }
        private readonly string _thuMuc, _lam, _sqlite, _nguoi;
        public string TenGoi { get; }
        private readonly Dictionary<string, long> _soDong = new();
        private readonly Dictionary<string, List<CatKhoDonDep.CotGoi>> _cot = new();

        public GoiCatKho(string thuMuc, string loai, int? nam, string nguoi)
        {
            KhoiTao();
            _thuMuc = thuMuc; _nguoi = nguoi;
            TenGoi = $"Archive_{loai}" + (nam != null ? $"_Nam_{nam}" : "") + $"_{DateTime.Now:yyyyMMdd-HHmmss}.zip";
            _lam = Path.Combine(thuMuc, "_lam_" + Path.GetFileNameWithoutExtension(TenGoi));
            Directory.CreateDirectory(_lam);
            _sqlite = Path.Combine(_lam, "data.sqlite");
        }

        public void Huy() { try { SqliteConnection.ClearAllPools(); Directory.Delete(_lam, true); } catch { } }

        public static string JsonDep(object o) => JsonSerializer.Serialize(o, new JsonSerializerOptions { WriteIndented = true, Encoder = System.Text.Encodings.Web.JavaScriptEncoder.Create(System.Text.Unicode.UnicodeRanges.All) });

        private static string KieuSqlite(Type t) =>
            t == typeof(long) || t == typeof(int) || t == typeof(short) || t == typeof(byte) || t == typeof(bool) ? "INTEGER"
            : t == typeof(double) || t == typeof(float) ? "REAL"
            : t == typeof(byte[]) ? "BLOB" : "TEXT";

        private const string DANG_NGAY = "yyyy-MM-dd HH:mm:ss.fffffff";
        private static object GiaTri(object v) => v switch
        {
            DBNull => DBNull.Value,
            DateTime d => d.ToString(DANG_NGAY, CultureInfo.InvariantCulture),
            DateTimeOffset d => d.ToString("o", CultureInfo.InvariantCulture),
            TimeSpan ts => ts.ToString("c", CultureInfo.InvariantCulture),
            decimal m => m.ToString(CultureInfo.InvariantCulture),
            Guid g => g.ToString(),
            bool b => b ? 1 : 0,
            float f => (double)f,
            _ => v,
        };

        /// <summary>Giá trị đọc từ SQLite → đúng kiểu cột SQL Server.</summary>
        public static object VeKieu(object v, Type t)
        {
            if (v is DBNull) return DBNull.Value;
            var s = v as string;
            if (t == typeof(string)) return s ?? Convert.ToString(v, CultureInfo.InvariantCulture)!;
            if (t == typeof(DateTime)) return DateTime.TryParseExact(s, DANG_NGAY, CultureInfo.InvariantCulture, DateTimeStyles.None, out var d) ? d : DateTime.Parse(s!, CultureInfo.InvariantCulture);
            if (t == typeof(DateTimeOffset)) return DateTimeOffset.Parse(s!, CultureInfo.InvariantCulture);
            if (t == typeof(TimeSpan)) return TimeSpan.Parse(s!, CultureInfo.InvariantCulture);
            if (t == typeof(Guid)) return Guid.Parse(s!);
            if (t == typeof(decimal)) return s != null ? decimal.Parse(s, NumberStyles.Float, CultureInfo.InvariantCulture) : Convert.ToDecimal(v, CultureInfo.InvariantCulture);
            if (t == typeof(bool)) return Convert.ToInt64(v, CultureInfo.InvariantCulture) != 0;
            if (t == typeof(byte[])) return v is byte[] b ? b : Encoding.UTF8.GetBytes(s ?? "");
            return Convert.ChangeType(v, t, CultureInfo.InvariantCulture);
        }

        /// <summary>Kiểu cột đầy đủ (để tạo lại bảng _bk_ khi phục hồi).</summary>
        private static async Task<Dictionary<string, string>> KieuDayDuAsync(SqlConnection k, string bang)
        {
            var kq = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
            using var c = new SqlCommand(@"SELECT c.name, ty.name, c.max_length, c.precision, c.scale FROM sys.columns c JOIN sys.types ty ON ty.user_type_id = c.user_type_id
WHERE c.object_id = OBJECT_ID(@t)", k);
            c.Parameters.AddWithValue("@t", "dbo." + CatKhoDonDep.Q(bang));
            using var r = await c.ExecuteReaderAsync();
            while (await r.ReadAsync())
            {
                string ty = r.GetString(1); int len = r.GetInt16(2); byte p = r.GetByte(3), s = r.GetByte(4);
                kq[r.GetString(0)] = ty switch
                {
                    "varchar" or "char" or "varbinary" or "binary" => $"{ty}({(len < 0 ? "max" : len.ToString())})",
                    "nvarchar" or "nchar" => $"{ty}({(len < 0 ? "max" : (len / 2).ToString())})",
                    "decimal" or "numeric" => $"{ty}({p},{s})",
                    "datetime2" or "time" or "datetimeoffset" => $"{ty}({s})",
                    "timestamp" or "rowversion" => "varbinary(8)",
                    _ => ty,
                };
            }
            return kq;
        }

        /// <summary>Đọc luồng từ SQL Server, ghi SQLite theo lô 5.000 dòng / giao dịch. Trả số dòng đã ghi.</summary>
        public async Task<long> XuatBangAsync(SqlConnection k, string bang, string? dieuKien, Action<SqlCommand>? tham, CatKhoDonDep.TacVu t, int pTu, int pDen)
        {
            var kieuDu = await KieuDayDuAsync(k, bang);
            using var cs = new SqliteConnection($"Data Source={_sqlite};Pooling=False");
            cs.Open();
            using (var p = cs.CreateCommand()) { p.CommandText = "PRAGMA journal_mode=OFF; PRAGMA synchronous=OFF;"; p.ExecuteNonQuery(); }
            var tu = $" FROM dbo.{CatKhoDonDep.Q(bang)}" + (dieuKien != null ? " WHERE " + dieuKien : "");
            long tong;
            using (var dem = new SqlCommand("SELECT COUNT_BIG(*)" + tu, k) { CommandTimeout = 600 }) { tham?.Invoke(dem); tong = Convert.ToInt64(await dem.ExecuteScalarAsync()); }
            t.Ghi($"Cất {bang}: {tong:N0} dòng…");
            using var c = new SqlCommand("SELECT *" + tu, k) { CommandTimeout = 3600 };
            tham?.Invoke(c);
            using var r = await c.ExecuteReaderAsync(CommandBehavior.SequentialAccess);
            var so = r.FieldCount;
            var ten = Enumerable.Range(0, so).Select(i => r.GetName(i)).ToArray();
            var kieu = Enumerable.Range(0, so).Select(i => r.GetFieldType(i)).ToArray();
            _cot[bang] = Enumerable.Range(0, so).Select(i => new CatKhoDonDep.CotGoi { ten = ten[i], kieu_goc = r.GetDataTypeName(i), kieu_sqlite = KieuSqlite(kieu[i]), kieu_day_du = kieuDu.GetValueOrDefault(ten[i]) }).ToList();
            static string QS(string x) => "\"" + x.Replace("\"", "\"\"") + "\"";
            using (var tao = cs.CreateCommand())
            {
                tao.CommandText = $"CREATE TABLE {QS(bang)} (" + string.Join(", ", Enumerable.Range(0, so).Select(i => QS(ten[i]) + " " + KieuSqlite(kieu[i]))) + ")";
                tao.ExecuteNonQuery();
            }
            using var them = cs.CreateCommand();
            them.CommandText = $"INSERT INTO {QS(bang)} VALUES (" + string.Join(", ", Enumerable.Range(0, so).Select(i => "$p" + i)) + ")";
            var ps = Enumerable.Range(0, so).Select(i => them.Parameters.Add("$p" + i, KieuSqlite(kieu[i]) switch { "INTEGER" => SqliteType.Integer, "REAL" => SqliteType.Real, "BLOB" => SqliteType.Blob, _ => SqliteType.Text })).ToArray();
            long dong = 0;
            var gd = cs.BeginTransaction(); them.Transaction = gd;
            while (await r.ReadAsync())
            {
                for (int i = 0; i < so; i++) ps[i].Value = GiaTri(r.GetValue(i));
                them.ExecuteNonQuery();
                if (++dong % 5000 == 0)
                {
                    gd.Commit(); gd.Dispose(); gd = cs.BeginTransaction(); them.Transaction = gd;
                    t.PhanTram = pTu + (int)((pDen - pTu) * Math.Min(1, dong / (double)Math.Max(1, tong)));
                }
            }
            gd.Commit(); gd.Dispose();
            _soDong[bang] = dong;
            t.Ghi($"Đã cất {bang}: {dong:N0} dòng vào data.sqlite.");
            return dong;
        }

        public (string Goi, long KichThuoc, string Sha256) DongGoiBang(Dictionary<string, object?> thongTin, CatKhoDonDep.TacVu t)
        {
            using (var cs = new SqliteConnection($"Data Source={_sqlite};Pooling=False"))
            {
                cs.Open();
                using var c = cs.CreateCommand();
                c.CommandText = "CREATE TABLE __luutru_cot (bang TEXT, cot_json TEXT); CREATE TABLE __luutru_bang (bang TEXT, so_dong INTEGER);";
                c.ExecuteNonQuery();
                foreach (var (b, cots) in _cot)
                {
                    using var x = cs.CreateCommand();
                    x.CommandText = "INSERT INTO __luutru_cot VALUES ($b,$j); INSERT INTO __luutru_bang VALUES ($b,$n);";
                    x.Parameters.AddWithValue("$b", b); x.Parameters.AddWithValue("$j", JsonSerializer.Serialize(cots)); x.Parameters.AddWithValue("$n", _soDong.GetValueOrDefault(b));
                    x.ExecuteNonQuery();
                }
            }
            SqliteConnection.ClearAllPools();
            string shaDl; using (var f = File.OpenRead(_sqlite)) shaDl = Convert.ToHexString(SHA256.HashData(f)).ToLowerInvariant();
            var manifest = new Dictionary<string, object?>(thongTin)
            {
                ["exported_at"] = DateTime.Now.ToString("o"), ["exported_by"] = _nguoi, ["schema_version"] = 1, ["row_counts"] = _soDong,
                ["attachments_bytes"] = 0, ["data_sqlite_sha256"] = shaDl, ["data_sqlite_bytes"] = new FileInfo(_sqlite).Length, ["may_chu"] = Environment.MachineName,
            };
            var zip = Path.Combine(_thuMuc, TenGoi);
            using (var fs = new FileStream(zip, FileMode.CreateNew))
            using (var z = new ZipArchive(fs, ZipArchiveMode.Create))
            {
                var m = z.CreateEntry("manifest.json", CompressionLevel.Optimal);
                using (var w = new StreamWriter(m.Open(), new UTF8Encoding(false))) w.Write(JsonDep(manifest));
                z.CreateEntryFromFile(_sqlite, "data.sqlite", CompressionLevel.Optimal);
            }
            string sha; using (var f = File.OpenRead(zip)) sha = Convert.ToHexString(SHA256.HashData(f)).ToLowerInvariant();
            File.WriteAllText(zip + ".sha256", sha);
            t.Ghi($"Đã đóng gói {TenGoi} ({new FileInfo(zip).Length / 1048576.0:0.0} MB).");
            try
            {
                // KIỂM: mở lại gói, giải data.sqlite ra tạm, so SHA-256 + đếm lại từng bảng
                var kiem = Path.Combine(_lam, "kiem.sqlite");
                using (var z = ZipFile.OpenRead(zip)) z.GetEntry("data.sqlite")!.ExtractToFile(kiem, true);
                string shaKiem; using (var f = File.OpenRead(kiem)) shaKiem = Convert.ToHexString(SHA256.HashData(f)).ToLowerInvariant();
                if (shaKiem != shaDl) throw new InvalidOperationException("Kiểm gói thất bại: SHA-256 data.sqlite trong gói khác bản gốc — KHÔNG xoá dữ liệu.");
                using (var cs = new SqliteConnection($"Data Source={kiem};Mode=ReadOnly;Pooling=False"))
                {
                    cs.Open();
                    foreach (var (b, n) in _soDong)
                    {
                        using var c = cs.CreateCommand(); c.CommandText = $"SELECT COUNT(*) FROM \"{b.Replace("\"", "\"\"")}\"";
                        var dem = Convert.ToInt64(c.ExecuteScalar());
                        if (dem != n) throw new InvalidOperationException($"Kiểm gói thất bại: {b} trong gói có {dem} dòng ≠ {n} — KHÔNG xoá dữ liệu.");
                    }
                }
            }
            catch { Huy(); try { File.Delete(zip); File.Delete(zip + ".sha256"); } catch { } throw; }
            t.Ghi("Đã kiểm gói: mở lại được, SHA-256 khớp, số dòng khớp → bắt đầu xoá trên máy chủ.");
            Huy();
            return (TenGoi, new FileInfo(zip).Length, sha);
        }
    }
}
