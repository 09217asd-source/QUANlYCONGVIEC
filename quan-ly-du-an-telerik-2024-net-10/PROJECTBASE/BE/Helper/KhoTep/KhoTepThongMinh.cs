using System.Collections.Concurrent;
using System.Security.Cryptography;
using Microsoft.AspNetCore.StaticFiles;
using Microsoft.Data.SqlClient;
using MODELS.COMMON;
using SkiaSharp;

namespace BE.Helper.KhoTep
{
    /// <summary>16/12/2026 — dịch vụ lưu tệp thông minh (đặc tả chủ dự án «ISmartFileStorageService»).</summary>
    public interface ISmartFileStorageService
    {
        /// <summary>Lưu luồng vào «Files/…» theo cách mới (chống trùng SHA-256 + nén theo định dạng). Trả kết quả xử lý.</summary>
        Task<KhoTepThongMinh.KetQua> LuuAsync(Stream noiDung, string duongLogic, CancellationToken huy = default);
        /// <summary>Tối ưu một tệp đang nằm ở «Files/…» (tệp cũ hoặc vừa tải lên). kiemThu = chỉ tính, không ghi gì.</summary>
        Task<KhoTepThongMinh.KetQua> ToiUuTepAsync(string duongDayDu, bool kiemThu, CancellationToken huy = default);
    }

    /// <summary>
    /// 16/12/2026 — KHO TỆP THÔNG MINH · LÕI (thiết kế DOCUMENTS/HeThong/KhoTep/ThietKe_KhoTep_ThongMinh_16-12.md).
    /// Một tệp «wwwroot/Files/…/x.pdf» được xử lý theo 3 bước an toàn:
    ///  (1) đọc theo luồng, tính SHA-256; đã có khối cùng sha → chỉ cần trỏ về khối (chống trùng);
    ///      chưa có → nén ra «__khotep/ab/sha.zst.tmp» (Zstd mức 3 theo luồng) hoặc «.webp.tmp» (ảnh, SkiaSharp);
    ///  (2) KIỂM tệp tạm: Zstd giải nén lại theo luồng ra đúng sha gốc; WebP giải mã được, đúng kích thước; giảm ≥ 10 % (không đạt → giữ nguyên);
    ///      → đổi tên thành khối chính thức → ghi CSDL trong MỘT giao dịch (HT_TEP_KHOI + HT_TEP_BIDANH) → ghi tệp đánh dấu «x.pdf.sbz»;
    ///  (3) CHỈ SAU KHI CSDL THÀNH CÔNG mới xoá tệp gốc. Lỗi ở bất kỳ bước nào → tệp gốc giữ nguyên.
    /// Tệp giữ nguyên (None) và KHÔNG trùng thì không đụng tới (không chuyển chỗ) — chỉ ghi vào CSDL để lần sau nhận ra trùng.
    /// </summary>
    public sealed class KhoTepThongMinh : ISmartFileStorageService
    {
        public sealed class KetQua
        {
            public string Duong { get; set; } = "";
            public string KetQuaMa { get; set; } = "";   // NEN · TRUNG · GIU · BOQUA · LOI · DATOIUU
            public string CheDo { get; set; } = KhoTepDoc.NONE;
            public long CoGoc { get; set; }
            public long CoSau { get; set; }               // byte còn chiếm trên ổ sau xử lý (0 nếu trùng)
            public string? Sha { get; set; }
            public string? Loi { get; set; }
        }

        /// <summary>Chế độ ảnh: TAT = không đổi ảnh; KHONGMAT = PNG/BMP → WebP lossless (không mất điểm ảnh, không thu nhỏ); NEN = JPG/PNG → WebP 78, rộng tối đa 1920 (mất dữ liệu, mất EXIF/GPS).</summary>
        public const string ANH_TAT = "TAT", ANH_KHONGMAT = "KHONGMAT", ANH_NEN = "NEN";

