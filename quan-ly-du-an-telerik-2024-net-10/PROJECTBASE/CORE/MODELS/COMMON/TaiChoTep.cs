using System.Security.Cryptography;
using System.Text;
using System.Text.Json;

namespace MODELS.COMMON
{
    /// <summary>
    /// 11/12/2026 — CÀI TẠI CHỖ (chủ dự án: «không cần vào máy chủ, tải lên từ phần mềm bằng tài khoản admin; cái nào cần cập nhật thì tải lên thôi»).
    /// Dùng chung BE + FE: chép đè tệp của gói vào thư mục ứng dụng đang chạy, tệp không có trong gói giữ nguyên.
    ///   · Trước khi đè: sao lưu tệp cũ vào &lt;saoLuu&gt;/tep/…, tệp mới thêm ghi vào &lt;saoLuu&gt;/moi.txt → Hoàn tác trả lại đúng như trước.
    ///   · Tệp đang bị khoá (BE.dll / FE.dll do IIS nạp): Windows cho ĐỔI TÊN tệp đang nạp → đổi thành «.sbcu-…» rồi chép tệp mới vào chỗ cũ;
    ///     tệp «.sbcu-…» được dọn ở lần khởi động sau (DonTepCu).
    ///   · Tệp bảo vệ (appsettings*.json, web.config, *.lic …) KHÔNG BAO GIỜ bị đè / xoá.
    /// Sau khi chép xong ứng dụng tự khởi động lại (IIS khởi chạy lại ở lệnh kế tiếp) để nạp dll mới; tệp tĩnh (js/css/cshtml…) có hiệu lực ngay.
    /// </summary>
    public static class TaiChoTep
    {
        public sealed class KetQua
        {
            public int SoGhi { get; set; }
            public int SoMoi { get; set; }
            public int SoGiongBoQua { get; set; }
            public int SoBaoVeBoQua { get; set; }
            public int SoDoiTenKhoa { get; set; }
            public bool CoDll { get; set; }
            public List<string> TepDaGhi { get; set; } = new();
        }

        public const string DUOI_CU = ".sbcu-";

        /// <summary>Đang chạy trong IIS (ANCM) → dừng ứng dụng thì IIS tự khởi chạy lại ở lệnh kế tiếp.</summary>
        public static bool ChayTrongIIS =>
            !string.IsNullOrEmpty(Environment.GetEnvironmentVariable("APP_POOL_ID")) || !string.IsNullOrEmpty(Environment.GetEnvironmentVariable("ASPNETCORE_IIS_PHYSICAL_PATH"));

        public static string Sha(string tep)
        {
            using var s = File.OpenRead(tep);
            return Convert.ToHexString(SHA256.HashData(s)).ToLowerInvariant();
        }

        private static IEnumerable<string> LietKe(string goc)
        {
            if (!Directory.Exists(goc)) yield break;
            var opt = new EnumerationOptions { RecurseSubdirectories = true, AttributesToSkip = FileAttributes.ReparsePoint, IgnoreInaccessible = false };
            foreach (var f in Directory.EnumerateFiles(goc, "*", opt))
                yield return Path.GetRelativePath(goc, f).Replace('\\', '/');
        }

        /// <summary>Đường dẫn tương đối an toàn (không «..», không tuyệt đối) → đường dẫn đầy đủ trong gốc.</summary>
        public static string DuongDanTrong(string goc, string rel)
        {
            var full = Path.GetFullPath(Path.Combine(goc, rel.Replace('/', Path.DirectorySeparatorChar)));
            var g = Path.GetFullPath(goc).TrimEnd(Path.DirectorySeparatorChar) + Path.DirectorySeparatorChar;
            if (!full.StartsWith(g, StringComparison.OrdinalIgnoreCase)) throw new InvalidDataException("Đường dẫn ngoài thư mục ứng dụng: " + rel);
            return full;
        }

