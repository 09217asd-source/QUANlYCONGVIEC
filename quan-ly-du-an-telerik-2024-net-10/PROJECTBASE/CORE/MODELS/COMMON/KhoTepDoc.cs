using System.Text.Json;

namespace MODELS.COMMON
{
    /// <summary>
    /// 16/12/2026 — KHO TỆP THÔNG MINH (nén theo luồng + chống trùng SHA-256) — PHẦN ĐỌC dùng chung BE / CORE.
    /// Thiết kế: DOCUMENTS/HeThong/KhoTep/ThietKe_KhoTep_ThongMinh_16-12.md
    ///
    /// Tệp đã tối ưu KHÔNG còn ở chỗ cũ «wwwroot/Files/…/x.pdf». Thay vào đó:
    ///   - tệp đánh dấu «x.pdf.sbz» (JSON nhỏ, cùng thư mục, giữ ngày sửa gốc) trỏ tới khối;
    ///   - khối «wwwroot/Files/__khotep/ab/&lt;sha256&gt;.zst|.webp|.bin» — một khối cho mọi tệp cùng nội dung (chống trùng).
    /// Đường dẫn cũ trong CSDL («Files/…/x.pdf») giữ nguyên 100 %: BE phục vụ qua KhoTepPhucVu (giải nén theo luồng, không nạp cả tệp vào RAM).
    /// Mã đọc thẳng ổ đĩa dùng:
    ///   - DuongDoc(path, thuMucDem)  → đường tệp đọc được (gốc, hoặc bản giải nén trong thư mục đệm — chỉ cho xem trước / ảnh nhỏ / nén zip);
    ///   - KhoiPhucTaiCho(path)       → trả tệp gốc về đúng chỗ cũ (trước khi SỬA tệp: nắn tài liệu…);
    ///   - CoTep(path)                → tệp còn (gốc hoặc đã tối ưu).
    /// Thư mục «__khotep» nằm trong wwwroot/Files để sao lưu tệp (SaoLuuScheduler) tự mang theo khối.
    /// </summary>
    public static class KhoTepDoc
    {
        public const string DUOI_DAU = ".sbz";
        public const string THU_MUC_KHOI = "__khotep";
        public const string NONE = "None", ZSTD = "Zstd", WEBP = "WebP";

        public sealed class DauTep
        {
            public int V { get; set; } = 1;
            public string Sha { get; set; } = "";          // sha256 nội dung GỐC (hex thường)
            public string CheDo { get; set; } = NONE;      // None | Zstd | WebP
            public string Khoi { get; set; } = "";         // đường khối, tương đối với thư mục Files (vd «__khotep/ab/abcd….zst»)
            public long CoGoc { get; set; }                // byte tệp gốc
            public long CoLuu { get; set; }                // byte khối
            public string? ShaLuu { get; set; }            // sha256 của khối (WebP: nội dung phục vụ khác gốc)
            public string? Kieu { get; set; }              // Content-Type khi phục vụ
            public string? TenGoc { get; set; }            // tên tệp gốc
            public DateTime? SuaGoc { get; set; }          // ngày sửa tệp gốc (UTC)
        }

        static readonly JsonSerializerOptions _json = new() { PropertyNamingPolicy = null, WriteIndented = false };

        public static string DuongDau(string duongTep) => duongTep + DUOI_DAU;

        /// <summary>Đọc tệp đánh dấu của «duongTep» (thử cả dạng Unicode NFC / NFD). null nếu không có.</summary>
        public static DauTep? DocDau(string duongTep)
        {
            foreach (var d in CacDang(duongTep))
            {
                var p = DuongDau(d);
                if (!File.Exists(p)) continue;
                try { return JsonSerializer.Deserialize<DauTep>(File.ReadAllText(p), _json); } catch { return null; }
            }
            return null;
        }

        public static string GhiDauJson(DauTep d) => JsonSerializer.Serialize(d, _json);

        static IEnumerable<string> CacDang(string duong)
        {
            yield return duong;
            string? c = null, dd = null;
            try { c = duong.Normalize(System.Text.NormalizationForm.FormC); } catch { }
            try { dd = duong.Normalize(System.Text.NormalizationForm.FormD); } catch { }
            if (c != null && c != duong) yield return c;
            if (dd != null && dd != duong && dd != c) yield return dd;
        }

        /// <summary>Thư mục «Files» chứa «duongTep» (đi lên tới thư mục tên Files). null nếu không thuộc Files.</summary>
        public static string? GocFiles(string duongTep)
        {
            var d = new DirectoryInfo(Path.GetDirectoryName(Path.GetFullPath(duongTep)) ?? "");
            while (d != null)
            {
                if (string.Equals(d.Name, "Files", StringComparison.OrdinalIgnoreCase)) return d.FullName;
                d = d.Parent;
            }
            return null;
        }

        /// <summary>Đường đầy đủ của khối theo tệp đánh dấu (chặn ra ngoài Files/__khotep).</summary>
        public static string? DuongKhoi(string duongTep, DauTep dau)
        {
            var goc = GocFiles(duongTep); if (goc == null || string.IsNullOrEmpty(dau.Khoi)) return null;
            var kho = Path.GetFullPath(Path.Combine(goc, THU_MUC_KHOI)) + Path.DirectorySeparatorChar;
            var p = Path.GetFullPath(Path.Combine(goc, dau.Khoi.Replace('/', Path.DirectorySeparatorChar)));
            if (!p.StartsWith(kho, StringComparison.OrdinalIgnoreCase))
            {   // khối «tại chỗ» (tệp None chưa chuyển vào kho) không có đánh dấu — chỉ chấp nhận trong Files
                return null;
            }
            // khối đang chờ dọn («.xoa», tiến trình đối chiếu thấy không còn tham chiếu) vẫn đọc được
            return File.Exists(p) || !File.Exists(p + ".xoa") ? p : p + ".xoa";
        }