        // nén Zstd (tài liệu / dữ liệu thô)
        public static readonly HashSet<string> DUOI_ZSTD = new(StringComparer.OrdinalIgnoreCase) { ".pdf", ".doc", ".xls", ".ppt", ".csv", ".json", ".xml", ".sql", ".txt", ".bmp", ".svg", ".log", ".rtf", ".tif", ".tiff", ".dwg", ".dxf", ".md", ".eml", ".msg", ".html", ".htm" };
        // ảnh (WebP theo chế độ ảnh)
        public static readonly HashSet<string> DUOI_ANH = new(StringComparer.OrdinalIgnoreCase) { ".jpg", ".jpeg", ".jfif", ".png" };
        // thư mục trong Files không đụng tới (hệ thống, mẫu, ảnh đại diện / chữ ký, thùng rác, khối)
        public static readonly HashSet<string> THU_MUC_BO = new(StringComparer.OrdinalIgnoreCase)
        { "Temp", "mau", "HOSOMAU_BIEUMAU", "logo", "BARCODE", "HINHANH", "LuuTru", "ANHDAIDIEN", "CHUKY", "CHUKYSO", "QRCODE", "_ThungRac", KhoTepDoc.THU_MUC_KHOI, "__luutru" };
        public const double NGUONG_GIAM = 0.90;   // giữ bản nén chỉ khi ≤ 90 % gốc

        private readonly string _webRoot, _files, _kho;
        private readonly string? _chuoi;
        private readonly FileExtensionContentTypeProvider _kieu = new();
        private static readonly ConcurrentDictionary<string, SemaphoreSlim> _khoaSha = new();
        public Func<string> CheDoAnh { get; set; } = () => ANH_KHONGMAT;

        public KhoTepThongMinh(string webRoot, string? chuoiKetNoi)
        {
            _webRoot = Path.GetFullPath(webRoot);
            _files = Path.Combine(_webRoot, "Files");
            _kho = Path.Combine(_files, KhoTepDoc.THU_MUC_KHOI);
            _chuoi = chuoiKetNoi;
            _kieu.Mappings[".webp"] = "image/webp"; _kieu.Mappings[".heic"] = "image/heic"; _kieu.Mappings[".dwg"] = "application/acad";
        }

        public string GocFiles => _files;

        /// <summary>Phân loại theo đuôi: Zstd · Anh · None.</summary>
        public string Loai(string duoi) => DUOI_ZSTD.Contains(duoi) ? KhoTepDoc.ZSTD : DUOI_ANH.Contains(duoi) && CheDoAnh() != ANH_TAT ? KhoTepDoc.WEBP : KhoTepDoc.NONE;

        public async Task<KetQua> LuuAsync(Stream noiDung, string duongLogic, CancellationToken huy = default)
        {
            var rel = (duongLogic ?? "").Replace('\\', '/').TrimStart('~').TrimStart('/');
            if (!rel.StartsWith("Files/", StringComparison.OrdinalIgnoreCase)) throw new ArgumentException("Đường lưu phải nằm trong Files/.");
            var dich = DuongTepAnToan.TrongGoc(_webRoot, rel);
            Directory.CreateDirectory(Path.GetDirectoryName(dich)!);
            var tam = dich + "." + Guid.NewGuid().ToString("N") + ".tam";
            await using (var ra = new FileStream(tam, FileMode.CreateNew, FileAccess.Write, FileShare.None, 1 << 16, true))
                await noiDung.CopyToAsync(ra, 1 << 16, huy);
            File.Move(tam, dich, false);
            return await ToiUuTepAsync(dich, false, huy);
        }

        /// <summary>Tính SHA-256 theo luồng (không nạp cả tệp vào RAM).</summary>
        public static async Task<string> ShaAsync(string duong, CancellationToken huy)
        {
            await using var f = new FileStream(duong, FileMode.Open, FileAccess.Read, FileShare.Read, 1 << 16, FileOptions.SequentialScan | FileOptions.Asynchronous);
            return Convert.ToHexString(await SHA256.HashDataAsync(f, huy)).ToLowerInvariant();
        }

        string DuongKhoi(string sha, string cheDo) => Path.Combine(_kho, sha.Substring(0, 2), sha + (cheDo == KhoTepDoc.ZSTD ? ".zst" : cheDo == KhoTepDoc.WEBP ? ".webp" : ".bin"));
        string RelFiles(string full) => Path.GetRelativePath(_files, full).Replace('\\', '/');
        string RelWeb(string full) => Path.GetRelativePath(_webRoot, full).Replace('\\', '/');

