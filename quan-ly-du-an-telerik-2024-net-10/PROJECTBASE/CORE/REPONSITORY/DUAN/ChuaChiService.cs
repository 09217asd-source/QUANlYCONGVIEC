using AutoDependencyRegistration.Attributes;
using ENCRYPT;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using System;
using System.Collections.Generic;
using System.Data;
using System.Linq;
using System.Net;
using System.Text;
using System.Threading;
using System.Threading.Tasks;

namespace REPONSITORY.DUAN
{
    // ===== THÔNG BÁO TỔNG HỢP «CHƯA CHI» (04/12/2026) =====
    // Người nhận: ceo + người được CEO uỷ quyền (HT_CAUHINH_CHUNG khoá TC_CHUACHI, sửa ở Hệ thống › Cấu hình › Cấu hình chung).
    // Nội dung: tạm ứng / đề nghị thanh toán chưa chi, thanh toán tạm ứng chưa hoàn ứng, phiếu chi / thu chưa duyệt, chứng từ mới 7 ngày.
    // - Chuông «Cần xem»: mỗi loại 1 lời nhắc (bấm mở đúng màn để thao tác) — hằng ngày từ giờ cấu hình (mặc định 8h)
    //   và KHI CÓ CẬP NHẬT (danh sách đổi → làm mới, đánh dấu chưa đọc). Toàn bộ tính & ghi ở sp_TC_ChuaChi_GuiNhac
    //   (DOCUMENTS/TaiChinh/phase_tc_chuachi_04-12.sql); nhật ký HT_TC_CHUACHI_GUI (Ngày, Người) chống gửi trùng khi nhiều máy chủ cùng chạy.
    // - Email tổng hợp hằng ngày: gửi qua SYS_CONFIG; lỗi thư (chưa cấu hình SMTP…) chỉ ghi vào nhật ký, không ảnh hưởng chuông.
    public interface IChuaChiService
    {
        /// <param name="cheDo">TUDONG (định kỳ) | GUINGAY (gửi lại ngay cho mọi người, kèm email)</param>
        object Chay(string cheDo = "TUDONG");
    }

    [RegisterClassAsTransient]
    public class ChuaChiService : IChuaChiService
    {
        private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config;
        public ChuaChiService(IEncryptDecrypt enc, IConfiguration config) { _enc = enc; _config = config; }

        private static List<Dictionary<string, object?>> Doc(SqlDataReader rd)
        {
            var ds = new List<Dictionary<string, object?>>();
            while (rd.Read()) { var d = new Dictionary<string, object?>(StringComparer.Ordinal); for (int i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i); ds.Add(d); }
            return ds;
        }
        private static string S(Dictionary<string, object?> d, string k) => d.TryGetValue(k, out var v) && v != null ? Convert.ToString(v) ?? "" : "";
        private static string E(string s) => WebUtility.HtmlEncode(s ?? "");

        public object Chay(string cheDo = "TUDONG")
        {
            using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext"))); cn.Open();
            List<Dictionary<string, object?>> nguoi, tom, ct;
            using (var cmd = new SqlCommand("dbo.sp_TC_ChuaChi_GuiNhac", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 300 })
            {
                cmd.Parameters.AddWithValue("@iCheDo", cheDo == "GUINGAY" ? "GUINGAY" : "TUDONG");
                cmd.Parameters.AddWithValue("@iBayGio", BanTinViecScheduler.GioVN());
                using var rd = cmd.ExecuteReader();
                nguoi = Doc(rd); tom = rd.NextResult() ? Doc(rd) : new(); ct = rd.NextResult() ? Doc(rd) : new();
            }
            if (nguoi.Count == 0) return new { SoEmail = 0 };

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
            foreach (var n in nguoi)
            {
                string? loi = loiCh;
                var goc = S(n, "DiaChiWeb").TrimEnd('/');
                if (loi == null)
                    try
                    {
                        var ngay = n.TryGetValue("Ngay", out var nv) && nv is DateTime dt ? dt.ToString("dd/MM/yyyy") : "";
                        MODELS.COMMON.CommonFunc.SendMail(ch!, "SmartBee — Tổng hợp khoản chưa chi ngày " + ngay, ch!.Email, "SmartBee - Tài chính", S(n, "Email"), Html(S(n, "HoTen"), ngay, goc, tom, ct));
                        daGui++;
                    }
                    catch (Exception ex) { loi = ex.Message; }
                try
                {
                    using var c3 = new SqlCommand("dbo.sp_TC_ChuaChi_GhiEmail", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 60 };
                    c3.Parameters.AddWithValue("@iUserId", Guid.Parse(S(n, "UserId")));
                    c3.Parameters.AddWithValue("@iNgay", n["Ngay"] ?? (object)BanTinViecScheduler.GioVN().Date);
                    c3.Parameters.AddWithValue("@iLoi", (object?)(loi == null ? null : (loi.Length > 500 ? loi[..500] : loi)) ?? DBNull.Value);
                    c3.ExecuteNonQuery();
                }
                catch { /* ghi kết quả thư lỗi: không chặn */ }
            }
            return new { SoEmail = daGui, SoNguoi = nguoi.Count, LoiCauHinh = loiCh };
        }

