using DATABASECONNECT.Infrastructure;
using ENCRYPT;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using MODELS.BASE;
using System;
using System.Collections.Generic;
using System.Data;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.Json;
using System.Threading;
using System.Threading.Tasks;

namespace REPONSITORY.HETHONG
{
    /// <summary>Một lượt quẹt trên máy chấm công. Tg dạng yyyy-MM-ddTHH:mm:ss (giờ máy).</summary>
    public sealed class LuotMay { public long? Id { get; set; } public string Ma { get; set; } = ""; public string Tg { get; set; } = ""; public string? Serial { get; set; } }

    public sealed class KetQuaLuotMay
    {
        public int Tong { get; set; } public int Moi { get; set; } public int Trung { get; set; } public int ChuaGan { get; set; } public int Khoa { get; set; }
        public int Loi { get; set; } public int ChuaLuu { get; set; } public int BoQua { get; set; } public long? IdLoi { get; set; }
        /// <summary>CSDL SmartBee không ghi được → đã cất vào tệp chờ, MayChamCongScheduler tự ghi lại.</summary>
        public bool ChoGhi { get; set; }
        public bool CoMoi => Moi + ChuaGan + Khoa > 0;
    }

    /// <summary>
    /// 15/12/2026 (MAYTT-1512) — cửa duy nhất đưa lượt máy chấm công vào SmartBee, dùng chung cho API máy đẩy (LienThongMayChamCong/check-in, check-in-lo)
    /// và BE đọc thẳng CSDL BioTime (MayChamCongScheduler). Ghi qua dbo.sp_CC_May_NhanLo: lưu lượt gốc trước, trùng tự bỏ.
    /// Không mất lượt khi CSDL SmartBee ngừng: cất vào Logs/MayChamCong/ChoGhi.jsonl rồi ghi lại.
    /// Chạy NGOÀI ngữ cảnh người gọi: tài khoản liên thông chỉ thấy một đơn vị (RLS) → trước đây người đơn vị khác bị coi là «mã chưa gắn».
    /// </summary>
    public static class MayChamCongNhan
    {
        private static readonly object _khoaTep = new();
        public static string ThuMuc(string contentRoot) => Path.Combine(contentRoot, "Logs", "MayChamCong");
        private static string TepCho(string contentRoot) => Path.Combine(ThuMuc(contentRoot), "ChoGhi.jsonl");

        public static string ChuoiSmartBee(IConfiguration cfg, IEncryptDecrypt enc) => enc.DecryptText(cfg.GetConnectionString("DatabaseContext"));

        /// <summary>Giờ máy gửi: yyyyMMddHHmmss (máy đang dùng) hoặc yyyy-MM-dd HH:mm:ss. Sai định dạng → null (KHÔNG lấy giờ hiện tại thay).</summary>
        public static DateTime? DocGio(string? s) =>
            DateTime.TryParseExact((s ?? "").Trim(), new[] { "yyyyMMddHHmmss", "yyyy-MM-dd HH:mm:ss", "yyyy-MM-ddTHH:mm:ss" }, CultureInfo.InvariantCulture, DateTimeStyles.None, out var t) ? t : null;

        /// <summary>Chạy trong luồng không mang HttpContext → KetNoiSql không gắn người gọi → RLS coi như job hệ thống.</summary>
        public static T NgoaiNguoiGoi<T>(Func<T> viec)
        {
            Task<T> t;
            if (ExecutionContext.IsFlowSuppressed()) t = Task.Run(viec);
            else using (ExecutionContext.SuppressFlow()) t = Task.Run(viec);
            return t.GetAwaiter().GetResult();
        }

        public static KetQuaLuotMay GhiCsdl(string chuoi, IReadOnlyCollection<LuotMay> ds, string nguon, string kenh)
        {
            using var cn = KetNoiSql.Tao(chuoi); cn.Open();
            using var cmd = new SqlCommand("dbo.sp_CC_May_NhanLo", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 120 };
            cmd.Parameters.Add("@iJson", SqlDbType.NVarChar, -1).Value = JsonSerializer.Serialize(ds);
            cmd.Parameters.AddWithValue("@iNguon", nguon); cmd.Parameters.AddWithValue("@iKenh", kenh);
            return JsonSerializer.Deserialize<KetQuaLuotMay>(Convert.ToString(cmd.ExecuteScalar()) ?? "{}") ?? new KetQuaLuotMay();
        }

