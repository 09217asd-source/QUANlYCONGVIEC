using System.Diagnostics;
using System.Runtime.InteropServices;
using Microsoft.Data.SqlClient;

namespace BE.Helper.LuuTru
{
    /// <summary>
    /// 15/12/2026 — ĐỢT 1 «Quản lý Kho Lưu Trữ &amp; Hiệu Năng Máy Chủ» (CHỈ ĐỌC). Thiết kế: DOCUMENTS/HeThong/ThietKe_LuuTru_DiDong_GiamSatMayChu_15-12.md
    /// Tài khoản SQL của BE (db_owner, không VIEW SERVER STATE) không đọc được sys.dm_os_* → CPU / RAM / ổ đĩa đo từ chính tiến trình BE
    /// (cùng máy chủ Windows). Số liệu CSDL lấy từ sys.database_files / sys.dm_db_partition_stats (quyền trong CSDL).
    /// Không ghi gì vào CSDL hay đĩa. Truy vấn nặng (theo năm, quét thư mục tệp) chỉ chạy khi bấm nút + nhớ tạm.
    /// </summary>
    public sealed class GiamSatMayChu
    {
        private readonly string? _chuoi;
        private readonly string _wwwroot;
        public GiamSatMayChu(string? chuoiKetNoi, string wwwroot) { _chuoi = chuoiKetNoi; _wwwroot = wwwroot; }

        // ===== Máy chủ =====
        [StructLayout(LayoutKind.Sequential)] private struct FILETIME { public uint Lo, Hi; public ulong V => ((ulong)Hi << 32) | Lo; }
        [DllImport("kernel32.dll", SetLastError = true)] private static extern bool GetSystemTimes(out FILETIME idle, out FILETIME kernel, out FILETIME user);
        [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Auto)]
        private class MEMSTATUS
        {
            public uint dwLength = (uint)Marshal.SizeOf(typeof(MEMSTATUS)); public uint dwMemoryLoad;
            public ulong ullTotalPhys, ullAvailPhys, ullTotalPageFile, ullAvailPageFile, ullTotalVirtual, ullAvailVirtual, ullAvailExtendedVirtual;
        }
        [DllImport("kernel32.dll", CharSet = CharSet.Auto, SetLastError = true)] private static extern bool GlobalMemoryStatusEx([In, Out] MEMSTATUS m);

        private static async Task<double?> CpuAsync()
        {
            if (!OperatingSystem.IsWindows()) return null;
            try
            {
                if (!GetSystemTimes(out var i1, out var k1, out var u1)) return null;
                await Task.Delay(500);
                if (!GetSystemTimes(out var i2, out var k2, out var u2)) return null;
                double idle = i2.V - i1.V, tong = (k2.V - k1.V) + (u2.V - u1.V);   // kernel đã gồm idle
                return tong <= 0 ? null : Math.Round(Math.Clamp((tong - idle) * 100.0 / tong, 0, 100), 1);
            }
            catch { return null; }
        }

        private static (long? tong, long? dung) Ram()
        {
            if (OperatingSystem.IsWindows())
            {
                try { var m = new MEMSTATUS(); if (GlobalMemoryStatusEx(m)) return ((long)m.ullTotalPhys, (long)(m.ullTotalPhys - m.ullAvailPhys)); } catch { }
            }
            try { var g = GC.GetGCMemoryInfo(); return (g.TotalAvailableMemoryBytes, null); } catch { return (null, null); }
        }

