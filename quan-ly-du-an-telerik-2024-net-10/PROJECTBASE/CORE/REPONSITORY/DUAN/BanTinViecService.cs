using AutoDependencyRegistration.Attributes;
using ENCRYPT;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using System;
using System.Data;
using System.Threading;
using System.Threading.Tasks;

namespace REPONSITORY.DUAN
{
    // ===== BẢN TIN VIỆC 8H SÁNG (01/12/2026) — như Base Wework / MISA AMIS Công việc / ClickUp "Daily summary" =====
    // Mỗi sáng từ 8:00 giờ VN, mỗi người nhận 1 thông báo trong chuông "Cần xem": việc quá hạn · đến hạn hôm nay · chờ mình xác nhận
    // (bấm → /XuLyCongViec/Index). Toàn bộ tính & ghi nằm trong sp_QCV_BanTin8h (DOCUMENTS/CongViec/phase_bantin8h_01-12.sql):
    // nhật ký HT_BANTIN_VIEC khoá (Ngày, Tài khoản) → mỗi người tối đa 1 bản tin/ngày, nhiều máy chủ cùng chạy cũng không gửi trùng.
    // Cấu hình (appsettings, tuỳ chọn): BanTinViec:Bat (mặc định true), BanTinViec:Gio (mặc định 8), BanTinViec:BoQuaChuNhat (mặc định true).
    public interface IBanTinViecService
    {
        int GuiHomNay();
    }

    [RegisterClassAsTransient]
    public class BanTinViecService : IBanTinViecService
    {
        private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config;
        public BanTinViecService(IEncryptDecrypt enc, IConfiguration config) { _enc = enc; _config = config; }
        public int GuiHomNay()
        {
            using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext"))); cn.Open();
            using var cmd = new SqlCommand("dbo.sp_QCV_BanTin8h", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 300 };
            cmd.Parameters.AddWithValue("@iNgay", BanTinViecScheduler.GioVN().Date);
            var kq = cmd.ExecuteScalar();
            return kq == null || kq is DBNull ? 0 : Convert.ToInt32(kq);
        }
    }

    public class BanTinViecScheduler : BackgroundService
    {
        private readonly IServiceScopeFactory _scope; private readonly IConfiguration _config;
        public BanTinViecScheduler(IServiceScopeFactory scope, IConfiguration config) { _scope = scope; _config = config; }
        /// <summary>Giờ Việt Nam (UTC+7) — không phụ thuộc múi giờ của máy chủ</summary>
        public static DateTime GioVN() => DateTime.UtcNow.AddHours(7);
        private bool Bat => !string.Equals(_config["BanTinViec:Bat"], "false", StringComparison.OrdinalIgnoreCase);
        private int Gio => int.TryParse(_config["BanTinViec:Gio"], out var g) && g >= 0 && g <= 23 ? g : 8;
        private bool BoQuaChuNhat => !string.Equals(_config["BanTinViec:BoQuaChuNhat"], "false", StringComparison.OrdinalIgnoreCase);

        protected override async Task ExecuteAsync(CancellationToken stop)
        {
            try { await Task.Delay(TimeSpan.FromMinutes(2), stop); } catch (TaskCanceledException) { return; }
            while (!stop.IsCancellationRequested)
            {
                var bay = GioVN();
                // Trong khung giờ gửi (Gio .. Gio+3, phòng máy chủ khởi động muộn) → gửi; SP tự bỏ qua người đã nhận hôm nay.
                // Ngoài khung không gửi, để người mới có việc buổi chiều không nhận "bản tin sáng" lúc chiều.
                if (Bat && bay.Hour >= Gio && bay.Hour < Gio + 4 && !(BoQuaChuNhat && bay.DayOfWeek == DayOfWeek.Sunday))
                {
                    try { using var s = _scope.CreateScope(); REPONSITORY.HETHONG.KhoaJob.Chay(s.ServiceProvider, "bantin-8h", () => s.ServiceProvider.GetRequiredService<IBanTinViecService>().GuiHomNay()); }   // 14/12/2026 Đợt 0: khoá một máy + nhật ký
                    catch { /* bảng/SP chưa có hoặc mất kết nối: thử lại ở lần thức sau */ }
                }
                // Thức lại đúng giờ gửi của ngày kế tiếp (lỗi thì 1 giờ sau thử lại vẫn trong ngày nhờ vòng kiểm tra)
                var lan = GioVN(); var ke = lan.Date.AddHours(Gio); if (ke <= lan) ke = ke.AddDays(1);
                var cho = ke - lan; if (cho > TimeSpan.FromHours(1)) cho = TimeSpan.FromHours(1);   // thức mỗi giờ: an toàn khi giờ máy đổi / ngủ máy
                try { await Task.Delay(cho, stop); } catch (TaskCanceledException) { return; }
            }
        }
    }
}
