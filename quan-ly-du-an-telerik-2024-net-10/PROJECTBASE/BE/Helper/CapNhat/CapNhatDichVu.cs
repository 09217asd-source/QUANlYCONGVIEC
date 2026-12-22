using MODELS.COMMON;
using System.Text.Json;
using System.Text.Json.Nodes;

namespace BE.Helper.CapNhat
{
    public sealed class BuocTienTrinh
    {
        public int So { get; set; }
        public string Ten { get; set; } = "";
        public string TrangThai { get; set; } = "cho";   // cho / dang / xong / loi / boqua
        public DateTime? BatDau { get; set; }
        public DateTime? KetThuc { get; set; }
        public string? GhiChu { get; set; }
    }

    /// <summary>Thao tác đang/vừa chạy — trang quản trị đọc mỗi giây (realtime)</summary>
    public sealed class ThaoTacCapNhat
    {
        public string Ma { get; set; } = Guid.NewGuid().ToString("N");
        public string HanhDong { get; set; } = "";       // deploy / rollback / repair / tu-phuc-hoi / khoi-tao
        public int? ReleaseId { get; set; }
        public string? PhienBan { get; set; }
        public string? PhamVi { get; set; }
        public string? NguoiLam { get; set; }
        public bool DangChay { get; set; } = true;
        public bool? ThanhCong { get; set; }
        public string? ThongBao { get; set; }
        public DateTime BatDau { get; set; } = DateTime.Now;
        public DateTime? KetThuc { get; set; }
        public List<BuocTienTrinh> Buoc { get; set; } = new();
        public List<string> Log { get; set; } = new();
        public string? TepNhatKy { get; set; }
    }

    /// <summary>
    /// 11/12/2026 — ĐIỀU PHỐI THAO TÁC CẬP NHẬT (singleton). Quy trình 6 bước:
    ///  1 giải nén Temp + đọc manifest + SHA-256 (sai → từ chối) · 2 dựng Releases/&lt;Version&gt; (chép nền + đè thay đổi)
    ///  3 kiểm / chạy script SQL nếu có BE · 4 chạy tiến trình mới ở cổng dự phòng, chờ /health
    ///  5 chuyển luồng YARP + tắt êm bản cũ · 6 ghi SQL, giữ 5 bản. Lỗi trước bước 5 → huỷ bản mới, GIỮ bản cũ, ghi lỗi vào SQL.
    /// Một thao tác một lúc. Chế độ trực tiếp IIS (không cổng) chỉ tải lên / kiểm tra / sửa tệp được.
    /// </summary>
    public sealed partial class CapNhatDichVu
    {
        public CapNhatCauHinh Cfg { get; }
        public CapNhatSql Sql { get; }
        public BoDieuPhoi? DieuPhoi { get; }
        private readonly ILogger _log;
        private readonly SemaphoreSlim _mot = new(1, 1);
        private readonly object _khoaLog = new();
        public ThaoTacCapNhat? HienTai { get; private set; }

        private static readonly string[] TEN_BUOC =
        {
            "Giải nén & kiểm tra gói (manifest + SHA-256)",
            "Dựng thư mục bản mới (chép nền + đè thay đổi)",
            "Kiểm tra / cập nhật SQL",
            "Khởi chạy tiến trình mới + /health",
            "Chuyển luồng YARP + tắt êm bản cũ",
            "Hoàn tất (ghi SQL, giữ 5 bản gần nhất)",
        };

        public CapNhatDichVu(CapNhatCauHinh cfg, CapNhatSql sql, BoDieuPhoi? dieuPhoi, ILogger log)
        {
            Cfg = cfg; Sql = sql; DieuPhoi = dieuPhoi; _log = log;
            try { cfg.DamBaoThuMuc(); } catch { }
        }

        public bool LaCong => DieuPhoi != null;
        public bool DangBan => _mot.CurrentCount == 0;

        // ───────────────────────── nhật ký ─────────────────────────
        private ThaoTacCapNhat MoThaoTac(string hanhDong, int? id, string? phienBan, string? phamVi, string nguoi, bool coBuoc = true, string[]? tenBuoc = null)
        {
            var t = new ThaoTacCapNhat { HanhDong = hanhDong, ReleaseId = id, PhienBan = phienBan, PhamVi = phamVi, NguoiLam = nguoi };
            var ds = tenBuoc ?? TEN_BUOC;
            if (coBuoc) for (int i = 0; i < ds.Length; i++) t.Buoc.Add(new BuocTienTrinh { So = i + 1, Ten = ds[i] });
            Directory.CreateDirectory(Cfg.ThuMucNhatKy);
            t.TepNhatKy = Path.Combine(Cfg.ThuMucNhatKy, $"{DateTime.Now:yyyyMMdd-HHmmss}-{hanhDong}{(id.HasValue ? "-" + id : "")}.log");
            HienTai = t;
            return t;
        }

        private void Ghi(ThaoTacCapNhat t, string dong, string muc = "INFO", int? buoc = null)
        {
            var d = $"[{DateTime.Now:HH:mm:ss}] {(muc == "INFO" ? "" : muc + " ")}{dong}";
            lock (_khoaLog)
            {
                t.Log.Add(d);
                if (t.Log.Count > 3000) t.Log.RemoveRange(0, 500);
                try { if (t.TepNhatKy != null) File.AppendAllText(t.TepNhatKy, d + Environment.NewLine); } catch { }
            }
            _ = Sql.GhiNhatKyAsync(t.ReleaseId, t.HanhDong, buoc ?? t.Buoc.FirstOrDefault(b => b.TrangThai == "dang")?.So, muc, dong, t.NguoiLam, null);
        }

