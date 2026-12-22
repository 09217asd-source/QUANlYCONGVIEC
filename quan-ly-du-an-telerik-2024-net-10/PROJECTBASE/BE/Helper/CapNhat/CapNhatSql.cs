using Microsoft.Data.SqlClient;
using System.Data;
using System.Text.RegularExpressions;

namespace BE.Helper.CapNhat
{
    /// <summary>Một dòng dbo.SystemReleases</summary>
    public sealed class BanPhatHanh
    {
        public int Id { get; set; }
        public string Version { get; set; } = "";
        public string UpdateScope { get; set; } = "";
        public bool HasBackend { get; set; }
        public bool HasFrontend { get; set; }
        public string? PackageFileName { get; set; }
        public string? PackagePath { get; set; }
        public long? PackageSize { get; set; }
        public string? ChecksumSha256 { get; set; }
        public string Status { get; set; } = "";
        public bool IsCurrent { get; set; }
        public string? ReleaseFolder { get; set; }
        public string? ReleaseNotes { get; set; }
        public DateTime CreatedAt { get; set; }
        public string? CreatedBy { get; set; }
        public DateTime? DeployedAt { get; set; }
        public string? DeployedBy { get; set; }
        public DateTime? RolledBackAt { get; set; }
        public string? RolledBackBy { get; set; }
        public string? ErrorLog { get; set; }
        /// <summary>Gói thô BE / FE / wwwroot (null = gói chuẩn có manifest)</summary>
        public string? LoaiGoi { get; set; }
        // tính thêm cho giao diện
        public bool CoThuMuc { get; set; }
        public bool CoGoi { get; set; }
    }

    public sealed class DongNhatKy
    {
        public long Id { get; set; }
        public int? ReleaseId { get; set; }
        public string Action { get; set; } = "";
        public int? Step { get; set; }
        public string Level { get; set; } = "";
        public string Message { get; set; } = "";
        public string? Actor { get; set; }
        public string? ClientIp { get; set; }
        public DateTime CreatedAt { get; set; }
    }

    /// <summary>
    /// 11/12/2026 — đọc/ghi 3 bảng SystemReleases / SystemReleaseLogs / SystemReleaseMigrations bằng ADO (KHÔNG thuộc EF — không đổi DBContent).
    /// Chuỗi kết nối = ConnectionStrings:DatabaseContext của BE (giải «sb1:»/«sb2:»/dạng cũ như ConfigService) — không ghi ra đâu.
    /// </summary>
    public sealed class CapNhatSql
    {
        private readonly string? _chuoi;
        private readonly string? _loiChuoi;
        public CapNhatSql(IConfiguration cfg)
        {
            try
            {
                var (_, giaTri) = ENCRYPT.KetNoiDong.ChonMacDinh(cfg.GetSection("ConnectionStrings").GetChildren().Select(c => (c.Key, c.Value)));
                if (giaTri == null) { _loiChuoi = "appsettings.json thiếu ConnectionStrings:DatabaseContext."; return; }
                _chuoi = new ENCRYPT.EncryptDecrypt(null!, cfg["License:Key"]!).DecryptText(giaTri);
            }
            catch (Exception ex) { _loiChuoi = "Không giải được chuỗi kết nối: " + ex.Message; }
        }

        public bool CoKetNoi => _chuoi != null;
        /// <summary>12/12/2026 — lịch triển khai tự động gửi chuông (job nền, không người dùng → không cần SESSION_CONTEXT)</summary>
        internal string? ChuoiKetNoi => _chuoi;
        public string? TenCsdl { get { try { return _chuoi == null ? null : new SqlConnectionStringBuilder(_chuoi).InitialCatalog; } catch { return null; } } }

        private SqlConnection Mo()
        {
            if (_chuoi == null) throw new InvalidOperationException(_loiChuoi ?? "Chưa có chuỗi kết nối.");
            var k = new SqlConnection(_chuoi);
            k.Open();
            return k;
        }

        private static SqlCommand Lenh(SqlConnection k, string sql, params (string Ten, object? GiaTri)[] ts)
        {
            var c = k.CreateCommand();
            c.CommandText = sql;
            c.CommandTimeout = 60;
            foreach (var (ten, gt) in ts) c.Parameters.AddWithValue(ten, gt ?? DBNull.Value);
            return c;
        }