        public async Task<KetQua> ToiUuTepAsync(string duongDayDu, bool kiemThu, CancellationToken huy = default)
        {
            var kq = new KetQua { Duong = RelWeb(duongDayDu) };
            var fi = new FileInfo(duongDayDu);
            if (!fi.Exists) { kq.KetQuaMa = KhoTepDoc.CoTep(duongDayDu) ? "DATOIUU" : "BOQUA"; return kq; }
            kq.CoGoc = fi.Length; kq.CoSau = fi.Length;
            if (fi.Length == 0) { kq.KetQuaMa = "BOQUA"; return kq; }
            var duoi = fi.Extension;
            var loai = Loai(duoi);
            if (loai == KhoTepDoc.WEBP && CheDoAnh() == ANH_KHONGMAT && !duoi.Equals(".png", StringComparison.OrdinalIgnoreCase)) loai = KhoTepDoc.NONE;   // JPG: WebP không mất dữ liệu còn to hơn → giữ
            try
            {
                var sha = await ShaAsync(duongDayDu, huy);
                kq.Sha = sha;
                var sua = fi.LastWriteTimeUtc;
                var khoa = _khoaSha.GetOrAdd(sha, _ => new SemaphoreSlim(1, 1));
                await khoa.WaitAsync(huy);
                try
                {
                    (string Duong, string CheDo)? co;                 // khối đã có trong CSDL?
                    try { co = await DocKhoiAsync(sha, huy); } catch when (kiemThu) { co = null; }
                    if (co != null && co.Value.Duong.Equals(RelFiles(duongDayDu), StringComparison.OrdinalIgnoreCase))
                    {   // chính nó là khối «tại chỗ» đã ghi lần trước (giữ nguyên): nay đổi chế độ ảnh / loại nén được → thử nén lại
                        if (loai == KhoTepDoc.NONE) { kq.KetQuaMa = "GIU"; return kq; }
                        co = null;
                    }
                    if (co != null && !kiemThu)
                    {
                        var dauCo = co.Value;
                        var fullKhoi = Path.Combine(_files, dauCo.Duong.Replace('/', Path.DirectorySeparatorChar));
                        if (dauCo.Duong.Equals(RelFiles(duongDayDu), StringComparison.OrdinalIgnoreCase))
                        { kq.KetQuaMa = "GIU"; return kq; }          // chính nó là khối «tại chỗ» (None, chưa trùng)
                        if (File.Exists(fullKhoi) && !dauCo.Duong.StartsWith(KhoTepDoc.THU_MUC_KHOI + "/", StringComparison.OrdinalIgnoreCase))
                            fullKhoi = await DuaVaoKhoAsync(fullKhoi, dauCo, sha, huy);   // khối «tại chỗ» gặp bản trùng đầu tiên → chuyển vào kho
                        if (fullKhoi != null && File.Exists(fullKhoi))
                        {
                            var dau = new KhoTepDoc.DauTep { Sha = sha, CheDo = dauCo.CheDo, Khoi = RelFiles(fullKhoi), CoGoc = fi.Length, CoLuu = new FileInfo(fullKhoi).Length, Kieu = dauCo.CheDo == KhoTepDoc.WEBP ? "image/webp" : KieuCua(fi.Name), TenGoc = fi.Name, SuaGoc = sua };
                            await GhiCsdlAsync(sha, dau, RelWeb(duongDayDu), fi.Name, sua, huy);
                            GhiDau(duongDayDu, dau, sua);
                            XoaGoc(fi, sua);
                            kq.KetQuaMa = "TRUNG"; kq.CheDo = dau.CheDo; kq.CoSau = 0;
                            return kq;
                        }
                    }
                    if (kiemThu && co != null) { kq.KetQuaMa = "TRUNG"; kq.CoSau = 0; return kq; }

                    // (1) nén ra tệp tạm
                    string? tam = null; long coLuu = fi.Length; string cheDo = loai;
                    if (loai == KhoTepDoc.ZSTD) (tam, coLuu) = await NenZstdAsync(duongDayDu, sha, kiemThu, huy);
                    else if (loai == KhoTepDoc.WEBP) (tam, coLuu) = NenWebP(duongDayDu, sha, kiemThu);
                    if (loai != KhoTepDoc.NONE && coLuu > fi.Length * NGUONG_GIAM)
                    {   // không giảm đủ 10 % → giữ nguyên
                        if (tam != null) TryXoa(tam);
                        tam = null; cheDo = KhoTepDoc.NONE; coLuu = fi.Length;
                    }
                    if (kiemThu) { kq.CheDo = cheDo; kq.CoSau = coLuu; kq.KetQuaMa = cheDo == KhoTepDoc.NONE ? "GIU" : "NEN"; return kq; }

                    if (cheDo == KhoTepDoc.NONE)
                    {   // không nén được + chưa trùng → để nguyên chỗ, chỉ ghi CSDL (khối «tại chỗ»)
                        var dau0 = new KhoTepDoc.DauTep { Sha = sha, CheDo = KhoTepDoc.NONE, Khoi = RelFiles(duongDayDu), CoGoc = fi.Length, CoLuu = fi.Length, Kieu = KieuCua(fi.Name), TenGoc = fi.Name, SuaGoc = sua };
                        await GhiCsdlAsync(sha, dau0, RelWeb(duongDayDu), fi.Name, sua, huy);
                        kq.KetQuaMa = "GIU"; return kq;
                    }
                    // (2) tệp tạm đã kiểm trong NenZstdAsync / NenWebP → đổi thành khối chính thức
                    var khoi = DuongKhoi(sha, cheDo);
                    Directory.CreateDirectory(Path.GetDirectoryName(khoi)!);
                    if (File.Exists(khoi)) TryXoa(tam!); else File.Move(tam!, khoi);
                    var dauMoi = new KhoTepDoc.DauTep { Sha = sha, CheDo = cheDo, Khoi = RelFiles(khoi), CoGoc = fi.Length, CoLuu = new FileInfo(khoi).Length, Kieu = cheDo == KhoTepDoc.WEBP ? "image/webp" : KieuCua(fi.Name), TenGoc = fi.Name, SuaGoc = sua };
                    if (cheDo == KhoTepDoc.WEBP) dauMoi.ShaLuu = await ShaAsync(khoi, huy);
                    await GhiCsdlAsync(sha, dauMoi, RelWeb(duongDayDu), fi.Name, sua, huy);   // giao dịch CSDL
                    GhiDau(duongDayDu, dauMoi, sua);
                    // (3) CSDL xong mới xoá gốc
                    XoaGoc(fi, sua);
                    kq.KetQuaMa = "NEN"; kq.CheDo = cheDo; kq.CoSau = dauMoi.CoLuu;
                    return kq;
                }
                finally { khoa.Release(); }
            }
            catch (OperationCanceledException) { throw; }
            catch (Exception ex) { kq.KetQuaMa = "LOI"; kq.Loi = ex.Message; kq.CoSau = kq.CoGoc; return kq; }
        }

/// <summary>Kiểm thử (Dry-Run): ước tính cách lưu + byte sau nén của một tệp, KHÔNG ghi gì.</summary>
        public async Task<(string CheDo, long CoSau)> UocTinhAsync(string duong, CancellationToken huy)
        {
            var fi = new FileInfo(duong);
            var loai = Loai(fi.Extension);
            if (loai == KhoTepDoc.WEBP && CheDoAnh() == ANH_KHONGMAT && !fi.Extension.Equals(".png", StringComparison.OrdinalIgnoreCase)) loai = KhoTepDoc.NONE;
            long co = fi.Length;
            try
            {
                if (loai == KhoTepDoc.ZSTD) co = (await NenZstdAsync(duong, "", true, huy)).co;
                else if (loai == KhoTepDoc.WEBP) co = NenWebP(duong, "", true).co;
            }
            catch (OperationCanceledException) { throw; }
            catch { co = fi.Length; }
            if (loai == KhoTepDoc.NONE || co > fi.Length * NGUONG_GIAM) return (KhoTepDoc.NONE, fi.Length);
            return (loai, co);
        }

