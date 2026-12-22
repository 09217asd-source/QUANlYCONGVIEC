using System.Collections.Concurrent;
using System.Text.Json;
using Microsoft.Data.SqlClient;
using MODELS.COMMON;

namespace BE.Helper.KhoTep
{
    /// <summary>
    /// 16/12/2026 — «FileStorageOptimizationWorker»: TỐI ƯU KHO TỆP CŨ, điều khiển trên web (màn Kho lưu trữ › tab «Tối ưu tệp»).
    ///   - Kiểm thử (Dry-Run): đọc mọi tệp, tính SHA-256, ước tính nén — KHÔNG ghi / xoá gì. Kết quả: tổng tệp, dung lượng, số tệp trùng gộp được, ước tính tiết kiệm.
    ///   - Tối ưu: lô nhỏ 30 tệp, nghỉ 2 giây giữa lô, 2 tệp song song (MaxDegreeOfParallelism = 2), mặc định CHỈ chạy 22:00–06:00
    ///     (ngoài giờ thì chờ); bỏ tệp sửa trong 24 giờ gần nhất (đang được dùng); Tạm dừng / Tiếp tục / Dừng; khởi động lại máy chủ thì tự chạy tiếp.
    ///   - Mỗi tệp đi qua 3 bước an toàn của KhoTepThongMinh.ToiUuTepAsync (nén → kiểm → CSDL → mới xoá gốc).
    ///   - Cuối lượt: đối chiếu số tham chiếu (đếm tệp đánh dấu thật trên ổ đĩa), dọn khối không còn ai trỏ tới (> 7 ngày).
    ///   - «Tự động hằng đêm»: bật thì 22:00 mỗi đêm tự tối ưu tệp mới tải lên (đã quá 24 giờ).
    /// Quyền (cùng chức năng «Kho lưu trữ & Hiệu năng máy chủ»): Xem = xem tiến độ; Cập nhật = kiểm thử / tạm dừng / tiếp tục / cài đặt / đối chiếu; Xoá = bắt đầu tối ưu (xoá tệp gốc sau khi đã lưu bản mới).
    /// </summary>
    public sealed class KhoTepToiUu
    {
        public sealed class CaiDat
        {
            public bool ChiBanDem { get; set; } = true;
            public int GioBatDau { get; set; } = 22;
            public int GioKetThuc { get; set; } = 6;
            public bool TuDongHangDem { get; set; } = false;
            public string CheDoAnh { get; set; } = KhoTepThongMinh.ANH_NEN;   // 16/12/2026 chủ dự án chọn «Nén mạnh, mất EXIF» (KHONGMAT / TAT vẫn chọn được ở màn)
            public int CoLo { get; set; } = 30;
            public int NghiGiayGiuaLo { get; set; } = 2;
            public int SongSong { get; set; } = 2;
            public int ChoGio { get; set; } = 24;
            public List<string>? ThuMuc { get; set; }     // null = mọi thư mục (trừ THU_MUC_BO)
        }

        public sealed class TrangThai
        {
            public string Viec { get; set; } = "";              // KIEMTHU | TOIUU | DOICHIEU
            public string Tinh { get; set; } = "NGHI";         // NGHI · DANGCHAY · TAMDUNG · CHODEM · XONG · LOI · DADUNG
            public string? Nguoi { get; set; }
            public DateTime? BatDau { get; set; }
            public DateTime? KetThuc { get; set; }
            public DateTime CapNhat { get; set; } = DateTime.Now;
            public int TongTep { get; set; }
            public long TongByte { get; set; }
            public int DaXet { get; set; }
            public long ByteDaXet { get; set; }
            public long ByteSau { get; set; }
            public int SoNen { get; set; }
            public int SoTrung { get; set; }
            public int SoGiu { get; set; }
            public int SoBoQua { get; set; }
            public int SoDaToiUu { get; set; }
            public int SoLoi { get; set; }
            public long ByteTrung { get; set; }
            public long ByteNenTruoc { get; set; }
            public long ByteNenSau { get; set; }
            public Dictionary<string, long[]> TheoLoai { get; set; } = new();   // loại → [số tệp, byte trước, byte sau]
            public List<string> Loi { get; set; } = new();
            public string? GhiChu { get; set; }
            public long GiaiPhong => Math.Max(0, ByteDaXet - ByteSau);
            public int PhanTram => TongTep == 0 ? 0 : (int)Math.Min(100, DaXet * 100L / TongTep);
        }