        // Thư HTML gọn, màu trung tính (thư mở trên nhiều ứng dụng mail): bảng tóm tắt theo loại + chi tiết tối đa 200 dòng, mỗi loại có nút mở màn.
        private static string Html(string ten, string ngay, string goc, List<Dictionary<string, object?>> tom, List<Dictionary<string, object?>> ct)
        {
            string Link(string url) => string.IsNullOrEmpty(goc) ? "" : goc + url;
            var sb = new StringBuilder();
            sb.Append("<div style=\"font-family:Arial,Helvetica,sans-serif;font-size:14px;color:#1f2937;max-width:760px\">");
            sb.Append("<p>Kính gửi ").Append(E(ten)).Append(",</p><p>Tổng hợp các khoản <b>chưa chi / chưa duyệt</b> ngày ").Append(E(ngay)).Append(":</p>");
            if (tom.Count == 0) sb.Append("<p><b>Không còn khoản nào chờ xử lý.</b></p>");
            else
            {
                sb.Append("<table cellpadding=\"8\" cellspacing=\"0\" style=\"border-collapse:collapse;width:100%;border:1px solid #e5e7eb\">");
                sb.Append("<tr style=\"background:#f3f4f6;text-align:left\"><th>Loại</th><th style=\"text-align:right\">Số khoản</th><th style=\"text-align:right\">Tổng tiền</th><th style=\"text-align:right\">Lâu nhất</th><th></th></tr>");
                foreach (var t in tom)
                {
                    var l = Link(S(t, "Url"));
                    sb.Append("<tr style=\"border-top:1px solid #e5e7eb\"><td>").Append(E(S(t, "TenLoai"))).Append("</td><td style=\"text-align:right\">").Append(E(S(t, "SoKhoan")))
                      .Append("</td><td style=\"text-align:right\">").Append(E(S(t, "TienChu"))).Append("</td><td style=\"text-align:right\">").Append(E(S(t, "LauNhat"))).Append(" ngày</td><td>")
                      .Append(l == "" ? "" : "<a href=\"" + E(l) + "\" style=\"color:#4f46e5\">Mở để xử lý</a>").Append("</td></tr>");
                }
                sb.Append("</table>");
                if (ct.Count > 0)
                {
                    sb.Append("<p style=\"margin-top:18px\"><b>Chi tiết</b> (tối đa 200 dòng, lâu nhất trước)</p>");
                    sb.Append("<table cellpadding=\"6\" cellspacing=\"0\" style=\"border-collapse:collapse;width:100%;border:1px solid #e5e7eb;font-size:13px\">");
                    sb.Append("<tr style=\"background:#f3f4f6;text-align:left\"><th>Loại</th><th>Số / người</th><th>Dự án</th><th style=\"text-align:right\">Số tiền</th><th>Ngày</th><th>Trạng thái</th></tr>");
                    foreach (var d in ct)
                        sb.Append("<tr style=\"border-top:1px solid #e5e7eb\"><td>").Append(E(S(d, "TenLoai"))).Append("</td><td>").Append(E(string.Join(" · ", new[] { S(d, "So"), S(d, "Nguoi") }.Where(x => x != ""))))
                          .Append("</td><td>").Append(E(S(d, "MaDuAn"))).Append("</td><td style=\"text-align:right\">").Append(E(S(d, "TienChu"))).Append("</td><td>").Append(E(S(d, "Ngay")))
                          .Append(" (").Append(E(S(d, "SoNgay"))).Append(" ngày)</td><td>").Append(E(S(d, "TrangThai"))).Append("</td></tr>");
                    sb.Append("</table>");
                }
            }
            sb.Append("<p style=\"color:#6b7280;font-size:12px;margin-top:18px\">Thư tự động từ SmartBee. Danh sách người nhận do CEO uỷ quyền tại Hệ thống › Cấu hình › Cấu hình chung.</p></div>");
            return sb.ToString();
        }
    }