        private void Buoc(ThaoTacCapNhat t, int so, string trangThai, string? ghiChu = null)
        {
            var b = t.Buoc.FirstOrDefault(x => x.So == so);
            if (b == null) return;
            if (trangThai == "dang") b.BatDau = DateTime.Now; else b.KetThuc = DateTime.Now;
            b.TrangThai = trangThai;
            if (ghiChu != null) b.GhiChu = ghiChu;
            Ghi(t, $"Bước {so}/6 — {b.Ten}: {TenTrangThai(trangThai)}{(ghiChu == null ? "" : " — " + ghiChu)}", trangThai == "loi" ? "ERROR" : "INFO", so);
        }
        private static string TenTrangThai(string s) => s switch { "dang" => "bắt đầu", "xong" => "xong", "loi" => "LỖI", "boqua" => "bỏ qua", _ => s };

        private void Ket(ThaoTacCapNhat t, bool ok, string thongBao)
        {
            t.DangChay = false; t.ThanhCong = ok; t.ThongBao = thongBao; t.KetThuc = DateTime.Now;
            foreach (var b in t.Buoc.Where(b => b.TrangThai is "cho" or "dang")) { b.TrangThai = b.TrangThai == "dang" ? "loi" : "boqua"; b.KetThuc ??= DateTime.Now; }
            Ghi(t, (ok ? "HOÀN TẤT: " : "THẤT BẠI: ") + thongBao, ok ? "INFO" : "ERROR");
        }

        public Task GhiKiemToanAsync(int? id, string hanhDong, string noiDung, string? nguoi, string? ip) => Sql.GhiNhatKyAsync(id, hanhDong, null, "AUDIT", noiDung, nguoi, ip);

        // ───────────────────────── trạng thái ─────────────────────────
        public async Task<object> TrangThaiAsync(int tuDong)
        {
            BanPhatHanh? ht = null; string? loiSql = await Sql.KiemAsync();
            if (loiSql == null) try { ht = await Sql.HienTaiAsync(); } catch (Exception ex) { loiSql = ex.Message; }
            object? Tt(TienTrinhCon? x, JsonNode? h) => x == null ? null : new { x.ThanhPhan, x.Pid, x.Cong, x.PhienBan, x.BatDau, ThuMuc = x.ThuMuc, ConSong = DieuPhoi!.ConSong(x), Health = h };
            object? be = null, fe = null;
            if (DieuPhoi != null)
            {
                var hb = DieuPhoi.HealthChiTietAsync(DieuPhoi.TT.BE); var hf = DieuPhoi.HealthChiTietAsync(DieuPhoi.TT.FE);
                be = Tt(DieuPhoi.TT.BE, await hb); fe = Tt(DieuPhoi.TT.FE, await hf);
            }
            var t = HienTai;
            object? tienTrinh = null;
            if (t != null)
                lock (_khoaLog)
                    tienTrinh = new { t.Ma, t.HanhDong, t.ReleaseId, t.PhienBan, t.PhamVi, t.NguoiLam, t.DangChay, t.ThanhCong, t.ThongBao, t.BatDau, t.KetThuc, t.Buoc, TongLog = t.Log.Count, Log = t.Log.Skip(Math.Clamp(tuDong, 0, t.Log.Count)).ToList() };
            return new
            {
                CheDo = LaCong ? "CongDieuPhoi" : "TrucTiep",
                TenCheDo = LaCong ? "Cổng điều phối (không gián đoạn)" : "Cài tại chỗ — chép đè tệp có trong gói vào thư mục BE / FE đang chạy, sao lưu để hoàn tác; có dll mới thì tự khởi động lại vài giây",
                TrongIIS = TaiChoTep.ChayTrongIIS,
                ThuMucUngDung,
                ChoFE,
                DangBan,
                BanHienTai = ht,
                PhienBanBan = DieuPhoi?.TT.PhienBanBan ?? ht?.Version,
                PhamViGanNhat = DieuPhoi?.TT.PhamViGanNhat ?? ht?.UpdateScope,
                CapNhatLuc = DieuPhoi?.TT.CapNhatLuc ?? ht?.DeployedAt,
                BE = be, FE = fe,
                Sql = new { Dat = loiSql == null, Loi = loiSql, Csdl = Sql.TenCsdl },
                ThuMuc = Cfg.DamBaoThuMuc(),
                CauHinh = new { Cfg.GiuSoBan, Cfg.ChoHealthGiay, Cfg.XaLuongGiay, Cfg.TatEmGiay, Cfg.HostBE, Cfg.DuongDanBE, DungLuongGoiToiDaMB = Cfg.DungLuongGoiToiDa / 1024 / 1024, Cfg.ThuMucDungChung, Cfg.TepBaoVe },
                TienTrinh = tienTrinh,
            };
        }

        public async Task<List<BanPhatHanh>> LichSuAsync()
        {
            var ds = await Sql.DanhSachAsync(200);
            foreach (var b in ds)
            {
                b.CoThuMuc = !string.IsNullOrEmpty(b.ReleaseFolder) && Directory.Exists(b.ReleaseFolder);
                b.CoGoi = !string.IsNullOrEmpty(b.PackagePath) && File.Exists(b.PackagePath);
            }
            return ds;
        }

