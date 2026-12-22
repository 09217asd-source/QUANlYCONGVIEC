using AutoDependencyRegistration.Attributes;
using ENCRYPT;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using System;
using System.Collections.Generic;
using System.Data;
using System.Globalization;
using System.Linq;
using System.Net;
using System.Text;
using System.Text.Json;
using System.Threading;
using System.Threading.Tasks;

namespace REPONSITORY.DUAN
{
    // ===== BÁO CÁO LỜI LÃI VẬN HÀNH ĐỊNH KỲ (05/12/2026 — đợt 6 «Tổng hợp công · chi phí nhân công · lời lãi») =====
    // Toàn bộ quyết định & số liệu ở SQL: sp_TC_VanHanh_BaoCao_Gui (DOCUMENTS/TaiChinh/VanHanh/vanhanh_chiphichung_doanhthu_05-12.sql)
    //  - hằng tháng (mặc định ngày 5, 8h) báo cáo tháng trước; hằng tuần thứ Hai báo cáo tháng đang chạy; ceo bấm «Gửi ngay» ở tab Vận hành tháng.
    //  - SP ghi chuông «Cần xem» cho ceo + người được chọn (HT_CAUHINH_CHUNG khoá VH_BAOCAO) và trả danh sách thư còn chờ (kèm DuLieu JSON đã chốt lúc gửi).
    //  - Ở đây chỉ dựng thư HTML từ DuLieu và gửi qua SYS_CONFIG; lỗi thư (chưa cấu hình SMTP…) ghi vào TC_VANHANH_GUI.EmailLoi, không ảnh hưởng chuông.
    public interface IVanHanhBaoCaoService
    {
        object Chay();
    }

    [RegisterClassAsTransient]
    public class VanHanhBaoCaoService : IVanHanhBaoCaoService
    {
        private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config;
        public VanHanhBaoCaoService(IEncryptDecrypt enc, IConfiguration config) { _enc = enc; _config = config; }

        private static string S(Dictionary<string, object?> d, string k) => d.TryGetValue(k, out var v) && v != null ? Convert.ToString(v) ?? "" : "";
        private static string E(string s) => WebUtility.HtmlEncode(s ?? "");

        public object Chay()
        {
            using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext"))); cn.Open();
            var thu = new List<Dictionary<string, object?>>();
            using (var cmd = new SqlCommand("dbo.sp_TC_VanHanh_BaoCao_Gui", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 600 })
            {
                cmd.Parameters.AddWithValue("@iCheDo", "TUDONG");
                cmd.Parameters.AddWithValue("@iBayGio", BanTinViecScheduler.GioVN());
                using var rd = cmd.ExecuteReader();
                do
                {
                    if (rd.FieldCount == 0) continue;
                    while (rd.Read()) { var d = new Dictionary<string, object?>(StringComparer.Ordinal); for (int i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i); thu.Add(d); }
                } while (rd.NextResult());
            }
            thu = thu.Where(t => t.ContainsKey("Khoa") && t.ContainsKey("Email")).ToList();
            if (thu.Count == 0) return new { SoEmail = 0 };

            MODELS.BASE.MODELEmailConfig? ch = null; string? loiCh = null;
            try
            {
                using var c2 = new SqlCommand("SELECT TOP 1 Email, Password, Host, Port FROM dbo.SYS_CONFIG", cn);
                using var rd = c2.ExecuteReader();
                if (rd.Read() && !rd.IsDBNull(0) && !rd.IsDBNull(2)) ch = new() { Email = rd.GetString(0), Password = rd.IsDBNull(1) ? "" : rd.GetString(1), Host = rd.GetString(2), Port = rd.IsDBNull(3) ? 587 : Convert.ToInt32(rd.GetValue(3)) };
                else loiCh = "Chưa cấu hình máy chủ thư (SYS_CONFIG).";
            }
            catch (Exception ex) { loiCh = "Không đọc được cấu hình thư: " + ex.Message; }

