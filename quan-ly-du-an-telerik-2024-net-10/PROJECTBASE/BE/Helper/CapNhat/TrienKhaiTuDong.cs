using Microsoft.Data.SqlClient;
using System.Text.Json;

namespace BE.Helper.CapNhat
{
    /// <summary>
    /// 12/12/2026 — TRIỂN KHAI TỰ ĐỘNG (phương án B + C, chủ dự án duyệt 12/12):
    ///   máy build (Claude) tải gói lên bằng khoá triển khai → gói ở trạng thái «Chờ duyệt» →
    ///   admin DUYỆT TỪNG GÓI trên màn «Cập nhật &amp; Phục hồi»: «Cài ngay» hoặc «Hẹn giờ» (vd 12:00 / 18:30) →
    ///   máy chủ tự cài theo thứ tự tải lên (gói BE trước gói FE), MỘT gói một lúc; gói trước lỗi thì DỪNG các gói sau →
    ///   chuông báo kết quả cho admin / ceo. Phần FE do tác tử FE tự làm (không cần mở trình duyệt).
    /// Lịch lưu App_Data/capnhat-lich.json (không cần bảng SQL mới). Hỏng sau khởi động lại (BE / FE không lên) → trình canh trên máy chủ
    /// (DOCUMENTS/HeThong/TrienKhaiTuClaude/may-chu/trinh-canh.ps1) tự trả bản sao lưu.
    /// </summary>
    public sealed class TrienKhaiTuDong
    {
        public sealed class LichMuc
        {
            public int ReleaseId { get; set; }
            public string? PhienBan { get; set; }
            public string? PhamVi { get; set; }
            public string? DuyetBoi { get; set; }
            public DateTime DuyetLuc { get; set; }
            public DateTime CaiLuc { get; set; }
            public DateTime HetHanLuc { get; set; }
            public string TrangThai { get; set; } = "cho";   // cho / dang / xong / loi / dung / huy / het-han
            public string? KetQua { get; set; }
            public string? MaThaoTac { get; set; }
            public DateTime? BatDauLuc { get; set; }
            public DateTime? XongLuc { get; set; }
        }

        public sealed class NhipFE
        {
            public DateTime Luc { get; set; }
            public string? PhienBan { get; set; }
            public int Pid { get; set; }
            public DateTime ChayTu { get; set; }
            public string? May { get; set; }
            public string? Ip { get; set; }
        }

        public CapNhatDichVu Dv { get; }
        public TrienKhaiKhoa Khoa { get; }
        public bool CanDuyet { get; }
        public string[] NguoiNhan { get; }
        public int GioHetHanDuyet { get; }
        public NhipFE? FE { get; private set; }

        private readonly string _tepLich, _tepTepFE;
        private readonly object _khoa = new();
        private readonly ILogger _log;
        private static readonly JsonSerializerOptions _json = new() { WriteIndented = true };

        public TrienKhaiTuDong(CapNhatDichVu dv, IConfiguration cfg, ILogger log)
        {
            Dv = dv; _log = log;
            Khoa = new TrienKhaiKhoa(dv.Cfg);
            var s = cfg.GetSection("CapNhat:TrienKhai");
            CanDuyet = !bool.TryParse(s["CanDuyet"], out var cd) || cd;    // mặc định BẮT BUỘC admin duyệt từng gói
            var nn = s.GetSection("NguoiNhanThongBao").GetChildren().Select(c => c.Value).Where(x => !string.IsNullOrWhiteSpace(x)).Select(x => x!.Trim()).ToArray();
            NguoiNhan = nn.Length > 0 ? nn : dv.Cfg.TaiKhoanQuanTri.Append("ceo").Distinct(StringComparer.OrdinalIgnoreCase).ToArray();
            GioHetHanDuyet = int.TryParse(s["GioHetHanDuyet"], out var g) ? Math.Clamp(g, 1, 72) : 4;
            _tepLich = Path.Combine(dv.Cfg.ThuMucGoc, "capnhat-lich.json");
            _tepTepFE = Path.Combine(dv.Cfg.ThuMucGoc, "capnhat-fe-tep.json");
        }

