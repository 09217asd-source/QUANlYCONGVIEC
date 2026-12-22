using ENCRYPT;
using Microsoft.Data.SqlClient;
using System.Data;

namespace BE.Helper
{
    /// <summary>
    /// 04/12/2026 — HẬU KIỂM &amp; TỔNG HỢP CÔNG chấm công nhanh (thời vụ dự án): gọi dbo.sp_CL_CHAMNHANH_HauKiem — chạy BẤT CỨ LÚC NÀO, định kỳ.
    ///  - Ca thiếu check-out (có VÀO, không RA) → gắn cờ vào danh sách Duyệt + báo người quản lý (nhắc việc). Hôm nay chỉ xét khi đã qua giờ hết ca + 60 phút.
    ///  - Ngày tự chấm hợp lệ có vào + ra mà bảng công chưa có giờ → ghi giờ. Chạy lại nhiều lần vẫn an toàn (không gắn cờ / ghi công 2 lần).
    /// Lịch: mỗi "ChamNhanh:HauKiem:PhutLap" phút (mặc định 60) chạy cho hôm qua + hôm nay. Tắt: "ChamNhanh:HauKiem:Bat": false.
    /// Mỗi 5 phút gửi thư chờ (CL_CHAMNHANH_THUGUI) qua email chung SYS_CONFIG; link trong thư lấy gốc từ "ChamNhanh:DiaChiTrang". Tắt: "ChamNhanh:Email:Bat": false.
    /// Người có quyền Duyệt cũng bấm «Hậu kiểm ngay» trong popup Chấm công nhanh (lệnh hau-kiem) bất cứ lúc nào.
    /// SQL: DOCUMENTS/ChamCong/ChamNhanh/chamnhanh_thoivu_04-12.sql.
    /// </summary>
    public class ChamNhanhHauKiemService : BackgroundService
    {
        private readonly IServiceProvider _sp;
        private readonly IConfiguration _cfg;
        private readonly ILogger<ChamNhanhHauKiemService> _log;

        public ChamNhanhHauKiemService(IServiceProvider sp, IConfiguration cfg, ILogger<ChamNhanhHauKiemService> log)
        {
            _sp = sp; _cfg = cfg; _log = log;
        }

        protected override async Task ExecuteAsync(CancellationToken stop)
        {
            try { await Task.Delay(TimeSpan.FromMinutes(2), stop); } catch (TaskCanceledException) { return; }   // để ứng dụng khởi động xong
            var lanHauKiem = DateTime.MinValue;
            while (!stop.IsCancellationRequested)
            {
                var phut = int.TryParse(_cfg["ChamNhanh:HauKiem:PhutLap"], out var p) && p >= 5 ? p : 60;
                try
                {
                    if (!string.Equals(_cfg["ChamNhanh:HauKiem:Bat"], "false", StringComparison.OrdinalIgnoreCase) && DateTime.Now >= lanHauKiem.AddMinutes(phut))
                    {
                        lanHauKiem = DateTime.Now;
                        // 14/12/2026 (Đợt 0): khoá một máy + nhật ký «chamnhanh-haukiem» (REPONSITORY.HETHONG.KhoaJob)
                        REPONSITORY.HETHONG.KhoaJob.Chay(_sp, "chamnhanh-haukiem", () =>
                        {
                            Chay(DateTime.Today.AddDays(-1));   // hôm qua (máy chủ tắt qua đêm / đồng bộ muộn)
                            Chay(DateTime.Today);
                            QuetSaiSot();                       // 06/12: tự phát hiện sai sót chấm công ↔ chi phí (CL_SAISOT) + nhắc người theo dõi chi phí
                            // 11/12: tự ghi vết thay đổi hồ sơ / phòng ban (hồ sơ + tài khoản) / người quản lý trực tiếp vào HR_NHANSU_LICHSU
                            try { QuetLuuVetNhanSu(); } catch (Exception ex) { _log.LogError(ex, "Ghi vết nhân sự lỗi"); }
                        });
                    }
                }
                catch (Exception ex) { _log.LogError(ex, "Hậu kiểm chấm công nhanh lỗi"); }
                // thư chờ gửi (chi phí chấm công → người theo dõi chi phí / kế toán): mỗi 5 phút, email chung của hệ thống (Cấu hình hệ thống)
                try { if (!string.Equals(_cfg["ChamNhanh:Email:Bat"], "false", StringComparison.OrdinalIgnoreCase)) REPONSITORY.HETHONG.KhoaJob.Chay(_sp, "chamnhanh-thu", GuiThu, chiGhiLoi: true); }
                catch (Exception ex) { _log.LogError(ex, "Gửi thư chấm công nhanh lỗi"); }
                try { await Task.Delay(TimeSpan.FromMinutes(5), stop); } catch (TaskCanceledException) { return; }
            }
        }

        /// <summary>11/12/2026: quét toàn bộ hồ sơ — chỉ ghi khi giá trị khác lần ghi trước (sp_HR_NhanSu_LuuVet, nguồn «tu-dong»),
        /// bắt mọi lối sửa (màn hồ sơ, Quản lý nhanh, tài khoản…). SQL: DOCUMENTS/NhanSu/HoSo/lichsu_phong_quanly_11-12_sinh.py</summary>
        private void QuetLuuVetNhanSu()
        {
            if (string.Equals(_cfg["NhanSu:LuuVet:Bat"], "false", StringComparison.OrdinalIgnoreCase)) return;
            using var cn = MoKetNoi();
            using var cmd = new SqlCommand("dbo.sp_HR_NhanSu_LuuVet", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 600 };
            cmd.Parameters.AddWithValue("@Nguoi", "he-thong:tu-dong");
            cmd.Parameters.AddWithValue("@Nguon", "tu-dong");
            cmd.ExecuteNonQuery();
        }

