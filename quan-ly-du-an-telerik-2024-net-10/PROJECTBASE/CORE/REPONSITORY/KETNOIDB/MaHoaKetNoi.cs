// 06/12/2026 — THAY ENCRYPT.dll + License:Key (chủ dự án chọn «Phương án B»).
// Giữ nguyên tên namespace ENCRYPT + IEncryptDecrypt để ~50 chỗ đang gọi enc.DecryptText(chuỗi kết nối) không phải sửa.
//
// Chuỗi kết nối "DatabaseContext" trong appsettings.json nhận 3 dạng, xét theo thứ tự ƯU TIÊN (chủ dự án 06/12):
//   1) chuỗi kết nối thường (có "Data Source=" / "Server=" …) — dùng thẳng, không giải mã.
//   2) "sb1:<base64>"  — mã hoá AES-256-GCM. Sinh bằng:  dotnet BE.dll --ma-hoa-ket-noi "Data Source=...;..."
//   3) còn lại = dạng CŨ của ENCRYPT.dll → giải bằng Libs/ENCRYPT.dll (extern alias EncryptCu) với License:Key
//      (appsettings, không có thì khoá cũ nhúng sẵn). ENCRYPT.dll chỉ chạy được trên Windows (có chống can thiệp);
//      chỉ nạp khi thật sự gặp chuỗi dạng cũ — dạng 1, 2 không đụng tới dll.
//
// Khoá: biến môi trường SB_DB_KEY (nếu máy chủ đặt) — không có thì dùng khoá nhúng sẵn dưới đây (không cần điền gì trong appsettings).
// Đổi khoá = đặt SB_DB_KEY rồi sinh lại chuỗi sb1: bằng lệnh trên.
extern alias EncryptCu;
using System.Runtime.CompilerServices;
using System.Security.Cryptography;
using System.Text;

namespace ENCRYPT
{
    public interface IEncryptDecrypt
    {
        string EncryptText(string text);
        string DecryptText(string text);
    }

    public class EncryptDecrypt : IEncryptDecrypt
    {
        public const string TIEN_TO = "sb1:";
        /// <summary>«sb2:» — dạng Google Apps Script mã hoá được (không có AES): HMAC-SHA256 dạng dòng (CTR) + thẻ HMAC-SHA256 (mã hoá rồi ký).
        /// Cùng khoá với sb1 (SHA-256 của SB_DB_KEY / khoá nhúng). Gói = nonce 16 B + thẻ 32 B + bản mã. Script mẫu: DOCUMENTS/HeThong/AppsScript_MaHoaKetNoi_06-12.gs</summary>
        public const string TIEN_TO_2 = "sb2:";
        public static bool LaChuoiMaHoaMoi(string? s) => s != null && (s.TrimStart().StartsWith(TIEN_TO, StringComparison.Ordinal) || s.TrimStart().StartsWith(TIEN_TO_2, StringComparison.Ordinal));
        private const string KHOA_NHUNG = "SmartBee|HiNova|KetNoiCSDL|2026-12-06|b7Q2xV9mR4tK8wZ1";
        private static string KHOA_CU_NHUNG => (System.Environment.GetEnvironmentVariable("SMARTBEE_LEGACY_DB_KEY") ?? throw new System.InvalidOperationException("Set SMARTBEE_LEGACY_DB_KEY"));   // License:Key cũ — chỉ để đọc chuỗi kết nối dạng ENCRYPT.dll
        private readonly byte[] _khoa;
        private readonly string _khoaCu;

        public EncryptDecrypt() : this(null, null) { }
        public EncryptDecrypt(string khoa) : this(khoa, null) { }

        /// <param name="khoa">Khoá «sb1:». Bỏ trống → SB_DB_KEY (biến môi trường) → khoá nhúng sẵn.</param>
        /// <param name="khoaCu">License:Key để giải chuỗi dạng cũ bằng ENCRYPT.dll. Bỏ trống → khoá cũ nhúng sẵn.</param>
        public EncryptDecrypt(string khoa, string khoaCu)
        {
            _khoaCu = string.IsNullOrWhiteSpace(khoaCu) ? KHOA_CU_NHUNG : khoaCu;
            if (string.IsNullOrWhiteSpace(khoa)) khoa = Environment.GetEnvironmentVariable("SB_DB_KEY");
            if (string.IsNullOrWhiteSpace(khoa)) khoa = KHOA_NHUNG;
            _khoa = SHA256.HashData(Encoding.UTF8.GetBytes(khoa));
        }