        // ───────── lịch ─────────
        private List<LichMuc> DocLich()
        {
            try { return File.Exists(_tepLich) ? JsonSerializer.Deserialize<List<LichMuc>>(File.ReadAllText(_tepLich)) ?? new() : new(); }
            catch { return new(); }
        }
        private void GhiLich(List<LichMuc> ds)
        {
            // giữ 200 mục gần nhất
            ds = ds.OrderByDescending(x => x.DuyetLuc).Take(200).OrderBy(x => x.ReleaseId).ToList();
            var tam = _tepLich + ".tmp";
            File.WriteAllText(tam, JsonSerializer.Serialize(ds, _json));
            File.Move(tam, _tepLich, true);
        }

        public List<LichMuc> Lich() { lock (_khoa) return DocLich().OrderByDescending(x => x.ReleaseId).ToList(); }

        /// <summary>Duyệt cài một gói: caiLuc null = ngay. Hết hạn duyệt sau GioHetHanDuyet giờ kể từ giờ cài (máy chủ bận / tắt quá lâu thì không tự cài muộn).</summary>
        public async Task<LichMuc> DuyetAsync(int id, DateTime? caiLuc, string nguoi, string? ip)
        {
            var b = await Dv.Sql.LayAsync(id) ?? throw new InvalidOperationException("Không tìm thấy bản #" + id);
            if (b.IsCurrent) throw new InvalidOperationException("Bản này đang chạy.");
            if (b.Status != TrangThaiBan.Uploaded) throw new InvalidOperationException($"Bản #{id} đang ở trạng thái {b.Status} — chỉ duyệt gói «Uploaded».");
            if (string.IsNullOrEmpty(b.PackagePath) || !File.Exists(b.PackagePath)) throw new InvalidOperationException("Không còn tệp gói .zip — tải lên lại.");
            var luc = caiLuc ?? DateTime.Now;
            if (luc < DateTime.Now.AddMinutes(-1)) luc = DateTime.Now;
            if (luc > DateTime.Now.AddDays(7)) throw new InvalidOperationException("Chỉ hẹn trong 7 ngày tới.");
            LichMuc m;
            lock (_khoa)
            {
                var ds = DocLich();
                if (ds.Any(x => x.ReleaseId == id && x.TrangThai is "cho" or "dang")) throw new InvalidOperationException("Gói này đã có lịch cài.");
                m = new LichMuc { ReleaseId = id, PhienBan = b.Version, PhamVi = b.UpdateScope, DuyetBoi = nguoi, DuyetLuc = DateTime.Now, CaiLuc = luc, HetHanLuc = luc.AddHours(GioHetHanDuyet) };
                ds.RemoveAll(x => x.ReleaseId == id && x.TrangThai is not ("cho" or "dang"));
                ds.Add(m);
                GhiLich(ds);
            }
            await Dv.GhiKiemToanAsync(id, "duyet-cai", $"Duyệt cài {b.Version} ({b.UpdateScope}) — {(caiLuc == null ? "cài ngay" : "hẹn " + luc.ToString("dd/MM HH:mm"))}", nguoi, ip);
            return m;
        }

        public async Task<bool> HuyAsync(int id, string nguoi, string? ip)
        {
            bool ok;
            lock (_khoa)
            {
                var ds = DocLich();
                var m = ds.FirstOrDefault(x => x.ReleaseId == id && x.TrangThai == "cho");
                ok = m != null;
                if (m != null) { m.TrangThai = "huy"; m.KetQua = "Huỷ bởi " + nguoi; m.XongLuc = DateTime.Now; GhiLich(ds); }
            }
            if (ok) await Dv.GhiKiemToanAsync(id, "huy-lich", "Huỷ lịch cài", nguoi, ip);
            return ok;
        }

        // ───────── tác tử FE ─────────
        public void GhiNhipFE(NhipFE n) { n.Luc = DateTime.Now; FE = n; }

        public void GhiTepFE(Dictionary<string, string> tep, string? phienBan)
        {
            var tam = _tepTepFE + ".tmp";
            File.WriteAllText(tam, JsonSerializer.Serialize(new { Luc = DateTime.Now, PhienBan = phienBan, Tep = tep }));
            File.Move(tam, _tepTepFE, true);
        }

        public object? TepFE()
        {
            if (!File.Exists(_tepTepFE)) return null;
            using var d = JsonDocument.Parse(File.ReadAllText(_tepTepFE));
            return d.RootElement.Clone();
        }

