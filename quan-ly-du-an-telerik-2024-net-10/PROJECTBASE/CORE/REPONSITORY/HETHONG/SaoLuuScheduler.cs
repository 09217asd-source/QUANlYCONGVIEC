using Microsoft.AspNetCore.Hosting;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;
using System.Data;

namespace REPONSITORY.HETHONG
{
    /// <summary>
    /// 14/12/2026 (Đợt 0 — sao lưu): job nền «saoluu» mỗi 5 phút gọi dbo.sp_HT_SaoLuu 'TUDONG' — thủ tục tự quyết bản đầy đủ hằng ngày (xoay vòng 7 ngày
    /// + 4 tuần) và sao lưu log mỗi 15 phút, ghi HT_SAOLUU_NHATKY. Cấu hình lịch / thư mục ở HT_CAUHINH_CHUNG 'SAOLUU' (SQL: DOCUMENTS/HeThong/Dot0_BaoMat/saoluu_tudong_14-12.sql).
    /// Job «saoluu-tep»: mỗi ngày (từ 1 giờ 30) chép tệp MỚI / ĐÃ ĐỔI trong wwwroot/Files của BE sang "SaoLuu:ThuMucTep" (ổ khác / máy khác / NAS) —
    /// không xoá ở đích (tệp lỡ xoá ở nguồn vẫn còn bản sao). Trống = không chép tệp.
    /// Tắt cả hai: appsettings "SaoLuu:Bat": false. Chạy dưới KhoaJob (một máy một lúc + HT_JOB_NHATKY).
    /// </summary>
    public class SaoLuuScheduler : BackgroundService
    {
        private readonly IServiceScopeFactory _scope; private readonly IConfiguration _config; private readonly ILogger<SaoLuuScheduler> _log;
        private readonly IWebHostEnvironment _env;
        private DateTime _ngayChepTep = DateTime.MinValue;
        public SaoLuuScheduler(IServiceScopeFactory scope, IConfiguration config, ILogger<SaoLuuScheduler> log, IWebHostEnvironment env)
        { _scope = scope; _config = config; _log = log; _env = env; }

        protected override async Task ExecuteAsync(CancellationToken stop)
        {
            if (string.Equals(_config["SaoLuu:Bat"], "false", StringComparison.OrdinalIgnoreCase)) return;
            try { await Task.Delay(TimeSpan.FromMinutes(2), stop); } catch (TaskCanceledException) { return; }
            while (!stop.IsCancellationRequested)
            {
                try { using var s = _scope.CreateScope(); KhoaJob.Chay(s.ServiceProvider, "saoluu", () => SaoLuuCsdl(s.ServiceProvider)); }
                catch (Exception ex) { _log.LogError(ex, "Sao lưu CSDL lỗi"); }
                try
                {
                    var bay = DateTime.Now;
                    var dich = _config["SaoLuu:ThuMucTep"];
                    if (!string.IsNullOrWhiteSpace(dich) && _ngayChepTep != bay.Date && (bay.Hour > 1 || (bay.Hour == 1 && bay.Minute >= 30)))
                    {
                        using var s = _scope.CreateScope();
                        if (KhoaJob.Chay(s.ServiceProvider, "saoluu-tep", () => ChepTep(dich!))) _ngayChepTep = bay.Date;
                    }
                }
                catch (Exception ex) { _log.LogError(ex, "Sao lưu thư mục tệp lỗi"); }
                try { await Task.Delay(TimeSpan.FromMinutes(5), stop); } catch (TaskCanceledException) { return; }
            }
        }

        private void SaoLuuCsdl(IServiceProvider sp)
        {
            var enc = sp.GetRequiredService<ENCRYPT.IEncryptDecrypt>();
            using var cn = new SqlConnection(enc.DecryptText(_config.GetConnectionString("DatabaseContext")));
            cn.Open();
            using var cmd = new SqlCommand("dbo.sp_HT_SaoLuu", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 3600 };
            cmd.Parameters.AddWithValue("@iLenh", "TUDONG");
            var loi = new List<string>();
            using (var rd = cmd.ExecuteReader())
            {
                do { while (rd.Read()) if (rd.FieldCount >= 4) loi.Add($"{rd[0]} {rd[1]}: {rd[3]}"); } while (rd.NextResult());
            }
            if (loi.Count > 0) throw new Exception("Sao lưu lỗi — " + string.Join(" | ", loi));
        }

        /// <summary>Chép tăng dần: tệp chưa có ở đích, hoặc khác kích thước / mới hơn. Trả về chuỗi tóm tắt qua nhật ký.</summary>
        private void ChepTep(string dich)
        {
            var nguon = Path.Combine(_env.WebRootPath ?? Path.Combine(_env.ContentRootPath, "wwwroot"), "Files");
            if (!Directory.Exists(nguon)) return;
            var dichFiles = Path.Combine(dich, "Files");
            Directory.CreateDirectory(dichFiles);
            int chep = 0, loi = 0; long byteChep = 0; string? loiDau = null;
            foreach (var f in Directory.EnumerateFiles(nguon, "*", new EnumerationOptions { RecurseSubdirectories = true, IgnoreInaccessible = true }))
            {
                try
                {
                    var tuongDoi = Path.GetRelativePath(nguon, f);
                    var d = Path.Combine(dichFiles, tuongDoi);
                    var fi = new FileInfo(f);
                    var di = new FileInfo(d);
                    if (di.Exists && di.Length == fi.Length && di.LastWriteTimeUtc >= fi.LastWriteTimeUtc) continue;
                    Directory.CreateDirectory(Path.GetDirectoryName(d)!);
                    File.Copy(f, d, true);
                    File.SetLastWriteTimeUtc(d, fi.LastWriteTimeUtc);
                    chep++; byteChep += fi.Length;
                }
                catch (Exception ex) { loi++; loiDau ??= ex.Message; }
            }
            _log.LogInformation("Sao lưu tệp: chép {Chep} tệp ({MB:0.0} MB), lỗi {Loi}", chep, byteChep / 1048576.0, loi);
            if (loi > 0) throw new Exception($"Chép {chep} tệp, lỗi {loi} tệp (đầu tiên: {loiDau})");
        }
    }
}