            int daGui = 0;
            foreach (var n in thu)
            {
                string? loi = loiCh;
                if (loi == null)
                    try
                    {
                        using var dl = JsonDocument.Parse(S(n, "DuLieu") is { Length: > 0 } j ? j : "{}");
                        var r = dl.RootElement;
                        var thang = Str(r, "Thang"); var tieuDe = "SmartBee — " + Str(r, "Loai") + " lời lãi vận hành " + ThangVN(thang);
                        MODELS.COMMON.CommonFunc.SendMail(ch!, tieuDe, ch!.Email, "SmartBee - Tài chính", S(n, "Email"), Html(S(n, "HoTen"), S(n, "DiaChiWeb").TrimEnd('/'), r));
                        daGui++;
                    }
                    catch (Exception ex) { loi = ex.Message; }
                try
                {
                    using var c3 = new SqlCommand("dbo.sp_TC_VanHanh_GhiEmail", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 60 };
                    c3.Parameters.AddWithValue("@iKhoa", S(n, "Khoa"));
                    c3.Parameters.AddWithValue("@iUserId", Guid.Parse(S(n, "UserId")));
                    c3.Parameters.AddWithValue("@iLoi", (object?)(loi == null ? null : (loi.Length > 500 ? loi[..500] : loi)) ?? DBNull.Value);
                    c3.ExecuteNonQuery();
                }
                catch { /* ghi kết quả thư lỗi: không chặn */ }
            }
            return new { SoEmail = daGui, SoThu = thu.Count, LoiCauHinh = loiCh };
        }

        private static string Str(JsonElement r, string k) => r.ValueKind == JsonValueKind.Object && r.TryGetProperty(k, out var v) && v.ValueKind != JsonValueKind.Null ? (v.ValueKind == JsonValueKind.String ? v.GetString() ?? "" : v.GetRawText()) : "";
        private static decimal Num(JsonElement r, string k) => r.ValueKind == JsonValueKind.Object && r.TryGetProperty(k, out var v) && v.ValueKind == JsonValueKind.Number ? v.GetDecimal() : 0m;
        private static string Tien(decimal v) => Math.Round(v).ToString("#,##0", CultureInfo.GetCultureInfo("vi-VN")) + " đ";
        private static string ThangVN(string yyyymm) => yyyymm.Length == 7 ? "T" + yyyymm[5..].TrimStart('0') + "/" + yyyymm[..4] : yyyymm;