        /// <summary>API máy đẩy: ghi ngay; CSDL lỗi thì cất tệp chờ (vẫn coi là đã nhận). Chỉ ném lỗi khi cả CSDL lẫn tệp đều không ghi được.</summary>
        public static KetQuaLuotMay Nhan(string contentRoot, Func<string> chuoi, IReadOnlyCollection<LuotMay> ds) => NgoaiNguoiGoi(() =>
        {
            try
            {
                var kq = GhiCsdl(chuoi(), ds, "MAY", "API");
                if (kq.ChuaLuu == 0) return kq;
            }
            catch (Exception) { }
            CatCho(contentRoot, ds);   // ghi lại cả lô: lượt đã có tự bỏ qua
            return new KetQuaLuotMay { Tong = ds.Count, ChoGhi = true };
        });

        private static void CatCho(string contentRoot, IEnumerable<LuotMay> ds)
        {
            lock (_khoaTep)
            {
                Directory.CreateDirectory(ThuMuc(contentRoot));
                File.AppendAllLines(TepCho(contentRoot), ds.Select(x => JsonSerializer.Serialize(x)), new UTF8Encoding(false));
            }
        }

        /// <summary>Ghi lại lượt trong tệp chờ. Trả null khi không có gì chờ. CSDL còn lỗi → ném lỗi, tệp giữ nguyên.</summary>
        public static KetQuaLuotMay? GhiLaiTepCho(string contentRoot, string chuoi)
        {
            var tep = TepCho(contentRoot); var dang = tep + ".dang";
            lock (_khoaTep)
            {
                if (File.Exists(tep))
                {
                    if (File.Exists(dang)) { File.AppendAllText(dang, File.ReadAllText(tep)); File.Delete(tep); }
                    else File.Move(tep, dang);
                }
                if (!File.Exists(dang)) return null;
            }
            var ds = new List<LuotMay>();
            foreach (var dong in File.ReadLines(dang))
                try { var l = JsonSerializer.Deserialize<LuotMay>(dong); if (l != null) ds.Add(l); } catch (JsonException) { }   // dòng ghi dở khi mất điện
            var tong = new KetQuaLuotMay();
            foreach (var lo in ds.Chunk(500))
            {
                var kq = GhiCsdl(chuoi, lo, "MAY", "API");
                if (kq.ChuaLuu > 0) throw new InvalidOperationException("Còn " + kq.ChuaLuu + " lượt máy chấm công chưa ghi được.");
                tong.Tong += kq.Tong; tong.Moi += kq.Moi; tong.Trung += kq.Trung; tong.ChuaGan += kq.ChuaGan; tong.Khoa += kq.Khoa; tong.Loi += kq.Loi;
            }
            lock (_khoaTep) File.Delete(dang);
            return tong;
        }

        /// <summary>Nhật ký yêu cầu của máy: một tệp mỗi ngày (trước đây mỗi yêu cầu một tệp, hai lượt cùng giây làm hỏng yêu cầu). Không bao giờ làm hỏng yêu cầu.
        /// Dòng «Request: …» giữ đúng khuôn cũ để «Đồng bộ lại từ nhật ký máy» đọc được.</summary>
        public static void GhiNhatKy(string contentRoot, string dong)
        {
            try
            {
                lock (_khoaTep)
                {
                    Directory.CreateDirectory(ThuMuc(contentRoot));
                    File.AppendAllText(Path.Combine(ThuMuc(contentRoot), "Log_" + DateTime.Today.ToString("yyyy-MM-dd") + "_00-00-00.txt"), dong + Environment.NewLine, new UTF8Encoding(false));
                }
            }
            catch (Exception) { }
        }

        /// <summary>Báo các màn quản lý «có lượt mới»: tín hiệu RỖNG (không mã, không giờ, không tên) — mỗi màn tự tải lại qua API đã kiểm quyền và đơn vị.</summary>
        public static void BaoCoMoi(INotificationHub? hub)
        {
            try { _ = hub?.SendMessage(new MODELNotification { NguoiGui = "", NguoiNhan = "", Message = "", Action = "MAYCHAMCONG-API" }); } catch (Exception) { }
        }
    }
}