        static readonly JsonSerializerOptions JSON = new() { PropertyNamingPolicy = null, WriteIndented = true, Encoder = System.Text.Encodings.Web.JavaScriptEncoder.Create(System.Text.Unicode.UnicodeRanges.All) };
        static KhoTepToiUu? _mot;
        readonly KhoTepThongMinh _kho;
        readonly string _thuMuc, _tepTT, _tepCD, _tepKT;
        readonly string? _chuoi;
        readonly object _khoa = new();
        CancellationTokenSource? _huy;
        volatile bool _tamDung;
        public TrangThai TT { get; private set; } = new();
        public TrangThai? KiemThuCuoi { get; private set; }
        public CaiDat CD { get; private set; } = new();

        KhoTepToiUu(string webRoot, string contentRoot, string? chuoi)
        {
            _chuoi = chuoi;
            _kho = new KhoTepThongMinh(webRoot, chuoi);
            _kho.CheDoAnh = () => CD.CheDoAnh;
            _thuMuc = Path.Combine(contentRoot, "App_Data", "KhoTep");
            _tepTT = Path.Combine(_thuMuc, "trangthai.json"); _tepCD = Path.Combine(_thuMuc, "caidat.json"); _tepKT = Path.Combine(_thuMuc, "kiemthu.json");
            try { if (File.Exists(_tepCD)) CD = JsonSerializer.Deserialize<CaiDat>(File.ReadAllText(_tepCD)) ?? new(); } catch { }
            try { if (File.Exists(_tepTT)) TT = JsonSerializer.Deserialize<TrangThai>(File.ReadAllText(_tepTT)) ?? new(); } catch { }
            try { if (File.Exists(_tepKT)) KiemThuCuoi = JsonSerializer.Deserialize<TrangThai>(File.ReadAllText(_tepKT)); } catch { }
        }

        public KhoTepThongMinh Kho => _kho;

        public static void Map(RouteGroupBuilder g, WebApplication app, string? chuoi, List<string?> quanTri)
        {
            var w = _mot ??= new KhoTepToiUu(app.Environment.WebRootPath ?? Path.Combine(app.Environment.ContentRootPath, "wwwroot"), app.Environment.ContentRootPath, chuoi);
            g.MapGet("/tep-trang-thai", async Task<IResult> (HttpContext ctx) => await LuuTru.KhoLuuTruApi.Lam(ctx, quanTri, () => Task.FromResult<object>(w.XemTrangThai())));
            g.MapPost("/tep-kiem-thu", async Task<IResult> (HttpContext ctx) => await LuuTru.KhoLuuTruApi.Lam(ctx, quanTri, () => Task.FromResult<object>(w.BatDau("KIEMTHU", LuuTru.KhoLuuTruApi.Nguoi(ctx), true)), ActionType.CAPNHAT));
            g.MapPost("/tep-bat-dau", async Task<IResult> (HttpContext ctx, YeuCau yc) => await LuuTru.KhoLuuTruApi.Lam(ctx, quanTri, () =>
            {
                if (!string.Equals(yc?.XacNhan?.Trim(), "TOIUU", StringComparison.OrdinalIgnoreCase)) throw new InvalidOperationException("Gõ TOIUU để xác nhận bắt đầu tối ưu kho tệp.");
                return Task.FromResult<object>(w.BatDau("TOIUU", LuuTru.KhoLuuTruApi.Nguoi(ctx), yc!.ChayNgay));
            }, ActionType.XOA));
            g.MapPost("/tep-tam-dung", async Task<IResult> (HttpContext ctx) => await LuuTru.KhoLuuTruApi.Lam(ctx, quanTri, () => { w._tamDung = true; return Task.FromResult<object>(w.XemTrangThai()); }, ActionType.CAPNHAT));
            g.MapPost("/tep-tiep-tuc", async Task<IResult> (HttpContext ctx) => await LuuTru.KhoLuuTruApi.Lam(ctx, quanTri, () => Task.FromResult<object>(w.TiepTuc(LuuTru.KhoLuuTruApi.Nguoi(ctx))), ActionType.CAPNHAT));
            g.MapPost("/tep-dung", async Task<IResult> (HttpContext ctx) => await LuuTru.KhoLuuTruApi.Lam(ctx, quanTri, () => { w._huy?.Cancel(); return Task.FromResult<object>(w.XemTrangThai()); }, ActionType.CAPNHAT));
            g.MapPost("/tep-doi-chieu", async Task<IResult> (HttpContext ctx) => await LuuTru.KhoLuuTruApi.Lam(ctx, quanTri, () => Task.FromResult<object>(w.BatDau("DOICHIEU", LuuTru.KhoLuuTruApi.Nguoi(ctx), true)), ActionType.CAPNHAT));
            g.MapPost("/tep-cai-dat", async Task<IResult> (HttpContext ctx, CaiDat cd) => await LuuTru.KhoLuuTruApi.Lam(ctx, quanTri, () => Task.FromResult<object>(w.LuuCaiDat(cd)), ActionType.CAPNHAT));

            // khởi động lại máy chủ giữa chừng → chạy tiếp; tự động hằng đêm
            app.Lifetime.ApplicationStarted.Register(() => _ = Task.Run(() => w.VongNenAsync(app.Lifetime.ApplicationStopping)));
            app.Lifetime.ApplicationStopping.Register(() => { w._huy?.Cancel(); });
        }

