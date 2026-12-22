using System.Text.Json;
using System.Text.Json.Serialization;

namespace BE.Helper.CapNhat
{
    /// <summary>
    /// 11/12/2026 — TỰ ĐỘNG CẬP NHẬT KHÔNG GIÁN ĐOẠN (hướng dẫn: DOCUMENTS/HeThong/HuongDan_CapNhat_KhongGianDoan_11-12.md).
    /// Cấu hình khối "CapNhat" trong appsettings.json của BE (mọi khoá đều có mặc định — không khai báo vẫn chạy):
    /// <code>
    /// "CapNhat": {
    ///   "CheDo": "CongDieuPhoi",            // bật cổng điều phối (hoặc tham số --cong-dieu-phoi / biến môi trường SB_CONG_DIEU_PHOI=1)
    ///   "ThuMucGoc": "App_Data",            // gốc các thư mục quản lý (tương đối → theo thư mục chạy)
    ///   "NenBE": "",                        // bản BE gốc (lần đầu) — trống = thư mục cổng đang chạy
    ///   "NenFE": "C:\\inetpub\\smartbee-fe", // bản FE gốc (lần đầu) — BẮT BUỘC ở chế độ cổng
    ///   "HostBE": [ "api.ten-mien.vn" ],    // tên miền phục vụ BE (mọi đường dẫn) — còn lại là FE
    ///   "DuongDanBE": [ "/api", "/notificationHub" ],   // đường dẫn chuyển sang BE ở tên miền khác
    ///   "CongBatDau": 5600, "GiuSoBan": 5, "ChoHealthGiay": 60, "XaLuongGiay": 15, "TatEmGiay": 30,
    ///   "TaiKhoanQuanTri": [ "admin" ], "DungLuongGoiToiDaMB": 1024, "ThuMucDungChung": [ ... ], "TepBaoVe": [ ... ],
    ///   "BEUrlChoFE": "",                   // đặt thì FE con nhận biến BEUrl này (mặc định giữ appsettings FE)
    ///   "DotnetPath": "", "GiuTienTrinhConKhiTat": true, "ChayScriptSql": true
    /// }
    /// </code>
    /// </summary>
    public sealed class CapNhatCauHinh
    {
        public string CheDo { get; init; } = "";
        public string ThuMucGoc { get; init; } = "";          // đường dẫn tuyệt đối đã giải
        public string? NenBE { get; init; }
        public string? NenFE { get; init; }
        public string[] HostBE { get; init; } = Array.Empty<string>();
        public string[] DuongDanBE { get; init; } = new[] { "/api", "/notificationHub" };
        public int CongBatDau { get; init; } = 5600;
        public int GiuSoBan { get; init; } = 5;
        public int ChoHealthGiay { get; init; } = 60;
        public int XaLuongGiay { get; init; } = 15;
        public int TatEmGiay { get; init; } = 30;
        public string[] TaiKhoanQuanTri { get; init; } = new[] { "admin" };
        public long DungLuongGoiToiDa { get; init; } = 1024L * 1024 * 1024;
        /// <summary>Đường dẫn (theo thành phần BE/… hoặc FE/…) dùng CHUNG mọi bản — tệp người dùng tải lên, bộ đệm xem tệp. Mỗi bản chỉ là liên kết (junction) tới App_Data/SharedUploads/…</summary>
        public string[] ThuMucDungChung { get; init; } = new[] { "BE/wwwroot/Files", "BE/wwwroot/File", "FE/wwwroot/uploads", "FE/wwwroot/viewer-cache", "FE/wwwroot/viewer-temp", "FE/wwwroot/TempViewer" };
        /// <summary>Tệp cấu hình KHÔNG BAO GIỜ bị gói ghi đè (chuỗi kết nối sb1:, appsettings.Production.json, web.config…) — so theo tên tệp ở gốc thành phần, hỗ trợ dấu *</summary>
        public string[] TepBaoVe { get; init; } = new[] { "appsettings.json", "appsettings.*.json", "appsettingsbk.json", "appsettings-*.json", "web.config", "*.lic" };
        public string? BEUrlChoFE { get; init; }
        public string? DotnetPath { get; init; }
        public bool GiuTienTrinhConKhiTat { get; init; } = true;
        public bool ChayScriptSql { get; init; } = true;