        // ───────────────────────── tải lên ─────────────────────────
        /// <summary>Gói đã lưu ở Packages/ → kiểm ngay (giải nén Temp, SHA-256) → ghi dòng Uploaded. Gói thô BE/FE/wwwroot (không manifest) thì server tự sinh manifest.</summary>
        public async Task<(BanPhatHanh Ban, GoiManifest M)> NhanGoiAsync(string tepZip, string tenGoc, string? loaiTho, string? phienBanNhap, string? ghiChu, string nguoi, string? ip, CancellationToken huy)
        {
            var tam = Path.Combine(Cfg.ThuMucTam, "upload-" + Guid.NewGuid().ToString("N"));
            try
            {
                GoiManifest m;
                bool coManifest;
                using (var a = System.IO.Compression.ZipFile.OpenRead(tepZip))
                    coManifest = a.Entries.Any(e => e.FullName.Replace('\\', '/').Equals("manifest.json", StringComparison.OrdinalIgnoreCase));
                var tho = Path.Combine(tam, "tho");
                GoiCapNhat.GiaiNen(tepZip, tho, huy);
                if (coManifest && string.IsNullOrWhiteSpace(loaiTho))
                {
                    m = GoiCapNhat.DocManifest(tho);
                    var loi = GoiCapNhat.KiemGoi(tho, m, out _);
                    if (loi.Count > 0) throw new InvalidDataException(string.Join(" ", loi));
                }
                else
                {
                    var loai = GoiCapNhat.ChuanLoaiTho(loaiTho) ?? GoiCapNhat.DoanLoaiTho(tho);
                    var pb = string.IsNullOrWhiteSpace(phienBanNhap) ? $"{loai}-{DateTime.Now:yyyyMMdd-HHmmss}" : phienBanNhap.Trim();
                    m = GoiCapNhat.ChuanHoaGoiTho(tho, loai, pb, Path.Combine(tam, "goi"));
                }
                if (!string.IsNullOrWhiteSpace(phienBanNhap) && m.LoaiGoi == null && phienBanNhap.Trim() != m.Version) throw new InvalidDataException($"Phiên bản nhập ({phienBanNhap}) khác manifest ({m.Version}).");
                var ds = await Sql.DanhSachAsync(500);
                if (ds.Any(x => x.Version.Equals(m.Version, StringComparison.OrdinalIgnoreCase) && x.Status is TrangThaiBan.Active or TrangThaiBan.Deploying or TrangThaiBan.Verifying))
                    throw new InvalidDataException($"Phiên bản {m.Version} đã cài / đang cài — đổi số phiên bản.");
                var b = new BanPhatHanh
                {
                    Version = m.Version, UpdateScope = m.PhamViChuan(), HasBackend = m.HasBackend, HasFrontend = m.HasFrontend,
                    PackageFileName = tenGoc, PackagePath = tepZip, PackageSize = new FileInfo(tepZip).Length, ChecksumSha256 = m.Sha256.Trim().ToLowerInvariant(),
                    Status = TrangThaiBan.Uploaded, ReleaseNotes = string.IsNullOrWhiteSpace(ghiChu) ? m.Notes : ghiChu.Trim(), CreatedBy = nguoi, LoaiGoi = m.LoaiGoi,
                };
                b.Id = await Sql.ThemAsync(b, m.RutGonJson());
                await GhiKiemToanAsync(b.Id, "upload", $"Tải lên {tenGoc} ({b.PackageSize / 1024:N0} KB) — {m.Version} · {b.UpdateScope}{(m.LoaiGoi == null ? "" : " · gói " + m.LoaiGoi)} · SHA-256 {b.ChecksumSha256} hợp lệ", nguoi, ip);
                return (b, m);
            }
            finally { try { GoiCapNhat.XoaAnToan(tam); } catch { } }
        }

        // ───────────────────────── cài đặt ─────────────────────────
        public async Task<ThaoTacCapNhat> BatDauCaiDatAsync(int id, string nguoi, string? ip)
        {
            var b = await Sql.LayAsync(id) ?? throw new InvalidOperationException("Không tìm thấy bản #" + id);
            if (b.IsCurrent) throw new InvalidOperationException("Bản này đang chạy — dùng «Sửa chữa» nếu cần.");
            if (b.Status is TrangThaiBan.Deploying or TrangThaiBan.Verifying) throw new InvalidOperationException("Bản này đang được cài.");
            if (string.IsNullOrEmpty(b.PackagePath) || !File.Exists(b.PackagePath)) throw new InvalidOperationException("Không còn tệp gói .zip — tải lên lại.");
            if (!await _mot.WaitAsync(0)) throw new InvalidOperationException("Đang có thao tác cập nhật khác — chờ xong.");
            var t = MoThaoTac("deploy", id, b.Version, b.UpdateScope, nguoi, true, LaCong ? null : TEN_BUOC_TC);
            await GhiKiemToanAsync(id, "deploy", $"Bắt đầu cài {b.Version} ({b.UpdateScope}){(LaCong ? "" : " — cài tại chỗ")}", nguoi, ip);
            _ = Task.Run(async () => { try { if (LaCong) await CaiDatAsync(t, b); else await CaiTaiChoAsync(t, b); } finally { _mot.Release(); } });
            return t;
        }