        /// <summary>Kiểm kết nối SQL + đủ bảng. Trả null nếu đạt, ngược lại lời lỗi.</summary>
        public async Task<string?> KiemAsync(CancellationToken huy = default)
        {
            try
            {
                using var k = Mo();
                using var c = Lenh(k, "SELECT CASE WHEN OBJECT_ID(N'dbo.SystemReleases', N'U') IS NOT NULL AND OBJECT_ID(N'dbo.SystemReleaseLogs', N'U') IS NOT NULL AND OBJECT_ID(N'dbo.SystemReleaseMigrations', N'U') IS NOT NULL THEN 1 ELSE 0 END");
                c.CommandTimeout = 10;
                var co = Convert.ToInt32(await c.ExecuteScalarAsync(huy));
                return co == 1 ? null : "CSDL chưa có bảng SystemReleases — chạy DOCUMENTS/HeThong/capnhat_hethong_systemreleases_11-12.sql.";
            }
            catch (Exception ex) { return "Không kết nối được SQL Server: " + ex.Message; }
        }

        /// <summary>SELECT 1 nhanh (dùng cho /health)</summary>
        public async Task<string?> PingAsync(CancellationToken huy = default)
        {
            try { using var k = Mo(); using var c = Lenh(k, "SELECT 1"); c.CommandTimeout = 5; await c.ExecuteScalarAsync(huy); return null; }
            catch (Exception ex) { return ex.Message; }
        }

        private const string COT = "Id, Version, UpdateScope, HasBackend, HasFrontend, PackageFileName, PackagePath, PackageSize, ChecksumSha256, Status, IsCurrent, ReleaseFolder, ReleaseNotes, CreatedAt, CreatedBy, DeployedAt, DeployedBy, RolledBackAt, RolledBackBy, ErrorLog, ManifestJson";
        private static BanPhatHanh Doc(SqlDataReader r) => new()
        {
            Id = r.GetInt32(0), Version = r.GetString(1), UpdateScope = r.GetString(2), HasBackend = r.GetBoolean(3), HasFrontend = r.GetBoolean(4),
            PackageFileName = r.IsDBNull(5) ? null : r.GetString(5), PackagePath = r.IsDBNull(6) ? null : r.GetString(6), PackageSize = r.IsDBNull(7) ? null : r.GetInt64(7),
            ChecksumSha256 = r.IsDBNull(8) ? null : r.GetString(8), Status = r.GetString(9), IsCurrent = r.GetBoolean(10), ReleaseFolder = r.IsDBNull(11) ? null : r.GetString(11),
            ReleaseNotes = r.IsDBNull(12) ? null : r.GetString(12), CreatedAt = r.GetDateTime(13), CreatedBy = r.IsDBNull(14) ? null : r.GetString(14),
            DeployedAt = r.IsDBNull(15) ? null : r.GetDateTime(15), DeployedBy = r.IsDBNull(16) ? null : r.GetString(16),
            RolledBackAt = r.IsDBNull(17) ? null : r.GetDateTime(17), RolledBackBy = r.IsDBNull(18) ? null : r.GetString(18), ErrorLog = r.IsDBNull(19) ? null : r.GetString(19),
            LoaiGoi = r.IsDBNull(20) ? null : DocLoaiGoi(r.GetString(20)),
        };
        private static string? DocLoaiGoi(string json)
        {
            try { using var d = System.Text.Json.JsonDocument.Parse(json); return d.RootElement.TryGetProperty("loaiGoi", out var p) && p.ValueKind == System.Text.Json.JsonValueKind.String ? p.GetString() : null; }
            catch { return null; }
        }

        public async Task<int> ThemAsync(BanPhatHanh b, string? manifestJson)
        {
            using var k = Mo();
            using var c = Lenh(k, @"INSERT dbo.SystemReleases (Version, UpdateScope, HasBackend, HasFrontend, PackageFileName, PackagePath, PackageSize, ChecksumSha256, Status, ReleaseFolder, ReleaseNotes, ManifestJson, CreatedBy)
                                    OUTPUT INSERTED.Id VALUES (@v, @s, @hb, @hf, @pf, @pp, @ps, @ck, @st, @rf, @rn, @mj, @cb)",
                ("@v", b.Version), ("@s", b.UpdateScope), ("@hb", b.HasBackend), ("@hf", b.HasFrontend), ("@pf", b.PackageFileName), ("@pp", b.PackagePath), ("@ps", b.PackageSize),
                ("@ck", b.ChecksumSha256), ("@st", b.Status), ("@rf", b.ReleaseFolder), ("@rn", b.ReleaseNotes), ("@mj", manifestJson), ("@cb", b.CreatedBy));
            return Convert.ToInt32(await c.ExecuteScalarAsync());
        }