        public async Task<object> TongQuanAsync(CancellationToken huy)
        {
            var cpuTask = CpuAsync();
            var (ramTong, ramDung) = Ram();
            var p = Process.GetCurrentProcess();
            var o = Environment.GetEnvironmentVariable("SystemDrive");
            var dia = DriveInfo.GetDrives().Where(d => { try { return d.IsReady && d.DriveType == DriveType.Fixed && d.TotalSize > 0; } catch { return false; } })
                .Select(d => new { Ten = d.Name, Nhan = SafeLabel(d), Tong = d.TotalSize, Trong = d.AvailableFreeSpace, Dung = d.TotalSize - d.AvailableFreeSpace })
                .Where(d => OperatingSystem.IsWindows() || d.Ten == "/" || d.Ten.StartsWith("/System/Volumes/Data"))
                .ToList();
            object? csdl = null; string? loiCsdl = null;
            try { csdl = await CsdlAsync(huy); } catch (Exception ex) { loiCsdl = ex.Message; }
            return new
            {
                MayChu = new
                {
                    Ten = Environment.MachineName,
                    HeDieuHanh = RuntimeInformation.OSDescription,
                    SoLoi = Environment.ProcessorCount,
                    Cpu = await cpuTask,
                    RamTong = ramTong, RamDung = ramDung,
                    UptimeMayGiay = Environment.TickCount64 / 1000,
                    UptimeBeGiay = (long)(DateTime.Now - p.StartTime).TotalSeconds,
                    RamBe = p.WorkingSet64,
                    ThuMucBe = AppContext.BaseDirectory,
                },
                ODia = dia,
                Csdl = csdl, LoiCsdl = loiCsdl,
                Luc = DateTime.Now,
            };
        }

        private static string? SafeLabel(DriveInfo d) { try { return d.VolumeLabel; } catch { return null; } }

        private SqlConnection Mo()
        {
            if (string.IsNullOrEmpty(_chuoi)) throw new InvalidOperationException("Chưa có chuỗi kết nối CSDL.");
            // Đọc thống kê hệ thống của CSDL (không phải dữ liệu nghiệp vụ) — không cần SESSION_CONTEXT người dùng
            var k = new SqlConnection(_chuoi); k.Open(); return k;
        }