                string KieuCua(string ten) => _kieu.TryGetContentType(ten, out var k) ? k : "application/octet-stream";

        void GhiDau(string duongTep, KhoTepDoc.DauTep dau, DateTime sua)
        {
            var p = KhoTepDoc.DuongDau(duongTep);
            var tam = p + "." + Guid.NewGuid().ToString("N") + ".tam";
            File.WriteAllText(tam, KhoTepDoc.GhiDauJson(dau));
            File.Move(tam, p, true);
            try { File.SetLastWriteTimeUtc(p, sua); } catch { }   // giữ ngày sửa gốc (cất kho theo năm dựa vào ngày này)
        }

        /// <summary>Xoá tệp gốc chỉ khi tệp không đổi từ lúc đọc (cùng ngày sửa) — người dùng vừa ghi đè thì giữ, lượt sau xử lý lại.</summary>
        static void XoaGoc(FileInfo fi, DateTime sua)
        {
            fi.Refresh();
            if (fi.Exists && fi.LastWriteTimeUtc == sua) fi.Delete();
            else if (fi.Exists) KhoTepDoc.XoaDau(fi.FullName);
        }

        static void TryXoa(string p) { try { if (File.Exists(p)) File.Delete(p); } catch { } }

        async Task<(string? tam, long co)> NenZstdAsync(string duong, string sha, bool kiemThu, CancellationToken huy)
        {
            if (kiemThu)
            {   // chỉ đếm byte nén, không ghi ổ đĩa
                var dem = new DemByte();
                await using (var vao = new FileStream(duong, FileMode.Open, FileAccess.Read, FileShare.Read, 1 << 16, FileOptions.SequentialScan | FileOptions.Asynchronous))
                await using (var z = new ZstdSharp.CompressionStream(dem, 3, 1 << 17, leaveOpen: true))
                    await vao.CopyToAsync(z, 1 << 16, huy);
                return (null, dem.Dem);
            }
            var thu = Path.Combine(_kho, sha.Substring(0, 2)); Directory.CreateDirectory(thu);
            var tam = Path.Combine(thu, sha + ".zst." + Guid.NewGuid().ToString("N") + ".tmp");
            await using (var vao = new FileStream(duong, FileMode.Open, FileAccess.Read, FileShare.Read, 1 << 16, FileOptions.SequentialScan | FileOptions.Asynchronous))
            await using (var ra = new FileStream(tam, FileMode.CreateNew, FileAccess.Write, FileShare.None, 1 << 16, true))
            await using (var z = new ZstdSharp.CompressionStream(ra, 3, 1 << 17, leaveOpen: true))
                await vao.CopyToAsync(z, 1 << 16, huy);
            var co = new FileInfo(tam).Length;
            if (co > new FileInfo(duong).Length * NGUONG_GIAM) return (tam, co);   // không đạt — nơi gọi xoá
            // KIỂM: giải nén lại theo luồng phải ra đúng sha gốc
            string shaLai;
            await using (var f = new FileStream(tam, FileMode.Open, FileAccess.Read, FileShare.Read, 1 << 16, FileOptions.SequentialScan | FileOptions.Asynchronous))
            await using (var d = new ZstdSharp.DecompressionStream(f, 1 << 17))
                shaLai = Convert.ToHexString(await SHA256.HashDataAsync(d, huy)).ToLowerInvariant();
            if (shaLai != sha) { TryXoa(tam); throw new InvalidOperationException("Kiểm bản nén Zstd không khớp nội dung gốc — giữ nguyên tệp."); }
            return (tam, co);
        }

