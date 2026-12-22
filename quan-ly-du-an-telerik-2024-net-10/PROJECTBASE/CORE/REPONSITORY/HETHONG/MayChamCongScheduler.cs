using DATABASECONNECT.Infrastructure;
using ENCRYPT;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using System;
using System.Collections.Generic;
using System.Data;
using System.Linq;
using System.Threading;
using System.Threading.Tasks;

namespace REPONSITORY.HETHONG
{
    /// <summary>
    /// 15/12/2026 (MAYTT-1512) — LẤY LƯỢT MÁY CHẤM CÔNG THEO THỜI GIAN THỰC: mỗi 3 giây đọc iclock_transaction của BioTime theo id tăng dần
    /// (chỉ SELECT, không cần trigger). BE / mạng / CSDL ngừng bao lâu cũng được: chạy lại là đọc tiếp từ mốc IdCuoi, không mất lượt.
    ///  · Nguồn: "MayChamCong:ChuoiKetNoi" (chuỗi thường hoặc «sb1:»; nên dùng tài khoản SQL chỉ có quyền SELECT bảng iclock_transaction).
    ///    Để trống → CSDL ZKBIOTIME cùng máy chủ SmartBee (không có thì chỉ nhận qua API).
    ///  · Mốc + ngày bắt đầu: HT_CAUHINH_CHUNG CC_MAY_ZK {Bat, TuNgay, IdCuoi}. Mốc chỉ tiến tới trước lượt chưa lưu được.
    ///  · Mỗi 5 phút đối soát lại 3 ngày gần nhất theo giờ quẹt (bù lượt commit lệch thứ tự id / máy tải muộn); «Đồng bộ ngay» = 35 ngày.
    ///  · Mỗi phút: ghi lại tệp chờ của API + ghép lại lượt lỗi. Mỗi 10 phút: chuông khi máy im lặng (sp_CC_May_NhacImLang).
    /// Tắt: "MayChamCong:Bat": "false". Chu kỳ: "MayChamCong:ChuKyGiay" (2–300). Một máy chạy một lúc (KhoaJob).
    /// SQL: DOCUMENTS/ChamCong/CongTy/cc_may_thoigianthuc_15-12.sql
    /// </summary>
    public class MayChamCongScheduler : BackgroundService
    {
        private const int LO = 500;
        private readonly IServiceScopeFactory _scope; private readonly IConfiguration _config; private readonly IHostEnvironment _env;
        private DateTime _doiSoat = DateTime.MinValue, _moiPhut = DateTime.MinValue, _imLang = DateTime.Now, _nghiDen = DateTime.MinValue; private int _soLoi;
        public MayChamCongScheduler(IServiceScopeFactory scope, IConfiguration config, IHostEnvironment env) { _scope = scope; _config = config; _env = env; }

        private int ChuKy => Math.Clamp(_config.GetValue<int?>("MayChamCong:ChuKyGiay") ?? 3, 2, 300);

        protected override async Task ExecuteAsync(CancellationToken stop)
        {
            try { await Task.Delay(TimeSpan.FromSeconds(20), stop); } catch (TaskCanceledException) { return; }
            while (!stop.IsCancellationRequested)
            {
                if (!string.Equals(_config["MayChamCong:Bat"], "false", StringComparison.OrdinalIgnoreCase))
                    try { using var sk = _scope.CreateScope(); KhoaJob.Chay(sk.ServiceProvider, "may-chamcong", () => MotLuot(sk.ServiceProvider), chiGhiLoi: true); }
                    catch (Exception) { try { await Task.Delay(TimeSpan.FromMinutes(1), stop); } catch (TaskCanceledException) { return; } }   // CSDL SmartBee ngừng / chưa chạy SQL: giãn ra, lượt vẫn nằm ở BioTime
                try { await Task.Delay(TimeSpan.FromSeconds(ChuKy), stop); } catch (TaskCanceledException) { return; }
            }
        }