        private async Task CaiDatAsync(ThaoTacCapNhat t, BanPhatHanh b)
        {
            var dp = DieuPhoi!;
            var tam = Path.Combine(Cfg.ThuMucTam, "deploy-" + t.Ma);
            string? thuMucMoi = null;
            TienTrinhCon? beMoi = null, feMoi = null;
            bool daChuyen = false;
            var huy = CancellationToken.None;
            void G(string s) => Ghi(t, s);
            try
            {
                // B1
                Buoc(t, 1, "dang");
                await Sql.DatTrangThaiAsync(b.Id, TrangThaiBan.Verifying, xoaLoi: true);
                G($"Gói: {b.PackageFileName} ({b.PackageSize / 1024:N0} KB)");
                var tho = Path.Combine(tam, "tho");
                var soTep = await Task.Run(() => GoiCapNhat.GiaiNen(b.PackagePath!, tho, huy));
                G($"  · giải nén {soTep:N0} tệp vào {tho}");
                string goi; GoiManifest m;
                if (b.LoaiGoi != null)
                {
                    goi = Path.Combine(tam, "goi");
                    m = await Task.Run(() => GoiCapNhat.ChuanHoaGoiTho(tho, b.LoaiGoi, b.Version, goi, G));
                }
                else { goi = tho; m = GoiCapNhat.DocManifest(goi); }
                var loi = await Task.Run(() => GoiCapNhat.KiemGoi(goi, m, out _));
                if (!string.Equals(m.Sha256?.Trim(), b.ChecksumSha256, StringComparison.OrdinalIgnoreCase)) loi.Add($"SHA-256 khác lúc tải lên ({b.ChecksumSha256}) — tệp gói trên máy chủ đã bị đổi.");
                if (!m.Version.Equals(b.Version, StringComparison.OrdinalIgnoreCase)) loi.Add("Phiên bản trong gói khác bản ghi SQL.");
                if (loi.Count > 0) throw new InvalidDataException(string.Join(" ", loi));
                var pv = m.PhamViChuan();
                Buoc(t, 1, "xong", $"{m.Version} · {pv}{(m.LoaiGoi == null ? "" : " · gói " + m.LoaiGoi)} · SHA-256 khớp");

                // B2
                Buoc(t, 2, "dang");
                await Sql.DatTrangThaiAsync(b.Id, TrangThaiBan.Deploying);
                var beCu = dp.TT.BE; var feCu = dp.TT.FE;
                if (beCu == null || feCu == null) throw new InvalidOperationException("Cổng chưa có bản đang chạy làm nền (BE/FE) — khởi động lại cổng hoặc Sửa chữa.");
                var nen = new Dictionary<string, string> { ["BE"] = beCu.ThuMuc, ["FE"] = feCu.ThuMuc };
                if (dp.TT.BE?.ThuMuc is string tmBe && Path.GetFullPath(Path.Combine(Cfg.ThuMucBan, GoiCapNhat.TenThuMuc(b.Version))).Equals(Path.GetDirectoryName(tmBe), StringComparison.OrdinalIgnoreCase))
                    throw new InvalidOperationException("Thư mục bản trùng tên bản đang chạy — đổi số phiên bản.");
                var kqDung = await Task.Run(() => GoiCapNhat.DungBan(Cfg, b.Version, nen, goi, m, G, huy));
                thuMucMoi = kqDung.ThuMuc;
                await Sql.DatTrangThaiAsync(b.Id, TrangThaiBan.Deploying, thuMuc: thuMucMoi);
                Buoc(t, 2, "xong", $"{kqDung.TepNen:N0} tệp nền + {kqDung.TepGoi:N0} tệp gói, giữ {kqDung.TepBaoVeGiuNguyen} tệp cấu hình, {kqDung.LienKet.Count} thư mục dùng chung");

                // B3
                if (m.HasBackend)
                {
                    Buoc(t, 3, "dang");
                    var loiSql = await Sql.KiemAsync();
                    if (loiSql != null) throw new InvalidOperationException(loiSql);
                    G($"  · kết nối SQL đạt ({Sql.TenCsdl})");
                    var scripts = new List<(string, string, string)>();
                    var thuMucSql = Path.Combine(goi, "sql");
                    var dsTen = m.SqlScripts?.Count > 0 ? m.SqlScripts.Select(x => x.Replace('\\', '/')).ToList()
                              : Directory.Exists(thuMucSql) ? Directory.GetFiles(thuMucSql, "*.sql").Select(f => "sql/" + Path.GetFileName(f)).OrderBy(x => x, StringComparer.Ordinal).ToList() : new List<string>();
                    foreach (var ten in dsTen)
                    {
                        var f = Path.Combine(goi, ten.Replace('/', Path.DirectorySeparatorChar));
                        if (!File.Exists(f)) throw new FileNotFoundException("Thiếu script SQL trong gói: " + ten);
                        scripts.Add((ten, File.ReadAllText(f), GoiCapNhat.Sha256Tep(f)));
                    }
                    if (scripts.Count == 0) Buoc(t, 3, "xong", "kết nối đạt, gói không có script SQL");
                    else if (!Cfg.ChayScriptSql) throw new InvalidOperationException("Gói có script SQL nhưng CapNhat:ChayScriptSql = false — chạy tay trước rồi cài lại.");
                    else
                    {
                        var daChay = await Sql.ChayScriptAsync(b.Id, scripts, t.NguoiLam ?? "", G, huy);
                        Buoc(t, 3, "xong", $"chạy {daChay.Count}/{scripts.Count} script (còn lại đã chạy trước)");
                    }
                }
                else Buoc(t, 3, "boqua", "gói chỉ FE — không đụng SQL");

                // B4
                Buoc(t, 4, "dang");
                var canBE = m.HasBackend; var canFE = m.HasFrontend;
                var chay = new List<Task>();
                if (canBE) chay.Add(Task.Run(async () => beMoi = await dp.ChayAsync("BE", Path.Combine(thuMucMoi, "BE"), G, huy, feCu.Cong)));
                if (canFE) chay.Add(Task.Run(async () => feMoi = await dp.ChayAsync("FE", Path.Combine(thuMucMoi, "FE"), G, huy, beCu.Cong)));
                try { await Task.WhenAll(chay); }
                catch { dp.Giet(beMoi, G); dp.Giet(feMoi, G); beMoi = feMoi = null; throw; }
                if (feMoi != null) await dp.LamNongAsync(feMoi, "/Account/Index");
                Buoc(t, 4, "xong", string.Join(", ", new[] { beMoi, feMoi }.Where(x => x != null).Select(x => $"{x!.ThanhPhan} cổng {x.Cong}")));

                // B5
                Buoc(t, 5, "dang");
                dp.ChuyenLuong(beMoi ?? beCu, feMoi ?? feCu);
                daChuyen = true;
                G("  · YARP đã chuyển: lệnh mới vào " + string.Join(" + ", new[] { beMoi, feMoi }.Where(x => x != null).Select(x => x!.ThanhPhan + " " + x.PhienBan)));
                var tat = new List<Task>();
                if (beMoi != null) tat.Add(dp.TatEmAsync(beCu, G));
                if (feMoi != null) tat.Add(dp.TatEmAsync(feCu, G));
                await Task.WhenAll(tat);
                Buoc(t, 5, "xong");

                // B6
                Buoc(t, 6, "dang");
                var cu = dp.TT.ReleaseId;
                dp.TT.ReleaseId = b.Id; dp.TT.PhienBanBan = b.Version; dp.TT.PhamViGanNhat = pv; dp.TT.CapNhatLuc = DateTime.Now; dp.Luu();
                await Sql.DatHienTaiAsync(b.Id, t.NguoiLam ?? "", null);
                var xoa = GoiCapNhat.DonBanCu(Cfg, new[] { dp.TT.BE?.ThuMuc is string a ? Path.GetDirectoryName(a)! : "", dp.TT.FE?.ThuMuc is string c ? Path.GetDirectoryName(c)! : "" }, G);
                Buoc(t, 6, "xong", xoa.Count == 0 ? "không có bản cũ cần xoá" : "đã xoá " + string.Join(", ", xoa));
                Ket(t, true, $"Đã cài {b.Version} ({pv}) không gián đoạn.");
            }
            catch (Exception ex)
            {
                _log.LogError(ex, "Cài đặt {Ver} lỗi", b.Version);
                if (!daChuyen)
                {
                    dp.Giet(beMoi, G); dp.Giet(feMoi, G);
                    if (thuMucMoi != null && !DangDung(thuMucMoi)) try { GoiCapNhat.XoaAnToan(thuMucMoi); G("  · đã huỷ thư mục bản mới " + thuMucMoi); } catch (Exception e2) { G("  · chưa xoá được thư mục bản mới: " + e2.Message); }
                    G("  · GIỮ NGUYÊN bản cũ đang chạy — người dùng không bị ảnh hưởng.");
                    await Sql.DatTrangThaiAsync(b.Id, TrangThaiBan.Failed, ex.Message + Environment.NewLine + string.Join(Environment.NewLine, t.Log.TakeLast(40)));
                    Ket(t, false, ex.Message);
                }
                else
                {
                    // đã chuyển luồng: bản mới đang phục vụ — chỉ ghi lỗi phần hoàn tất (không quay lui tiến trình)
                    await Sql.DatTrangThaiAsync(b.Id, TrangThaiBan.Active, "Lỗi sau khi chuyển luồng: " + ex.Message);
                    Ket(t, false, "Bản mới đã phục vụ nhưng bước hoàn tất lỗi: " + ex.Message);
                }
            }
            finally { try { GoiCapNhat.XoaAnToan(tam); } catch { } }
        }