        // Thư HTML gọn, màu trung tính: tổng công ty · cảnh báo · dự án (lỗ trước, tối đa 30) · nút mở tab Vận hành tháng.
        private static string Html(string ten, string goc, JsonElement r)
        {
            var sb = new StringBuilder();
            var ln = Num(r, "LoiNhuan"); var thang = ThangVN(Str(r, "Thang"));
            sb.Append("<div style=\"font-family:Arial,Helvetica,sans-serif;font-size:14px;color:#1f2937;max-width:760px\">");
            sb.Append("<p>Kính gửi ").Append(E(ten)).Append(",</p><p>").Append(E(Str(r, "Loai"))).Append(" <b>lời lãi vận hành ").Append(E(thang)).Append("</b>")
              .Append(Str(r, "KyThang") == "DANGCHAY" ? " (tháng đang chạy, số đến thời điểm gửi)" : "").Append(":</p>");
            sb.Append("<table cellpadding=\"8\" cellspacing=\"0\" style=\"border-collapse:collapse;width:100%;border:1px solid #e5e7eb\">");
            void Dong(string nhan, decimal v, bool dam = false) => sb.Append("<tr style=\"border-top:1px solid #e5e7eb\"><td>").Append(dam ? "<b>" + E(nhan) + "</b>" : E(nhan))
                .Append("</td><td style=\"text-align:right\">").Append(dam ? "<b>" + E(Tien(v)) + "</b>" : E(Tien(v))).Append("</td></tr>");
            Dong("Doanh thu (nghiệm thu, chưa có thì thực thu)", Num(r, "DoanhThu"));
            Dong("Chi phí trực tiếp dự án", Num(r, "CpTrucTiep"));
            Dong("Nhân công (dự án + nội bộ + chờ việc)", Num(r, "NhanCong"));
            Dong("Chi phí chung công ty", Num(r, "CpChung"));
            Dong(ln < 0 ? "LỖ" : "LỢI NHUẬN", ln, true);
            sb.Append("</table>");
            if (Num(r, "SoTamTinh") > 0) sb.Append("<p style=\"color:#92400e\">").Append(E(Str(r, "SoTamTinh"))).Append(" người chưa duyệt lương tháng — nhân công đang là số tạm tính.</p>");
            if (r.TryGetProperty("CanhBao", out var cb) && cb.ValueKind == JsonValueKind.Array && cb.GetArrayLength() > 0)
            {
                sb.Append("<p style=\"margin-top:16px\"><b>Cảnh báo</b></p><ul style=\"padding-left:18px\">");
                foreach (var c in cb.EnumerateArray())
                    sb.Append("<li style=\"margin:4px 0;color:").Append(Str(c, "Muc") == "bad" ? "#b91c1c" : Str(c, "Muc") == "warn" ? "#92400e" : "#374151").Append("\">").Append(E(Str(c, "NoiDung"))).Append("</li>");
                sb.Append("</ul>");
            }
            if (r.TryGetProperty("DuAn", out var da) && da.ValueKind == JsonValueKind.Array && da.GetArrayLength() > 0)
            {
                sb.Append("<p style=\"margin-top:16px\"><b>Theo dự án</b> (lỗ nhiều nhất trước, tối đa 30)</p>");
                sb.Append("<table cellpadding=\"6\" cellspacing=\"0\" style=\"border-collapse:collapse;width:100%;border:1px solid #e5e7eb;font-size:13px\">");
                sb.Append("<tr style=\"background:#f3f4f6;text-align:left\"><th>Dự án</th><th style=\"text-align:right\">Doanh thu</th><th style=\"text-align:right\">CP trực tiếp</th><th style=\"text-align:right\">Nhân công</th><th style=\"text-align:right\">CP chung</th><th style=\"text-align:right\">Lợi nhuận</th></tr>");
                foreach (var a in da.EnumerateArray().Take(30))
                {
                    var l = Num(a, "LoiNhuan");
                    sb.Append("<tr style=\"border-top:1px solid #e5e7eb\"><td>").Append(E(Str(a, "MaDuAn"))).Append("</td><td style=\"text-align:right\">").Append(E(Tien(Num(a, "DoanhThu"))))
                      .Append("</td><td style=\"text-align:right\">").Append(E(Tien(Num(a, "CpTrucTiep")))).Append("</td><td style=\"text-align:right\">").Append(E(Tien(Num(a, "NhanCong"))))
                      .Append("</td><td style=\"text-align:right\">").Append(E(Tien(Num(a, "CpChung")))).Append("</td><td style=\"text-align:right;color:").Append(l < 0 ? "#b91c1c" : "#1f2937").Append("\">")
                      .Append(E(Tien(l))).Append("</td></tr>");
                }
                sb.Append("</table>");
            }
            if (!string.IsNullOrEmpty(goc))
                sb.Append("<p style=\"margin-top:18px\"><a href=\"").Append(E(goc + "/DashBoardTaiChinh/Index#van-hanh")).Append("\" style=\"color:#4f46e5\">Mở «Vận hành tháng» trên SmartBee</a></p>");
            sb.Append("<p style=\"color:#6b7280;font-size:12px;margin-top:18px\">Thư tự động từ SmartBee. Người nhận và lịch gửi do CEO chọn tại Tài chính › Vận hành tháng › Báo cáo định kỳ.</p></div>");
            return sb.ToString();
        }
    }

    public class VanHanhBaoCaoScheduler : BackgroundService
    {
        private readonly IServiceScopeFactory _scope; private readonly IConfiguration _config;
        public VanHanhBaoCaoScheduler(IServiceScopeFactory scope, IConfiguration config) { _scope = scope; _config = config; }
        private bool Bat => !string.Equals(_config["VanHanhBaoCao:Bat"], "false", StringComparison.OrdinalIgnoreCase);
        protected override async Task ExecuteAsync(CancellationToken stop)
        {
            try { await Task.Delay(TimeSpan.FromMinutes(5), stop); } catch (TaskCanceledException) { return; }
            while (!stop.IsCancellationRequested)
            {
                // Mỗi 30 phút: SP tự quyết đã đến lịch chưa (chưa đến → trả rỗng, không tính gì) + gửi thư còn chờ (kể cả lượt «Gửi ngay»).
                if (Bat)
                    try { using var s = _scope.CreateScope(); REPONSITORY.HETHONG.KhoaJob.Chay(s.ServiceProvider, "vanhanh-baocao", () => s.ServiceProvider.GetRequiredService<IVanHanhBaoCaoService>().Chay()); }   // 14/12/2026 Đợt 0
                    catch { /* SP chưa có / mất kết nối: thử lại lần sau */ }
                try { await Task.Delay(TimeSpan.FromMinutes(30), stop); } catch (TaskCanceledException) { return; }
            }
        }
    }
}