        public string EncryptText(string text)
        {
            if (string.IsNullOrEmpty(text)) return text;
            var nonce = RandomNumberGenerator.GetBytes(12);
            var ban = Encoding.UTF8.GetBytes(text);
            var ma = new byte[ban.Length];
            var the = new byte[16];
            using (var aes = new AesGcm(_khoa, 16)) aes.Encrypt(nonce, ban, ma, the);
            var goi = new byte[12 + 16 + ma.Length];
            Buffer.BlockCopy(nonce, 0, goi, 0, 12);
            Buffer.BlockCopy(the, 0, goi, 12, 16);
            Buffer.BlockCopy(ma, 0, goi, 28, ma.Length);
            return TIEN_TO + Convert.ToBase64String(goi);
        }

        public string DecryptText(string text)
        {
            if (string.IsNullOrWhiteSpace(text))
            {
                // 06/12/2026 — appsettings không có DatabaseContext (dự phòng DatabaseContext1…): GetConnectionString("DatabaseContext") = null → chuỗi mặc định đang dùng
                if (KetNoiDong.MacDinhKhiThieu != null) return KetNoiDong.Lay() ?? KetNoiDong.MacDinhKhiThieu;
                return text;
            }
            text = text.Trim();
            // 06/12/2026 — chuỗi «DatabaseContext» của appsettings mà tên miền đang dùng có chuỗi riêng từ Google (cột KetNoi) → trả chuỗi riêng
            if (KetNoiDong.ChuoiGoc != null && text == KetNoiDong.ChuoiGoc) { var rieng = KetNoiDong.Lay(); if (rieng != null) return rieng; }
            if (LaChuoiKetNoiThuong(text)) return text;   // 1) ưu tiên chuỗi thường
            if (LaChuoiMaHoaMoi(text)) return GiaiSb1(text);   // 2) sb1 / sb2
            return GiaiMaCu(text);   // 3) dạng cũ
        }

        /// <summary>Giải chuỗi «sb1:…» (không xét chuỗi riêng theo tên miền) — dùng cho chuỗi Google trả về (cột KetNoi)</summary>
        public string GiaiSb1(string text)
        {
            text = (text ?? "").Trim();
            if (text.StartsWith(TIEN_TO_2, StringComparison.Ordinal)) return GiaiSb2(text);
            if (!text.StartsWith(TIEN_TO, StringComparison.Ordinal)) throw new InvalidOperationException("Không phải chuỗi «sb1:» / «sb2:».");
            byte[] goi;
            try { goi = Convert.FromBase64String(text.Substring(TIEN_TO.Length)); }
            catch (FormatException) { throw new InvalidOperationException("Chuỗi kết nối «sb1:» bị hỏng (không phải base64)."); }
            if (goi.Length < 29) throw new InvalidOperationException("Chuỗi kết nối «sb1:» bị hỏng (quá ngắn).");
            var ban = new byte[goi.Length - 28];
            try
            {
                using var aes = new AesGcm(_khoa, 16);
                aes.Decrypt(goi.AsSpan(0, 12), goi.AsSpan(28), goi.AsSpan(12, 16), ban);
            }
            catch (CryptographicException)
            {
                throw new InvalidOperationException("Không giải mã được chuỗi kết nối «sb1:» — sai khoá (biến môi trường SB_DB_KEY khác lúc mã hoá?).");
            }
            return Encoding.UTF8.GetString(ban);
        }

        private static byte[] Hmac(byte[] khoa, byte[] dl) => HMACSHA256.HashData(khoa, dl);
        private static byte[] Noi(params byte[][] cac) { var kq = new byte[cac.Sum(c => c.Length)]; int i = 0; foreach (var c in cac) { Buffer.BlockCopy(c, 0, kq, i, c.Length); i += c.Length; } return kq; }
        private static byte[] So32(int i) => new[] { (byte)(i >> 24), (byte)(i >> 16), (byte)(i >> 8), (byte)i };
        private static byte[] Dong(byte[] kEnc, byte[] nonce, byte[] vao)
        {
            var ra = new byte[vao.Length];
            for (int i = 0, khoi = 0; i < vao.Length; khoi++)
            {
                var ks = Hmac(kEnc, Noi(nonce, So32(khoi)));
                for (int j = 0; j < 32 && i < vao.Length; j++, i++) ra[i] = (byte)(vao[i] ^ ks[j]);
            }
            return ra;
        }