        private bool DangDung(string thuMucBan)
        {
            var f = Path.GetFullPath(thuMucBan).TrimEnd(Path.DirectorySeparatorChar);
            return new[] { DieuPhoi?.TT.BE?.ThuMuc, DieuPhoi?.TT.FE?.ThuMuc }.Any(x => x != null && Path.GetDirectoryName(Path.GetFullPath(x))!.Equals(f, StringComparison.OrdinalIgnoreCase));
        }

        // ───────────────────────── rollback ─────────────────────────
        public async Task<ThaoTacCapNhat> BatDauRollbackAsync(int id, string nguoi, string? ip)
        {
            var b = await Sql.LayAsync(id) ?? throw new InvalidOperationException("Không tìm thấy bản #" + id);
            if (DieuPhoi == null) return await BatDauRollbackTaiChoAsync(b, nguoi, ip);
            if (b.IsCurrent) throw new InvalidOperationException("Bản này đang chạy.");
            if (string.IsNullOrEmpty(b.ReleaseFolder) || !Directory.Exists(b.ReleaseFolder)) throw new InvalidOperationException("Thư mục bản đã bị dọn (chỉ giữ " + Cfg.GiuSoBan + " bản) — cài lại từ gói.");
            if (b.Status is not (TrangThaiBan.Active or TrangThaiBan.RolledBack)) throw new InvalidOperationException("Chỉ rollback về bản đã từng chạy thành công.");
            if (!await _mot.WaitAsync(0)) throw new InvalidOperationException("Đang có thao tác cập nhật khác — chờ xong.");
            var t = MoThaoTac("rollback", id, b.Version, b.UpdateScope, nguoi);
            await GhiKiemToanAsync(id, "rollback", $"Bắt đầu rollback về {b.Version}", nguoi, ip);
            _ = Task.Run(async () => { try { await RollbackAsync(t, b); } finally { _mot.Release(); } });
            return t;
        }

