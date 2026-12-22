using MODELS.COMMON;
using System.IO.Compression;
using System.Text.Json;

namespace BE.Helper.CapNhat
{
    /// <summary>Lệnh BE gửi FE (qua trang quản trị đang mở — FE tự sửa thư mục của chính nó)</summary>
    public sealed class YeuCauFE
    {
        public string Ma { get; set; } = "";
        public string Lenh { get; set; } = "";          // ap-dung / sua / hoan-tac
        public int Id { get; set; }
        public List<int> Ids { get; set; } = new();     // hoan-tac: thứ tự mới → cũ
        public DateTime Luc { get; set; } = DateTime.Now;
    }

    public sealed class KetQuaFE
    {
        public string? Ma { get; set; }
        public bool Ok { get; set; }
        public string? Loi { get; set; }
        public string? ChiTiet { get; set; }
        public bool KhoiDongLai { get; set; }
    }

    /// <summary>Tệp đánh dấu thao tác dở khi BE tự khởi động lại (App_Data/capnhat-taicho.json) — lần khởi động sau hoàn tất + ghi SQL</summary>
    public sealed class DauTaiCho
    {
        public string HanhDong { get; set; } = "";
        public string Ma { get; set; } = "";
        public int? Id { get; set; }
        public string? PhienBan { get; set; }
        public string? PhamVi { get; set; }
        public string? Nguoi { get; set; }
        public string? TepNhatKy { get; set; }
        public DateTime BatDau { get; set; }
        public List<BuocTienTrinh> Buoc { get; set; } = new();
        public List<string> Log { get; set; } = new();
        public int? HienTaiMoi { get; set; }
        public List<int> HoanTacIds { get; set; } = new();
        /// <summary>12/12/2026 — cho trình canh máy chủ (may-chu/trinh-canh.ps1): BE quá vài phút không lên được sau khi cài thì trả bản sao lưu này</summary>
        public string? SaoLuuBE { get; set; }
        public DateTime GhiLuc { get; set; } = DateTime.Now;
    }

    /// <summary>
    /// 11/12/2026 — CÀI TẠI CHỖ (chủ dự án: «không cần vào máy chủ — tải lên từ phần mềm bằng tài khoản admin; cái nào cần cập nhật thì tải lên thôi»).
    /// Chạy khi KHÔNG bật cổng điều phối (IIS chạy BE + FE như hiện nay): chép đè đúng các tệp có trong gói vào thư mục BE / FE đang chạy,
    /// tệp khác giữ nguyên; sao lưu tệp cũ vào App_Data/Backups/&lt;id&gt;/ để Rollback; BE / FE tự khởi động lại vài giây khi có dll mới.
    /// Phần FE do chính FE làm (FE nhận lệnh qua trang quản trị đang mở → tải tệp FE từ BE → chép đè thư mục FE → báo lại).
    /// </summary>
    public sealed partial class CapNhatDichVu
    {
        public string ThuMucUngDung { get; set; } = AppContext.BaseDirectory;
        public IHostApplicationLifetime? VongDoi { get; set; }
        public YeuCauFE? ChoFE { get; private set; }
        private TaskCompletionSource<KetQuaFE>? _tcsFE;
        private string? _thuMucFEGoi;
        private string? _zipFE;

        private static readonly string[] TEN_BUOC_TC =
        {
            "Giải nén & kiểm tra gói (manifest + SHA-256)",
            "Kiểm tra / cập nhật SQL",
            "Cập nhật FE (sao lưu + chép đè tệp có trong gói)",
            "Cập nhật BE (sao lưu + chép đè tệp có trong gói)",
            "Khởi động lại & kiểm tra",
            "Hoàn tất (ghi SQL)",
        };
        private static readonly string[] TEN_BUOC_HT =
        {
            "Kiểm tra bản sao lưu",
            "SQL (rollback không đảo script)",
            "Hoàn tác FE",
            "Hoàn tác BE",
            "Khởi động lại & kiểm tra",
            "Hoàn tất (ghi SQL)",
        };
        private static readonly string[] TEN_BUOC_SUA =
        {
            "Kiểm tra gói của bản",
            "Kiểm tra kết nối SQL",
            "Sửa FE (chép lại tệp hỏng / thiếu)",
            "Sửa BE (chép lại tệp hỏng / thiếu)",
            "Khởi động lại & kiểm tra",
            "Hoàn tất",
        };