        private void MotLuot(IServiceProvider sp)
        {
            var enc = sp.GetRequiredService<IEncryptDecrypt>(); var sb = MayChamCongNhan.ChuoiSmartBee(_config, enc);
            var coMoi = false;
            if (DateTime.Now - _moiPhut >= TimeSpan.FromMinutes(1))
            {
                _moiPhut = DateTime.Now;
                if (MayChamCongNhan.GhiLaiTepCho(_env.ContentRootPath, sb) is { } cho && cho.CoMoi) coMoi = true;
                if (Convert.ToInt32(Sp(sb, "dbo.sp_CC_May_ThuLai").FirstOrDefault()?["SoLuot"] ?? 0) > 0) coMoi = true;
            }
            var cf = CauHinh(sb);
            if (cf.Bat && (DateTime.Now >= _nghiDen || cf.YeuCau)) coMoi |= DocNguon(sb, enc, cf);
            if (DateTime.Now - _imLang >= TimeSpan.FromMinutes(10)) { _imLang = DateTime.Now; Sp(sb, "dbo.sp_CC_May_NhacImLang"); }
            if (coMoi || cf.YeuCau) MayChamCongNhan.BaoCoMoi(sp.GetService<INotificationHub>());
        }

        private bool DocNguon(string sb, IEncryptDecrypt enc, (bool Bat, DateTime TuNgay, long IdCuoi, bool YeuCau) cf)
        {
            var rieng = (_config["MayChamCong:ChuoiKetNoi"] ?? "").Trim(); string ten = "BioTime"; var moi = false;
            try
            {
                using var cn = KetNoiSql.Tao(ChuoiNguon(rieng.Length > 0 ? enc.DecryptText(rieng) : sb)); cn.Open();
                string bang = "dbo.iclock_transaction";
                if (rieng.Length == 0)
                {
                    using var k = new SqlCommand("SELECT OBJECT_ID('ZKBIOTIME.dbo.iclock_transaction')", cn);
                    if (k.ExecuteScalar() is null or DBNull) return false;   // chưa cấu hình nguồn: chỉ nhận qua API
                    bang = "ZKBIOTIME.dbo.iclock_transaction";
                }
                ten = rieng.Length > 0 ? "CSDL " + cn.Database + " (máy chủ BioTime)" : "CSDL ZKBIOTIME (cùng máy chủ SmartBee)";
                using (var tg = new SqlCommand("SET LOCK_TIMEOUT 5000", cn)) tg.ExecuteNonQuery();   // không chờ / chặn BioTime lâu

                long id = cf.IdCuoi;
                for (var vong = 0; vong < 40; vong++)   // tối đa 20.000 lượt mỗi nhịp, còn nữa thì nhịp sau
                {
                    var ds = Doc(cn, "SELECT TOP (" + LO + ") id, emp_code, punch_time, terminal_sn FROM " + bang + " WHERE id > @id AND punch_time >= @tu ORDER BY id", ("@id", id), ("@tu", cf.TuNgay));
                    if (ds.Count == 0) break;
                    var kq = MayChamCongNhan.GhiCsdl(sb, ds, "ZK", "DOC"); moi |= kq.CoMoi;
                    var den = kq.IdLoi.HasValue ? kq.IdLoi.Value - 1 : ds[^1].Id!.Value;
                    if (den > id) { GhiTrangThai(sb, null, null, idCuoi: den); id = den; }
                    if (kq.IdLoi.HasValue) throw new InvalidOperationException("Chưa lưu được " + kq.ChuaLuu + " lượt, sẽ thử lại.");
                    if (ds.Count < LO) break;
                }

                if (cf.YeuCau || DateTime.Now - _doiSoat >= TimeSpan.FromMinutes(5))
                {
                    var tu = DateTime.Today.AddDays(cf.YeuCau || _doiSoat == DateTime.MinValue ? -35 : -3); if (tu < cf.TuNgay) tu = cf.TuNgay;
                    foreach (var lo in Doc(cn, "SELECT id, emp_code, punch_time, terminal_sn FROM " + bang + " WHERE punch_time >= @tu AND id <= @id ORDER BY id", ("@tu", tu), ("@id", id)).Chunk(2000))
                        moi |= MayChamCongNhan.GhiCsdl(sb, lo, "ZK", "DOC").CoMoi;
                    using var mx = new SqlCommand("SELECT MAX(id) FROM " + bang, cn);
                    if (mx.ExecuteScalar() is { } m and not DBNull && Convert.ToInt64(m) is var max && max < id)   // BioTime cài lại / chuyển CSDL: id chạy lại từ nhỏ → đọc lại 35 ngày, trùng tự bỏ
                    {
                        var lo2 = Doc(cn, "SELECT id, emp_code, punch_time, terminal_sn FROM " + bang + " WHERE punch_time >= @tu ORDER BY id", ("@tu", DateTime.Today.AddDays(-35)));
                        foreach (var lo in lo2.Chunk(2000)) moi |= MayChamCongNhan.GhiCsdl(sb, lo, "ZK", "DOC").CoMoi;
                        GhiTrangThai(sb, null, null, idCuoi: max, datLai: true);
                    }
                    _doiSoat = DateTime.Now;
                }
                GhiTrangThai(sb, ten, null, xong: cf.YeuCau); _soLoi = 0;
            }
            catch (Exception ex)
            {
                _soLoi++; _nghiDen = DateTime.Now.AddSeconds(Math.Min(60, 10 * _soLoi));
                GhiTrangThai(sb, ten, LoiGon(ex), xong: cf.YeuCau);
            }
            return moi;
        }