        private async Task RollbackAsync(ThaoTacCapNhat t, BanPhatHanh b)
        {
            var dp = DieuPhoi!;
            TienTrinhCon? beMoi = null, feMoi = null; bool daChuyen = false;
            void G(string s) => Ghi(t, s);
            try
            {
                Buoc(t, 1, "dang");
                foreach (var tp in GoiCapNhat.THANH_PHAN)
                    if (!File.Exists(Path.Combine(b.ReleaseFolder!, tp, tp + ".dll"))) throw new FileNotFoundException($"Bản {b.Version} thiếu {tp}/{tp}.dll — dùng Sửa chữa trước.");
                Buoc(t, 1, "xong", "thư mục bản đủ BE + FE");
                Buoc(t, 2, "dang");
                var beCu = dp.TT.BE; var feCu = dp.TT.FE;
                string? pbBe = GoiCapNhat.DocPhienBanThanhPhan(Path.Combine(b.ReleaseFolder!, "BE")), pbFe = GoiCapNhat.DocPhienBanThanhPhan(Path.Combine(b.ReleaseFolder!, "FE"));
                bool doiBE = beCu == null || pbBe != beCu.PhienBan, doiFE = feCu == null || pbFe != feCu.PhienBan;
                Buoc(t, 2, "xong", $"BE {beCu?.PhienBan} → {pbBe}{(doiBE ? "" : " (giữ)")}, FE {feCu?.PhienBan} → {pbFe}{(doiFE ? "" : " (giữ)")}");
                Buoc(t, 3, "boqua", "rollback không đảo script SQL (script phải tương thích ngược)");
                Buoc(t, 4, "dang");
                var chay = new List<Task>();
                if (doiBE) chay.Add(Task.Run(async () => beMoi = await dp.ChayAsync("BE", Path.Combine(b.ReleaseFolder!, "BE"), G, CancellationToken.None, feCu?.Cong)));
                if (doiFE) chay.Add(Task.Run(async () => feMoi = await dp.ChayAsync("FE", Path.Combine(b.ReleaseFolder!, "FE"), G, CancellationToken.None, beCu?.Cong)));
                try { await Task.WhenAll(chay); } catch { dp.Giet(beMoi, G); dp.Giet(feMoi, G); beMoi = feMoi = null; throw; }
                if (feMoi != null) await dp.LamNongAsync(feMoi, "/Account/Index");
                Buoc(t, 4, chay.Count == 0 ? "boqua" : "xong");
                Buoc(t, 5, "dang");
                dp.ChuyenLuong(beMoi ?? beCu, feMoi ?? feCu); daChuyen = true;
                await Task.WhenAll(beMoi != null ? dp.TatEmAsync(beCu, G) : Task.CompletedTask, feMoi != null ? dp.TatEmAsync(feCu, G) : Task.CompletedTask);
                Buoc(t, 5, "xong");
                Buoc(t, 6, "dang");
                var cu = dp.TT.ReleaseId;
                dp.TT.ReleaseId = b.Id; dp.TT.PhienBanBan = b.Version; dp.TT.PhamViGanNhat = b.UpdateScope; dp.TT.CapNhatLuc = DateTime.Now; dp.Luu();
                await Sql.DatHienTaiAsync(b.Id, t.NguoiLam ?? "", cu);
                Buoc(t, 6, "xong");
                Ket(t, true, $"Đã quay về {b.Version}.");
            }
            catch (Exception ex)
            {
                if (!daChuyen) { dp.Giet(beMoi, G); dp.Giet(feMoi, G); G("  · GIỮ NGUYÊN bản đang chạy."); }
                await Sql.GhiNhatKyAsync(b.Id, "rollback", null, "ERROR", ex.Message, t.NguoiLam, null);
                Ket(t, false, ex.Message);
            }
        }

        // ───────────────────────── sửa chữa ─────────────────────────
        public async Task<ThaoTacCapNhat> BatDauSuaChuaAsync(int? id, string nguoi, string? ip)
        {
            BanPhatHanh? b = null;
            if (id.HasValue) b = await Sql.LayAsync(id.Value) ?? throw new InvalidOperationException("Không tìm thấy bản #" + id);
            else { try { b = await Sql.HienTaiAsync(); } catch { } }
            if (!await _mot.WaitAsync(0)) throw new InvalidOperationException("Đang có thao tác cập nhật khác — chờ xong.");
            var t = MoThaoTac("repair", b?.Id, b?.Version, b?.UpdateScope, nguoi, true, LaCong ? null : TEN_BUOC_SUA);
            await GhiKiemToanAsync(b?.Id, "repair", "Bắt đầu sửa chữa " + (b?.Version ?? "bản đang chạy"), nguoi, ip);
            _ = Task.Run(async () => { try { if (LaCong) await SuaChuaAsync(t, b); else await SuaChuaTaiChoAsync(t, b); } finally { _mot.Release(); } });
            return t;
        }