        private string ThuMucSaoLuuBan(int id) => Path.Combine(Cfg.ThuMucGoc, "Backups", id.ToString());
        private string TepDau => Path.Combine(Cfg.ThuMucGoc, "capnhat-taicho.json");

        public bool LaBaoVeBE(string rel) =>
            TaiChoTep.LaBaoVeMacDinh(rel) || GoiCapNhat.LaTepBaoVe(Cfg, rel) || GoiCapNhat.TrongDungChung(Cfg, "BE", rel)
            || rel.StartsWith("Logs/", StringComparison.OrdinalIgnoreCase);

        private static void GhiPhienBan(string thuMucTp, string tp, string phienBan, string? sha)
        {
            Directory.CreateDirectory(thuMucTp);
            File.WriteAllText(Path.Combine(thuMucTp, GoiCapNhat.TEP_PHIEN_BAN), JsonSerializer.Serialize(new { thanhPhan = tp, phienBan, banPhatHanh = phienBan, taoLuc = DateTime.Now, sha256Goi = sha }));
        }

        private static bool CoTep(string thuMuc) => Directory.Exists(thuMuc) && Directory.EnumerateFiles(thuMuc, "*", SearchOption.AllDirectories).Any();

        // ───────── giao tiếp FE ─────────
        private async Task<KetQuaFE> ChoFEAsync(ThaoTacCapNhat t, YeuCauFE yc, int giay)
        {
            _tcsFE = new TaskCompletionSource<KetQuaFE>(TaskCreationOptions.RunContinuationsAsynchronously);
            ChoFE = yc;
            Ghi(t, $"  · chờ FE thực hiện «{yc.Lenh}» (tác tử FE hoặc trang quản trị đang mở gửi lệnh cho FE; tối đa {giay} giây)…");
            try
            {
                var xong = await Task.WhenAny(_tcsFE.Task, Task.Delay(TimeSpan.FromSeconds(giay)));
                if (xong != _tcsFE.Task) throw new TimeoutException($"FE không phản hồi trong {giay} giây — tác tử FE chưa kết nối (Cập nhật & Phục hồi › Tự động triển khai) và không có trang «Cập nhật & Phục hồi» nào đang mở.");
                var kq = await _tcsFE.Task;
                Ghi(t, "  · FE báo: " + (kq.Ok ? "xong" : "LỖI") + (string.IsNullOrEmpty(kq.ChiTiet) ? "" : " — " + kq.ChiTiet) + (kq.Loi == null ? "" : " — " + kq.Loi) + (kq.KhoiDongLai ? " · FE tự khởi động lại" : ""), kq.Ok ? "INFO" : "ERROR");
                return kq;
            }
            finally { ChoFE = null; _tcsFE = null; }
        }

        /// <summary>FE báo kết quả lệnh. Trả false nếu không có lệnh đang chờ trùng mã.</summary>
        public bool FEBaoXong(KetQuaFE kq)
        {
            var yc = ChoFE;
            if (yc == null || kq.Ma != yc.Ma) return false;
            return _tcsFE?.TrySetResult(kq) == true;
        }

        /// <summary>Tệp zip phần FE của lệnh đang chờ (FE tải về để chép đè).</summary>
        public string? GoiFE(int id, string? ma)
        {
            var yc = ChoFE;
            if (yc == null || yc.Ma != ma || yc.Id != id || yc.Lenh == "hoan-tac" || _thuMucFEGoi == null || !Directory.Exists(_thuMucFEGoi)) return null;
            if (_zipFE != null && File.Exists(_zipFE)) return _zipFE;
            var z = Path.Combine(Cfg.ThuMucTam, "fe-" + yc.Ma + ".zip");
            if (File.Exists(z)) File.Delete(z);
            ZipFile.CreateFromDirectory(_thuMucFEGoi, z, CompressionLevel.Fastest, false);
            return _zipFE = z;
        }

        private void HenKhoiDongLai(ThaoTacCapNhat t, DauTaiCho dau)
        {
            dau.Buoc = t.Buoc; lock (_khoaLog) dau.Log = t.Log.TakeLast(400).ToList();
            File.WriteAllText(TepDau, JsonSerializer.Serialize(dau));
            Ghi(t, "  · BE tự khởi động lại để nạp tệp mới (IIS chạy lại ở lệnh kế tiếp, vài giây) — trang quản trị tự theo dõi tiếp.");
            _ = Task.Run(async () => { await Task.Delay(1500); VongDoi?.StopApplication(); });
        }