        public string ThuMucGoi => Path.Combine(ThuMucGoc, "Packages");
        public string ThuMucBan => Path.Combine(ThuMucGoc, "Releases");
        public string ThuMucTam => Path.Combine(ThuMucGoc, "Temp");
        public string ThuMucNhatKy => Path.Combine(ThuMucGoc, "Logs", "Deployments");
        public string ThuMucDungChungGoc => Path.Combine(ThuMucGoc, "SharedUploads");
        public string ThuMucKhoa => Path.Combine(ThuMucGoc, "Keys");
        public string TepTrangThai => Path.Combine(ThuMucBan, "trangthai-dieuphoi.json");

        public static bool LaCheDoCong(string? cheDo) => string.Equals(cheDo?.Trim(), "CongDieuPhoi", StringComparison.OrdinalIgnoreCase);

        public static CapNhatCauHinh Doc(IConfiguration cfg, string thuMucChay)
        {
            var s = cfg.GetSection("CapNhat");
            string[] Ds(string k, string[] macDinh) { var v = s.GetSection(k).GetChildren().Select(c => c.Value).Where(x => !string.IsNullOrWhiteSpace(x)).Select(x => x!.Trim()).ToArray(); return v.Length > 0 ? v : macDinh; }
            int So(string k, int md, int min, int max) => int.TryParse(s[k], out var n) ? Math.Clamp(n, min, max) : md;
            bool Co(string k, bool md) => bool.TryParse(s[k], out var b) ? b : md;
            var goc = s["ThuMucGoc"];
            goc = string.IsNullOrWhiteSpace(goc) ? Path.Combine(thuMucChay, "App_Data") : (Path.IsPathRooted(goc) ? goc : Path.Combine(thuMucChay, goc));
            var md = new CapNhatCauHinh();
            return new CapNhatCauHinh
            {
                CheDo = s["CheDo"] ?? "",
                ThuMucGoc = Path.GetFullPath(goc),
                NenBE = string.IsNullOrWhiteSpace(s["NenBE"]) ? null : Path.GetFullPath(s["NenBE"]!),
                NenFE = string.IsNullOrWhiteSpace(s["NenFE"]) ? null : Path.GetFullPath(s["NenFE"]!),
                HostBE = Ds("HostBE", Array.Empty<string>()),
                DuongDanBE = Ds("DuongDanBE", md.DuongDanBE).Select(p => "/" + p.Trim('/')).ToArray(),
                CongBatDau = So("CongBatDau", 5600, 1025, 64000),
                GiuSoBan = So("GiuSoBan", 5, 2, 50),
                ChoHealthGiay = So("ChoHealthGiay", 60, 10, 600),
                XaLuongGiay = So("XaLuongGiay", 15, 0, 300),
                TatEmGiay = So("TatEmGiay", 30, 5, 300),
                TaiKhoanQuanTri = Ds("TaiKhoanQuanTri", md.TaiKhoanQuanTri),
                DungLuongGoiToiDa = (long)So("DungLuongGoiToiDaMB", 1024, 10, 20480) * 1024 * 1024,
                ThuMucDungChung = Ds("ThuMucDungChung", md.ThuMucDungChung).Select(p => p.Replace('\\', '/').Trim('/')).ToArray(),
                TepBaoVe = Ds("TepBaoVe", md.TepBaoVe),
                BEUrlChoFE = string.IsNullOrWhiteSpace(s["BEUrlChoFE"]) ? null : s["BEUrlChoFE"],
                DotnetPath = string.IsNullOrWhiteSpace(s["DotnetPath"]) ? null : s["DotnetPath"],
                GiuTienTrinhConKhiTat = Co("GiuTienTrinhConKhiTat", true),
                ChayScriptSql = Co("ChayScriptSql", true),
            };
        }