        /// <summary>Mã hoá dạng «sb2:» (cùng cách Apps Script) — để thử / đối chiếu</summary>
        public string EncryptText2(string text)
        {
            var kEnc = Hmac(_khoa, Encoding.UTF8.GetBytes("sb2-enc")); var kMac = Hmac(_khoa, Encoding.UTF8.GetBytes("sb2-mac"));
            var nonce = RandomNumberGenerator.GetBytes(16);
            var ma = Dong(kEnc, nonce, Encoding.UTF8.GetBytes(text));
            return TIEN_TO_2 + Convert.ToBase64String(Noi(nonce, Hmac(kMac, Noi(nonce, ma)), ma));
        }

        private string GiaiSb2(string text)
        {
            byte[] goi;
            try { goi = Convert.FromBase64String(text.Substring(TIEN_TO_2.Length)); }
            catch (FormatException) { throw new InvalidOperationException("Chuỗi kết nối «sb2:» bị hỏng (không phải base64)."); }
            if (goi.Length < 49) throw new InvalidOperationException("Chuỗi kết nối «sb2:» bị hỏng (quá ngắn).");
            var kEnc = Hmac(_khoa, Encoding.UTF8.GetBytes("sb2-enc")); var kMac = Hmac(_khoa, Encoding.UTF8.GetBytes("sb2-mac"));
            var nonce = goi.AsSpan(0, 16).ToArray(); var the = goi.AsSpan(16, 32).ToArray(); var ma = goi.AsSpan(48).ToArray();
            if (!CryptographicOperations.FixedTimeEquals(the, Hmac(kMac, Noi(nonce, ma))))
                throw new InvalidOperationException("Không giải mã được chuỗi kết nối «sb2:» — sai khoá (SB_DB_KEY của Apps Script khác máy chủ?) hoặc chuỗi bị sửa.");
            return Encoding.UTF8.GetString(Dong(kEnc, nonce, ma));
        }

        /// <summary>Dạng cũ: giải bằng Libs/ENCRYPT.dll. Tách hàm riêng (NoInlining) để dll chỉ nạp khi thật sự cần.</summary>
        [MethodImpl(MethodImplOptions.NoInlining)]
        private string GiaiMaCu(string text)
        {
            // ENCRYPT.dll có lớp chống can thiệp: trên macOS/Linux làm SẬP cả tiến trình (AccessViolation, không bắt được) → chặn trước
            if (!OperatingSystem.IsWindows())
                throw new InvalidOperationException("Chuỗi kết nối dạng cũ (ENCRYPT.dll) chỉ giải được trên Windows — dùng chuỗi thường hoặc «sb1:».");
            string kq;
            try { kq = GoiEncryptDll(_khoaCu, text); }
            catch (Exception e) { throw new InvalidOperationException("Không giải mã được chuỗi kết nối dạng cũ bằng ENCRYPT.dll (sai License:Key?): " + e.Message, e); }
            if (string.IsNullOrWhiteSpace(kq) || !LaChuoiKetNoiThuong(kq))
                throw new InvalidOperationException("ENCRYPT.dll giải ra chuỗi không phải chuỗi kết nối — kiểm License:Key hoặc dùng chuỗi thường / «sb1:».");
            return kq;
        }

        [MethodImpl(MethodImplOptions.NoInlining)]
        private static string GoiEncryptDll(string khoa, string text) => new EncryptCu::ENCRYPT.EncryptDecrypt(khoa).DecryptText(text);

        public static bool LaChuoiKetNoiThuong(string s) =>
            s.Contains('=') && (s.Contains("Data Source", StringComparison.OrdinalIgnoreCase) || s.Contains("Server", StringComparison.OrdinalIgnoreCase)
                                || s.Contains("Initial Catalog", StringComparison.OrdinalIgnoreCase));
    }

