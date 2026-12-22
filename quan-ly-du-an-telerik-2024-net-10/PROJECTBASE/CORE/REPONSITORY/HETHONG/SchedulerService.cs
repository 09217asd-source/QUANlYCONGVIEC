using Microsoft.AspNetCore.Hosting;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;
using REPONSITORY.HETHONG.CAIDATBAOMAT;
using REPONSITORY.QUANLYNHANSU.THONGTINNHANSU;

namespace REPONSITORY.HETHONG
{
    public class SchedulerService : IHostedService, IDisposable
    {
        private Timer _timerNotification;
        public IConfiguration _iconfiguration;
        private readonly IServiceScopeFactory _serviceScopeFactory;
        private IWebHostEnvironment _webHostEnvironment;

        public SchedulerService(
            IServiceScopeFactory serviceScopeFactory,
            IConfiguration iconfiguration,
            IWebHostEnvironment webHostEnvironment
        )
        {
            _serviceScopeFactory = serviceScopeFactory;
            _iconfiguration = iconfiguration;
            _webHostEnvironment = webHostEnvironment;
        }

        private void WriteLog(string action, bool isError)
        {
            var logPath = Path.Combine(_webHostEnvironment.WebRootPath, "Files\\JobLog.txt");
            if (!File.Exists(logPath)) File.Create(logPath);
            File.AppendAllLines(logPath, new[] { 
                string.Format("{0} {1} - {2}", 
                    DateTime.Now.ToString("dd/MM/yyyy HH:mm:ss"),
                    isError ? "[ERROR]" : "[INFO]", action) 
            });
        }

        public Task StartAsync(CancellationToken stoppingToken)
        {
            WriteLog("Khởi tạo job", false);
            _timerNotification = new Timer(RunJob, null, TimeSpan.Zero, TimeSpan.FromHours(1));

            return Task.CompletedTask;
        }

        private void RunJob(object state)
        {
            using(var scope = _serviceScopeFactory.CreateScope())
            {
                try
                {
                    var caiDatService = scope.ServiceProvider.GetService<ICAIDATBAOMATService>();
                    var caiDat = caiDatService.GetCaiDatBaoMat().Data;

                    //BACKUP DATABASE
                    if (caiDat.BackupTime == DateTime.Now.Hour)
                    {
                        var baoMatService = scope.ServiceProvider.GetService<ICAIDATBAOMATService>();
                        var dataResponse = baoMatService.BackupDatabase();
                        WriteLog("Backup database", dataResponse.Error);
                    }
                    //CLEAR LOG
                    if (DateTime.Now.Hour == 0)
                    {
                        var baoMatService = scope.ServiceProvider.GetService<ICAIDATBAOMATService>();
                        var dataResponse = baoMatService.ClearLog();
                        WriteLog("Clear log", dataResponse.Error);
                    }
                }
                catch { }
            }
        }

        public Task StopAsync(CancellationToken stoppingToken)
        {
            _timerNotification?.Change(Timeout.Infinite, 0);

            return Task.CompletedTask;
        }

        public void Dispose()
        {
            _timerNotification?.Dispose();
        }
    }

    /// <summary>
    /// Tự tính lương tháng trước, mỗi ngày một lần sau 1 giờ sáng (quy tắc ở TuDongTinhLuong).
    /// Tắt bằng appsettings: "TinhLuongTuDong": "0".
    /// </summary>
    public class PayrollSchedulerService : BackgroundService
    {
        private readonly IServiceScopeFactory _serviceScopeFactory;
        private readonly IConfiguration _configuration;
        private readonly ILogger<PayrollSchedulerService> _logger;
        private DateTime _ngayDaChay = DateTime.MinValue;

        public PayrollSchedulerService(IServiceScopeFactory serviceScopeFactory, IConfiguration configuration, ILogger<PayrollSchedulerService> logger)
        {
            _serviceScopeFactory = serviceScopeFactory;
            _configuration = configuration;
            _logger = logger;
        }

        protected override async Task ExecuteAsync(CancellationToken stoppingToken)
        {
            try
            {
                // Chờ hệ thống khởi động xong rồi mới chạy, sau đó mỗi giờ xem một lần
                await Task.Delay(TimeSpan.FromMinutes(5), stoppingToken);
                while (!stoppingToken.IsCancellationRequested)
                {
                    Chay(DateTime.Now);
                    await Task.Delay(TimeSpan.FromHours(1), stoppingToken);
                }
            }
            catch (OperationCanceledException) { }
        }

        private void Chay(DateTime bayGio)
        {
            var bat = _configuration["TinhLuongTuDong"];
            if (bat == "0" || string.Equals(bat, "false", StringComparison.OrdinalIgnoreCase)) return;
            if (bayGio.Hour < 1 || _ngayDaChay == bayGio.Date) return;

            try
            {
                using var scope = _serviceScopeFactory.CreateScope();
                // 14/12/2026 (Đợt 0): một máy chạy một lúc + nhật ký HT_JOB_NHATKY (KhoaJob); máy khác đang chạy → bỏ lượt này
                MODELS.BaseResponse<string>? result = null;
                if (!KhoaJob.Chay(scope.ServiceProvider, "luong-tudong", () =>
                {
                    result = scope.ServiceProvider.GetRequiredService<IThongTinNhanSuService>().TuDongTinhLuong(bayGio, string.Equals(_configuration["TinhLuongTuDong:TinhLaiThangDaCo"], "true", StringComparison.OrdinalIgnoreCase));
                    if (result.Error) throw new Exception(result.Message);
                })) return;
                if (result == null) return;
                if (result.Error)
                {
                    // Không đánh dấu đã chạy: giờ sau thử lại
                    _logger.LogError("Tự động tính lương: {Message}", result.Message);
                    return;
                }
                _ngayDaChay = bayGio.Date;
                _logger.LogInformation("Tự động tính lương: {Message}", result.Data);
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Tự động tính lương");
            }
        }
    }
}