        public sealed class YeuCau { public string? XacNhan { get; set; } public bool ChayNgay { get; set; } }

        object XemTrangThai() => new { TrangThai = TT, KiemThuCuoi, CaiDat = CD, ThuMucBo = KhoTepThongMinh.THU_MUC_BO, BayGio = DateTime.Now, TrongGio = TrongGioChay(), CoBang = CoBangCsdl() };

        object LuuCaiDat(CaiDat cd)
        {
            cd.CoLo = Math.Clamp(cd.CoLo, 20, 50); cd.SongSong = Math.Clamp(cd.SongSong, 1, 2); cd.NghiGiayGiuaLo = Math.Clamp(cd.NghiGiayGiuaLo, 0, 60);
            cd.ChoGio = Math.Clamp(cd.ChoGio, 1, 24 * 30); cd.GioBatDau = Math.Clamp(cd.GioBatDau, 0, 23); cd.GioKetThuc = Math.Clamp(cd.GioKetThuc, 0, 23);
            if (cd.CheDoAnh is not (KhoTepThongMinh.ANH_TAT or KhoTepThongMinh.ANH_KHONGMAT or KhoTepThongMinh.ANH_NEN)) cd.CheDoAnh = KhoTepThongMinh.ANH_KHONGMAT;
            CD = cd;
            Directory.CreateDirectory(_thuMuc); File.WriteAllText(_tepCD, JsonSerializer.Serialize(cd, JSON));
            return XemTrangThai();
        }

        bool TrongGioChay()
        {
            if (!CD.ChiBanDem) return true;
            var h = DateTime.Now.Hour;
            return CD.GioBatDau > CD.GioKetThuc ? (h >= CD.GioBatDau || h < CD.GioKetThuc) : (h >= CD.GioBatDau && h < CD.GioKetThuc);
        }

        bool? CoBangCsdl()
        {
            if (string.IsNullOrEmpty(_chuoi)) return null;
            try
            {
                using var k = new SqlConnection(_chuoi); k.Open();
                using var c = new SqlCommand("SELECT CASE WHEN OBJECT_ID('dbo.HT_TEP_KHOI') IS NOT NULL AND OBJECT_ID('dbo.sp_HT_TepKhoi_Ghi') IS NOT NULL THEN 1 ELSE 0 END", k);
                return (int)c.ExecuteScalar()! == 1;
            }
            catch { return null; }
        }

        object BatDau(string viec, string nguoi, bool chayNgay)
        {
            lock (_khoa)
            {
                if (TT.Tinh is "DANGCHAY" or "TAMDUNG" or "CHODEM") throw new InvalidOperationException("Đang có lượt " + TenViec(TT.Viec) + " chạy — tạm dừng / dừng lượt đó trước.");
                if (viec == "TOIUU" && CoBangCsdl() != true) throw new InvalidOperationException("CSDL chưa có bảng kho tệp (chạy script khotep_thongminh_16-12.sql trước).");
                TT = new TrangThai { Viec = viec, Tinh = "DANGCHAY", Nguoi = nguoi, BatDau = DateTime.Now, GhiChu = viec == "TOIUU" && !chayNgay ? "BANDEM" : null };
                _tamDung = false;
                _huy = new CancellationTokenSource();
                var huy = _huy.Token;
                _ = Task.Run(() => ChayAsync(huy));
            }
            return XemTrangThai();
        }