        /// <summary>Danh sách tệp BE đang chạy (đường dẫn tương đối → SHA-256), trừ cấu hình / dữ liệu tải lên / App_Data / Logs — để máy build chỉ gói tệp khác.</summary>
        public Dictionary<string, string> TepBE()
        {
            var goc = Dv.ThuMucUngDung;
            var kq = new SortedDictionary<string, string>(StringComparer.Ordinal);
            foreach (var f in Directory.EnumerateFiles(goc, "*", SearchOption.AllDirectories))
            {
                var rel = Path.GetRelativePath(goc, f).Replace('\\', '/');
                if (rel.StartsWith("App_Data/", StringComparison.OrdinalIgnoreCase) || rel.Contains(MODELS.COMMON.TaiChoTep.DUOI_CU) || Dv.LaBaoVeBE(rel)) continue;
                if (rel.StartsWith("wwwroot/", StringComparison.OrdinalIgnoreCase)) continue;   // tệp người dùng (Files, File, ảnh…) — BE publish không có wwwroot riêng
                try { kq[rel] = MODELS.COMMON.TaiChoTep.Sha(f); } catch { }
            }
            return new Dictionary<string, string>(kq, StringComparer.Ordinal);
        }

        // ───────── vòng lịch ─────────
        public async Task ChayAsync(CancellationToken huy)
        {
            try { await Task.Delay(TimeSpan.FromSeconds(20), huy); } catch { return; }
            while (!huy.IsCancellationRequested)
            {
                try { await MotVongAsync(); } catch (Exception ex) { _log.LogWarning(ex, "Lịch triển khai lỗi"); }
                try { await Task.Delay(TimeSpan.FromSeconds(15), huy); } catch { return; }
            }
        }

        private async Task MotVongAsync()
        {
            // trình canh máy chủ (may-chu/trinh-canh.ps1) đã tự trả bản sao lưu vì BE / FE không lên được → báo chuông một lần
            var tc = Path.Combine(Dv.Cfg.ThuMucGoc, "capnhat-trinhcanh.json");
            if (File.Exists(tc))
            {
                string nd = "";
                try { nd = File.ReadAllText(tc); File.Move(tc, tc + ".da-bao-" + DateTime.Now.ToString("yyyyMMddHHmmss"), true); } catch { }
                string lyDo = nd;
                try { using var j = System.Text.Json.JsonDocument.Parse(nd); if (j.RootElement.TryGetProperty("LyDo", out var l)) lyDo = l.GetString() ?? nd; } catch { }
                await GuiChuongAsync("Cập nhật lỗi — máy chủ đã tự hoàn tác", lyDo, "danger", "capnhat-trinhcanh-" + DateTime.Now.ToString("yyyyMMddHHmm"));
            }
            List<LichMuc> ds;
            lock (_khoa) ds = DocLich();
            var thongBao = new List<(string TieuDe, string Nd, string MucDo, string Khoa)>();
            bool doi = false;

            // 1) mục đang cài → xét kết quả
            foreach (var m in ds.Where(x => x.TrangThai == "dang"))
            {
                var t = Dv.HienTai;
                bool? ok = null; string? tb = null;
                if (t != null && t.Ma == m.MaThaoTac && !t.DangChay) { ok = t.ThanhCong == true; tb = t.ThongBao; }
                else if (t == null || t.Ma != m.MaThaoTac)
                {
                    // BE vừa khởi động lại mà chưa hoàn tất / tiến trình khác — xem SQL
                    var b = await Dv.Sql.LayAsync(m.ReleaseId);
                    if (b?.IsCurrent == true || b?.Status == TrangThaiBan.Active) { ok = true; tb = "Đã cài (BE đã khởi động lại)."; }
                    else if (b?.Status == TrangThaiBan.Failed) { ok = false; tb = b.ErrorLog; }
                    else if (m.BatDauLuc != null && (DateTime.Now - m.BatDauLuc.Value).TotalMinutes > 30) { ok = false; tb = "Quá 30 phút không có kết quả."; }
                }
                if (ok == null) continue;
                m.TrangThai = ok.Value ? "xong" : "loi"; m.KetQua = tb; m.XongLuc = DateTime.Now; doi = true;
                thongBao.Add(ok.Value
                    ? ($"Đã cài bản cập nhật {m.PhienBan}", $"Máy chủ đã tự cài {m.PhienBan} ({m.PhamVi}) lúc {DateTime.Now:HH:mm dd/MM}. {tb}", "info", "tk-xong-" + m.ReleaseId)
                    : ($"LỖI cài bản cập nhật {m.PhienBan}", $"Cài {m.PhienBan} ({m.PhamVi}) không thành công: {tb} — đã trả lại tệp như trước. Xem nhật ký ở Cập nhật & Phục hồi.", "danger", "tk-loi-" + m.ReleaseId));
                if (!ok.Value)
                    foreach (var sau in ds.Where(x => x.TrangThai == "cho" && x.ReleaseId > m.ReleaseId))
                    { sau.TrangThai = "dung"; sau.KetQua = $"Dừng vì gói #{m.ReleaseId} trước đó lỗi — duyệt lại khi đã xử lý."; sau.XongLuc = DateTime.Now; }
            }

            // 2) mục chờ đến giờ → cài (một gói một lúc, theo thứ tự tải lên)
            if (!ds.Any(x => x.TrangThai == "dang") && !Dv.DangBan)
            {
                foreach (var m in ds.Where(x => x.TrangThai == "cho").OrderBy(x => x.ReleaseId))
                {
                    if (DateTime.Now > m.HetHanLuc)
                    {
                        m.TrangThai = "het-han"; m.KetQua = "Quá hạn duyệt — máy chủ không tự cài muộn. Duyệt lại nếu vẫn cần."; m.XongLuc = DateTime.Now; doi = true;
                        thongBao.Add(($"Bản {m.PhienBan} chưa được cài", m.KetQua, "warn", "tk-hethan-" + m.ReleaseId));
                        continue;
                    }
                    // gói có số nhỏ hơn đang chờ giờ muộn hơn → giữ thứ tự: chờ gói đó
                    if (m.CaiLuc > DateTime.Now) break;
                    try
                    {
                        var t = await Dv.BatDauCaiDatAsync(m.ReleaseId, "lich:" + m.DuyetBoi, "may-chu");
                        m.TrangThai = "dang"; m.MaThaoTac = t.Ma; m.BatDauLuc = DateTime.Now; doi = true;
                    }
                    catch (Exception ex)
                    {
                        m.TrangThai = "loi"; m.KetQua = "Không bắt đầu được: " + ex.Message; m.XongLuc = DateTime.Now; doi = true;
                        thongBao.Add(($"LỖI cài bản cập nhật {m.PhienBan}", m.KetQua, "danger", "tk-loi-" + m.ReleaseId));
                    }
                    break;
                }
            }

            if (doi)
                lock (_khoa)
                {
                    // gộp thay đổi vào bản mới nhất trên đĩa (admin có thể vừa duyệt / huỷ mục khác)
                    var moi = DocLich();
                    foreach (var m in ds) { var i = moi.FindIndex(x => x.ReleaseId == m.ReleaseId && x.DuyetLuc == m.DuyetLuc); if (i >= 0) moi[i] = m; }
                    GhiLich(moi);
                }
            foreach (var tb in thongBao) await GuiChuongAsync(tb.TieuDe, tb.Nd, tb.MucDo, tb.Khoa);
        }