        // ───────── cài đặt ─────────
        private async Task CaiTaiChoAsync(ThaoTacCapNhat t, BanPhatHanh b)
        {
            var tam = Path.Combine(Cfg.ThuMucTam, "taicho-" + t.Ma);
            var saoLuu = ThuMucSaoLuuBan(b.Id);
            bool daFE = false, daBE = false;
            var huy = CancellationToken.None;
            void G(string s) => Ghi(t, s);
            try
            {
                // B1
                Buoc(t, 1, "dang");
                await Sql.DatTrangThaiAsync(b.Id, TrangThaiBan.Verifying, xoaLoi: true);
                G($"Gói: {b.PackageFileName} ({b.PackageSize / 1024:N0} KB) — cài tại chỗ vào thư mục BE {ThuMucUngDung}");
                var tho = Path.Combine(tam, "tho");
                var soTep = await Task.Run(() => GoiCapNhat.GiaiNen(b.PackagePath!, tho, huy));
                G($"  · giải nén {soTep:N0} tệp");
                string goi; GoiManifest m;
                if (b.LoaiGoi != null) { goi = Path.Combine(tam, "goi"); m = await Task.Run(() => GoiCapNhat.ChuanHoaGoiTho(tho, b.LoaiGoi, b.Version, goi, G)); }
                else { goi = tho; m = GoiCapNhat.DocManifest(goi); }
                var loi = await Task.Run(() => GoiCapNhat.KiemGoi(goi, m, out _));
                if (!string.Equals(m.Sha256?.Trim(), b.ChecksumSha256, StringComparison.OrdinalIgnoreCase)) loi.Add($"SHA-256 khác lúc tải lên ({b.ChecksumSha256}) — tệp gói trên máy chủ đã bị đổi.");
                if (loi.Count > 0) throw new InvalidDataException(string.Join(" ", loi));
                var pv = m.PhamViChuan();
                var beDir = Path.Combine(goi, "backend"); var feDir = Path.Combine(goi, "frontend");
                bool coBE = m.HasBackend && CoTep(beDir), coFE = m.HasFrontend && CoTep(feDir);
                if (!coBE && !coFE) throw new InvalidDataException("Gói không có tệp nào để cập nhật.");
                if (coBE && !TaiChoTep.ChayTrongIIS) throw new InvalidOperationException("BE không chạy trong IIS — không tự khởi động lại được sau khi chép tệp BE. Chạy BE trong IIS hoặc bật cổng điều phối.");
                Buoc(t, 1, "xong", $"{m.Version} · {pv}{(m.LoaiGoi == null ? "" : " · gói " + m.LoaiGoi)} · SHA-256 khớp");

                // B2
                await ChaySqlGoiAsync(t, b, m, goi, 2, coBE);
                Directory.CreateDirectory(saoLuu);
                await Sql.DatTrangThaiAsync(b.Id, TrangThaiBan.Deploying, thuMuc: saoLuu);

                // B3 FE
                if (coFE)
                {
                    Buoc(t, 3, "dang");
                    GhiPhienBan(feDir, "FE", b.Version, m.Sha256);
                    _thuMucFEGoi = feDir;
                    var kq = await ChoFEAsync(t, new YeuCauFE { Ma = t.Ma, Lenh = "ap-dung", Id = b.Id }, 600);
                    if (!kq.Ok) throw new InvalidOperationException("FE: " + kq.Loi);
                    daFE = true;
                    Buoc(t, 3, "xong", kq.ChiTiet);
                }
                else Buoc(t, 3, "boqua", "gói không có tệp FE");

                // B4 BE
                bool beCanLai = false;
                if (coBE)
                {
                    Buoc(t, 4, "dang");
                    var bk = Path.Combine(saoLuu, "BE");
                    if (Directory.Exists(bk)) GoiCapNhat.XoaAnToan(bk);
                    GhiPhienBan(beDir, "BE", b.Version, m.Sha256);
                    daBE = true;
                    var kq = await Task.Run(() => TaiChoTep.ApDung(ThuMucUngDung, beDir, bk, LaBaoVeBE, G));
                    beCanLai = kq.CoDll;
                    Buoc(t, 4, "xong", $"ghi đè {kq.SoGhi}, thêm {kq.SoMoi}, giống hệt {kq.SoGiongBoQua}, giữ cấu hình {kq.SoBaoVeBoQua}");
                }
                else Buoc(t, 4, "boqua", "gói không có tệp BE");

                // B5–6
                if (beCanLai)
                {
                    Buoc(t, 5, "dang");
                    HenKhoiDongLai(t, new DauTaiCho { HanhDong = "deploy", SaoLuuBE = Path.Combine(saoLuu, "BE"), Ma = t.Ma, Id = b.Id, PhienBan = b.Version, PhamVi = pv, Nguoi = t.NguoiLam, TepNhatKy = t.TepNhatKy, BatDau = t.BatDau, HienTaiMoi = b.Id });
                    return;
                }
                Buoc(t, 5, daFE ? "xong" : "boqua", daFE ? "FE tự khởi động lại khi có dll mới; tệp tĩnh có hiệu lực ngay" : "BE không có dll mới — không cần khởi động lại");
                Buoc(t, 6, "dang");
                await Sql.DatHienTaiAsync(b.Id, t.NguoiLam ?? "", null);
                Buoc(t, 6, "xong");
                Ket(t, true, $"Đã cài {b.Version} ({pv}) — chép đè đúng các tệp trong gói.");
            }
            catch (Exception ex)
            {
                _log.LogError(ex, "Cài tại chỗ {Ver} lỗi", b.Version);
                Ghi(t, "LỖI: " + ex.Message, "ERROR");
                if (daBE) try { TaiChoTep.HoanTac(ThuMucUngDung, Path.Combine(saoLuu, "BE"), G); } catch (Exception e2) { Ghi(t, "  · hoàn tác BE lỗi: " + e2.Message, "ERROR"); }
                if (daFE) try { await ChoFEAsync(t, new YeuCauFE { Ma = t.Ma + "-ht", Lenh = "hoan-tac", Id = b.Id, Ids = new() { b.Id } }, 300); } catch (Exception e2) { Ghi(t, "  · hoàn tác FE lỗi: " + e2.Message, "ERROR"); }
                G("  · đã trả lại tệp như trước khi cài (script SQL đã chạy không đảo).");
                await Sql.DatTrangThaiAsync(b.Id, TrangThaiBan.Failed, ex.Message + Environment.NewLine + string.Join(Environment.NewLine, t.Log.TakeLast(40)));
                Ket(t, false, ex.Message);
            }
            finally
            {
                _thuMucFEGoi = null;
                if (_zipFE != null) { try { File.Delete(_zipFE); } catch { } _zipFE = null; }
                try { GoiCapNhat.XoaAnToan(tam); } catch { }
            }
        }