        object TiepTuc(string nguoi)
        {
            lock (_khoa)
            {
                if (TT.Tinh == "TAMDUNG") { _tamDung = false; return XemTrangThai(); }
                if (TT.Viec == "TOIUU" && TT.Tinh is "DADUNG" or "LOI")
                {   // chạy tiếp lượt đã dừng: tệp đã tối ưu tự bỏ qua
                    var cu = TT; TT = new TrangThai { Viec = "TOIUU", Tinh = "DANGCHAY", Nguoi = nguoi, BatDau = DateTime.Now, GhiChu = cu.GhiChu };
                    _tamDung = false; _huy = new CancellationTokenSource(); var huy = _huy.Token;
                    _ = Task.Run(() => ChayAsync(huy));
                }
            }
            return XemTrangThai();
        }

        static string TenViec(string v) => v switch { "KIEMTHU" => "kiểm thử", "TOIUU" => "tối ưu", "DOICHIEU" => "đối chiếu", _ => v };

        void LuuTT()
        {
            try { TT.CapNhat = DateTime.Now; Directory.CreateDirectory(_thuMuc); File.WriteAllText(_tepTT, JsonSerializer.Serialize(TT, JSON)); } catch { }
        }

        /// <summary>Vòng nền: chạy tiếp lượt dở khi khởi động; 22:00 tự tối ưu nếu bật «Tự động hằng đêm».</summary>
        async Task VongNenAsync(CancellationToken dung)
        {
            try
            {
                await Task.Delay(TimeSpan.FromMinutes(2), dung);
                lock (_khoa)
                {
                    if (TT.Viec == "TOIUU" && TT.Tinh is "DANGCHAY" or "CHODEM")
                    { TT.Tinh = "DANGCHAY"; _huy = new CancellationTokenSource(); var h = _huy.Token; _ = Task.Run(() => ChayAsync(h)); }
                    else if (TT.Tinh is "DANGCHAY" or "TAMDUNG") { TT.Tinh = "DADUNG"; LuuTT(); }
                }
                DateTime? daChayNgay = null;
                while (!dung.IsCancellationRequested)
                {
                    await Task.Delay(TimeSpan.FromMinutes(5), dung);
                    KhoTepPhucVu.DonDem();
                    if (!CD.TuDongHangDem || DateTime.Now.Hour != CD.GioBatDau || daChayNgay == DateTime.Today) continue;
                    if (TT.Tinh is "DANGCHAY" or "TAMDUNG" or "CHODEM") continue;
                    daChayNgay = DateTime.Today;
                    try { BatDau("TOIUU", "tu-dong", false); } catch { }
                }
            }
            catch (OperationCanceledException) { }
        }

        IEnumerable<FileInfo> DuyetTep()
        {
            var goc = _kho.GocFiles;
            if (!Directory.Exists(goc)) yield break;
            var opt = new EnumerationOptions { RecurseSubdirectories = true, IgnoreInaccessible = true, AttributesToSkip = FileAttributes.ReparsePoint | FileAttributes.System };
            foreach (var d in new DirectoryInfo(goc).EnumerateDirectories())
            {
                if (KhoTepThongMinh.THU_MUC_BO.Contains(d.Name) || (d.Attributes & FileAttributes.ReparsePoint) != 0) continue;
                // «CHAMCONG\2026-12-14» lưu dạng tên thư mục có «\» trên Windows — vẫn là thư mục con của Files
                if (CD.ThuMuc is { Count: > 0 } && !CD.ThuMuc.Any(x => d.Name.Equals(x, StringComparison.OrdinalIgnoreCase) || d.Name.StartsWith(x + "\\", StringComparison.OrdinalIgnoreCase))) continue;
                foreach (var f in d.EnumerateFiles("*", opt))
                {
                    var n = f.Name;
                    if (n.EndsWith(".tam", StringComparison.OrdinalIgnoreCase) || n.EndsWith(".tmp", StringComparison.OrdinalIgnoreCase)) continue;
                    yield return f;
                }
            }
        }

