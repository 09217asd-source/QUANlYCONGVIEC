using System.Diagnostics;
using System.IO.Compression;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;

namespace BE.Helper.CapNhat
{
    /// <summary>
    /// 11/12/2026 — thao tác tệp của bộ cập nhật: giải nén an toàn, kiểm SHA-256, dựng thư mục bản (chép nền + đè phần thay đổi),
    /// thư mục dùng chung (junction), tệp cấu hình được bảo vệ, kiểm toàn vẹn / sửa chữa, giữ N bản gần nhất.
    /// Bố cục gói: manifest.json · backend/** · frontend/** · sql/*.sql. Bố cục bản: Releases/&lt;Version&gt;/{BE,FE}/ + manifest.json + .sbfiles.json.
    /// </summary>
    public static class GoiCapNhat
    {
        public const string TEP_PHIEN_BAN = "phienban.json";   // trong thư mục từng thành phần (BE/FE) — /version đọc
        public const string TEP_DANH_SACH = ".sbfiles.json";   // gốc thư mục bản — SHA-256 từng tệp lúc dựng (kiểm toàn vẹn / Repair)
        public static readonly string[] THANH_PHAN = { "BE", "FE" };
        private static readonly JsonSerializerOptions _json = new() { WriteIndented = true };

        // ───────────────────────── tiện ích tệp ─────────────────────────
        public static string Sha256Tep(string tep)
        {
            using var s = new FileStream(tep, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete, 1 << 16);
            return Convert.ToHexString(SHA256.HashData(s)).ToLowerInvariant();
        }
        public static string Sha256Chu(string s) => Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(s))).ToLowerInvariant();

        public static bool LaLienKet(string duong)
        {
            try { return (File.GetAttributes(duong) & FileAttributes.ReparsePoint) != 0; } catch { return false; }
        }

        /// <summary>Tên thư mục an toàn từ số phiên bản</summary>
        public static string TenThuMuc(string phienBan)
        {
            var bad = Path.GetInvalidFileNameChars();
            var s = new string((phienBan ?? "").Trim().Select(c => bad.Contains(c) || c == ' ' ? '_' : c).ToArray()).Trim('.');
            return string.IsNullOrEmpty(s) ? "ban-" + DateTime.Now.ToString("yyyyMMddHHmmss") : s;
        }

        /// <summary>Xoá thư mục KHÔNG đi theo liên kết: gặp junction/symlink chỉ gỡ liên kết, không đụng dữ liệu đích (thư mục tải lên dùng chung).</summary>
        public static void XoaAnToan(string duong)
        {
            if (!Directory.Exists(duong) && !File.Exists(duong)) return;
            if (LaLienKet(duong)) { GoLienKet(duong); return; }
            foreach (var tep in Directory.EnumerateFiles(duong))
            {
                try { File.SetAttributes(tep, FileAttributes.Normal); } catch { }
                File.Delete(tep);
            }
            foreach (var con in Directory.EnumerateDirectories(duong)) XoaAnToan(con);
            Directory.Delete(duong, false);
        }

        private static void GoLienKet(string duong)
        {
            try { Directory.Delete(duong, false); }
            catch { File.Delete(duong); }
        }

        /// <summary>Tạo liên kết thư mục: Windows = junction (không cần quyền tạo symlink), nơi khác = symlink.</summary>
        public static void TaoLienKet(string lienKet, string dich)
        {
            Directory.CreateDirectory(Path.GetDirectoryName(lienKet)!);
            if (Directory.Exists(lienKet) || File.Exists(lienKet))
            {
                if (LaLienKet(lienKet)) GoLienKet(lienKet);
                else if (!Directory.EnumerateFileSystemEntries(lienKet).Any()) Directory.Delete(lienKet);
                else throw new IOException($"Không tạo được liên kết dùng chung: «{lienKet}» là thư mục thật có dữ liệu.");
            }
            if (OperatingSystem.IsWindows())
            {
                var psi = new ProcessStartInfo("cmd.exe") { UseShellExecute = false, CreateNoWindow = true, RedirectStandardOutput = true, RedirectStandardError = true };
                psi.ArgumentList.Add("/c"); psi.ArgumentList.Add("mklink"); psi.ArgumentList.Add("/J"); psi.ArgumentList.Add(lienKet); psi.ArgumentList.Add(dich);
                using var p = Process.Start(psi)!;
                var loi = p.StandardError.ReadToEnd(); p.StandardOutput.ReadToEnd();
                p.WaitForExit(30000);
                if (p.ExitCode != 0 || !Directory.Exists(lienKet)) throw new IOException($"mklink /J thất bại ({p.ExitCode}): {loi}".Trim());
            }
            else Directory.CreateSymbolicLink(lienKet, dich);
        }

        /// <summary>Chép đệ quy (bỏ qua liên kết + đường dẫn bị loại). boQua(đường tuyệt đối nguồn, đường tương đối '/', là thư mục) = true → không chép.</summary>
        public static int ChepThuMuc(string nguon, string dich, Func<string, string, bool, bool>? boQua = null, string tuongDoi = "")
        {
            int dem = 0;
            Directory.CreateDirectory(dich);
            foreach (var tep in Directory.EnumerateFiles(nguon))
            {
                var ten = Path.GetFileName(tep);
                var rel = tuongDoi.Length == 0 ? ten : tuongDoi + "/" + ten;
                if (LaLienKet(tep) || (boQua?.Invoke(tep, rel, false) ?? false)) continue;
                File.Copy(tep, Path.Combine(dich, ten), true);
                dem++;
            }
            foreach (var con in Directory.EnumerateDirectories(nguon))
            {
                var ten = Path.GetFileName(con);
                var rel = tuongDoi.Length == 0 ? ten : tuongDoi + "/" + ten;
                if (LaLienKet(con) || (boQua?.Invoke(con, rel, true) ?? false)) continue;
                dem += ChepThuMuc(con, Path.Combine(dich, ten), boQua, rel);
            }
            return dem;
        }

        /// <summary>Liệt kê tệp thật (không đi theo liên kết) — đường tương đối dùng '/'</summary>
        public static IEnumerable<(string Rel, string Full)> LietKeTep(string goc, string tuongDoi = "")
        {
            if (!Directory.Exists(goc)) yield break;
            foreach (var tep in Directory.EnumerateFiles(goc))
                if (!LaLienKet(tep)) yield return (tuongDoi.Length == 0 ? Path.GetFileName(tep) : tuongDoi + "/" + Path.GetFileName(tep), tep);
            foreach (var con in Directory.EnumerateDirectories(goc))
            {
                if (LaLienKet(con)) continue;
                foreach (var x in LietKeTep(con, tuongDoi.Length == 0 ? Path.GetFileName(con) : tuongDoi + "/" + Path.GetFileName(con))) yield return x;
            }
        }

        private static bool KhopMau(string ten, string mau)
        {
            if (!mau.Contains('*')) return ten.Equals(mau, StringComparison.OrdinalIgnoreCase);
            var re = "^" + System.Text.RegularExpressions.Regex.Escape(mau).Replace("\\*", ".*") + "$";
            return System.Text.RegularExpressions.Regex.IsMatch(ten, re, System.Text.RegularExpressions.RegexOptions.IgnoreCase);
        }
        public static bool LaTepBaoVe(CapNhatCauHinh cfg, string relTrongThanhPhan) =>
            !relTrongThanhPhan.Contains('/') && cfg.TepBaoVe.Any(m => KhopMau(relTrongThanhPhan, m));

        /// <summary>Đường dùng chung của một thành phần (vd "wwwroot/Files" của BE)</summary>
        public static IEnumerable<string> DungChungCua(CapNhatCauHinh cfg, string thanhPhan) =>
            cfg.ThuMucDungChung.Where(p => p.StartsWith(thanhPhan + "/", StringComparison.OrdinalIgnoreCase)).Select(p => p.Substring(thanhPhan.Length + 1));

        public static bool TrongDungChung(CapNhatCauHinh cfg, string thanhPhan, string rel) =>
            DungChungCua(cfg, thanhPhan).Any(d => rel.Equals(d, StringComparison.OrdinalIgnoreCase) || rel.StartsWith(d + "/", StringComparison.OrdinalIgnoreCase));

        // ───────────────────────── gói ─────────────────────────
        /// <summary>Giải nén chống «zip slip» (mục có ../ hoặc đường tuyệt đối bị từ chối); dấu \ trong tên mục đổi thành /</summary>
        public static int GiaiNen(string zip, string dich, CancellationToken huy)
        {
            Directory.CreateDirectory(dich);
            var gocDich = Path.GetFullPath(dich).TrimEnd(Path.DirectorySeparatorChar) + Path.DirectorySeparatorChar;
            int dem = 0;
            using var a = ZipFile.OpenRead(zip);
            foreach (var e in a.Entries)
            {
                huy.ThrowIfCancellationRequested();
                var ten = e.FullName.Replace('\\', '/');
                if (ten.Length == 0) continue;
                var full = Path.GetFullPath(Path.Combine(dich, ten.Replace('/', Path.DirectorySeparatorChar)));
                if (!full.StartsWith(gocDich, StringComparison.OrdinalIgnoreCase)) throw new InvalidDataException("Gói chứa đường dẫn không hợp lệ: " + e.FullName);
                if (ten.EndsWith('/')) { Directory.CreateDirectory(full); continue; }
                Directory.CreateDirectory(Path.GetDirectoryName(full)!);
                e.ExtractToFile(full, true);
                dem++;
            }
            return dem;
        }

        /// <summary>Đọc manifest.json ngay trong .zip (không giải nén cả gói) — dùng khi tải lên</summary>
        public static GoiManifest DocManifestTrongZip(string zip)
        {
            using var a = ZipFile.OpenRead(zip);
            var e = a.Entries.FirstOrDefault(x => x.FullName.Replace('\\', '/').Equals("manifest.json", StringComparison.OrdinalIgnoreCase))
                    ?? throw new InvalidDataException("Gói không có manifest.json ở gốc.");
            using var s = e.Open();
            return JsonSerializer.Deserialize<GoiManifest>(s) ?? throw new InvalidDataException("manifest.json rỗng.");
        }

        public static GoiManifest DocManifest(string thuMuc)
        {
            var tep = Path.Combine(thuMuc, "manifest.json");
            if (!File.Exists(tep)) throw new InvalidDataException("Gói không có manifest.json ở gốc.");
            return JsonSerializer.Deserialize<GoiManifest>(File.ReadAllText(tep)) ?? throw new InvalidDataException("manifest.json rỗng.");
        }

        /// <summary>SHA-256 tổng hợp: mỗi tệp (trừ manifest.json ở gốc) một dòng "&lt;sha256&gt; &lt;đường/tương/đối&gt;\n", sắp xếp Ordinal theo đường; băm UTF-8 cả chuỗi. Khớp build-release.ps1.</summary>
        public static (string TongHop, Dictionary<string, string> TungTep) TinhSha(string thuMuc)
        {
            var tung = new SortedDictionary<string, string>(StringComparer.Ordinal);
            foreach (var (rel, full) in LietKeTep(thuMuc))
                if (!rel.Equals("manifest.json", StringComparison.OrdinalIgnoreCase)) tung[rel] = Sha256Tep(full);
            var sb = new StringBuilder();
            foreach (var kv in tung) sb.Append(kv.Value).Append(' ').Append(kv.Key).Append('\n');
            return (Sha256Chu(sb.ToString()), new Dictionary<string, string>(tung, StringComparer.Ordinal));
        }

        /// <summary>Kiểm gói đã giải nén: SHA-256 khớp manifest, phạm vi khớp nội dung. Trả danh sách lỗi (rỗng = hợp lệ).</summary>
        public static List<string> KiemGoi(string thuMuc, GoiManifest m, out Dictionary<string, string> tungTep)
        {
            var loi = new List<string>();
            var (tong, tung) = TinhSha(thuMuc);
            tungTep = tung;
            if (string.IsNullOrWhiteSpace(m.Version)) loi.Add("manifest thiếu version.");
            var pv = m.PhamViChuan();
            if (pv == "") loi.Add("manifest có scope không hợp lệ: «" + m.Scope + "».");
            if (string.IsNullOrWhiteSpace(m.Sha256)) loi.Add("manifest thiếu sha256.");
            else if (!m.Sha256.Trim().Equals(tong, StringComparison.OrdinalIgnoreCase)) loi.Add($"SHA-256 KHÔNG KHỚP — gói bị hỏng hoặc bị sửa (manifest {m.Sha256.Trim().ToLowerInvariant()}, thực tế {tong}).");
            bool coBE = File.Exists(Path.Combine(thuMuc, "backend", "BE.dll")), coFE = File.Exists(Path.Combine(thuMuc, "frontend", "FE.dll"));
            if (pv != "")
            {
                if (PhamVi.CoBE(pv) != m.HasBackend || PhamVi.CoFE(pv) != m.HasFrontend) loi.Add($"manifest mâu thuẫn: scope {pv} nhưng hasBackend={m.HasBackend}, hasFrontend={m.HasFrontend}.");
                // gói thô (chỉ phần thay đổi, chủ dự án 11/12): không bắt buộc có BE.dll / FE.dll — tệp thiếu lấy từ bản đang chạy
                if (m.LoaiGoi == null && PhamVi.CoBE(pv) && !coBE) loi.Add("Phạm vi có BE nhưng gói thiếu backend/BE.dll.");
                if (m.LoaiGoi == null && PhamVi.CoFE(pv) && !coFE) loi.Add("Phạm vi có FE nhưng gói thiếu frontend/FE.dll.");
                if (m.LoaiGoi != null && !Directory.Exists(Path.Combine(thuMuc, PhamVi.CoBE(pv) ? "backend" : "frontend"))) loi.Add("Gói không có tệp nào.");
                if (!PhamVi.CoBE(pv) && Directory.Exists(Path.Combine(thuMuc, "backend")) && Directory.EnumerateFileSystemEntries(Path.Combine(thuMuc, "backend")).Any()) loi.Add("Gói chỉ FE nhưng có thư mục backend/.");
                if (!PhamVi.CoFE(pv) && Directory.Exists(Path.Combine(thuMuc, "frontend")) && Directory.EnumerateFileSystemEntries(Path.Combine(thuMuc, "frontend")).Any()) loi.Add("Gói chỉ BE nhưng có thư mục frontend/.");
                if (!PhamVi.CoBE(pv) && Directory.Exists(Path.Combine(thuMuc, "sql")) && Directory.EnumerateFiles(Path.Combine(thuMuc, "sql")).Any()) loi.Add("Gói chỉ FE không được kèm script SQL.");
            }
            return loi;
        }

        // ───────────────────────── gói thô BE / FE / wwwroot ─────────────────────────
        public static readonly string[] LOAI_THO = { "BE", "FE", "wwwroot" };
        public static string? ChuanLoaiTho(string? loai) => LOAI_THO.FirstOrDefault(x => x.Equals((loai ?? "").Trim(), StringComparison.OrdinalIgnoreCase));

        /// <summary>Đoán loại gói thô theo nội dung: có BE.dll → BE; có FE.dll → FE; còn lại → wwwroot</summary>
        public static string DoanLoaiTho(string thuMucTho)
        {
            var goc = BoBocThuMuc(thuMucTho, null);
            if (File.Exists(Path.Combine(goc, "BE.dll"))) return "BE";
            if (File.Exists(Path.Combine(goc, "FE.dll"))) return "FE";
            return "wwwroot";
        }

        /// <summary>Gói nén cả thư mục (vd «publish/…», «wwwroot/…») → đi vào thư mục đó. Chỉ bóc khi gốc chỉ có ĐÚNG một thư mục và
        /// thư mục đó là gốc thật (chứa BE.dll/FE.dll, hoặc tên wwwroot với gói wwwroot) — không bóc nhầm «js/» của gói wwwroot.</summary>
        private static string BoBocThuMuc(string goc, string? loai)
        {
            for (int i = 0; i < 3; i++)
            {
                if (Directory.EnumerateFiles(goc).Any()) break;
                var con = Directory.GetDirectories(goc);
                if (con.Length != 1) break;
                var ten = Path.GetFileName(con[0]);
                bool laGoc = File.Exists(Path.Combine(con[0], "BE.dll")) || File.Exists(Path.Combine(con[0], "FE.dll"))
                             || ten.Equals("wwwroot", StringComparison.OrdinalIgnoreCase) && loai is null or "wwwroot"
                             || loai != "wwwroot" && Directory.GetDirectories(con[0]).Length + Directory.GetFiles(con[0]).Length > 0 && (File.Exists(Path.Combine(con[0], "web.config")) || Directory.Exists(Path.Combine(con[0], "wwwroot")));
                if (!laGoc) break;
                goc = con[0];
            }
            return goc;
        }

        /// <summary>
        /// Chuẩn hoá gói thô về bố cục gói chuẩn rồi sinh manifest (SHA-256 tổng hợp tính tại máy chủ):
        ///   BE      → backend/**               (nội dung thư mục deploy BE)
        ///   FE      → frontend/** trừ wwwroot/ (nội dung thư mục deploy FE — mục wwwroot trong gói bị bỏ qua, dùng gói wwwroot riêng)
        ///   wwwroot → frontend/wwwroot/**      (nội dung thư mục wwwroot của FE)
        /// Khi cài: tệp có trong gói chép đè, tệp không có giữ nguyên từ bản đang chạy (cấu hình bảo vệ luôn giữ).
        /// </summary>
        public static GoiManifest ChuanHoaGoiTho(string thuMucTho, string loai, string phienBan, string dich, Action<string>? ghi = null)
        {
            loai = ChuanLoaiTho(loai) ?? throw new InvalidDataException("Loại gói phải là BE, FE hoặc wwwroot.");
            var goc = BoBocThuMuc(thuMucTho, loai);
            if (Directory.Exists(dich)) XoaAnToan(dich);
            var vao = loai switch { "BE" => Path.Combine(dich, "backend"), "FE" => Path.Combine(dich, "frontend"), _ => Path.Combine(dich, "frontend", "wwwroot") };
            int boQua = 0;
            var so = ChepThuMuc(goc, vao, (full, rel, laThuMuc) =>
            {
                if (loai == "FE" && laThuMuc && rel.Equals("wwwroot", StringComparison.OrdinalIgnoreCase)) { boQua++; return true; }
                if (rel.Equals("manifest.json", StringComparison.OrdinalIgnoreCase)) return true;
                return false;
            });
            if (so == 0) throw new InvalidDataException("Gói không có tệp nào.");
            if (boQua > 0) ghi?.Invoke("  · gói FE có thư mục wwwroot → bỏ qua (dùng gói wwwroot riêng)");
            if (loai == "wwwroot" && (File.Exists(Path.Combine(vao, "FE.dll")) || File.Exists(Path.Combine(vao, "BE.dll"))))
                throw new InvalidDataException("Gói chọn loại wwwroot nhưng chứa FE.dll/BE.dll — chọn đúng loại BE hoặc FE.");
            if (loai == "BE" && File.Exists(Path.Combine(vao, "FE.dll"))) throw new InvalidDataException("Gói chọn loại BE nhưng chứa FE.dll.");
            if (loai == "FE" && File.Exists(Path.Combine(vao, "BE.dll"))) throw new InvalidDataException("Gói chọn loại FE nhưng chứa BE.dll.");
            var (tong, tung) = TinhSha(dich);
            var m = new GoiManifest
            {
                Version = phienBan, Scope = loai == "BE" ? PhamVi.BackendOnly : PhamVi.FrontendOnly, HasBackend = loai == "BE", HasFrontend = loai != "BE",
                Sha256 = tong, Files = tung, LoaiGoi = loai, BuiltAt = DateTime.Now.ToString("s"), Notes = "Gói " + loai + " (chép đè tệp có trong gói)",
            };
            File.WriteAllText(Path.Combine(dich, "manifest.json"), JsonSerializer.Serialize(m, _json));
            ghi?.Invoke($"  · gói {loai}: {so:N0} tệp → {(loai == "BE" ? "backend/" : loai == "FE" ? "frontend/" : "frontend/wwwroot/")}");
            return m;
        }

        // ───────────────────────── dựng thư mục bản ─────────────────────────
        public sealed class KetQuaDung
        {
            public string ThuMuc { get; set; } = "";
            public int TepNen { get; set; }
            public int TepGoi { get; set; }
            public int TepBaoVeGiuNguyen { get; set; }
            public List<string> LienKet { get; set; } = new();
        }

        /// <summary>
        /// Dựng Releases/&lt;Version&gt;/: với mỗi thành phần BE/FE — chép NỀN (thư mục thành phần của bản đang chạy, hoặc thư mục gốc lúc khởi tạo)
        /// bỏ qua thư mục dùng chung + thư mục quản lý (App_Data/Releases…), rồi ĐÈ phần thay đổi từ gói (nếu gói có thành phần đó) — trừ tệp cấu hình bảo vệ.
        /// Thư mục dùng chung → junction tới App_Data/SharedUploads/… ; ghi phienban.json + .sbfiles.json.
        /// </summary>
        public static KetQuaDung DungBan(CapNhatCauHinh cfg, string phienBan, IReadOnlyDictionary<string, string> nen, string? goiGiaiNen, GoiManifest? m, Action<string> ghi, CancellationToken huy)
        {
            var thuMuc = Path.Combine(cfg.ThuMucBan, TenThuMuc(phienBan));
            if (Directory.Exists(thuMuc)) { ghi("Thư mục bản đã có (lần cài trước lỗi) → xoá để dựng lại: " + thuMuc); XoaAnToan(thuMuc); }
            var kq = new KetQuaDung { ThuMuc = thuMuc };
            Directory.CreateDirectory(thuMuc);
            var gocQuanLy = cfg.ThuMucGoc.TrimEnd(Path.DirectorySeparatorChar);
            foreach (var tp in THANH_PHAN)
            {
                huy.ThrowIfCancellationRequested();
                if (!nen.TryGetValue(tp, out var nguonNen) || !Directory.Exists(nguonNen)) throw new DirectoryNotFoundException($"Không có bản nền {tp} để chép: «{nguonNen}».");
                var dichTp = Path.Combine(thuMuc, tp);
                bool BoQuaNen(string full, string rel, bool laThuMuc)
                {
                    var f = Path.GetFullPath(full).TrimEnd(Path.DirectorySeparatorChar);
                    if (f.Equals(gocQuanLy, StringComparison.OrdinalIgnoreCase) || f.StartsWith(gocQuanLy + Path.DirectorySeparatorChar, StringComparison.OrdinalIgnoreCase)) return true;
                    if (TrongDungChung(cfg, tp, rel)) return true;
                    if (laThuMuc && rel.Equals("obj", StringComparison.OrdinalIgnoreCase)) return true;
                    if (laThuMuc && rel.Equals("logs", StringComparison.OrdinalIgnoreCase)) return true;   // 12/12/2026: nhật ký stdout của site — không chép vào bản
                    return false;
                }
                var soNen = ChepThuMuc(nguonNen, dichTp, BoQuaNen);
                kq.TepNen += soNen;
                ghi($"  · {tp}: chép nền {soNen:N0} tệp từ {nguonNen}");

                var coTrongGoi = m != null && goiGiaiNen != null && (tp == "BE" ? m.HasBackend : m.HasFrontend);
                if (coTrongGoi)
                {
                    var nguonGoi = Path.Combine(goiGiaiNen!, tp == "BE" ? "backend" : "frontend");
                    int baoVe = 0;
                    var soGoi = ChepThuMuc(nguonGoi, dichTp, (full, rel, laThuMuc) =>
                    {
                        if (!laThuMuc && LaTepBaoVe(cfg, rel) && File.Exists(Path.Combine(dichTp, rel))) { baoVe++; return true; }   // giữ cấu hình máy chủ (chuỗi kết nối sb1:, appsettings.Production.json…)
                        return TrongDungChung(cfg, tp, rel);
                    });
                    kq.TepGoi += soGoi; kq.TepBaoVeGiuNguyen += baoVe;
                    ghi($"  · {tp}: đè {soGoi:N0} tệp từ gói (giữ nguyên {baoVe} tệp cấu hình bảo vệ)");
                    File.WriteAllText(Path.Combine(dichTp, TEP_PHIEN_BAN), JsonSerializer.Serialize(new { thanhPhan = tp, phienBan, banPhatHanh = phienBan, taoLuc = DateTime.Now, sha256Goi = m!.Sha256 }, _json));
                }
                else if (m == null)   // khởi tạo bản gốc
                    File.WriteAllText(Path.Combine(dichTp, TEP_PHIEN_BAN), JsonSerializer.Serialize(new { thanhPhan = tp, phienBan, banPhatHanh = phienBan, taoLuc = DateTime.Now, sha256Goi = (string?)null }, _json));
                else
                {
                    // thành phần không đổi: giữ phienban.json của nền (phiên bản thành phần giữ nguyên) — chỉ ghi bản phát hành chứa nó
                    var tepPb = Path.Combine(dichTp, TEP_PHIEN_BAN);
                    string pbCu = DocPhienBanThanhPhan(dichTp) ?? ("goc-" + tp);
                    File.WriteAllText(tepPb, JsonSerializer.Serialize(new { thanhPhan = tp, phienBan = pbCu, banPhatHanh = phienBan, taoLuc = DateTime.Now, sha256Goi = (string?)null }, _json));
                    ghi($"  · {tp}: giữ nguyên (phạm vi gói không gồm {tp}), phiên bản thành phần {pbCu}");
                }
                kq.LienKet.AddRange(TaoLienKetDungChung(cfg, tp, dichTp, nguonNen, ghi));
            }
            if (goiGiaiNen != null && File.Exists(Path.Combine(goiGiaiNen, "manifest.json"))) File.Copy(Path.Combine(goiGiaiNen, "manifest.json"), Path.Combine(thuMuc, "manifest.json"), true);
            GhiDanhSachTep(thuMuc);
            return kq;
        }

        /// <summary>Đảm bảo App_Data/SharedUploads/&lt;tp&gt;/&lt;đường&gt; tồn tại rồi tạo junction trong thư mục bản. Lần đầu (nền là thư mục thật có dữ liệu):
        /// thư mục dùng chung = junction tới chính thư mục đó (KHÔNG di chuyển dữ liệu người dùng).</summary>
        public static List<string> TaoLienKetDungChung(CapNhatCauHinh cfg, string tp, string thuMucTp, string? nen, Action<string> ghi)
        {
            var ds = new List<string>();
            foreach (var rel in DungChungCua(cfg, tp))
            {
                var chung = Path.Combine(cfg.ThuMucDungChungGoc, tp, rel.Replace('/', Path.DirectorySeparatorChar));
                if (!Directory.Exists(chung))
                {
                    var trongNen = nen == null ? null : Path.Combine(nen, rel.Replace('/', Path.DirectorySeparatorChar));
                    if (trongNen != null && Directory.Exists(trongNen) && !LaLienKet(trongNen))
                    {
                        TaoLienKet(chung, Path.GetFullPath(trongNen));
                        ghi($"  · dùng chung {tp}/{rel} → giữ nguyên dữ liệu tại {trongNen} (liên kết, không di chuyển)");
                    }
                    else Directory.CreateDirectory(chung);
                }
                var trongBan = Path.Combine(thuMucTp, rel.Replace('/', Path.DirectorySeparatorChar));
                TaoLienKet(trongBan, chung);
                ds.Add(tp + "/" + rel);
            }
            return ds;
        }

        public static string? DocPhienBanThanhPhan(string thuMucTp)
        {
            try
            {
                var tep = Path.Combine(thuMucTp, TEP_PHIEN_BAN);
                if (!File.Exists(tep)) return null;
                using var d = JsonDocument.Parse(File.ReadAllText(tep));
                return d.RootElement.TryGetProperty("phienBan", out var p) ? p.GetString() : null;
            }
            catch { return null; }
        }

        public static void GhiDanhSachTep(string thuMucBan)
        {
            var ds = new SortedDictionary<string, string>(StringComparer.Ordinal);
            foreach (var tp in THANH_PHAN)
                foreach (var (rel, full) in LietKeTep(Path.Combine(thuMucBan, tp)))
                    ds[tp + "/" + rel] = Sha256Tep(full);
            File.WriteAllText(Path.Combine(thuMucBan, TEP_DANH_SACH), JsonSerializer.Serialize(ds));
        }

        // ───────────────────────── kiểm toàn vẹn / sửa chữa ─────────────────────────
        public sealed class KetQuaSua
        {
            public int TepKiem { get; set; }
            public List<string> Hong { get; set; } = new();
            public List<string> DaSua { get; set; } = new();
            public List<string> KhongSuaDuoc { get; set; } = new();
        }

        /// <summary>Repair thư mục bản: so SHA-256 từng tệp với .sbfiles.json; tệp thiếu/hỏng → lấy lại từ gói .zip (nếu tệp thuộc gói)
        /// hoặc từ bản khác có cùng tệp cùng SHA-256; tạo lại liên kết dùng chung.</summary>
        public static KetQuaSua SuaChua(CapNhatCauHinh cfg, string thuMucBan, string? goiZip, Action<string> ghi, CancellationToken huy)
        {
            var kq = new KetQuaSua();
            var tepDs = Path.Combine(thuMucBan, TEP_DANH_SACH);
            if (!File.Exists(tepDs)) throw new FileNotFoundException("Thư mục bản không có " + TEP_DANH_SACH + " — không đối chiếu được.");
            var ds = JsonSerializer.Deserialize<Dictionary<string, string>>(File.ReadAllText(tepDs)) ?? new();
            foreach (var kv in ds)
            {
                huy.ThrowIfCancellationRequested();
                kq.TepKiem++;
                var full = Path.Combine(thuMucBan, kv.Key.Replace('/', Path.DirectorySeparatorChar));
                string? thucTe = null;
                try { if (File.Exists(full)) thucTe = Sha256Tep(full); } catch { }
                if (thucTe == kv.Value) continue;
                kq.Hong.Add(kv.Key);
            }
            ghi($"  · đã kiểm {kq.TepKiem:N0} tệp, hỏng/thiếu {kq.Hong.Count}");
            if (kq.Hong.Count > 0)
            {
                ZipArchive? zip = null;
                try
                {
                    if (goiZip != null && File.Exists(goiZip)) zip = ZipFile.OpenRead(goiZip);
                    var theoTen = zip?.Entries.ToDictionary(e => e.FullName.Replace('\\', '/'), e => e, StringComparer.Ordinal);
                    var banKhac = Directory.Exists(cfg.ThuMucBan) ? Directory.GetDirectories(cfg.ThuMucBan).Where(d => !Path.GetFullPath(d).Equals(Path.GetFullPath(thuMucBan), StringComparison.OrdinalIgnoreCase)).ToList() : new();
                    foreach (var rel in kq.Hong)
                    {
                        var full = Path.Combine(thuMucBan, rel.Replace('/', Path.DirectorySeparatorChar));
                        var can = ds[rel];
                        bool xong = false;
                        // 1) từ gói (BE/x → backend/x, FE/x → frontend/x)
                        var tenGoi = (rel.StartsWith("BE/") ? "backend/" : "frontend/") + rel.Substring(3);
                        if (theoTen != null && theoTen.TryGetValue(tenGoi, out var e))
                        {
                            var tam = full + ".sbsua";
                            Directory.CreateDirectory(Path.GetDirectoryName(full)!);
                            e.ExtractToFile(tam, true);
                            if (Sha256Tep(tam) == can) { File.Move(tam, full, true); xong = true; }
                            else File.Delete(tam);
                        }
                        // 2) từ bản khác cùng tệp cùng SHA-256
                        if (!xong)
                            foreach (var b in banKhac)
                            {
                                var ung = Path.Combine(b, rel.Replace('/', Path.DirectorySeparatorChar));
                                if (File.Exists(ung) && Sha256Tep(ung) == can) { Directory.CreateDirectory(Path.GetDirectoryName(full)!); File.Copy(ung, full, true); xong = true; break; }
                            }
                        if (xong) kq.DaSua.Add(rel); else kq.KhongSuaDuoc.Add(rel);
                    }
                }
                finally { zip?.Dispose(); }
            }
            foreach (var tp in THANH_PHAN)
                if (Directory.Exists(Path.Combine(thuMucBan, tp))) TaoLienKetDungChung(cfg, tp, Path.Combine(thuMucBan, tp), null, ghi);
            ghi($"  · đã sửa {kq.DaSua.Count}, không sửa được {kq.KhongSuaDuoc.Count}; liên kết dùng chung đã tạo lại");
            return kq;
        }

        // ───────────────────────── giữ N bản ─────────────────────────
        /// <summary>Giữ N thư mục bản mới nhất (+ mọi bản đang dùng); xoá bản cũ hơn (không đụng thư mục dùng chung). Gói .zip giữ gấp đôi số bản.</summary>
        public static List<string> DonBanCu(CapNhatCauHinh cfg, IEnumerable<string> dangDung, Action<string> ghi)
        {
            var xoa = new List<string>();
            var giu = new HashSet<string>(dangDung.Where(x => !string.IsNullOrEmpty(x)).Select(x => Path.GetFullPath(x).TrimEnd(Path.DirectorySeparatorChar)), StringComparer.OrdinalIgnoreCase);
            if (Directory.Exists(cfg.ThuMucBan))
            {
                var ds = Directory.GetDirectories(cfg.ThuMucBan).Select(d => new DirectoryInfo(d)).OrderByDescending(d => d.CreationTimeUtc).ToList();
                foreach (var d in ds.Skip(cfg.GiuSoBan))
                {
                    if (giu.Contains(d.FullName.TrimEnd(Path.DirectorySeparatorChar))) continue;
                    try { XoaAnToan(d.FullName); xoa.Add(d.Name); ghi("  · xoá bản cũ: " + d.Name); }
                    catch (Exception ex) { ghi("  · chưa xoá được " + d.Name + ": " + ex.Message); }
                }
            }
            if (Directory.Exists(cfg.ThuMucGoi))
                foreach (var f in new DirectoryInfo(cfg.ThuMucGoi).GetFiles("*.zip").OrderByDescending(f => f.CreationTimeUtc).Skip(cfg.GiuSoBan * 2))
                    try { f.Delete(); ghi("  · xoá gói cũ: " + f.Name); } catch { }
            if (Directory.Exists(cfg.ThuMucTam))
                foreach (var d in new DirectoryInfo(cfg.ThuMucTam).GetDirectories().Where(d => d.CreationTimeUtc < DateTime.UtcNow.AddHours(-6)))
                    try { XoaAnToan(d.FullName); } catch { }
            return xoa;
        }
    }
}