        private async Task ChaySqlGoiAsync(ThaoTacCapNhat t, BanPhatHanh b, GoiManifest m, string goi, int soBuoc, bool coBE)
        {
            if (!coBE && !m.HasBackend) { Buoc(t, soBuoc, "boqua", "gói chỉ FE — không đụng SQL"); return; }
            Buoc(t, soBuoc, "dang");
            var loiSql = await Sql.KiemAsync();
            if (loiSql != null) throw new InvalidOperationException(loiSql);
            Ghi(t, $"  · kết nối SQL đạt ({Sql.TenCsdl})");
            var thuMucSql = Path.Combine(goi, "sql");
            var dsTen = m.SqlScripts?.Count > 0 ? m.SqlScripts.Select(x => x.Replace('\\', '/')).ToList()
                      : Directory.Exists(thuMucSql) ? Directory.GetFiles(thuMucSql, "*.sql").Select(f => "sql/" + Path.GetFileName(f)).OrderBy(x => x, StringComparer.Ordinal).ToList() : new List<string>();
            var scripts = new List<(string, string, string)>();
            foreach (var ten in dsTen)
            {
                var f = Path.Combine(goi, ten.Replace('/', Path.DirectorySeparatorChar));
                if (!File.Exists(f)) throw new FileNotFoundException("Thiếu script SQL trong gói: " + ten);
                scripts.Add((ten, File.ReadAllText(f), GoiCapNhat.Sha256Tep(f)));
            }
            if (scripts.Count == 0) { Buoc(t, soBuoc, "xong", "kết nối đạt, gói không có script SQL"); return; }
            if (!Cfg.ChayScriptSql) throw new InvalidOperationException("Gói có script SQL nhưng CapNhat:ChayScriptSql = false — chạy tay trước rồi cài lại.");
            var daChay = await Sql.ChayScriptAsync(b.Id, scripts, t.NguoiLam ?? "", s => Ghi(t, s), CancellationToken.None);
            Buoc(t, soBuoc, "xong", $"chạy {daChay.Count}/{scripts.Count} script (còn lại đã chạy trước)");
        }