    public class ChuaChiScheduler : BackgroundService
    {
        private readonly IServiceScopeFactory _scope; private readonly IConfiguration _config;
        public ChuaChiScheduler(IServiceScopeFactory scope, IConfiguration config) { _scope = scope; _config = config; }
        private bool Bat => !string.Equals(_config["ChuaChi:Bat"], "false", StringComparison.OrdinalIgnoreCase);
        protected override async Task ExecuteAsync(CancellationToken stop)
        {
            try { await Task.Delay(TimeSpan.FromMinutes(3), stop); } catch (TaskCanceledException) { return; }
            while (!stop.IsCancellationRequested)
            {
                // 14/12/2026 (Đợt 0): cả lượt 30 phút chạy dưới khoá một máy + nhật ký «nhac-30phut» (máy khác đang chạy → bỏ lượt)
                try { using var sk = _scope.CreateScope(); REPONSITORY.HETHONG.KhoaJob.Chay(sk.ServiceProvider, "nhac-30phut", MotLuot); } catch { }
                try { await Task.Delay(TimeSpan.FromMinutes(30), stop); } catch (TaskCanceledException) { return; }
            }
        }

        private void MotLuot()
        {
            {
                // Mỗi 30 phút: SP tự quyết — đã đến giờ gửi bản tin ngày chưa, danh sách có đổi (cập nhật) không. Không đổi gì → không ghi gì.
                if (Bat)
                    try { using var s = _scope.CreateScope(); s.ServiceProvider.GetRequiredService<IChuaChiService>().Chay("TUDONG"); }
                    catch { /* SP chưa có / mất kết nối: thử lại lần sau */ }
                // 05/12/2026: cảnh báo chi phí dự án báo động hằng ngày (vượt / sắp vượt kế hoạch, phát sinh chưa có kế hoạch, ước lỗ)
                // — sp_DUAN_KHCP_CanhBao_GuiNhac tự chống gửi trùng trong ngày; tắt bằng KhcpCanhBao:Bat=false
                if (!string.Equals(_config["KhcpCanhBao:Bat"], "false", StringComparison.OrdinalIgnoreCase))
                    try { using var s2 = _scope.CreateScope(); s2.ServiceProvider.GetRequiredService<REPONSITORY.DUAN.LaiLoDuAn.ILaiLoDuAnService>().KhcpCanhBaoGuiNhac(); }
                    catch { /* SP chưa có (PROD chưa chạy script) / mất kết nối: thử lại lần sau */ }
                // 12/12/2026: dự án phát sinh chi phí chưa có kế hoạch → nhắc riêng chủ trì + QL chấm công có quyền lập (1 nhắc / người / dự án / ngày, link lập kế hoạch);
                // tắt bằng KhcpNhacLap:Bat=false
                if (!string.Equals(_config["KhcpNhacLap:Bat"], "false", StringComparison.OrdinalIgnoreCase))
                    try { using var s3 = _scope.CreateScope(); s3.ServiceProvider.GetRequiredService<REPONSITORY.DUAN.LaiLoDuAn.ILaiLoDuAnService>().KhcpNhacLapKeHoach(); }
                    catch { /* SP chưa có (PROD chưa chạy script) / mất kết nối: thử lại lần sau */ }
                // 06/12/2026: dự án có tạm ứng công tác đã chi → kế hoạch mới nhất có dòng 0đ «Tạm ứng công tác (chi − thu hồi)» (sp_DUAN_KHCP_TamUng TUTHEM)
                try { using var s4 = _scope.CreateScope(); s4.ServiceProvider.GetRequiredService<REPONSITORY.DUAN.LaiLoDuAn.ILaiLoDuAnService>().KhcpTamUngTuThem(); }
                catch { /* SP chưa có (PROD chưa chạy script) / mất kết nối: thử lại lần sau */ }
                // 11/12/2026: khoản treo — phiếu tạm ứng / đề nghị làm VƯỢT kế hoạch chi phí → báo người đề nghị, chủ trì, người duyệt, ceo, người nhận TC_CHUACHI
                // (1 tin / người / dự án, báo lại khi có phiếu vượt mới); tạm ứng đã chi quá hạn chưa thanh toán → nhắc HẰNG NGÀY (sp_DUAN_KhoanTreo NHAC, tự chống trùng);
                // tắt bằng KhoanTreo:Bat=false
                if (!string.Equals(_config["KhoanTreo:Bat"], "false", StringComparison.OrdinalIgnoreCase))
                    try { using var s5 = _scope.CreateScope(); s5.ServiceProvider.GetRequiredService<REPONSITORY.DUAN.LaiLoDuAn.ILaiLoDuAnService>().KhoanTreoNhac(); }
                    catch { /* SP chưa có (PROD chưa chạy script) / mất kết nối: thử lại lần sau */ }
                // 06/12/2026: lương nhân viên tham gia dự án → ghi nhận chi phí dự án tháng đã qua (ước tính khi chưa có bảng lương, khoá khi đã chi)
                // — sp_DUAN_LuongDuAn_TuDong mỗi ngày 1 lần (HT_CAUHINH_CHUNG LUONG_DUAN); tắt bằng LuongDuAn:Bat=false
                if (!string.Equals(_config["LuongDuAn:Bat"], "false", StringComparison.OrdinalIgnoreCase))
                    try
                    {
                        using var s4 = _scope.CreateScope();
                        s4.ServiceProvider.GetRequiredService<REPONSITORY.QUANLYNHANSU.THUETNCN.IThueTncnService>()
                          .Goi("cpda", System.Text.Json.JsonSerializer.SerializeToElement(new { HanhDong = "TUDONG", Ep = 0 }));
                    }
                    catch { /* SP chưa có (PROD chưa chạy script) / mất kết nối: thử lại lần sau */ }
                // 06/12/2026: lương tháng đã chi (từ HT_CAUHINH_CHUNG LUONG_CHISAI.TuThang = 2026-11) → chốt số lúc chi + kiểm chi sai,
                // chuông cho ceo + người duyệt lương khi danh sách chưa xử lý đổi; tắt bằng LuongChiSai:Bat=false
                if (!string.Equals(_config["LuongChiSai:Bat"], "false", StringComparison.OrdinalIgnoreCase))
                    try
                    {
                        using var s5 = _scope.CreateScope();
                        s5.ServiceProvider.GetRequiredService<REPONSITORY.QUANLYNHANSU.THUETNCN.IThueTncnService>()
                          .Goi("cs", System.Text.Json.JsonSerializer.SerializeToElement(new { HanhDong = "TUDONG", Ep = 0 }));
                    }
                    catch { /* SP chưa có (PROD chưa chạy script) / mất kết nối: thử lại lần sau */ }
                // 06/12/2026: nhắc vận hành theo Google Sheet (giấy tờ xe, theo dõi thu, việc chốt cuối tháng) — xem NhacVanHanh.cs
                try { using var s3 = _scope.CreateScope(); NhacVanHanh.Chay(s3.ServiceProvider); }
                catch { /* mất kết nối: thử lại lần sau */ }
            }
        }
    }
}