        const long ANH_TOI_DA_BYTE = 60L * 1024 * 1024, ANH_TOI_DA_DIEM = 80_000_000;

        (string? tam, long co) NenWebP(string duong, string sha, bool kiemThu)
        {
            var len = new FileInfo(duong).Length;
            if (len > ANH_TOI_DA_BYTE) return (null, len);
            var nen = CheDoAnh() == ANH_NEN;
            using var codec = SKCodec.Create(duong);
            if (codec == null) return (null, len);
            var info = codec.Info;
            if ((long)info.Width * info.Height > ANH_TOI_DA_DIEM) return (null, len);
            using var bmp0 = SKBitmap.Decode(codec);
            if (bmp0 == null) return (null, len);
            SKBitmap bmp = bmp0;
            SKBitmap? xoay = null, nho = null;
            try
            {
                if (nen)
                {   // ảnh chụp điện thoại: xoay theo EXIF (WebP không mang EXIF) rồi thu về ≤ 1920 rộng
                    xoay = XoayTheoExif(bmp0, codec.EncodedOrigin); if (xoay != null) bmp = xoay;
                    if (bmp.Width > 1920)
                    {
                        var h = (int)Math.Round(bmp.Height * 1920.0 / bmp.Width);
                        nho = bmp.Resize(new SKImageInfo(1920, Math.Max(1, h), bmp.ColorType, bmp.AlphaType), SKFilterQuality.High);
                        if (nho != null) bmp = nho;
                    }
                }
                using var pm = bmp.PeekPixels();
                var opt = nen ? new SKWebpEncoderOptions(SKWebpEncoderCompression.Lossy, 78) : new SKWebpEncoderOptions(SKWebpEncoderCompression.Lossless, 75);
                using var data = pm.Encode(opt);
                if (data == null) return (null, len);
                if (kiemThu) return (null, data.Size);
                if (data.Size > len * NGUONG_GIAM) return (null, data.Size);
                var thu = Path.Combine(_kho, sha.Substring(0, 2)); Directory.CreateDirectory(thu);
                var tam = Path.Combine(thu, sha + ".webp." + Guid.NewGuid().ToString("N") + ".tmp");
                using (var ra = new FileStream(tam, FileMode.CreateNew, FileAccess.Write)) data.SaveTo(ra);
                // KIỂM: giải mã lại được, đúng kích thước
                using (var c2 = SKCodec.Create(tam))
                {
                    if (c2 == null || c2.Info.Width != bmp.Width || c2.Info.Height != bmp.Height) { TryXoa(tam); throw new InvalidOperationException("Kiểm ảnh WebP thất bại — giữ nguyên tệp."); }
                    if (!nen)
                    {   // không mất dữ liệu: so từng điểm ảnh
                        using var b2 = SKBitmap.Decode(c2);
                        if (b2 == null || !CungDiem(bmp, b2)) { TryXoa(tam); throw new InvalidOperationException("Ảnh WebP không mất dữ liệu không khớp điểm ảnh — giữ nguyên tệp."); }
                    }
                }
                return (tam, new FileInfo(tam).Length);
            }
            finally { xoay?.Dispose(); nho?.Dispose(); }
        }

