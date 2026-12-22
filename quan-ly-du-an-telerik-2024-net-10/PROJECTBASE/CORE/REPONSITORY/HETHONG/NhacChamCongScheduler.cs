using ENCRYPT;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using System;
using System.Data;
using System.Threading;
using System.Threading.Tasks;

namespace REPONSITORY.HETHONG
{
    /// <summary>
    /// 14/12/2026 (rà soát Workforce 5 trụ cột — Đợt B): nhắc chấm công tại công ty chạy RIÊNG mỗi 5 phút (trước đây trong lượt 30 phút của NhacVanHanh)
    /// để «chưa chấm công sau N phút từ giờ vào ca» (Cấu hình chung › CC_NHAC_TUDONG.PhutNhacVao, mặc định 15) đến đúng lúc.
    /// dbo.sp_CC_CongTy_NhacTuDong tự chống gửi trùng (mỗi người / loại / ngày) và tự chốt ngày hôm qua một lần sau nửa đêm.
    /// Chỉ chạy 05:00–23:30 giờ máy chủ. Tắt: "NhacChamCong:Bat": false (hoặc "NhacVanHanh:Bat": false như mọi nhắc vận hành).
    /// Khoá một máy + nhật ký lỗi qua KhoaJob («nhac-chamcong-5phut»). SQL: DOCUMENTS/ChamCong/CongTy/cc_workforce_dotB_14-12.sql
    /// </summary>
    public class NhacChamCongScheduler : BackgroundService
    {
        private readonly IServiceScopeFactory _scope; private readonly IConfiguration _config;
        public NhacChamCongScheduler(IServiceScopeFactory scope, IConfiguration config) { _scope = scope; _config = config; }

        private bool Bat => !string.Equals(_config["NhacChamCong:Bat"], "false", StringComparison.OrdinalIgnoreCase)
                         && !string.Equals(_config["NhacVanHanh:Bat"], "false", StringComparison.OrdinalIgnoreCase);

        protected override async Task ExecuteAsync(CancellationToken stop)
        {
            try { await Task.Delay(TimeSpan.FromMinutes(4), stop); } catch (TaskCanceledException) { return; }
            while (!stop.IsCancellationRequested)
            {
                var gio = DateTime.Now.TimeOfDay;
                if (Bat && gio >= TimeSpan.FromHours(5) && gio < new TimeSpan(23, 30, 0))
                    try { using var sk = _scope.CreateScope(); KhoaJob.Chay(sk.ServiceProvider, "nhac-chamcong-5phut", () => MotLuot(sk.ServiceProvider), chiGhiLoi: true); }
                    catch { /* SP chưa có / mất kết nối: thử lại lượt sau */ }
                try { await Task.Delay(TimeSpan.FromMinutes(5), stop); } catch (TaskCanceledException) { return; }
            }
        }

        private static void MotLuot(IServiceProvider sp)
        {
            var config = sp.GetRequiredService<IConfiguration>();
            var enc = sp.GetRequiredService<IEncryptDecrypt>();
            using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(config.GetConnectionString("DatabaseContext")));
            cn.Open();
            using var cmd = new SqlCommand("dbo.sp_CC_CongTy_NhacTuDong", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 120 };
            cmd.ExecuteNonQuery();
        }
    }
}