        private async Task<object> CsdlAsync(CancellationToken huy)
        {
            using var k = Mo();
            var tep = new List<object>(); var top = new List<object>(); object? bk = null; string ten = k.Database; long tongDuLieu = 0;
            using (var c = new SqlCommand(@"SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
SELECT name, type_desc, physical_name, CAST(size AS bigint)*8192, CAST(FILEPROPERTY(name,'SpaceUsed') AS bigint)*8192, max_size, growth, is_percent_growth FROM sys.database_files;
SELECT TOP 10 s.name+'.'+t.name, SUM(CASE WHEN p.index_id<2 THEN p.row_count ELSE 0 END), SUM(p.reserved_page_count)*8192,
       MAX(CASE WHEN t.name LIKE '[_]bk%' THEN 1 ELSE 0 END)
FROM sys.dm_db_partition_stats p JOIN sys.tables t ON t.object_id=p.object_id JOIN sys.schemas s ON s.schema_id=t.schema_id
GROUP BY s.name,t.name ORDER BY SUM(p.reserved_page_count) DESC;
SELECT COUNT(DISTINCT t.object_id), ISNULL(SUM(p.reserved_page_count),0)*8192 FROM sys.dm_db_partition_stats p JOIN sys.tables t ON t.object_id=p.object_id WHERE t.name LIKE '[_]bk%';
SELECT ISNULL(SUM(reserved_page_count),0)*8192, (SELECT COUNT(*) FROM sys.tables) FROM sys.dm_db_partition_stats;", k) { CommandTimeout = 60 })
            using (var r = await c.ExecuteReaderAsync(huy))
            {
                while (await r.ReadAsync(huy))
                    tep.Add(new { Ten = r.GetString(0), Loai = r.GetString(1) == "LOG" ? "LOG" : "DATA", DuongDan = r.GetString(2), KichThuoc = r.GetInt64(3), DaDung = r.IsDBNull(4) ? (long?)null : r.GetInt64(4), TangTruong = r.GetInt32(6), TangTheoPhanTram = r.GetBoolean(7) });
                await r.NextResultAsync(huy);
                while (await r.ReadAsync(huy))
                    top.Add(new { Bang = r.GetString(0), SoDong = r.GetInt64(1), KichThuoc = r.GetInt64(2), LaSaoLuu = r.GetInt32(3) == 1 });
                await r.NextResultAsync(huy);
                if (await r.ReadAsync(huy)) bk = new { SoBang = r.GetInt32(0), KichThuoc = r.GetInt64(1) };
                await r.NextResultAsync(huy);
                int soBang = 0;
                if (await r.ReadAsync(huy)) { tongDuLieu = r.GetInt64(0); soBang = r.GetInt32(1); }
                return new { Ten = ten, Tep = tep, Top = top, SaoLuuThuCong = bk, TongDuLieu = tongDuLieu, SoBang = soBang };
            }
        }

        // ===== Theo năm (bấm nút) =====
        private static readonly SemaphoreSlim _khoaNam = new(1, 1);
        private static (DateTime luc, object kq)? _nhoNam;
        private static readonly string[] COT_UU_TIEN = { "NgayTao", "Date", "Ngay", "ThoiGian", "Luc", "NgayChamCong", "TuNgay", "NgayLap", "NgayGui" };

        public async Task<object> TheoNamAsync(bool tinhLai, CancellationToken huy)
        {
            if (!tinhLai && _nhoNam is { } n && DateTime.Now - n.luc < TimeSpan.FromMinutes(15)) return n.kq;
            if (!await _khoaNam.WaitAsync(0, huy)) throw new InvalidOperationException("Đang tính ở một phiên khác — thử lại sau ít giây.");
            try
            {
                var sw = Stopwatch.StartNew();
                using var k = Mo();
                var bang = new List<(string ten, long dong, long kt, string? cot)>();
                using (var c = new SqlCommand(@"SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
SELECT t.name, SUM(CASE WHEN p.index_id<2 THEN p.row_count ELSE 0 END), SUM(p.reserved_page_count)*8192,
  (SELECT STRING_AGG(c.name, ',') FROM sys.columns c JOIN sys.types ty ON ty.user_type_id=c.user_type_id
    WHERE c.object_id=t.object_id AND ty.name IN ('datetime','datetime2','date','smalldatetime','datetimeoffset'))
FROM sys.dm_db_partition_stats p JOIN sys.tables t ON t.object_id=p.object_id
WHERE t.schema_id=1 AND t.name NOT LIKE '[_]bk%' GROUP BY t.object_id, t.name", k) { CommandTimeout = 60 })
                using (var r = await c.ExecuteReaderAsync(huy))
                    while (await r.ReadAsync(huy))
                    {
                        var cots = r.IsDBNull(3) ? Array.Empty<string>() : r.GetString(3).Split(',');
                        bang.Add((r.GetString(0), r.GetInt64(1), r.GetInt64(2), COT_UU_TIEN.FirstOrDefault(u => cots.Contains(u, StringComparer.OrdinalIgnoreCase))));
                    }
                var nam = new Dictionary<string, (long dong, double kt)>();
                var chiTiet = new List<object>();
                long dongNho = 0, ktNho = 0, ktKhongNgay = 0;
                foreach (var b in bang)
                {
                    huy.ThrowIfCancellationRequested();
                    if (b.cot == null) { ktKhongNgay += b.kt; continue; }
                    if (b.dong < 500) { dongNho += b.dong; ktNho += b.kt; continue; }
                    var d = new Dictionary<string, long>();
                    using (var c = new SqlCommand($"SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED; SELECT YEAR([{b.cot}]), COUNT_BIG(*) FROM dbo.[{b.ten.Replace("]", "]]")}] GROUP BY YEAR([{b.cot}])", k) { CommandTimeout = 120 })
                    using (var r = await c.ExecuteReaderAsync(huy))
                        while (await r.ReadAsync(huy)) d[r.IsDBNull(0) ? "?" : r.GetInt32(0).ToString()] = r.GetInt64(1);
                    var tong = Math.Max(1, d.Values.Sum());
                    foreach (var (y, v) in d)
                    {
                        var cu = nam.TryGetValue(y, out var x) ? x : (0, 0);
                        nam[y] = (cu.dong + v, cu.kt + (double)b.kt * v / tong);
                    }
                    chiTiet.Add(new { Bang = b.ten, Cot = b.cot, SoDong = b.dong, KichThuoc = b.kt, TheoNam = d });
                }
                // tệp đính kèm theo năm (số ghi trong CSDL — vw_HT_HOSO_TEP)
                var tep = new List<object>(); string? loiTep = null;
                try
                {
                    using var c = new SqlCommand(@"SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
IF OBJECT_ID('dbo.vw_HT_HOSO_TEP') IS NOT NULL
SELECT YEAR(NgayTao), Nguon, COUNT(*), SUM(CAST(ISNULL(DoLon,0) AS bigint)) FROM dbo.vw_HT_HOSO_TEP WHERE KieuLuu='DUONGDAN' GROUP BY YEAR(NgayTao), Nguon", k) { CommandTimeout = 120 };
                    using var r = await c.ExecuteReaderAsync(huy);
                    while (await r.ReadAsync(huy)) tep.Add(new { Nam = r.IsDBNull(0) ? "?" : r.GetInt32(0).ToString(), Nguon = r.IsDBNull(1) ? "?" : r.GetString(1), SoTep = r.GetInt32(2), KichThuoc = r.GetInt64(3) });
                }
                catch (Exception ex) { loiTep = ex.Message; }
                var kq = new
                {
                    TheoNam = nam.OrderBy(x => x.Key).Select(x => new { Nam = x.Key, SoDong = x.Value.dong, KichThuoc = (long)x.Value.kt }).ToList(),
                    Bang = chiTiet,
                    BangNho = new { SoDong = dongNho, KichThuoc = ktNho },
                    KhongCotNgay = ktKhongNgay,
                    Tep = tep, LoiTep = loiTep,
                    NamHienTai = DateTime.Now.Year,
                    Luc = DateTime.Now, ThoiGianMs = sw.ElapsedMilliseconds,
                };
                _nhoNam = (DateTime.Now, kq);
                return kq;
            }
            finally { _khoaNam.Release(); }
        }

        // ===== Quét thư mục tệp (bấm nút) =====
        private static readonly SemaphoreSlim _khoaQuet = new(1, 1);
        private static (DateTime luc, object kq)? _nhoQuet;

        public async Task<object> QuetTepAsync(bool tinhLai, CancellationToken huy)
        {
            if (!tinhLai && _nhoQuet is { } n && DateTime.Now - n.luc < TimeSpan.FromMinutes(30)) return n.kq;
            if (!await _khoaQuet.WaitAsync(0, huy)) throw new InvalidOperationException("Đang quét ở một phiên khác — thử lại sau.");
            try
            {
                var goc = Path.Combine(_wwwroot, "Files");
                if (!Directory.Exists(goc)) throw new InvalidOperationException("Không thấy thư mục tệp " + goc);
                var sw = Stopwatch.StartNew();
                using var han = CancellationTokenSource.CreateLinkedTokenSource(huy); han.CancelAfter(TimeSpan.FromMinutes(2));
                var kq = await Task.Run(() =>
                {
                    var tm = new Dictionary<(string, int), (long so, long kt)>();
                    long soTep = 0, tong = 0; bool cat = false;
                    var opt = new EnumerationOptions { RecurseSubdirectories = true, IgnoreInaccessible = true, AttributesToSkip = FileAttributes.ReparsePoint };
                    try
                    {
                        foreach (var f in new DirectoryInfo(goc).EnumerateFiles("*", opt))
                        {
                            if ((++soTep & 1023) == 0 && han.IsCancellationRequested) { cat = true; break; }
                            var rel = Path.GetRelativePath(goc, f.FullName);
                            var i = rel.IndexOfAny(new[] { '\\', '/' });
                            var thuMuc = i > 0 ? rel[..i] : "(gốc)";
                            var key = (thuMuc, f.LastWriteTime.Year);
                            var cu = tm.TryGetValue(key, out var x) ? x : (0, 0);
                            tm[key] = (cu.so + 1, cu.kt + f.Length); tong += f.Length;
                        }
                    }
                    catch (OperationCanceledException) { cat = true; }
                    return new
                    {
                        ThuMucGoc = goc, SoTep = soTep, TongKichThuoc = tong, BiCat = cat,
                        TheoThuMuc = tm.Select(x => new { ThuMuc = x.Key.Item1, Nam = x.Key.Item2, SoTep = x.Value.so, KichThuoc = x.Value.kt })
                                       .OrderByDescending(x => x.KichThuoc).ToList(),
                        Luc = DateTime.Now, ThoiGianMs = sw.ElapsedMilliseconds,
                    };
                }, CancellationToken.None);
                _nhoQuet = (DateTime.Now, kq);
                return kq;
            }
            finally { _khoaQuet.Release(); }
        }
    }
}