        private SqlConnection MoKetNoi()
        {
            using var scope = _sp.CreateScope();   // IEncryptDecrypt có thể đăng ký theo scope
            var enc = scope.ServiceProvider.GetRequiredService<IEncryptDecrypt>();
            var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(_cfg.GetConnectionString("DatabaseContext")));
            cn.Open();
            return cn;
        }

        /// <summary>Gửi CL_CHAMNHANH_THUGUI chưa gửi (tối đa 5 lần thử / thư) bằng email chung trong SYS_CONFIG; ghi NgayGui / Loi. Không có cấu hình thì bỏ qua.</summary>
        private void GuiThu()
        {
            using var cn = MoKetNoi();
            MODELS.BASE.MODELEmailConfig? ch = null;
            using (var c0 = new SqlCommand("SELECT TOP 1 Email, Password, Host, Port FROM dbo.SYS_CONFIG", cn))
            using (var r0 = c0.ExecuteReader())
                if (r0.Read() && !r0.IsDBNull(0) && !r0.IsDBNull(1) && !r0.IsDBNull(2))
                    ch = new MODELS.BASE.MODELEmailConfig { Email = r0.GetString(0), Password = r0.GetString(1), Host = r0.GetString(2), Port = r0.IsDBNull(3) ? 587 : Convert.ToInt32(r0.GetValue(3)) };
            if (ch == null || string.IsNullOrWhiteSpace(ch.Email) || string.IsNullOrWhiteSpace(ch.Host)) return;
            var goc = (_cfg["ChamNhanh:DiaChiTrang"] ?? "").TrimEnd('/');
            var ds = new List<(long Id, string Den, string TieuDe, string Html)>();
            using (var c1 = new SqlCommand("SELECT TOP 30 Id, Den, TieuDe, ISNULL(Html, N'') FROM dbo.CL_CHAMNHANH_THUGUI WHERE NgayGui IS NULL AND SoLan < 5 ORDER BY Id", cn))
            using (var r1 = c1.ExecuteReader())
                while (r1.Read()) ds.Add((r1.GetInt64(0), r1.GetString(1), r1.GetString(2), r1.GetString(3)));
            foreach (var t in ds)
            {
                string? loi = null;
                try { MODELS.COMMON.CommonFunc.SendMail(ch, t.TieuDe, ch.Email, "SmartBee", t.Den, t.Html.Replace("[[GOC]]", goc)); }
                catch (Exception ex) { loi = ex.Message; }
                using var c2 = new SqlCommand("UPDATE dbo.CL_CHAMNHANH_THUGUI SET SoLan = SoLan + 1, NgayGui = CASE WHEN @loi IS NULL THEN GETDATE() END, Loi = LEFT(@loi, 500) WHERE Id = @id", cn);
                c2.Parameters.Add("@id", SqlDbType.BigInt).Value = t.Id;
                c2.Parameters.Add("@loi", SqlDbType.NVarChar, 500).Value = (object?)loi ?? DBNull.Value;
                c2.ExecuteNonQuery();
            }
            if (ds.Count > 0) _log.LogInformation("Thư chấm công nhanh: {So} thư", ds.Count);
        }

        /// <summary>06/12/2026 — quét sai sót chấm công ↔ chi phí mọi dự án (dbo.sp_CL_SAISOT_Quet: tính trùng chi trả, lệch ghi nhận, thiếu thành tiền,
        /// chi trả lệch chấm công) → bảng CL_SAISOT; sai sót mới báo nhắc việc. Tắt: "ChamNhanh:SaiSot:Bat": false. SQL: DOCUMENTS/ChamCong/ChamNhanh/saisot_chamcong_chiphi_06-12.sql.</summary>
        private void QuetSaiSot()
        {
            if (string.Equals(_cfg["ChamNhanh:SaiSot:Bat"], "false", StringComparison.OrdinalIgnoreCase)) return;
            try
            {
                using var cn = MoKetNoi();
                using (var c0 = new SqlCommand("SELECT OBJECT_ID('dbo.sp_CL_SAISOT_Quet')", cn)) if (c0.ExecuteScalar() is DBNull or null) return;   // chưa chạy SQL
                using var cmd = new SqlCommand("dbo.sp_CL_SAISOT_Quet", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 600 };
                cmd.Parameters.Add("@Nguoi", SqlDbType.NVarChar, 100).Value = "he-thong";
                using var rd = cmd.ExecuteReader();
                if (rd.Read()) _log.LogInformation("Quét sai sót chấm công – chi phí: {Moi} mới, {Co} đang có", rd.GetValue(0), rd.GetValue(1));
            }
            catch (Exception ex) { _log.LogError(ex, "Quét sai sót chấm công – chi phí lỗi"); }
        }

        private void Chay(DateTime ngay)
        {
            using var cn = MoKetNoi();
            using var cmd = new SqlCommand("dbo.sp_CL_CHAMNHANH_HauKiem", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 600 };
            cmd.Parameters.Add("@iNgay", SqlDbType.Date).Value = ngay.Date;
            cmd.Parameters.Add("@iNguoi", SqlDbType.NVarChar, 100).Value = "he-thong";
            var kq = cmd.ExecuteScalar()?.ToString();
            _log.LogInformation("Hậu kiểm chấm công nhanh {Ngay}: {KetQua}", ngay.ToString("yyyy-MM-dd"), kq);
        }
    }
}