        /// <summary>Chép đè «nguon» vào «goc». saoLuu = null → không sao lưu (Sửa chữa: chỉ ghi tệp khác mã băm).</summary>
        public static KetQua ApDung(string goc, string nguon, string? saoLuu, Func<string, bool> laBaoVe, Action<string>? ghi, bool chiTepKhac = false)
        {
            var kq = new KetQua();
            var dsMoi = new List<string>();
            var dsThuMucMoi = new List<string>();   // thư mục lần cài tạo ra → Hoàn tác xoá khi rỗng
            var dsDoiTen = new List<string>();
            if (saoLuu != null) { Directory.CreateDirectory(Path.Combine(saoLuu, "tep")); }
            var tsCu = DateTime.Now.ToString("yyyyMMddHHmmss");
            try
            {
                foreach (var rel in LietKe(nguon).OrderBy(x => x, StringComparer.Ordinal))
                {
                    if (laBaoVe(rel)) { kq.SoBaoVeBoQua++; ghi?.Invoke("  · giữ nguyên (cấu hình được bảo vệ): " + rel); continue; }
                    var tu = Path.Combine(nguon, rel.Replace('/', Path.DirectorySeparatorChar));
                    var den = DuongDanTrong(goc, rel);
                    bool coSan = File.Exists(den);
                    if (coSan && new FileInfo(den).Length == new FileInfo(tu).Length && Sha(den) == Sha(tu)) { kq.SoGiongBoQua++; continue; }
                    if (saoLuu != null)
                    {
                        if (coSan)
                        {
                            var bk = DuongDanTrong(Path.Combine(saoLuu, "tep"), rel);
                            Directory.CreateDirectory(Path.GetDirectoryName(bk)!);
                            if (!File.Exists(bk)) File.Copy(den, bk, false);
                        }
                        else
                        {
                            dsMoi.Add(rel);
                            // ghi lại các thư mục cha chưa có (sâu → nông) trước khi GhiDe tạo ra
                            for (var tm = Path.GetDirectoryName(rel.Replace('/', Path.DirectorySeparatorChar)); !string.IsNullOrEmpty(tm); tm = Path.GetDirectoryName(tm))
                            {
                                var relTm = tm.Replace(Path.DirectorySeparatorChar, '/');
                                if (Directory.Exists(DuongDanTrong(goc, relTm)) || dsThuMucMoi.Contains(relTm)) break;
                                dsThuMucMoi.Add(relTm);
                            }
                        }
                    }
                    if (GhiDe(tu, den, tsCu)) { kq.SoDoiTenKhoa++; dsDoiTen.Add(rel); }
                    if (coSan) kq.SoGhi++; else kq.SoMoi++;
                    kq.TepDaGhi.Add(rel);
                    if (rel.EndsWith(".dll", StringComparison.OrdinalIgnoreCase) || rel.EndsWith(".exe", StringComparison.OrdinalIgnoreCase)
                        || rel.EndsWith(".deps.json", StringComparison.OrdinalIgnoreCase) || rel.EndsWith(".runtimeconfig.json", StringComparison.OrdinalIgnoreCase)) kq.CoDll = true;
                }
            }
            finally
            {
                if (saoLuu != null)
                {
                    File.WriteAllLines(Path.Combine(saoLuu, "moi.txt"), dsMoi);
                    File.WriteAllLines(Path.Combine(saoLuu, "thumucmoi.txt"), dsThuMucMoi);
                    File.WriteAllText(Path.Combine(saoLuu, "thongtin.json"), JsonSerializer.Serialize(new { luc = DateTime.Now, goc, soGhi = kq.SoGhi, soMoi = kq.SoMoi, tep = kq.TepDaGhi }));
                }
                GhiDanhSachCu(goc, dsDoiTen.Select(r => r + DUOI_CU + tsCu));
            }
            ghi?.Invoke($"  · ghi đè {kq.SoGhi:N0} tệp, thêm {kq.SoMoi:N0} tệp, {kq.SoGiongBoQua:N0} tệp giống hệt bỏ qua, {kq.SoBaoVeBoQua:N0} tệp cấu hình giữ nguyên{(kq.SoDoiTenKhoa > 0 ? $", {kq.SoDoiTenKhoa} tệp đang nạp đã đổi tên để thay" : "")}");
            return kq;
        }