        // ───────── rollback (hoàn tác các lần cài sau bản đích) ─────────
        private async Task<ThaoTacCapNhat> BatDauRollbackTaiChoAsync(BanPhatHanh b, string nguoi, string? ip)
        {
            var ds = await Sql.DanhSachAsync(500);
            List<BanPhatHanh> hoanTac; BanPhatHanh? dich;
            if (b.IsCurrent)
            {
                hoanTac = new() { b };
                dich = ds.Where(x => x.Id != b.Id && x.Status == TrangThaiBan.Active && x.DeployedAt < b.DeployedAt).OrderByDescending(x => x.DeployedAt).FirstOrDefault();
            }
            else
            {
                if (b.Status != TrangThaiBan.Active) throw new InvalidOperationException("Chỉ quay về bản đang «Đã cài» — bản này đã bị hoàn tác / chưa cài; hãy Cài đặt lại bản này.");
                hoanTac = ds.Where(x => (x.IsCurrent || x.Status == TrangThaiBan.Active) && x.DeployedAt > b.DeployedAt).OrderByDescending(x => x.DeployedAt).ToList();
                dich = b;
                if (hoanTac.Count == 0) throw new InvalidOperationException("Không có lần cài nào sau bản này để hoàn tác.");
            }
            foreach (var x in hoanTac)
                if (!Directory.Exists(ThuMucSaoLuuBan(x.Id))) throw new InvalidOperationException($"Bản {x.Version} không có sao lưu (cài qua cổng điều phối hoặc đã bị dọn) — không hoàn tác tại chỗ được; hãy cài lại bản mong muốn.");
            if (!await _mot.WaitAsync(0)) throw new InvalidOperationException("Đang có thao tác cập nhật khác — chờ xong.");
            var t = MoThaoTac("rollback", b.Id, dich?.Version ?? "(trước " + b.Version + ")", dich?.UpdateScope, nguoi, true, TEN_BUOC_HT);
            await GhiKiemToanAsync(b.Id, "rollback", $"Bắt đầu hoàn tác {string.Join(", ", hoanTac.Select(x => x.Version))} → {(dich?.Version ?? "trạng thái trước")}", nguoi, ip);
            _ = Task.Run(async () => { try { await RollbackTaiChoAsync(t, hoanTac, dich); } finally { _mot.Release(); } });
            return t;
        }

        private async Task RollbackTaiChoAsync(ThaoTacCapNhat t, List<BanPhatHanh> hoanTac, BanPhatHanh? dich)
        {
            void G(string s) => Ghi(t, s);
            bool henLai = false;
            try
            {
                Buoc(t, 1, "xong", "hoàn tác theo thứ tự: " + string.Join(" → ", hoanTac.Select(x => x.Version)));
                Buoc(t, 2, "boqua", "rollback không đảo script SQL (script phải tương thích ngược)");
                var feIds = hoanTac.Where(x => x.HasFrontend).Select(x => x.Id).ToList();
                if (feIds.Count > 0)
                {
                    Buoc(t, 3, "dang");
                    var kq = await ChoFEAsync(t, new YeuCauFE { Ma = t.Ma, Lenh = "hoan-tac", Id = hoanTac[0].Id, Ids = feIds }, 300);
                    if (!kq.Ok) throw new InvalidOperationException("FE: " + kq.Loi);
                    Buoc(t, 3, "xong", kq.ChiTiet);
                }
                else Buoc(t, 3, "boqua", "các bản không có tệp FE");
                bool coDll = false; int soBE = 0;
                Buoc(t, 4, "dang");
                foreach (var x in hoanTac)
                {
                    var bk = Path.Combine(ThuMucSaoLuuBan(x.Id), "BE");
                    if (!Directory.Exists(bk)) continue;
                    G($"  · hoàn tác BE của {x.Version}");
                    var r = await Task.Run(() => TaiChoTep.HoanTac(ThuMucUngDung, bk, G));
                    coDll |= r.CoDll; soBE++;
                }
                Buoc(t, 4, soBE == 0 ? "boqua" : "xong", soBE == 0 ? "các bản không có tệp BE" : $"hoàn tác {soBE} lần cài");
                if (coDll)
                {
                    Buoc(t, 5, "dang");
                    henLai = true;
                    HenKhoiDongLai(t, new DauTaiCho { HanhDong = "rollback", Ma = t.Ma, Id = t.ReleaseId, PhienBan = t.PhienBan, PhamVi = t.PhamVi, Nguoi = t.NguoiLam, TepNhatKy = t.TepNhatKy, BatDau = t.BatDau, HienTaiMoi = dich?.Id, HoanTacIds = hoanTac.Select(x => x.Id).ToList() });
                    return;
                }
                Buoc(t, 5, "boqua", "BE không đổi dll");
                Buoc(t, 6, "dang");
                await Sql.SauHoanTacAsync(hoanTac.Select(x => x.Id).ToList(), dich?.Id, t.NguoiLam ?? "");
                Buoc(t, 6, "xong");
                Ket(t, true, "Đã quay về " + (dich?.Version ?? "trạng thái trước lần cài") + ".");
            }
            catch (Exception ex)
            {
                if (!henLai) Ket(t, false, ex.Message + " — kiểm tra lại bằng «Sửa chữa».");
            }
        }