        /// <summary>Tệp còn trên máy chủ (gốc hoặc đã tối ưu, khối còn).</summary>
        public static bool CoTep(string duongTep)
        {
            if (File.Exists(duongTep)) return true;
            var d = DocDau(duongTep); if (d == null) return false;
            var k = DuongKhoi(duongTep, d); return k != null && File.Exists(k);
        }

        /// <summary>Mở luồng đọc NỘI DUNG PHỤC VỤ (Zstd → giải nén theo luồng; WebP → ảnh WebP; None → khối nguyên). null nếu không có.</summary>
        public static Stream? MoDoc(string duongTep)
        {
            if (File.Exists(duongTep)) return new FileStream(duongTep, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete, 1 << 16, FileOptions.SequentialScan);
            var d = DocDau(duongTep); if (d == null) return null;
            return MoKhoi(duongTep, d);
        }

        public static Stream? MoKhoi(string duongTep, DauTep d)
        {
            var k = DuongKhoi(duongTep, d); if (k == null || !File.Exists(k)) return null;
            var fs = new FileStream(k, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete, 1 << 16, FileOptions.SequentialScan | FileOptions.Asynchronous);
            if (d.CheDo == ZSTD) return new ZstdSharp.DecompressionStream(fs, 1 << 17, leaveOpen: false);
            return fs;
        }

        /// <summary>Đường tệp đọc được cho mã đọc thẳng ổ đĩa: gốc nếu còn; tệp đã tối ưu → bản giải nén trong thư mục đệm
        /// (tên = sha + đuôi thật: «.webp» cho ảnh đã chuyển), dùng lại nếu đã có. null nếu không có tệp.</summary>
        public static string? DuongDoc(string duongTep, string thuMucDem)
        {
            if (File.Exists(duongTep)) return duongTep;
            var d = DocDau(duongTep); if (d == null) return null;
            var k = DuongKhoi(duongTep, d); if (k == null || !File.Exists(k)) return null;
            if (d.CheDo == NONE) return k;   // khối nguyên — đọc thẳng được (đuôi .bin: nơi gọi xét đuôi theo tên gốc)
            var duoi = d.CheDo == WEBP ? ".webp" : Path.GetExtension(duongTep);
            Directory.CreateDirectory(thuMucDem);
            var dich = Path.Combine(thuMucDem, d.Sha + duoi);
            if (File.Exists(dich) && (d.CheDo != ZSTD || new FileInfo(dich).Length == d.CoGoc)) return dich;
            var tam = dich + "." + Guid.NewGuid().ToString("N") + ".tam";
            using (var vao = MoKhoi(duongTep, d)!)
            using (var ra = new FileStream(tam, FileMode.CreateNew, FileAccess.Write, FileShare.None, 1 << 16))
                vao.CopyTo(ra);
            File.Move(tam, dich, true);
            return dich;
        }

        /// <summary>Trả tệp về đúng chỗ cũ (trước khi SỬA / chép đè tệp). Ảnh đã chuyển WebP trả về nội dung WebP dưới tên cũ.
        /// Tệp đánh dấu bị xoá; khối còn để tiến trình tối ưu đếm lại số tham chiếu. true nếu tệp gốc có ở chỗ cũ sau khi chạy.</summary>
        public static bool KhoiPhucTaiCho(string duongTep)
        {
            if (File.Exists(duongTep)) return true;
            foreach (var dang in CacDang(duongTep))
            {
                var dauP = DuongDau(dang);
                if (!File.Exists(dauP)) continue;
                DauTep? d; try { d = JsonSerializer.Deserialize<DauTep>(File.ReadAllText(dauP), _json); } catch { return false; }
                if (d == null) return false;
                var tam = dang + "." + Guid.NewGuid().ToString("N") + ".tam";
                using (var vao = MoKhoi(dang, d))
                {
                    if (vao == null) return false;
                    using var ra = new FileStream(tam, FileMode.CreateNew, FileAccess.Write, FileShare.None, 1 << 16);
                    vao.CopyTo(ra);
                }
                File.Move(tam, dang, false);
                try { if (d.SuaGoc.HasValue) File.SetLastWriteTimeUtc(dang, d.SuaGoc.Value); } catch { }
                try { File.Delete(dauP); } catch { }
                return true;
            }
            return false;
        }

        /// <summary>Chuyển cả tệp đánh dấu (khi tệp gốc đã tối ưu) — dùng ở thùng rác. Không có đánh dấu → false.</summary>
        public static bool ChuyenDau(string tu, string den)
        {
            var p = DuongDau(tu);
            if (!File.Exists(p)) return false;
            Directory.CreateDirectory(Path.GetDirectoryName(den)!);
            File.Move(p, DuongDau(den), true);
            return true;
        }

        /// <summary>Xoá tệp đánh dấu (xoá hẳn tệp). Khối do tiến trình tối ưu dọn khi không còn đánh dấu nào trỏ tới.</summary>
        public static void XoaDau(string duongTep)
        {
            foreach (var d in CacDang(duongTep)) try { var p = DuongDau(d); if (File.Exists(p)) File.Delete(p); } catch { }
        }
    }
}