        /// <summary>Tự tạo + kiểm quyền ghi các thư mục quản lý. Trả danh sách để hiện ở thẻ tổng quan.</summary>
        public List<ThuMucTinhTrang> DamBaoThuMuc()
        {
            var kq = new List<ThuMucTinhTrang>();
            foreach (var (ten, duong) in new[] { ("Packages", ThuMucGoi), ("Releases", ThuMucBan), ("Temp", ThuMucTam), ("Logs/Deployments", ThuMucNhatKy), ("SharedUploads", ThuMucDungChungGoc), ("Keys", ThuMucKhoa) })
            {
                var t = new ThuMucTinhTrang { Ten = ten, DuongDan = duong };
                try
                {
                    Directory.CreateDirectory(duong);
                    var thu = Path.Combine(duong, ".sb-thu-ghi-" + Guid.NewGuid().ToString("N"));
                    File.WriteAllText(thu, "ok");
                    File.Delete(thu);
                    t.GhiDuoc = true;
                    try { var o = new DriveInfo(Path.GetPathRoot(duong)!); t.ConTrongMB = o.AvailableFreeSpace / 1024 / 1024; } catch { }
                }
                catch (Exception ex) { t.GhiDuoc = false; t.Loi = ex.Message; }
                kq.Add(t);
            }
            return kq;
        }

        public bool LaQuanTri(string? user) => !string.IsNullOrWhiteSpace(user) && TaiKhoanQuanTri.Any(a => a.Equals(user.Trim(), StringComparison.OrdinalIgnoreCase));
    }

    public sealed class ThuMucTinhTrang
    {
        public string Ten { get; set; } = "";
        public string DuongDan { get; set; } = "";
        public bool GhiDuoc { get; set; }
        public long? ConTrongMB { get; set; }
        public string? Loi { get; set; }
    }

    /// <summary>manifest.json trong gói .zip (do build-release.ps1 sinh)</summary>
    public sealed class GoiManifest
    {
        [JsonPropertyName("version")] public string Version { get; set; } = "";
        [JsonPropertyName("scope")] public string Scope { get; set; } = "";
        [JsonPropertyName("hasBackend")] public bool HasBackend { get; set; }
        [JsonPropertyName("hasFrontend")] public bool HasFrontend { get; set; }
        [JsonPropertyName("sha256")] public string Sha256 { get; set; } = "";
        [JsonPropertyName("builtAt")] public string? BuiltAt { get; set; }
        [JsonPropertyName("builtBy")] public string? BuiltBy { get; set; }
        [JsonPropertyName("gitCommit")] public string? GitCommit { get; set; }
        [JsonPropertyName("notes")] public string? Notes { get; set; }
        [JsonPropertyName("sqlScripts")] public List<string>? SqlScripts { get; set; }
        [JsonPropertyName("files")] public Dictionary<string, string>? Files { get; set; }
        /// <summary>Gói «thô» (không có manifest, chủ dự án 11/12): "BE" | "FE" | "wwwroot" — server tự sinh manifest; null = gói chuẩn build-release.ps1</summary>
        [JsonPropertyName("loaiGoi")] public string? LoaiGoi { get; set; }

        /// <summary>Chuẩn hoá phạm vi: Full/FullStack → FullStack, Backend/BackendOnly → BackendOnly, Frontend/FrontendOnly → FrontendOnly</summary>
        public string PhamViChuan()
        {
            var s = (Scope ?? "").Trim().ToLowerInvariant();
            if (s is "full" or "fullstack") return PhamVi.FullStack;
            if (s is "backend" or "backendonly") return PhamVi.BackendOnly;
            if (s is "frontend" or "frontendonly") return PhamVi.FrontendOnly;
            return HasBackend && HasFrontend ? PhamVi.FullStack : HasBackend ? PhamVi.BackendOnly : HasFrontend ? PhamVi.FrontendOnly : "";
        }

        public string RutGonJson() => JsonSerializer.Serialize(new { version = Version, scope = PhamViChuan(), hasBackend = HasBackend, hasFrontend = HasFrontend, sha256 = Sha256, builtAt = BuiltAt, builtBy = BuiltBy, gitCommit = GitCommit, sqlScripts = SqlScripts, soTep = Files?.Count, loaiGoi = LoaiGoi });
    }

    public static class PhamVi
    {
        public const string FullStack = "FullStack", BackendOnly = "BackendOnly", FrontendOnly = "FrontendOnly";
        public static bool CoBE(string p) => p == FullStack || p == BackendOnly;
        public static bool CoFE(string p) => p == FullStack || p == FrontendOnly;
    }

    public static class TrangThaiBan
    {
        public const string Uploaded = "Uploaded", Verifying = "Verifying", Deploying = "Deploying", Active = "Active", Failed = "Failed", RolledBack = "RolledBack";
    }
}