        // ───────── sửa chữa (chép lại tệp khác mã băm của bản đang chạy) ─────────
        private async Task SuaChuaTaiChoAsync(ThaoTacCapNhat t, BanPhatHanh? b)
        {
            void G(string s) => Ghi(t, s);
            var tam = Path.Combine(Cfg.ThuMucTam, "repair-" + t.Ma);
            try
            {
                string? goi = null; GoiManifest? m = null;
                Buoc(t, 1, "dang");
                if (b?.PackagePath != null && File.Exists(b.PackagePath))
                {
                    var tho = Path.Combine(tam, "tho");
                    GoiCapNhat.GiaiNen(b.PackagePath, tho, CancellationToken.None);
                    if (b.LoaiGoi != null) { goi = Path.Combine(tam, "goi"); m = GoiCapNhat.ChuanHoaGoiTho(tho, b.LoaiGoi, b.Version, goi); } else { goi = tho; m = GoiCapNhat.DocManifest(goi); }
                    var loi = GoiCapNhat.KiemGoi(goi, m, out _);
                    if (!string.Equals(m.Sha256, b.ChecksumSha256, StringComparison.OrdinalIgnoreCase)) loi.Add("SHA-256 khác lúc tải lên.");
                    if (loi.Count > 0) { Buoc(t, 1, "loi", string.Join(" ", loi)); goi = null; }
                    else Buoc(t, 1, "xong", "gói .zip còn nguyên vẹn");
                }
                else Buoc(t, 1, "boqua", b == null ? "chưa có bản nào cài qua màn này" : "không còn tệp gói");

                Buoc(t, 2, "dang");
                var loiSql = await Sql.KiemAsync();
                Buoc(t, 2, loiSql == null ? "xong" : "loi", loiSql ?? $"kết nối + bảng đạt ({Sql.TenCsdl})");

                bool laHienTai = b != null && b.IsCurrent;
                bool coDll = false;
                if (goi != null && laHienTai)
                {
                    var feDir = Path.Combine(goi, "frontend"); var beDir = Path.Combine(goi, "backend");
                    if (m!.HasFrontend && CoTep(feDir))
                    {
                        Buoc(t, 3, "dang");
                        GhiPhienBan(feDir, "FE", b!.Version, m.Sha256);
                        _thuMucFEGoi = feDir;
                        var kq = await ChoFEAsync(t, new YeuCauFE { Ma = t.Ma, Lenh = "sua", Id = b.Id }, 300);
                        Buoc(t, 3, kq.Ok ? "xong" : "loi", kq.Ok ? kq.ChiTiet : kq.Loi);
                    }
                    else Buoc(t, 3, "boqua", "bản không có tệp FE");
                    if (m.HasBackend && CoTep(beDir))
                    {
                        Buoc(t, 4, "dang");
                        GhiPhienBan(beDir, "BE", b!.Version, m.Sha256);
                        var kq = await Task.Run(() => TaiChoTep.ApDung(ThuMucUngDung, beDir, null, LaBaoVeBE, G));
                        coDll = kq.CoDll;
                        Buoc(t, 4, "xong", kq.SoGhi + kq.SoMoi == 0 ? "mọi tệp BE khớp mã băm" : $"đã chép lại {kq.SoGhi + kq.SoMoi} tệp");
                    }
                    else Buoc(t, 4, "boqua", "bản không có tệp BE");
                }
                else { Buoc(t, 3, "boqua", laHienTai ? "không có gói hợp lệ" : "không phải bản đang chạy"); Buoc(t, 4, "boqua"); }

                if (coDll && TaiChoTep.ChayTrongIIS)
                {
                    Buoc(t, 5, "dang");
                    HenKhoiDongLai(t, new DauTaiCho { HanhDong = "repair", Ma = t.Ma, Id = b?.Id, PhienBan = b?.Version, PhamVi = b?.UpdateScope, Nguoi = t.NguoiLam, TepNhatKy = t.TepNhatKy, BatDau = t.BatDau });
                    return;
                }
                Buoc(t, 5, "boqua");
                Buoc(t, 6, "dang");
                if (b != null && !b.IsCurrent && b.Status == TrangThaiBan.Failed && goi != null)
                {
                    await Sql.DatTrangThaiAsync(b.Id, TrangThaiBan.Uploaded, xoaLoi: true);
                    G("  · gói hợp lệ → đưa về «Uploaded» để cài lại");
                }
                Buoc(t, 6, "xong");
                var coLoi = t.Buoc.Any(x => x.TrangThai == "loi");
                Ket(t, !coLoi, coLoi ? "Sửa chữa xong nhưng còn mục lỗi — xem nhật ký." : "Sửa chữa xong, hệ thống khoẻ.");
            }
            catch (Exception ex) { Ket(t, false, ex.Message); }
            finally
            {
                _thuMucFEGoi = null;
                if (_zipFE != null) { try { File.Delete(_zipFE); } catch { } _zipFE = null; }
                try { GoiCapNhat.XoaAnToan(tam); } catch { }
            }
        }