        async Task ChayAsync(CancellationToken huy)
        {
            var t = TT;
            try
            {
                if (t.Viec == "DOICHIEU") { await DoiChieuAsync(t, huy); t.Tinh = "XONG"; t.KetThuc = DateTime.Now; LuuTT(); return; }
                var moc = DateTime.Now.AddHours(-CD.ChoGio);
                var ds = new List<FileInfo>();
                foreach (var f in DuyetTep())
                {
                    if (f.Name.EndsWith(KhoTepDoc.DUOI_DAU, StringComparison.OrdinalIgnoreCase))
                    {   // đã tối ưu: tính vào thống kê
                        var dau = KhoTepDoc.DocDau(f.FullName[..^KhoTepDoc.DUOI_DAU.Length]);
                        if (dau != null) { t.SoDaToiUu++; }
                        continue;
                    }
                    ds.Add(f);
                }
                t.TongTep = ds.Count; t.TongByte = ds.Sum(f => f.Length); LuuTT();
                var thayKhoi = new ConcurrentDictionary<string, byte>();   // kiểm thử: sha đã gặp
                for (int i = 0; i < ds.Count; i += CD.CoLo)
                {
                    huy.ThrowIfCancellationRequested();
                    while (_tamDung) { t.Tinh = "TAMDUNG"; LuuTT(); await Task.Delay(2000, huy); }
                    if (t.Viec == "TOIUU" && t.GhiChu == "BANDEM")
                        while (!TrongGioChay()) { t.Tinh = "CHODEM"; LuuTT(); await Task.Delay(TimeSpan.FromMinutes(1), huy); }
                    t.Tinh = "DANGCHAY";
                    var lo = ds.Skip(i).Take(CD.CoLo).ToList();
                    await Parallel.ForEachAsync(lo, new ParallelOptions { MaxDegreeOfParallelism = CD.SongSong, CancellationToken = huy }, async (f, h) =>
                    {
                        f.Refresh();
                        if (!f.Exists) { lock (t) { t.DaXet++; t.SoBoQua++; } return; }
                        var loai = NhomLoai(f.Extension);
                        if (f.LastWriteTime > moc && t.Viec == "TOIUU") { lock (t) { t.DaXet++; t.SoBoQua++; t.ByteDaXet += f.Length; t.ByteSau += f.Length; } return; }
                        if (t.Viec == "KIEMTHU")
                        {
                            string sha; try { sha = await KhoTepThongMinh.ShaAsync(f.FullName, h); } catch (Exception ex) { Ghi(t, f, ex.Message); return; }
                            if (!thayKhoi.TryAdd(sha, 0)) { lock (t) { t.DaXet++; t.SoTrung++; t.ByteTrung += f.Length; t.ByteDaXet += f.Length; Cong(t, "Trùng (gộp)", f.Length, 0); } return; }
                            var (cd, sau) = await _kho.UocTinhAsync(f.FullName, h);
                            lock (t)
                            {
                                t.DaXet++; t.ByteDaXet += f.Length; t.ByteSau += sau;
                                if (cd == KhoTepDoc.NONE) { t.SoGiu++; Cong(t, loai + " · giữ nguyên", f.Length, f.Length); }
                                else { t.SoNen++; t.ByteNenTruoc += f.Length; t.ByteNenSau += sau; Cong(t, loai + " · " + (cd == KhoTepDoc.WEBP ? "WebP" : "Zstd"), f.Length, sau); }
                            }
                            return;
                        }
                        var kq = await _kho.ToiUuTepAsync(f.FullName, false, h);
                        lock (t)
                        {
                            t.DaXet++; t.ByteDaXet += kq.CoGoc; t.ByteSau += kq.CoSau;
                            switch (kq.KetQuaMa)
                            {
                                case "NEN": t.SoNen++; t.ByteNenTruoc += kq.CoGoc; t.ByteNenSau += kq.CoSau; Cong(t, loai + " · " + kq.CheDo, kq.CoGoc, kq.CoSau); break;
                                case "TRUNG": t.SoTrung++; t.ByteTrung += kq.CoGoc; Cong(t, "Trùng (gộp)", kq.CoGoc, 0); break;
                                case "GIU": t.SoGiu++; Cong(t, loai + " · giữ nguyên", kq.CoGoc, kq.CoSau); break;
                                case "LOI": t.SoLoi++; if (t.Loi.Count < 100) t.Loi.Add(kq.Duong + ": " + kq.Loi); break;
                                default: t.SoBoQua++; break;
                            }
                        }
                    });
                    LuuTT();
                    if (CD.NghiGiayGiuaLo > 0 && t.Viec == "TOIUU") await Task.Delay(CD.NghiGiayGiuaLo * 1000, huy);
                }
                if (t.Viec == "TOIUU") await DoiChieuAsync(t, huy);
                t.Tinh = "XONG"; t.KetThuc = DateTime.Now;
                if (t.Viec == "KIEMTHU") { KiemThuCuoi = t; try { File.WriteAllText(_tepKT, JsonSerializer.Serialize(t, JSON)); } catch { } }
                await GhiNhatKyAsync(t);
            }
            catch (OperationCanceledException) { t.Tinh = "DADUNG"; t.KetThuc = DateTime.Now; await GhiNhatKyAsync(t); }
            catch (Exception ex) { t.Tinh = "LOI"; t.KetThuc = DateTime.Now; t.Loi.Add(ex.Message); await GhiNhatKyAsync(t); }
            finally { LuuTT(); }
        }