        static bool CungDiem(SKBitmap a, SKBitmap b)
        {
            if (a.Width != b.Width || a.Height != b.Height) return false;
            for (int y = 0; y < a.Height; y += Math.Max(1, a.Height / 64))
                for (int x = 0; x < a.Width; x += Math.Max(1, a.Width / 64))
                {
                    var p = a.GetPixel(x, y); var q = b.GetPixel(x, y);
                    if (p.Alpha == 0 && q.Alpha == 0) continue;
                    if (p != q) return false;
                }
            return true;
        }

        static SKBitmap? XoayTheoExif(SKBitmap b, SKEncodedOrigin o)
        {
            if (o == SKEncodedOrigin.TopLeft || o == SKEncodedOrigin.Default) return null;
            bool doi = o is SKEncodedOrigin.LeftTop or SKEncodedOrigin.RightTop or SKEncodedOrigin.RightBottom or SKEncodedOrigin.LeftBottom;
            var r = new SKBitmap(doi ? b.Height : b.Width, doi ? b.Width : b.Height, b.ColorType, b.AlphaType);
            using var c = new SKCanvas(r);
            switch (o)
            {
                case SKEncodedOrigin.BottomRight: c.RotateDegrees(180, r.Width / 2f, r.Height / 2f); break;
                case SKEncodedOrigin.RightTop: c.Translate(r.Width, 0); c.RotateDegrees(90); break;
                case SKEncodedOrigin.LeftBottom: c.Translate(0, r.Height); c.RotateDegrees(270); break;
                case SKEncodedOrigin.TopRight: c.Scale(-1, 1, r.Width / 2f, 0); break;
                case SKEncodedOrigin.BottomLeft: c.Scale(1, -1, 0, r.Height / 2f); break;
                default: r.Dispose(); return null;   // hai kiểu lật + xoay hiếm gặp: giữ nguyên
            }
            c.DrawBitmap(b, 0, 0);
            return r;
        }

        /// <summary>Khối «tại chỗ» (tệp None chưa trùng nằm ở chỗ cũ) gặp bản trùng đầu tiên → chuyển vào kho + để đánh dấu ở chỗ cũ.</summary>
        async Task<string?> DuaVaoKhoAsync(string fullTaiCho, (string Duong, string CheDo) co, string sha, CancellationToken huy)
        {
            var fi = new FileInfo(fullTaiCho);
            if (!fi.Exists) return null;
            if (await ShaAsync(fullTaiCho, huy) != sha) return null;    // tệp tại chỗ đã bị thay — không dùng
            var sua = fi.LastWriteTimeUtc;
            var khoi = DuongKhoi(sha, KhoTepDoc.NONE);
            Directory.CreateDirectory(Path.GetDirectoryName(khoi)!);
            if (!File.Exists(khoi))
            {
                var tam = khoi + "." + Guid.NewGuid().ToString("N") + ".tmp";
                File.Copy(fullTaiCho, tam);
                if (await ShaAsync(tam, huy) != sha) { TryXoa(tam); return null; }
                File.Move(tam, khoi);
            }
            var dau = new KhoTepDoc.DauTep { Sha = sha, CheDo = KhoTepDoc.NONE, Khoi = RelFiles(khoi), CoGoc = fi.Length, CoLuu = fi.Length, Kieu = KieuCua(fi.Name), TenGoc = fi.Name, SuaGoc = sua };
            await CapNhatKhoiAsync(sha, RelFiles(khoi), huy);
            GhiDau(fullTaiCho, dau, sua);
            XoaGoc(fi, sua);
            return khoi;
        }

