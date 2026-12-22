using System.Security.Cryptography;
using System.Text;
using System.Text.Json;

namespace BE.Helper.CapNhat
{
    /// <summary>
    /// 12/12/2026 — KHOÁ TRIỂN KHAI (chủ dự án chọn phương án B + C: «deploy từ Claude → đẩy lên phần mềm → máy chủ tự cài»).
    /// Không dùng mật khẩu người dùng. Hai loại khoá, admin tạo / thu hồi trên màn «Cập nhật &amp; Phục hồi»:
    ///   · "trienkhai" — cho máy build (Claude trên Mac): tải gói lên (BẮT BUỘC kèm chữ ký ECDSA P-256 đúng khoá công khai đăng ký cùng khoá),
    ///                   xem trạng thái, đọc danh sách tệp đang chạy để chỉ gói tệp khác. KHÔNG cài được trừ khi máy chủ đặt
    ///                   "CapNhat:TrienKhai:CanDuyet": false (chỉ dùng ở máy ảo / DEV) và khoá có QuyenCai.
    ///   · "tactu"     — cho tác tử FE (FE tự lấy lệnh cài, không cần mở trình duyệt). FE tự xin qua trang quản trị, không ai thấy khoá.
    /// Lưu ở App_Data/Keys/khoa-trienkhai.json: CHỈ mã băm SHA-256 của khoá (khoá chỉ hiện một lần lúc tạo), hạn dùng, thu hồi, lần dùng cuối + IP.
    /// </summary>
    public sealed class TrienKhaiKhoa
    {
        public const string HEADER = "X-SB-Khoa";
        public const string LOAI_TRIEN_KHAI = "trienkhai", LOAI_TAC_TU = "tactu";

        public sealed class Muc
        {
            public string Id { get; set; } = Guid.NewGuid().ToString("N")[..10];
            public string Ten { get; set; } = "";
            public string Loai { get; set; } = LOAI_TRIEN_KHAI;
            public string BamKhoa { get; set; } = "";          // SHA-256 hex của khoá
            public string DauKhoa { get; set; } = "";          // 8 ký tự đầu — chỉ để nhận biết
            public string? KhoaCongKhai { get; set; }          // PEM SPKI ECDSA P-256 (loại trienkhai)
            public bool QuyenCai { get; set; }
            public string? TaoBoi { get; set; }
            public DateTime TaoLuc { get; set; } = DateTime.Now;
            public DateTime? HetHan { get; set; }
            public DateTime? ThuHoiLuc { get; set; }
            public string? ThuHoiBoi { get; set; }
            public DateTime? DungLanCuoi { get; set; }
            public string? IpCuoi { get; set; }
            public int SoLanDung { get; set; }
            public bool ConHieuLuc => ThuHoiLuc == null && (HetHan == null || HetHan > DateTime.Now);
        }

        private readonly string _tep;
        private readonly object _khoa = new();
        private static readonly JsonSerializerOptions _json = new() { WriteIndented = true };

        public TrienKhaiKhoa(CapNhatCauHinh cfg) { _tep = Path.Combine(cfg.ThuMucKhoa, "khoa-trienkhai.json"); }

        private List<Muc> Doc()
        {
            try { return File.Exists(_tep) ? JsonSerializer.Deserialize<List<Muc>>(File.ReadAllText(_tep)) ?? new() : new(); }
            catch { return new(); }
        }

        private void Ghi(List<Muc> ds)
        {
            Directory.CreateDirectory(Path.GetDirectoryName(_tep)!);
            var tam = _tep + ".tmp";
            File.WriteAllText(tam, JsonSerializer.Serialize(ds, _json));
            File.Move(tam, _tep, true);
        }