        /// <summary>Chuông cho người nhận (mặc định admin + ceo) qua dbo.sp_HT_Nhac_Gui (chống trùng theo Khoa). Thiếu thủ tục → bỏ qua.</summary>
        public async Task GuiChuongAsync(string tieuDe, string nd, string mucDo, string khoa)
        {
            try
            {
                var cs = Dv.Sql.ChuoiKetNoi;
                if (cs == null) return;
                await using var k = new SqlConnection(cs);
                await k.OpenAsync();
                await using var c = k.CreateCommand();
                c.CommandText = @"
IF OBJECT_ID('dbo.sp_HT_Nhac_Gui') IS NULL RETURN;
CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(MAX), Url NVARCHAR(1000), MucDo VARCHAR(20), Khoa NVARCHAR(200));
INSERT #NhacGui SELECT a.Id, @td, @nd, N'/CauHinhHeThong/CapNhatHeThong', @md, @k
FROM dbo.TAIKHOAN a WHERE a.UserName IN (SELECT value FROM STRING_SPLIT(@ds, ',')) AND ISNULL(a.IsDeleted, 0) = 0;
EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'capnhat', @iLoaiNhac = N'NHAC';";
                c.Parameters.AddWithValue("@td", tieuDe);
                c.Parameters.AddWithValue("@nd", nd);
                c.Parameters.AddWithValue("@md", mucDo);
                c.Parameters.AddWithValue("@k", khoa);
                c.Parameters.AddWithValue("@ds", string.Join(",", NguoiNhan));
                await c.ExecuteNonQueryAsync();
            }
            catch (Exception ex) { _log.LogWarning(ex, "Gửi chuông cập nhật lỗi"); }
        }
    }
}