    /// <summary>
    /// 06/12/2026 — CHUỖI KẾT NỐI RIÊNG THEO TÊN MIỀN, do Google Apps Script bản quyền trả về (chủ dự án: «dùng Google Apps Script luôn»).
    /// Dòng bản quyền trên Sheet có cột KetNoi = chuỗi «sb1:…» (không bao giờ gửi mật khẩu dạng thường) → Google trả data.ketNoi khi ACTIVE
    /// → BanQuyenService.DocKetQua giải mã + kiểm → Dat(bound, chuỗi). DbContext (ConfigService) và mọi chỗ enc.DecryptText(chuỗi appsettings)
    /// dùng chuỗi riêng của bound đang phục vụ; không có → chuỗi appsettings (PROD). Chỉ trong RAM (stateless): BE khởi động lại thì
    /// tới khi tên miền được hỏi Google lần đầu vẫn là appsettings. Mất kết nối Google → GIỮ chuỗi đã biết (không tự nhảy về PROD giữa chừng);
    /// Google trả ACTIVE mà ô KetNoi trống → bỏ chuỗi riêng, về appsettings.
    /// </summary>
    public static class KetNoiDong
    {
        private static readonly System.Collections.Concurrent.ConcurrentDictionary<string, string> _theoBound = new(StringComparer.OrdinalIgnoreCase);
        /// <summary>Chuỗi «DatabaseContext» trong appsettings (đã Trim) — ConfigService gán lúc khởi động</summary>
        public static string? ChuoiGoc { get; set; }
        /// <summary>bound đang phục vụ (theo X-SB-Host của lệnh, không có → tên miền gần nhất) — ConfigService gán lúc khởi động</summary>
        public static Func<string?>? LayBound { get; set; }

        public static void Dat(string bound, string? chuoiThuong)
        {
            if (string.IsNullOrWhiteSpace(bound)) return;
            if (string.IsNullOrWhiteSpace(chuoiThuong)) _theoBound.TryRemove(bound, out _);
            else _theoBound[bound] = chuoiThuong;
        }

        public static string? Lay(string? bound = null)
        {
            if (_theoBound.IsEmpty) return null;
            try { bound ??= LayBound?.Invoke(); } catch { bound = null; }
            return !string.IsNullOrWhiteSpace(bound) && _theoBound.TryGetValue(bound, out var cs) ? cs : null;
        }

        /// <summary>Chuỗi mặc định (đã giải) khi appsettings KHÔNG có DatabaseContext mà dùng dự phòng DatabaseContext1… — null khi có DatabaseContext</summary>
        public static string? MacDinhKhiThieu { get; set; }

        /// <summary>Chọn chuỗi mặc định: DatabaseContext nếu có giá trị; không thì DatabaseContext1, 2, 3… (theo số tăng dần) — (tên, giá trị) hoặc (null, null)</summary>
        public static (string? Ten, string? GiaTri) ChonMacDinh(IEnumerable<(string Ten, string? GiaTri)> chuoi)
        {
            var ds = chuoi.Where(c => !string.IsNullOrWhiteSpace(c.GiaTri)).ToList();
            var dc = ds.FirstOrDefault(c => c.Ten == "DatabaseContext");
            if (dc.Ten != null) return (dc.Ten, dc.GiaTri);
            var duPhong = ds.Select(c => (c.Ten, c.GiaTri, So: c.Ten.StartsWith("DatabaseContext", StringComparison.Ordinal) && int.TryParse(c.Ten.Substring("DatabaseContext".Length), out var n) && n > 0 ? n : -1))
                            .Where(c => c.So > 0).OrderBy(c => c.So).FirstOrDefault();
            return duPhong.Ten != null ? (duPhong.Ten, duPhong.GiaTri) : (null, null);
        }

        public static bool Co(string? bound) => !string.IsNullOrWhiteSpace(bound) && _theoBound.ContainsKey(bound);

        /// <summary>Tên CSDL (Initial Catalog) đang dùng cho bound — để hiện ở màn Bản quyền (không lộ mật khẩu)</summary>
        public static string? TenCsdl(string? bound)
        {
            var cs = Lay(bound ?? "");
            if (cs == null) return null;
            try { return new Microsoft.Data.SqlClient.SqlConnectionStringBuilder(cs).InitialCatalog; } catch { return "?"; }
        }
    }
}