        public async Task<BanPhatHanh?> LayAsync(int id)
        {
            using var k = Mo();
            using var c = Lenh(k, $"SELECT {COT} FROM dbo.SystemReleases WHERE Id = @id", ("@id", id));
            using var r = await c.ExecuteReaderAsync();
            return await r.ReadAsync() ? Doc(r) : null;
        }

        public async Task<BanPhatHanh?> HienTaiAsync()
        {
            using var k = Mo();
            using var c = Lenh(k, $"SELECT TOP 1 {COT} FROM dbo.SystemReleases WHERE IsCurrent = 1");
            using var r = await c.ExecuteReaderAsync();
            return await r.ReadAsync() ? Doc(r) : null;
        }

        public async Task<List<BanPhatHanh>> DanhSachAsync(int top = 100)
        {
            var ds = new List<BanPhatHanh>();
            using var k = Mo();
            using var c = Lenh(k, $"SELECT TOP (@t) {COT} FROM dbo.SystemReleases ORDER BY Id DESC", ("@t", top));
            using var r = await c.ExecuteReaderAsync();
            while (await r.ReadAsync()) ds.Add(Doc(r));
            return ds;
        }

        public async Task DatTrangThaiAsync(int id, string trangThai, string? loi = null, string? thuMuc = null, bool xoaLoi = false)
        {
            using var k = Mo();
            using var c = Lenh(k, @"UPDATE dbo.SystemReleases SET Status = @st,
                                        ErrorLog = CASE WHEN @xl = 1 THEN NULL WHEN @loi IS NULL THEN ErrorLog ELSE LEFT(@loi, 30000) END,
                                        ReleaseFolder = COALESCE(@rf, ReleaseFolder)
                                    WHERE Id = @id", ("@st", trangThai), ("@loi", loi), ("@rf", thuMuc), ("@id", id), ("@xl", xoaLoi ? 1 : 0));
            await c.ExecuteNonQueryAsync();
        }

        /// <summary>Đặt bản đang chạy (một giao dịch): bản cũ hết IsCurrent; nếu là rollback thì bản cũ chuyển RolledBack.</summary>
        public async Task DatHienTaiAsync(int id, string nguoi, int? banCuRollback)
        {
            using var k = Mo();
            using var gd = k.BeginTransaction(IsolationLevel.Serializable);
            try
            {
                using (var c = Lenh(k, @"UPDATE dbo.SystemReleases SET IsCurrent = 0 WHERE IsCurrent = 1 AND Id <> @id;
                                         UPDATE dbo.SystemReleases SET IsCurrent = 1, Status = N'Active', DeployedAt = SYSDATETIME(), DeployedBy = @n, ErrorLog = NULL WHERE Id = @id;", ("@id", id), ("@n", nguoi)))
                { c.Transaction = gd; await c.ExecuteNonQueryAsync(); }
                if (banCuRollback.HasValue)
                    using (var c = Lenh(k, "UPDATE dbo.SystemReleases SET Status = N'RolledBack', RolledBackAt = SYSDATETIME(), RolledBackBy = @n WHERE Id = @id", ("@id", banCuRollback.Value), ("@n", nguoi)))
                    { c.Transaction = gd; await c.ExecuteNonQueryAsync(); }
                gd.Commit();
            }
            catch { gd.Rollback(); throw; }
        }

        /// <summary>Cài tại chỗ — sau khi hoàn tác: các bản đã hoàn tác → RolledBack; bản đích (nếu có) → Active + IsCurrent (giữ DeployedAt cũ).</summary>
        public async Task SauHoanTacAsync(List<int> daHoanTac, int? hienTai, string nguoi)
        {
            using var k = Mo();
            using var gd = k.BeginTransaction(IsolationLevel.Serializable);
            try
            {
                foreach (var id in daHoanTac)
                    using (var c = Lenh(k, "UPDATE dbo.SystemReleases SET Status = N'RolledBack', IsCurrent = 0, RolledBackAt = SYSDATETIME(), RolledBackBy = @n WHERE Id = @id", ("@id", id), ("@n", nguoi)))
                    { c.Transaction = gd; await c.ExecuteNonQueryAsync(); }
                using (var c = Lenh(k, "UPDATE dbo.SystemReleases SET IsCurrent = 0 WHERE IsCurrent = 1" + (hienTai.HasValue ? " AND Id <> @id" : ""), ("@id", hienTai)))
                { c.Transaction = gd; await c.ExecuteNonQueryAsync(); }
                if (hienTai.HasValue)
                    using (var c = Lenh(k, "UPDATE dbo.SystemReleases SET IsCurrent = 1, Status = N'Active' WHERE Id = @id", ("@id", hienTai.Value)))
                    { c.Transaction = gd; await c.ExecuteNonQueryAsync(); }
                gd.Commit();
            }
            catch { gd.Rollback(); throw; }
        }

        public async Task GhiNhatKyAsync(int? releaseId, string hanhDong, int? buoc, string muc, string noiDung, string? nguoi, string? ip)
        {
            try
            {
                using var k = Mo();
                using var c = Lenh(k, "INSERT dbo.SystemReleaseLogs (ReleaseId, Action, Step, Level, Message, Actor, ClientIp) VALUES (@r, @a, @s, @l, @m, @n, @ip)",
                    ("@r", releaseId), ("@a", hanhDong), ("@s", buoc.HasValue ? (byte)buoc.Value : null), ("@l", muc), ("@m", noiDung), ("@n", nguoi), ("@ip", ip));
                c.CommandTimeout = 15;
                await c.ExecuteNonQueryAsync();
            }
            catch { /* nhật ký SQL lỗi không được làm hỏng thao tác — vẫn còn tệp nhật ký Logs/Deployments */ }
        }

        public async Task<List<DongNhatKy>> NhatKyAsync(int? releaseId, int top = 2000)
        {
            var ds = new List<DongNhatKy>();
            using var k = Mo();
            using var c = Lenh(k, @"SELECT TOP (@t) Id, ReleaseId, Action, Step, Level, Message, Actor, ClientIp, CreatedAt FROM dbo.SystemReleaseLogs
                                    WHERE (@r IS NULL AND ReleaseId IS NULL) OR ReleaseId = @r ORDER BY Id DESC", ("@t", top), ("@r", releaseId));
            using var r = await c.ExecuteReaderAsync();
            while (await r.ReadAsync())
                ds.Add(new DongNhatKy
                {
                    Id = r.GetInt64(0), ReleaseId = r.IsDBNull(1) ? null : r.GetInt32(1), Action = r.GetString(2), Step = r.IsDBNull(3) ? null : r.GetByte(3),
                    Level = r.GetString(4), Message = r.GetString(5), Actor = r.IsDBNull(6) ? null : r.GetString(6), ClientIp = r.IsDBNull(7) ? null : r.GetString(7), CreatedAt = r.GetDateTime(8)
                });
            ds.Reverse();
            return ds;
        }

        /// <summary>Chạy các script SQL của gói (tách theo GO) trong MỘT giao dịch; script đã chạy (cùng tên + SHA-256) thì bỏ qua.
        /// Script phải tương thích ngược (CREATE OR ALTER, thêm cột NULL…) vì bản cũ vẫn chạy song song đến khi chuyển luồng.</summary>
        public async Task<List<string>> ChayScriptAsync(int releaseId, IReadOnlyList<(string Ten, string NoiDung, string Sha)> ds, string nguoi, Action<string> ghi, CancellationToken huy)
        {
            var daChay = new List<string>();
            if (ds.Count == 0) return daChay;
            using var k = Mo();
            using var gd = k.BeginTransaction();
            try
            {
                foreach (var (ten, noiDung, sha) in ds)
                {
                    using (var kt = Lenh(k, "SELECT COUNT(1) FROM dbo.SystemReleaseMigrations WHERE ScriptName = @n AND ChecksumSha256 = @h", ("@n", ten), ("@h", sha)))
                    {
                        kt.Transaction = gd;
                        if (Convert.ToInt32(await kt.ExecuteScalarAsync(huy)) > 0) { ghi("  · bỏ qua (đã chạy trước): " + ten); continue; }
                    }
                    var lo = Regex.Split(noiDung, @"^\s*GO\s*(?:--.*)?$", RegexOptions.Multiline | RegexOptions.IgnoreCase).Where(x => !string.IsNullOrWhiteSpace(x)).ToList();
                    ghi($"  · chạy {ten} ({lo.Count} khối)");
                    foreach (var khoi in lo)
                    {
                        using var c = Lenh(k, khoi);
                        c.Transaction = gd;
                        c.CommandTimeout = 600;
                        await c.ExecuteNonQueryAsync(huy);
                    }
                    using (var g = Lenh(k, "INSERT dbo.SystemReleaseMigrations (ReleaseId, ScriptName, ChecksumSha256, AppliedBy) VALUES (@r, @n, @h, @b)", ("@r", releaseId), ("@n", ten), ("@h", sha), ("@b", nguoi)))
                    { g.Transaction = gd; await g.ExecuteNonQueryAsync(huy); }
                    daChay.Add(ten);
                }
                gd.Commit();
                return daChay;
            }
            catch
            {
                try { gd.Rollback(); } catch { }
                throw;
            }
        }
    }
}