        static string NhomLoai(string duoi)
        {
            duoi = duoi.ToLowerInvariant();
            if (KhoTepThongMinh.DUOI_ZSTD.Contains(duoi)) return duoi == ".pdf" ? "PDF" : "Tài liệu / dữ liệu";
            if (KhoTepThongMinh.DUOI_ANH.Contains(duoi) || duoi is ".heic" or ".webp" or ".gif") return "Ảnh";
            return "Đã nén sẵn / khác";
        }

        static void Cong(TrangThai t, string loai, long truoc, long sau)
        {
            if (!t.TheoLoai.TryGetValue(loai, out var a)) t.TheoLoai[loai] = a = new long[3];
            a[0]++; a[1] += truoc; a[2] += sau;
        }

        static void Ghi(TrangThai t, FileInfo f, string loi) { lock (t) { t.DaXet++; t.SoLoi++; if (t.Loi.Count < 100) t.Loi.Add(f.Name + ": " + loi); } }

        /// <summary>Đếm tệp đánh dấu thật trỏ tới từng khối → ghi ReferenceCount; khối trong kho không còn ai trỏ tới và cũ hơn 7 ngày → xoá.</summary>
        async Task DoiChieuAsync(TrangThai t, CancellationToken huy)
        {
            if (string.IsNullOrEmpty(_chuoi)) return;
            var dem = new Dictionary<string, int>(StringComparer.OrdinalIgnoreCase);
            var goc = _kho.GocFiles;
            if (!Directory.Exists(goc)) return;
            foreach (var p in Directory.EnumerateFiles(goc, "*" + KhoTepDoc.DUOI_DAU, new EnumerationOptions { RecurseSubdirectories = true, IgnoreInaccessible = true }))
            {
                var d = KhoTepDoc.DocDau(p[..^KhoTepDoc.DUOI_DAU.Length]);
                if (d != null) dem[d.Sha] = dem.GetValueOrDefault(d.Sha) + 1;
            }
            await using var k = new SqlConnection(_chuoi); await k.OpenAsync(huy);
            var khoi = new List<(string sha, string duong)>();
            await using (var c = new SqlCommand("SELECT FileHashSha256, PhysicalPath FROM dbo.HT_TEP_KHOI", k))
            await using (var r = await c.ExecuteReaderAsync(huy)) while (await r.ReadAsync(huy)) khoi.Add((r.GetString(0), r.GetString(1)));
            int xoa = 0; long giai = 0;
            foreach (var (sha, duong) in khoi)
            {
                huy.ThrowIfCancellationRequested();
                var full = Path.Combine(goc, duong.Replace('/', Path.DirectorySeparatorChar));
                bool trongKho = duong.StartsWith(KhoTepDoc.THU_MUC_KHOI + "/", StringComparison.OrdinalIgnoreCase);
                int so = dem.GetValueOrDefault(sha) + (!trongKho && File.Exists(full) ? 1 : 0);
                if (so == 0 && trongKho && File.Exists(full) && File.GetLastWriteTimeUtc(full) < DateTime.UtcNow.AddDays(-7))
                {   // không còn đánh dấu nào trỏ tới > 7 ngày → đổi tên «.xoa» (vẫn đọc được nếu đánh dấu quay lại); «.xoa» > 30 ngày mới xoá hẳn
                    try { File.Move(full, full + ".xoa", true); File.SetLastWriteTimeUtc(full + ".xoa", DateTime.UtcNow); } catch { continue; }
                }
                else if (so > 0 && trongKho && !File.Exists(full) && File.Exists(full + ".xoa"))
                    try { File.Move(full + ".xoa", full); } catch { }   // có lại tham chiếu (phục hồi từ thùng rác / cất kho) → đưa khối về
                var xoaHan = full + ".xoa";
                if (so == 0 && File.Exists(xoaHan) && File.GetLastWriteTimeUtc(xoaHan) < DateTime.UtcNow.AddDays(-30))
                {
                    var co = new FileInfo(xoaHan).Length;
                    try { File.Delete(xoaHan); xoa++; giai += co; } catch { }
                }
                await using var u = new SqlCommand(so == 0 && !File.Exists(full) && !File.Exists(full + ".xoa")
                    ? "DELETE dbo.HT_TEP_BIDANH WHERE KhoiId IN (SELECT Id FROM dbo.HT_TEP_KHOI WHERE FileHashSha256=@s); DELETE dbo.HT_TEP_KHOI WHERE FileHashSha256=@s"
                    : "UPDATE dbo.HT_TEP_KHOI SET ReferenceCount=@n, UpdatedAt=SYSDATETIME() WHERE FileHashSha256=@s AND ReferenceCount<>@n", k);
                u.Parameters.AddWithValue("@s", sha); u.Parameters.AddWithValue("@n", so);
                await u.ExecuteNonQueryAsync(huy);
            }
            if (xoa > 0) { t.Loi.Add($"Đối chiếu: đã dọn {xoa} khối không còn tham chiếu ({giai / 1048576.0:N1} MB)."); }
        }