        /// <summary>Lỗi gọn cho màn quản lý: không kèm tên máy chủ / tài khoản SQL.</summary>
        private static string LoiGon(Exception ex) => ex switch
        {
            SqlException s when s.Number is 18456 or 18452 or 4060 => "Tài khoản đọc CSDL máy chấm công không đăng nhập được (mã " + s.Number + ").",
            SqlException s when s.Number is 229 or 208 => "Tài khoản đọc không có quyền xem bảng lượt chấm, hoặc không có bảng (mã " + s.Number + ").",
            SqlException s when s.Number is 1222 => "Bảng lượt chấm đang bận, sẽ đọc lại.",
            SqlException s => "Không kết nối / đọc được CSDL máy chấm công (mã " + s.Number + ").",
            InvalidOperationException i when i.Message.StartsWith("Chưa lưu", StringComparison.Ordinal) => i.Message,
            _ => "Không đọc được CSDL máy chấm công (" + ex.GetType().Name + ")."
        };

        private static string ChuoiNguon(string s) => new SqlConnectionStringBuilder(s) { ConnectTimeout = 8, ApplicationName = "SmartBee-MayChamCong" }.ConnectionString;

        private static List<LuotMay> Doc(SqlConnection cn, string sql, params (string, object)[] p)
        {
            using var cmd = new SqlCommand(sql, cn) { CommandTimeout = 30 };
            foreach (var (t, v) in p) cmd.Parameters.AddWithValue(t, v);
            using var rd = cmd.ExecuteReader(); var ds = new List<LuotMay>();
            while (rd.Read())
                ds.Add(new LuotMay { Id = Convert.ToInt64(rd.GetValue(0)), Ma = Convert.ToString(rd.GetValue(1)) ?? "", Tg = rd.IsDBNull(2) ? "" : rd.GetDateTime(2).ToString("yyyy-MM-ddTHH:mm:ss"), Serial = rd.IsDBNull(3) ? null : Convert.ToString(rd.GetValue(3)) });
            return ds;
        }

        private static List<Dictionary<string, object?>> Sp(string chuoi, string ten, params (string, object?)[] p)
        {
            using var cn = KetNoiSql.Tao(chuoi); cn.Open();
            using var cmd = new SqlCommand(ten, cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 120 };
            foreach (var (t, v) in p) cmd.Parameters.AddWithValue(t, v ?? DBNull.Value);
            using var rd = cmd.ExecuteReader(); var ds = new List<Dictionary<string, object?>>();
            while (rd.Read()) { var d = new Dictionary<string, object?>(); for (var i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i); ds.Add(d); }
            return ds;
        }

        private static (bool Bat, DateTime TuNgay, long IdCuoi, bool YeuCau) CauHinh(string sb)
        {
            var d = Sp(sb, "dbo.sp_CC_May_KetNoi_Ghi").First();
            return (Convert.ToBoolean(d["Bat"]), Convert.ToDateTime(d["TuNgay"]), Convert.ToInt64(d["IdCuoi"]), d["YeuCau"] != null);
        }

        private static void GhiTrangThai(string sb, string? ten, string? loi, bool xong = false, long? idCuoi = null, bool datLai = false) =>
            Sp(sb, "dbo.sp_CC_May_KetNoi_Ghi", ("@iTen", ten), ("@iLoi", loi), ("@iIdCuoi", idCuoi), ("@iXongYeuCau", xong), ("@iDatLaiId", datLai));
    }
}