        private async Task SuaChuaAsync(ThaoTacCapNhat t, BanPhatHanh? b)
        {
            var dp = DieuPhoi;
            void G(string s) => Ghi(t, s);
            var tam = Path.Combine(Cfg.ThuMucTam, "repair-" + t.Ma);
            try
            {
                bool laHienTai = b == null || b.IsCurrent;
                var thuMucBan = b?.ReleaseFolder;
                if (laHienTai && dp?.TT.BE != null) thuMucBan = Path.GetDirectoryName(dp.TT.BE.ThuMuc);
                // B1 gói
                Buoc(t, 1, "dang");
                bool goiHopLe = false;
                if (b?.PackagePath != null && File.Exists(b.PackagePath))
                {
                    GoiCapNhat.GiaiNen(b.PackagePath, Path.Combine(tam, "tho"), CancellationToken.None);
                    var goi = Path.Combine(tam, "tho");
                    var m = b.LoaiGoi != null ? GoiCapNhat.ChuanHoaGoiTho(goi, b.LoaiGoi, b.Version, goi = Path.Combine(tam, "goi")) : GoiCapNhat.DocManifest(goi);
                    var loi = GoiCapNhat.KiemGoi(goi, m, out _);
                    if (!string.Equals(m.Sha256, b.ChecksumSha256, StringComparison.OrdinalIgnoreCase)) loi.Add("SHA-256 khác lúc tải lên.");
                    goiHopLe = loi.Count == 0;
                    Buoc(t, 1, goiHopLe ? "xong" : "loi", goiHopLe ? "gói .zip còn nguyên vẹn" : string.Join(" ", loi));
                }
                else Buoc(t, 1, "boqua", "không còn tệp gói (bản gốc hoặc đã dọn)");
                // B2 thư mục
                Buoc(t, 2, "dang");
                GoiCapNhat.KetQuaSua? sua = null;
                if (!string.IsNullOrEmpty(thuMucBan) && Directory.Exists(thuMucBan))
                {
                    sua = await Task.Run(() => GoiCapNhat.SuaChua(Cfg, thuMucBan!, goiHopLe ? b!.PackagePath : null, G, CancellationToken.None));
                    Buoc(t, 2, sua.KhongSuaDuoc.Count == 0 ? "xong" : "loi", $"kiểm {sua.TepKiem:N0} tệp, hỏng {sua.Hong.Count}, đã sửa {sua.DaSua.Count}" + (sua.KhongSuaDuoc.Count == 0 ? "" : ", KHÔNG sửa được: " + string.Join(", ", sua.KhongSuaDuoc.Take(10))));
                }
                else Buoc(t, 2, "boqua", "không có thư mục bản");
                // B3 SQL
                Buoc(t, 3, "dang");
                var loiSql = await Sql.KiemAsync();
                Buoc(t, 3, loiSql == null ? "xong" : "loi", loiSql ?? $"kết nối + bảng đạt ({Sql.TenCsdl})");
                // B4-5 tiến trình
                if (laHienTai && dp != null)
                {
                    Buoc(t, 4, "dang");
                    var thay = new Dictionary<string, TienTrinhCon>();
                    foreach (var tp in GoiCapNhat.THANH_PHAN)
                    {
                        var cu = tp == "BE" ? dp.TT.BE : dp.TT.FE;
                        bool tot = cu != null && dp.ConSong(cu) && (await dp.HealthAsync(cu.Cong)).Ok;
                        bool coSua = sua != null && sua.DaSua.Any(x => x.StartsWith(tp + "/"));
                        if (tot && !coSua) { G($"  · {tp} khoẻ (pid {cu!.Pid}) — giữ nguyên"); continue; }
                        var thuMucTp = cu?.ThuMuc ?? (thuMucBan == null ? null : Path.Combine(thuMucBan, tp));
                        if (thuMucTp == null) throw new InvalidOperationException("Không biết thư mục " + tp + " để chạy lại.");
                        G($"  · {tp} {(tot ? "có tệp vừa sửa" : "không khoẻ")} → chạy lại từ {thuMucTp}");
                        thay[tp] = await dp.ChayAsync(tp, thuMucTp, G, CancellationToken.None, (tp == "BE" ? dp.TT.FE : dp.TT.BE)?.Cong);
                    }
                    Buoc(t, 4, thay.Count == 0 ? "boqua" : "xong", thay.Count == 0 ? "BE + FE đều khoẻ" : null);
                    if (thay.Count > 0)
                    {
                        Buoc(t, 5, "dang");
                        var beCu = dp.TT.BE; var feCu = dp.TT.FE;
                        dp.ChuyenLuong(thay.GetValueOrDefault("BE") ?? beCu, thay.GetValueOrDefault("FE") ?? feCu);
                        await Task.WhenAll(thay.ContainsKey("BE") ? dp.TatEmAsync(beCu, G, dp.ConSong(beCu)) : Task.CompletedTask, thay.ContainsKey("FE") ? dp.TatEmAsync(feCu, G, dp.ConSong(feCu)) : Task.CompletedTask);
                        Buoc(t, 5, "xong");
                    }
                    else Buoc(t, 5, "boqua");
                }
                else { Buoc(t, 4, "boqua", dp == null ? "chế độ trực tiếp IIS" : "không phải bản đang chạy"); Buoc(t, 5, "boqua"); }
                // B6
                Buoc(t, 6, "dang");
                if (b != null && !b.IsCurrent && b.Status == TrangThaiBan.Failed && goiHopLe)
                {
                    await Sql.DatTrangThaiAsync(b.Id, TrangThaiBan.Uploaded, xoaLoi: true);
                    G("  · gói hợp lệ → đưa về «Uploaded» để cài lại");
                }
                if (dp != null) GoiCapNhat.DonBanCu(Cfg, new[] { dp.TT.BE?.ThuMuc is string a ? Path.GetDirectoryName(a)! : "", dp.TT.FE?.ThuMuc is string c ? Path.GetDirectoryName(c)! : "" }, G);
                Buoc(t, 6, "xong");
                var coLoi = t.Buoc.Any(x => x.TrangThai == "loi");
                Ket(t, !coLoi, coLoi ? "Sửa chữa xong nhưng còn mục lỗi — xem nhật ký." : "Sửa chữa xong, hệ thống khoẻ.");
            }
            catch (Exception ex) { Ket(t, false, ex.Message); }
            finally { try { GoiCapNhat.XoaAnToan(tam); } catch { } }
        }

        // ───────────────────────── khởi động cổng + tự phục hồi ─────────────────────────
        /// <summary>Cổng khởi động: nhận lại tiến trình con còn sống; thiếu thì chạy từ bản đang dùng (tệp trạng thái → SQL IsCurrent → khởi tạo bản gốc từ NenBE/NenFE).</summary>
        public async Task KhoiDongCongAsync(string thuMucCong)
        {
            var dp = DieuPhoi!;
            await _mot.WaitAsync();
            var t = MoThaoTac("khoi-dong", dp.TT.ReleaseId, dp.TT.PhienBanBan, null, "he-thong", coBuoc: false);
            void G(string s) => Ghi(t, s);
            try
            {
                dp.ChuyenLuong(dp.TT.BE, dp.TT.FE);   // nạp ngay cấu hình YARP từ trạng thái cũ (tiến trình con có thể vẫn sống)
                var thieu = await dp.NhanLaiAsync(G);
                if (thieu.Count == 0) { Ket(t, true, "Nhận lại BE + FE đang chạy."); return; }
                string? thuMucBan = null;
                var tt = thieu.Select(tp => tp == "BE" ? dp.TT.BE : dp.TT.FE).FirstOrDefault(x => x != null);
                if (tt != null && Directory.Exists(tt.ThuMuc)) thuMucBan = Path.GetDirectoryName(tt.ThuMuc);
                if (thuMucBan == null && dp.TT.BE == null && dp.TT.FE == null)
                {
                    try { var ht = await Sql.HienTaiAsync(); if (ht?.ReleaseFolder != null && Directory.Exists(ht.ReleaseFolder)) { thuMucBan = ht.ReleaseFolder; dp.TT.ReleaseId = ht.Id; dp.TT.PhienBanBan = ht.Version; dp.TT.PhamViGanNhat = ht.UpdateScope; } }
                    catch (Exception ex) { Ghi(t, "Không đọc được SQL: " + ex.Message, "WARN"); }
                }
                if (thuMucBan == null) thuMucBan = await KhoiTaoBanGocAsync(t, thuMucCong);
                var moi = new Dictionary<string, TienTrinhCon>();
                foreach (var tp in thieu)
                {
                    var cu = tp == "BE" ? dp.TT.BE : dp.TT.FE;
                    dp.Giet(cu, G);
                    var thuMucTp = cu != null && Directory.Exists(cu.ThuMuc) ? cu.ThuMuc : Path.Combine(thuMucBan, tp);
                    moi[tp] = await dp.ChayAsync(tp, thuMucTp, G, CancellationToken.None, moi.Values.FirstOrDefault()?.Cong ?? (tp == "BE" ? dp.TT.FE : dp.TT.BE)?.Cong);
                }
                dp.ChuyenLuong(moi.GetValueOrDefault("BE") ?? dp.TT.BE, moi.GetValueOrDefault("FE") ?? dp.TT.FE);
                Ket(t, true, "Cổng sẵn sàng: " + string.Join(", ", moi.Keys) + " đã chạy.");
            }
            catch (Exception ex) { _log.LogError(ex, "Khởi động cổng lỗi"); Ket(t, false, ex.Message); }
            finally { _mot.Release(); }
        }