        async Task GhiNhatKyAsync(TrangThai t)
        {
            if (string.IsNullOrEmpty(_chuoi) || t.Viec == "DOICHIEU") return;
            try
            {
                await using var k = new SqlConnection(_chuoi); await k.OpenAsync();
                await using var c = new SqlCommand(@"IF OBJECT_ID('dbo.HT_TEP_TOIUU_LO') IS NOT NULL
INSERT dbo.HT_TEP_TOIUU_LO (Viec, TrangThai, Nguoi, BatDau, KetThuc, SoTep, ByteTruoc, ByteSau, SoNen, SoTrung, SoGiu, SoLoi, ChiTiet)
VALUES (@v, @tt, @n, @bd, @kt, @st, @bt, @bs, @sn, @str, @sg, @sl, @ct)", k);
                c.Parameters.AddWithValue("@v", t.Viec); c.Parameters.AddWithValue("@tt", t.Tinh); c.Parameters.AddWithValue("@n", (object?)t.Nguoi ?? DBNull.Value);
                c.Parameters.AddWithValue("@bd", (object?)t.BatDau ?? DBNull.Value); c.Parameters.AddWithValue("@kt", (object?)t.KetThuc ?? DBNull.Value);
                c.Parameters.AddWithValue("@st", t.DaXet); c.Parameters.AddWithValue("@bt", t.ByteDaXet); c.Parameters.AddWithValue("@bs", t.ByteSau);
                c.Parameters.AddWithValue("@sn", t.SoNen); c.Parameters.AddWithValue("@str", t.SoTrung); c.Parameters.AddWithValue("@sg", t.SoGiu); c.Parameters.AddWithValue("@sl", t.SoLoi);
                c.Parameters.AddWithValue("@ct", JsonSerializer.Serialize(new { t.TheoLoai, Loi = t.Loi.Take(30) }, JSON));
                await c.ExecuteNonQueryAsync();
            }
            catch { }
        }
    }
}