        // ───────── lần khởi động sau khi tự khởi động lại ─────────
        /// <summary>Gọi khi BE (chế độ trực tiếp) khởi động xong: dọn tệp cũ đã đổi tên + hoàn tất thao tác dở (ghi SQL, hiện tiến trình tiếp).</summary>
        public async Task HoanTatSauKhoiDongAsync()
        {
            TaiChoTep.DonTepCu(ThuMucUngDung);
            if (!File.Exists(TepDau)) return;
            DauTaiCho? d = null;
            try { d = JsonSerializer.Deserialize<DauTaiCho>(File.ReadAllText(TepDau)); } catch { }
            try { File.Delete(TepDau); } catch { }
            if (d == null) return;
            var t = new ThaoTacCapNhat { Ma = d.Ma, HanhDong = d.HanhDong, ReleaseId = d.Id, PhienBan = d.PhienBan, PhamVi = d.PhamVi, NguoiLam = d.Nguoi, BatDau = d.BatDau, Buoc = d.Buoc, Log = d.Log, TepNhatKy = d.TepNhatKy };
            HienTai = t;
            await _mot.WaitAsync();
            try
            {
                Buoc(t, 5, "xong", "BE đã khởi động lại — phiên bản " + HeThongDiemCuoi.PhienBan(ThuMucUngDung));
                Buoc(t, 6, "dang");
                var loiSql = await Sql.KiemAsync();
                if (loiSql != null) throw new InvalidOperationException("SQL: " + loiSql);
                if (d.HanhDong == "deploy" && d.HienTaiMoi.HasValue) await Sql.DatHienTaiAsync(d.HienTaiMoi.Value, d.Nguoi ?? "", null);
                else if (d.HanhDong == "rollback") await Sql.SauHoanTacAsync(d.HoanTacIds, d.HienTaiMoi, d.Nguoi ?? "");
                Buoc(t, 6, "xong");
                Ket(t, true, d.HanhDong switch { "deploy" => $"Đã cài {d.PhienBan} — BE đã chạy bản mới.", "rollback" => "Đã quay về " + d.PhienBan + ".", _ => "Sửa chữa xong, BE đã khởi động lại." });
            }
            catch (Exception ex)
            {
                if (d.HanhDong == "deploy" && d.Id.HasValue) await Sql.DatTrangThaiAsync(d.Id.Value, TrangThaiBan.Failed, "Sau khởi động lại: " + ex.Message);
                Ket(t, false, ex.Message);
            }
            finally { _mot.Release(); }
        }
    }
}