        private async Task<string> KhoiTaoBanGocAsync(ThaoTacCapNhat t, string thuMucCong)
        {
            void G(string s) => Ghi(t, s);
            var nenBE = Cfg.NenBE ?? thuMucCong;
            var nenFE = Cfg.NenFE ?? throw new InvalidOperationException("Lần đầu chạy cổng cần «CapNhat:NenFE» = thư mục FE đang deploy (vd C:\\inetpub\\smartbee-fe).");
            var pb = "goc-" + DateTime.Now.ToString("yyyyMMdd-HHmm");
            G($"Khởi tạo bản gốc {pb}: BE từ {nenBE}, FE từ {nenFE}");
            var kq = await Task.Run(() => GoiCapNhat.DungBan(Cfg, pb, new Dictionary<string, string> { ["BE"] = nenBE, ["FE"] = nenFE }, null, null, G, CancellationToken.None));
            DieuPhoi!.TT.PhienBanBan = pb; DieuPhoi.TT.PhamViGanNhat = PhamVi.FullStack; DieuPhoi.TT.CapNhatLuc = DateTime.Now;
            try
            {
                if (await Sql.KiemAsync() == null)
                {
                    var id = await Sql.ThemAsync(new BanPhatHanh { Version = pb, UpdateScope = PhamVi.FullStack, HasBackend = true, HasFrontend = true, Status = TrangThaiBan.Active, ReleaseFolder = kq.ThuMuc, ReleaseNotes = $"Bản gốc khởi tạo từ {nenBE} + {nenFE}", CreatedBy = "he-thong" }, null);
                    await Sql.DatHienTaiAsync(id, "he-thong", null);
                    DieuPhoi.TT.ReleaseId = id;
                }
            }
            catch (Exception ex) { Ghi(t, "Chưa ghi được SQL bản gốc: " + ex.Message, "WARN"); }
            return kq.ThuMuc;
        }

        /// <summary>Giám sát mỗi 15 giây: tiến trình con chết / /health lỗi 3 lần liền → tự chạy lại từ cùng thư mục và chuyển luồng (không chờ người quản trị).</summary>
        public async Task GiamSatAsync(CancellationToken huy)
        {
            var dp = DieuPhoi!;
            while (!huy.IsCancellationRequested)
            {
                try { await Task.Delay(TimeSpan.FromSeconds(15), huy); } catch { break; }
                if (DangBan) continue;
                foreach (var tp in GoiCapNhat.THANH_PHAN)
                {
                    var cu = tp == "BE" ? dp.TT.BE : dp.TT.FE;
                    if (cu == null) continue;
                    bool song = dp.ConSong(cu);
                    bool tot = song && (await dp.HealthAsync(cu.Cong, huy)).Ok;
                    if (tot) { cu.LoiLienTiep = 0; continue; }
                    cu.LoiLienTiep++;
                    if (song && cu.LoiLienTiep < 3) continue;
                    if (!await _mot.WaitAsync(0)) continue;
                    var t = MoThaoTac("tu-phuc-hoi", dp.TT.ReleaseId, dp.TT.PhienBanBan, null, "he-thong", coBuoc: false);
                    try
                    {
                        Ghi(t, $"{tp} (pid {cu.Pid}, cổng {cu.Cong}) {(song ? "không đạt /health 3 lần" : "đã dừng bất thường")} → tự chạy lại", "WARN");
                        var moi = await dp.ChayAsync(tp, cu.ThuMuc, s => Ghi(t, s), huy, (tp == "BE" ? dp.TT.FE : dp.TT.BE)?.Cong);
                        dp.ChuyenLuong(tp == "BE" ? moi : dp.TT.BE, tp == "FE" ? moi : dp.TT.FE);
                        if (song) dp.Giet(cu, s => Ghi(t, s));
                        Ket(t, true, $"Tự phục hồi {tp}: pid {moi.Pid}, cổng {moi.Cong}.");
                    }
                    catch (Exception ex) { Ket(t, false, "Tự phục hồi lỗi: " + ex.Message); }
                    finally { _mot.Release(); }
                }
            }
        }

        public async Task<string> NhatKyTepAsync(int id)
        {
            var ds = await Sql.NhatKyAsync(id);
            return string.Join(Environment.NewLine, ds.Select(d => $"{d.CreatedAt:dd/MM/yyyy HH:mm:ss} [{d.Level}]{(d.Step.HasValue ? " B" + d.Step : "")} {d.Action}{(d.Actor == null ? "" : " · " + d.Actor)}{(d.ClientIp == null ? "" : " · " + d.ClientIp)}: {d.Message}"));
        }
    }
}