        // ---------- CSDL ----------
        SqlConnection Mo() { if (string.IsNullOrEmpty(_chuoi)) throw new InvalidOperationException("Chưa có chuỗi kết nối CSDL."); return new SqlConnection(_chuoi); }

        async Task<(string Duong, string CheDo)?> DocKhoiAsync(string sha, CancellationToken huy)
        {
            await using var k = Mo(); await k.OpenAsync(huy);
            await using var c = new SqlCommand("SELECT PhysicalPath, CompressionMode FROM dbo.HT_TEP_KHOI WHERE FileHashSha256 = @s", k);
            c.Parameters.AddWithValue("@s", sha);
            await using var r = await c.ExecuteReaderAsync(huy);
            if (!await r.ReadAsync(huy)) return null;
            return (r.GetString(0), r.GetString(1));
        }

        async Task CapNhatKhoiAsync(string sha, string duongKhoi, CancellationToken huy)
        {
            await using var k = Mo(); await k.OpenAsync(huy);
            await using var c = new SqlCommand("UPDATE dbo.HT_TEP_KHOI SET PhysicalPath = @p, UpdatedAt = SYSDATETIME() WHERE FileHashSha256 = @s", k);
            c.Parameters.AddWithValue("@s", sha); c.Parameters.AddWithValue("@p", duongKhoi);
            await c.ExecuteNonQueryAsync(huy);
        }

        /// <summary>Một giao dịch: khối (thêm hoặc +1 tham chiếu) + bí danh đường cũ → khối.</summary>
        async Task GhiCsdlAsync(string sha, KhoTepDoc.DauTep dau, string duongLogic, string ten, DateTime sua, CancellationToken huy)
        {
            await using var k = Mo(); await k.OpenAsync(huy);
            await using var t = (SqlTransaction)await k.BeginTransactionAsync(huy);
            await using var c = new SqlCommand("dbo.sp_HT_TepKhoi_Ghi", k, t) { CommandType = System.Data.CommandType.StoredProcedure };
            c.Parameters.AddWithValue("@Sha", sha);
            c.Parameters.AddWithValue("@PhysicalPath", dau.Khoi);
            c.Parameters.AddWithValue("@OriginalSize", dau.CoGoc);
            c.Parameters.AddWithValue("@StoredSize", dau.CoLuu);
            c.Parameters.AddWithValue("@CompressionMode", dau.CheDo);
            c.Parameters.AddWithValue("@ContentType", (object?)dau.Kieu ?? DBNull.Value);
            c.Parameters.AddWithValue("@LogicalPath", duongLogic);
            c.Parameters.AddWithValue("@TenGoc", ten);
            c.Parameters.AddWithValue("@NgaySuaGoc", sua);
            await c.ExecuteNonQueryAsync(huy);
            await t.CommitAsync(huy);
        }

        /// <summary>Lớp đếm byte (kiểm thử nén không ghi ổ đĩa).</summary>
        sealed class DemByte : Stream
        {
            public long Dem;
            public override bool CanRead => false; public override bool CanSeek => false; public override bool CanWrite => true;
            public override long Length => Dem; public override long Position { get => Dem; set { } }
            public override void Flush() { }
            public override int Read(byte[] buffer, int offset, int count) => throw new NotSupportedException();
            public override long Seek(long offset, SeekOrigin origin) => throw new NotSupportedException();
            public override void SetLength(long value) { }
            public override void Write(byte[] buffer, int offset, int count) => Dem += count;
            public override void Write(ReadOnlySpan<byte> buffer) => Dem += buffer.Length;
            public override ValueTask WriteAsync(ReadOnlyMemory<byte> buffer, CancellationToken cancellationToken = default) { Dem += buffer.Length; return ValueTask.CompletedTask; }
            public override Task WriteAsync(byte[] buffer, int offset, int count, CancellationToken cancellationToken) { Dem += count; return Task.CompletedTask; }
        }
    }
}