        /// <summary>Trả lại đúng trạng thái trước lần ApDung có sao lưu «saoLuu». Trả số tệp đã trả + đã xoá.</summary>
        public static (int Tra, int Xoa, bool CoDll) HoanTac(string goc, string saoLuu, Action<string>? ghi)
        {
            if (!Directory.Exists(saoLuu)) throw new DirectoryNotFoundException("Không còn bản sao lưu: " + saoLuu);
            int tra = 0, xoa = 0; bool coDll = false;
            var tsCu = DateTime.Now.ToString("yyyyMMddHHmmss");
            var dsDoiTen = new List<string>();
            var thuTep = Path.Combine(saoLuu, "tep");
            foreach (var rel in LietKe(thuTep))
            {
                var den = DuongDanTrong(goc, rel);
                if (GhiDe(Path.Combine(thuTep, rel.Replace('/', Path.DirectorySeparatorChar)), den, tsCu)) dsDoiTen.Add(rel);
                tra++;
                if (rel.EndsWith(".dll", StringComparison.OrdinalIgnoreCase)) coDll = true;
            }
            var tepMoi = Path.Combine(saoLuu, "moi.txt");
            if (File.Exists(tepMoi))
                foreach (var rel in File.ReadAllLines(tepMoi).Where(x => !string.IsNullOrWhiteSpace(x)))
                {
                    var den = DuongDanTrong(goc, rel);
                    if (!File.Exists(den)) continue;
                    try { File.Delete(den); }
                    catch (Exception ex) when (ex is IOException or UnauthorizedAccessException) { File.Move(den, den + DUOI_CU + tsCu); dsDoiTen.Add(rel); }
                    xoa++;
                    if (rel.EndsWith(".dll", StringComparison.OrdinalIgnoreCase)) coDll = true;
                }
            // thư mục do lần cài tạo ra: xoá nếu rỗng (sâu trước), thư mục có sẵn từ trước không đụng
            var tepThuMuc = Path.Combine(saoLuu, "thumucmoi.txt");
            if (File.Exists(tepThuMuc))
                foreach (var rel in File.ReadAllLines(tepThuMuc).Where(x => !string.IsNullOrWhiteSpace(x)).OrderByDescending(x => x.Length))
                {
                    try { var d = DuongDanTrong(goc, rel); if (Directory.Exists(d) && !Directory.EnumerateFileSystemEntries(d).Any()) Directory.Delete(d); }
                    catch (Exception ex) when (ex is IOException or UnauthorizedAccessException) { }
                }
            GhiDanhSachCu(goc, dsDoiTen.Select(r => r + DUOI_CU + tsCu));
            ghi?.Invoke($"  · hoàn tác: trả lại {tra:N0} tệp, xoá {xoa:N0} tệp đã thêm");
            return (tra, xoa, coDll);
        }

        /// <summary>Chép tu → den; den đang bị khoá thì đổi tên den rồi chép. Trả true nếu phải đổi tên.</summary>
        private static bool GhiDe(string tu, string den, string tsCu)
        {
            Directory.CreateDirectory(Path.GetDirectoryName(den)!);
            var tam = den + ".sbmoi";
            File.Copy(tu, tam, true);
            try
            {
                File.Move(tam, den, true);
                return false;
            }
            catch (Exception ex) when (ex is IOException or UnauthorizedAccessException)
            {
                File.Move(den, den + DUOI_CU + tsCu);
                File.Move(tam, den, true);
                return true;
            }
        }

        private static string TepDanhSachCu(string goc) => Path.Combine(goc, "App_Data", "CapNhatTaiCho", "tep-cu.txt");

        private static void GhiDanhSachCu(string goc, IEnumerable<string> ds)
        {
            var l = ds.ToList();
            if (l.Count == 0) return;
            try { var t = TepDanhSachCu(goc); Directory.CreateDirectory(Path.GetDirectoryName(t)!); File.AppendAllLines(t, l); } catch { }
        }

        /// <summary>Gọi lúc khởi động: xoá các tệp «.sbcu-…» (bản cũ đã đổi tên khi đang bị khoá) — giờ không còn tiến trình nào giữ.</summary>
        public static void DonTepCu(string goc)
        {
            try
            {
                var t = TepDanhSachCu(goc);
                if (!File.Exists(t)) return;
                var con = new List<string>();
                foreach (var rel in File.ReadAllLines(t).Where(x => !string.IsNullOrWhiteSpace(x)).Distinct())
                {
                    try { var f = DuongDanTrong(goc, rel); if (File.Exists(f)) File.Delete(f); }
                    catch { con.Add(rel); }
                }
                if (con.Count == 0) File.Delete(t); else File.WriteAllLines(t, con);
            }
            catch { }
        }

        /// <summary>Tệp cấu hình ở gốc ứng dụng không bao giờ bị gói đè (cùng luật CapNhatCauHinh.TepBaoVe của BE).</summary>
        public static bool LaBaoVeMacDinh(string rel)
        {
            if (rel.Contains('/')) return rel.StartsWith("App_Data/", StringComparison.OrdinalIgnoreCase);
            var t = rel.ToLowerInvariant();
            return (t.StartsWith("appsettings") && t.EndsWith(".json")) || t == "web.config" || t.EndsWith(".lic");
        }
    }
}