        public static string Bam(string khoa) => Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(khoa.Trim()))).ToLowerInvariant();

        /// <summary>Danh sách (không có mã băm) cho màn quản trị</summary>
        public List<object> DanhSach()
        {
            lock (_khoa)
                return Doc().OrderByDescending(x => x.TaoLuc).Select(x => (object)new
                {
                    x.Id, x.Ten, x.Loai, x.DauKhoa, CoKhoaCongKhai = !string.IsNullOrWhiteSpace(x.KhoaCongKhai), x.QuyenCai, x.TaoBoi, x.TaoLuc, x.HetHan,
                    x.ThuHoiLuc, x.ThuHoiBoi, x.DungLanCuoi, x.IpCuoi, x.SoLanDung, x.ConHieuLuc,
                }).ToList();
        }

        /// <summary>Tạo khoá — trả khoá dạng rõ (chỉ một lần). Loại tactu: thu hồi các khoá tactu cũ.</summary>
        public (Muc Muc, string Khoa) Tao(string ten, string loai, int? soNgay, string? khoaCongKhai, bool quyenCai, string nguoi)
        {
            if (loai != LOAI_TRIEN_KHAI && loai != LOAI_TAC_TU) throw new InvalidOperationException("Loại khoá không hợp lệ.");
            if (loai == LOAI_TRIEN_KHAI)
            {
                if (string.IsNullOrWhiteSpace(khoaCongKhai)) throw new InvalidOperationException("Khoá triển khai cần khoá công khai ký gói (dán từ máy build — lệnh «trienkhai.py khoa-ky»).");
                using var ec = ECDsa.Create();
                try { ec.ImportFromPem(khoaCongKhai); } catch (Exception ex) { throw new InvalidOperationException("Khoá công khai không đọc được (cần PEM «BEGIN PUBLIC KEY» ECDSA P-256): " + ex.Message); }
                if (ec.KeySize != 256) throw new InvalidOperationException("Khoá công khai phải là ECDSA P-256.");
            }
            var rand = RandomNumberGenerator.GetBytes(32);
            var khoa = "sbk_" + Convert.ToBase64String(rand).TrimEnd('=').Replace('+', '-').Replace('/', '_');
            var m = new Muc
            {
                Ten = string.IsNullOrWhiteSpace(ten) ? (loai == LOAI_TAC_TU ? "Tác tử FE" : "Máy build") : ten.Trim()[..Math.Min(ten.Trim().Length, 100)],
                Loai = loai, BamKhoa = Bam(khoa), DauKhoa = khoa[..8], KhoaCongKhai = loai == LOAI_TRIEN_KHAI ? khoaCongKhai!.Trim() : null,
                QuyenCai = loai == LOAI_TRIEN_KHAI && quyenCai, TaoBoi = nguoi,
                HetHan = soNgay is > 0 ? DateTime.Now.AddDays(Math.Min(soNgay.Value, 3650)) : null,
            };
            lock (_khoa)
            {
                var ds = Doc();
                if (loai == LOAI_TAC_TU)
                    foreach (var c in ds.Where(x => x.Loai == LOAI_TAC_TU && x.ThuHoiLuc == null)) { c.ThuHoiLuc = DateTime.Now; c.ThuHoiBoi = nguoi + " (thay bằng khoá tác tử mới)"; }
                ds.Add(m);
                Ghi(ds);
            }
            return (m, khoa);
        }

        public bool ThuHoi(string id, string nguoi)
        {
            lock (_khoa)
            {
                var ds = Doc();
                var m = ds.FirstOrDefault(x => x.Id == id);
                if (m == null || m.ThuHoiLuc != null) return false;
                m.ThuHoiLuc = DateTime.Now; m.ThuHoiBoi = nguoi;
                Ghi(ds);
                return true;
            }
        }

        /// <summary>Kiểm khoá trong header. Trả mục còn hiệu lực đúng loại, null nếu sai / thu hồi / hết hạn. Ghi lần dùng.</summary>
        public Muc? Kiem(string? khoa, string loai, string? ip)
        {
            if (string.IsNullOrWhiteSpace(khoa) || !khoa.StartsWith("sbk_") || khoa.Length > 200) return null;
            var bam = Encoding.ASCII.GetBytes(Bam(khoa));
            lock (_khoa)
            {
                var ds = Doc();
                var m = ds.FirstOrDefault(x => x.Loai == loai && x.BamKhoa.Length == bam.Length && CryptographicOperations.FixedTimeEquals(Encoding.ASCII.GetBytes(x.BamKhoa), bam));
                if (m == null || !m.ConHieuLuc) return null;
                // ghi lần dùng (tác tử hỏi mỗi vài giây — chỉ ghi khi cách lần trước > 5 phút hoặc đổi IP)
                if (m.DungLanCuoi == null || (DateTime.Now - m.DungLanCuoi.Value).TotalMinutes > 5 || m.IpCuoi != ip || loai == LOAI_TRIEN_KHAI)
                {
                    m.DungLanCuoi = DateTime.Now; m.IpCuoi = ip; m.SoLanDung++;
                    try { Ghi(ds); } catch { }
                }
                return m;
            }
        }

        /// <summary>Kiểm chữ ký ECDSA P-256 (DER, SHA-256) của tệp gói bằng khoá công khai của khoá triển khai.</summary>
        public static bool KiemChuKy(Muc m, string tepGoi, string? chuKyBase64)
        {
            if (string.IsNullOrWhiteSpace(m.KhoaCongKhai) || string.IsNullOrWhiteSpace(chuKyBase64)) return false;
            byte[] ck;
            try { ck = Convert.FromBase64String(chuKyBase64.Trim()); } catch { return false; }
            using var ec = ECDsa.Create();
            ec.ImportFromPem(m.KhoaCongKhai);
            using var s = File.OpenRead(tepGoi);
            return ec.VerifyData(s, ck, HashAlgorithmName.SHA256, DSASignatureFormat.Rfc3279DerSequence);
        }
    }
}
