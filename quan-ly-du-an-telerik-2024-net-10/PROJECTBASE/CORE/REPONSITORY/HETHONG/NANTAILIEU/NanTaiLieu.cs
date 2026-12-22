using Docnet.Core;
using Docnet.Core.Models;
using OpenCvSharp;
using PdfSharpCore.Drawing;
using PdfSharpCore.Pdf;
using PdfSharpCore.Pdf.IO;

namespace REPONSITORY.HETHONG.NANTAILIEU
{
    /* 06/12/2026 — CHỈNH SỬA & LƯU TỆP TÀI LIỆU (ẢNH JPG/PNG + PDF NHIỀU TRANG)
       Lõi xử lý không phụ thuộc DB / HttpContext (thử được bằng console):
         • mở ảnh hoặc PDF (trang PDF vẽ thành ảnh bằng Docnet.Core — pdfium),
         • tự nhận 4 góc tài liệu (OpenCvSharp4: viền tứ giác lớn nhất),
         • ApplyTransformAndSave: nắn phối cảnh (WarpPerspective) theo 4 góc tuỳ chỉnh + xoay 90° + chế độ làm nét / scan,
           lưu đè hoặc xuất tệp mới (ảnh, hoặc PDF ghép nhiều trang bằng PdfSharpCore — trang không sửa giữ nguyên trang gốc),
         • phiên bản: chép bản cũ vào Files/_PhienBanTep/<mã>/vN.ext + lichsu.json (ai / lúc / lý do) để phục hồi theo lần.
       Toạ độ góc luôn CHUẨN HOÁ 0..1 theo ảnh trang (không phụ thuộc độ phân giải vẽ), thứ tự: trên-trái, trên-phải, dưới-phải, dưới-trái.
       Thư viện: OpenCvSharp4 (Apache-2.0, native gói runtime.win.slim — không cần Media Foundation trên Windows Server), Docnet.Core (MIT, pdfium BSD),
       PdfSharpCore (MIT; kéo theo SixLabors.ImageSharp 1.0.4 / Fonts — Apache-2.0). */
    public class ChinhTrang
    {
        /// <summary>Trang (0-based). Ảnh: luôn 0.</summary>
        public int Trang { get; set; }
        /// <summary>8 số x0,y0,x1,y1,x2,y2,x3,y3 chuẩn hoá 0..1 (TL, TR, BR, BL). null = không nắn (cả trang).</summary>
        public double[]? Goc { get; set; }
        /// <summary>Góc xoay theo chiều kim đồng hồ: 0 / 90 / 180 / 270 (áp sau khi nắn).</summary>
        public int Xoay { get; set; }
        /// <summary>goc (giữ màu) · net (tăng nét + tương phản) · xam (thang xám sạch nền) · scan (đen trắng như máy quét).</summary>
        public string? CheDo { get; set; }
        /// <summary>true = trang có chỉnh (nắn / xoay / chế độ). Trang PDF không chỉnh được giữ nguyên trang gốc (giữ chữ vector).</summary>
        public bool CoChinh => (Goc != null && !LaCaTrang(Goc)) || ((Xoay % 360 + 360) % 360) != 0 || (!string.IsNullOrEmpty(CheDo) && CheDo != "goc");
        internal static bool LaCaTrang(double[] g) => g.Length == 8 && g[0] <= 0.002 && g[1] <= 0.002 && g[2] >= 0.998 && g[3] <= 0.002 && g[4] >= 0.998 && g[5] >= 0.998 && g[6] <= 0.002 && g[7] >= 0.998;
    }

    public class PhienBanTep
    {
        public int PhienBan { get; set; }
        public string? Ten { get; set; }
        public string? Tep { get; set; }
        public DateTime Luc { get; set; }
        public string? Nguoi { get; set; }
        public string? LyDo { get; set; }
        public long KichThuoc { get; set; }
    }

    public static class NanTaiLieu
    {
        public static readonly string[] DuoiAnh = { ".jpg", ".jpeg", ".jfif", ".png" };
        public const long TOI_DA = 60L * 1024 * 1024;     // tệp nguồn tối đa 60 MB
        public const int TOI_DA_TRANG = 200;              // PDF tối đa 200 trang
        public const int CANH_XEM = 1600;                 // ảnh trang để kéo góc (cạnh dài)
        public const int CANH_LUU = 2400;                 // ảnh trang khi lưu (~200 dpi với A4)
        private static readonly object _khoaPdf = new();  // pdfium không an toàn đa luồng

        public static bool LaPdf(string duong) => string.Equals(Path.GetExtension(duong), ".pdf", StringComparison.OrdinalIgnoreCase);
        public static bool LaAnh(string duong) => DuoiAnh.Contains(Path.GetExtension(duong).ToLowerInvariant());
        public static bool HoTro(string duong) => LaPdf(duong) || LaAnh(duong);

        /// <summary>Thử nạp thư viện gốc OpenCV (trả lời lỗi rõ ràng thay vì TypeInitializationException giữa chừng).</summary>
        public static string? KiemThuVien()
        {
            try { using var m = new Mat(2, 2, MatType.CV_8UC3, Scalar.White); Cv2.GaussianBlur(m, m, new Size(1, 1), 0); return null; }
            catch (Exception ex)
            {   // OpenCvSharpExtern.dll (Windows) nạp cứng MF.dll / MFPlat.dll / MFReadWrite.dll → Windows Server phải bật tính năng Media Foundation
                return "Máy chủ chưa nạp được thư viện xử lý ảnh OpenCV (" + (ex.InnerException?.Message ?? ex.Message) + ")." +
                    (OperatingSystem.IsWindows() ? " Trên Windows Server cần bật Media Foundation: PowerShell (quyền Admin) chạy «Install-WindowsFeature Server-Media-Foundation» rồi khởi động lại máy chủ." : "");
            }
        }

        public static int SoTrang(string duong)
        {
            if (!LaPdf(duong)) return 1;
            lock (_khoaPdf)
            {
                using var doc = DocLib.Instance.GetDocReader(File.ReadAllBytes(duong), new PageDimensions(1.0));
                return doc.GetPageCount();
            }
        }

        /// <summary>Đọc một trang thành ảnh BGR, cạnh dài tối đa <paramref name="canhDai"/>. Ảnh: giữ hướng EXIF.</summary>
        public static Mat DocTrang(string duong, int trang, int canhDai)
        {
            Mat m;
            if (LaPdf(duong))
            {
                byte[] tho; int w, h;
                lock (_khoaPdf)
                {
                    using var doc = DocLib.Instance.GetDocReader(File.ReadAllBytes(duong), new PageDimensions(canhDai, canhDai));
                    if (trang < 0 || trang >= doc.GetPageCount()) throw new ArgumentException("Trang không tồn tại.");
                    using var pr = doc.GetPageReader(trang);
                    tho = pr.GetImage(Docnet.Core.Models.RenderFlags.RenderAnnotations); w = pr.GetPageWidth(); h = pr.GetPageHeight();
                }
                using var bgra = new Mat(h, w, MatType.CV_8UC4);
                System.Runtime.InteropServices.Marshal.Copy(tho, 0, bgra.Data, tho.Length);
                m = NenTrang(bgra);
            }
            else
            {
                m = Cv2.ImDecode(File.ReadAllBytes(duong), ImreadModes.Color);   // ImreadModes.Color tự xoay theo EXIF
                if (m.Empty()) throw new ArgumentException("Không đọc được ảnh (tệp hỏng hoặc định dạng không hỗ trợ).");
                var dai = Math.Max(m.Width, m.Height);
                if (dai > canhDai) { var n = new Mat(); var k = (double)canhDai / dai; Cv2.Resize(m, n, new Size(Math.Round(m.Width * k), Math.Round(m.Height * k)), 0, 0, InterpolationFlags.Area); m.Dispose(); m = n; }
            }
            return m;
        }

        /// <summary>pdfium vẽ nền trong suốt (BGRA) → trộn lên nền trắng.</summary>
        private static Mat NenTrang(Mat bgra)
        {
            var kenh = bgra.Split();
            using var a = new Mat(); kenh[3].ConvertTo(a, MatType.CV_32F, 1 / 255.0);
            using var nguoc = new Mat(); Cv2.Subtract(Scalar.All(1.0), a, nguoc);
            var ra = new Mat[3];
            for (int c = 0; c < 3; c++)
            {
                using var f = new Mat(); kenh[c].ConvertTo(f, MatType.CV_32F);
                using var t = f.Mul(a).ToMat(); using var tr = new Mat(); Cv2.Multiply(nguoc, Scalar.All(255), tr);
                using var s = new Mat(); Cv2.Add(t, tr, s); ra[c] = new Mat(); s.ConvertTo(ra[c], MatType.CV_8U);
            }
            var kq = new Mat(); Cv2.Merge(ra, kq);
            foreach (var x in kenh) x.Dispose(); foreach (var x in ra) x.Dispose();
            return kq;
        }

        public static byte[] MaHoa(Mat m, string duoi = ".jpg", int chatLuong = 90)
        {
            duoi = duoi.ToLowerInvariant(); if (duoi is ".jpeg" or ".jfif") duoi = ".jpg";
            var ts = duoi == ".png" ? new[] { new ImageEncodingParam(ImwriteFlags.PngCompression, 6) } : new[] { new ImageEncodingParam(ImwriteFlags.JpegQuality, chatLuong) };
            Cv2.ImEncode(duoi == ".png" ? ".png" : ".jpg", m, out var b, ts); return b;
        }

        // ===================== Tự nhận 4 góc =====================
        /// <summary>Tìm tứ giác tài liệu lớn nhất. Trả về (8 toạ độ chuẩn hoá TL,TR,BR,BL, có nhận được không). Không nhận được → cả trang.</summary>
        public static (double[] Goc, bool TuNhan) TimGoc(Mat anh)
        {
            var dai = Math.Max(anh.Width, anh.Height); var k = dai > 900 ? 900.0 / dai : 1.0;
            using var nho = new Mat(); Cv2.Resize(anh, nho, new Size(Math.Max(1, Math.Round(anh.Width * k)), Math.Max(1, Math.Round(anh.Height * k))), 0, 0, InterpolationFlags.Area);
            using var xam = new Mat(); Cv2.CvtColor(nho, xam, ColorConversionCodes.BGR2GRAY);
            using var mo = new Mat(); Cv2.GaussianBlur(xam, mo, new Size(5, 5), 0);
            double dt = nho.Width * nho.Height; Point2f[]? tot = null; double dtTot = 0;

            void Xet(Mat nhiPhan)
            {
                Cv2.FindContours(nhiPhan, out var vien, out _, RetrievalModes.List, ContourApproximationModes.ApproxSimple);
                foreach (var v in vien.OrderByDescending(c => Cv2.ContourArea(c)).Take(8))
                {
                    var s = Cv2.ContourArea(v); if (s < dt * 0.15 || s <= dtTot) continue;
                    var cv = Cv2.ArcLength(v, true); Point[]? q = null;
                    foreach (var e in new[] { 0.02, 0.03, 0.05 }) { var x = Cv2.ApproxPolyDP(v, e * cv, true); if (x.Length == 4 && Cv2.IsContourConvex(x)) { q = x; break; } }
                    Point2f[] g;
                    if (q != null) g = q.Select(p => new Point2f(p.X, p.Y)).ToArray();
                    else
                    {   // viền gần tứ giác nhưng góc bo / mép rách: hình chữ nhật xoay bao nhỏ nhất, chỉ nhận khi lấp ≥ 85%
                        var r = Cv2.MinAreaRect(v); if (s < r.Size.Width * r.Size.Height * 0.85) continue; g = r.Points();
                    }
                    if (s > dt * 0.985) continue;   // đúng bằng khung ảnh → không phải mép giấy
                    tot = g; dtTot = s;
                }
            }
            using (var canh = new Mat())
            {
                Cv2.Canny(mo, canh, 40, 140);
                using var nhan = Cv2.GetStructuringElement(MorphShapes.Rect, new Size(5, 5));
                Cv2.Dilate(canh, canh, nhan); Cv2.MorphologyEx(canh, canh, MorphTypes.Close, nhan);
                Xet(canh);
            }
            using (var nguong = new Mat())
            {   // giấy sáng trên nền tối (bàn, sàn): ngưỡng Otsu
                Cv2.Threshold(mo, nguong, 0, 255, ThresholdTypes.Binary | ThresholdTypes.Otsu);
                using var nhan = Cv2.GetStructuringElement(MorphShapes.Rect, new Size(9, 9));
                Cv2.MorphologyEx(nguong, nguong, MorphTypes.Close, nhan); Cv2.MorphologyEx(nguong, nguong, MorphTypes.Open, nhan);
                Xet(nguong);
            }
            if (tot == null) return (new double[] { 0, 0, 1, 0, 1, 1, 0, 1 }, false);
            var xep = XepGoc(tot);
            var kq = new double[8];
            for (int i = 0; i < 4; i++) { kq[i * 2] = Math.Clamp(xep[i].X / nho.Width, 0, 1); kq[i * 2 + 1] = Math.Clamp(xep[i].Y / nho.Height, 0, 1); }
            return (kq, true);
        }

        /// <summary>Xếp 4 điểm: trên-trái, trên-phải, dưới-phải, dưới-trái (theo tổng / hiệu toạ độ).</summary>
        public static Point2f[] XepGoc(Point2f[] p)
        {
            var tl = p.OrderBy(a => a.X + a.Y).First(); var br = p.OrderByDescending(a => a.X + a.Y).First();
            var tr = p.OrderByDescending(a => a.X - a.Y).First(); var bl = p.OrderBy(a => a.X - a.Y).First();
            if (new[] { tl, tr, br, bl }.Distinct().Count() < 4)
            {   // tứ giác xoay gần 45°: xếp theo góc quanh trọng tâm
                var cx = p.Average(a => a.X); var cy = p.Average(a => a.Y);
                var vong = p.OrderBy(a => Math.Atan2(a.Y - cy, a.X - cx)).ToList();   // từ -π: thường bắt đầu ở trên-trái
                var dau = vong.IndexOf(vong.OrderBy(a => a.X + a.Y).First());
                return Enumerable.Range(0, 4).Select(i => vong[(dau + i) % 4]).ToArray();
            }
            return new[] { tl, tr, br, bl };
        }

        // ===================== Nắn + xoay + làm nét =====================
        public static Mat NanTrang(Mat goc, double[]? g, int xoay, string? cheDo)
        {
            Mat ra;
            if (g != null && g.Length == 8 && !ChinhTrang.LaCaTrang(g))
            {
                var p = new Point2f[4];
                for (int i = 0; i < 4; i++) p[i] = new Point2f((float)(Math.Clamp(g[i * 2], 0, 1) * (goc.Width - 1)), (float)(Math.Clamp(g[i * 2 + 1], 0, 1) * (goc.Height - 1)));
                p = XepGoc(p);
                double KC(Point2f a, Point2f b) => Math.Sqrt((a.X - b.X) * (a.X - b.X) + (a.Y - b.Y) * (a.Y - b.Y));
                var w = (int)Math.Round(Math.Max(KC(p[0], p[1]), KC(p[3], p[2]))); var h = (int)Math.Round(Math.Max(KC(p[0], p[3]), KC(p[1], p[2])));
                if (w < 16 || h < 16) throw new ArgumentException("Vùng chọn quá nhỏ — hãy kéo 4 góc rộng hơn.");
                var dich = new[] { new Point2f(0, 0), new Point2f(w - 1, 0), new Point2f(w - 1, h - 1), new Point2f(0, h - 1) };
                using var M = Cv2.GetPerspectiveTransform(p, dich);
                ra = new Mat(); Cv2.WarpPerspective(goc, ra, M, new Size(w, h), InterpolationFlags.Cubic, BorderTypes.Replicate);
            }
            else ra = goc.Clone();

            var x = ((xoay % 360) + 360) % 360;
            if (x == 90) Cv2.Rotate(ra, ra, RotateFlags.Rotate90Clockwise);
            else if (x == 180) Cv2.Rotate(ra, ra, RotateFlags.Rotate180);
            else if (x == 270) Cv2.Rotate(ra, ra, RotateFlags.Rotate90Counterclockwise);

            switch ((cheDo ?? "goc").ToLowerInvariant())
            {
                case "net":
                {   // tăng tương phản (CLAHE trên kênh sáng) + làm nét (unsharp mask)
                    using var lab = new Mat(); Cv2.CvtColor(ra, lab, ColorConversionCodes.BGR2Lab);
                    var k = lab.Split(); using (var cl = Cv2.CreateCLAHE(2.0, new Size(8, 8))) cl.Apply(k[0], k[0]);
                    Cv2.Merge(k, lab); foreach (var c in k) c.Dispose(); Cv2.CvtColor(lab, ra, ColorConversionCodes.Lab2BGR);
                    using var mo = new Mat(); Cv2.GaussianBlur(ra, mo, new Size(0, 0), 2.2);
                    Cv2.AddWeighted(ra, 1.6, mo, -0.6, 0, ra);
                    break;
                }
                case "xam":
                {   // thang xám, chia cho nền (khử bóng / ố) rồi kéo giãn
                    using var xam = new Mat(); Cv2.CvtColor(ra, xam, ColorConversionCodes.BGR2GRAY);
                    using var nen = new Mat(); Cv2.MorphologyEx(xam, nen, MorphTypes.Dilate, Cv2.GetStructuringElement(MorphShapes.Rect, new Size(15, 15)));
                    Cv2.MedianBlur(nen, nen, 21);
                    using var chia = new Mat(); Cv2.Divide(xam, nen, chia, 255);
                    Cv2.Normalize(chia, chia, 0, 255, NormTypes.MinMax);
                    ra.Dispose(); ra = new Mat(); Cv2.CvtColor(chia, ra, ColorConversionCodes.GRAY2BGR);
                    break;
                }
                case "scan":
                {   // đen trắng như máy quét: ngưỡng thích nghi (adaptive threshold) sau khi khử bóng
                    using var xam = new Mat(); Cv2.CvtColor(ra, xam, ColorConversionCodes.BGR2GRAY);
                    using var nen = new Mat(); Cv2.MorphologyEx(xam, nen, MorphTypes.Dilate, Cv2.GetStructuringElement(MorphShapes.Rect, new Size(15, 15)));
                    Cv2.MedianBlur(nen, nen, 21);
                    using var chia = new Mat(); Cv2.Divide(xam, nen, chia, 255);
                    var o = Math.Max(15, (Math.Min(ra.Width, ra.Height) / 40) | 1);
                    using var bw = new Mat(); Cv2.AdaptiveThreshold(chia, bw, 255, AdaptiveThresholdTypes.GaussianC, ThresholdTypes.Binary, o, 12);
                    ra.Dispose(); ra = new Mat(); Cv2.CvtColor(bw, ra, ColorConversionCodes.GRAY2BGR);
                    break;
                }
            }
            return ra;
        }

        /// <summary>Ảnh xem trước một trang sau khi nắn (JPEG, cạnh dài ≤ canhDai).</summary>
        public static byte[] XemTruoc(string tepNguon, ChinhTrang c, int canhDai = 1200)
        {
            using var g = DocTrang(tepNguon, c.Trang, CANH_XEM);
            using var r = NanTrang(g, c.Goc, c.Xoay, c.CheDo);
            var dai = Math.Max(r.Width, r.Height);
            if (dai > canhDai) { var k = (double)canhDai / dai; Cv2.Resize(r, r, new Size(Math.Round(r.Width * k), Math.Round(r.Height * k)), 0, 0, InterpolationFlags.Area); }
            return MaHoa(r, ".jpg", 85);
        }

        /// <summary>
        /// Áp toạ độ 4 góc + xoay + chế độ cho các trang rồi ghi ra <paramref name="tepDich"/> (có thể trùng tệp nguồn = lưu đè; ghi qua tệp tạm rồi thay).
        /// Định dạng theo đuôi tệp đích: .pdf (ghép mọi trang; trang không chỉnh giữ nguyên trang gốc nếu đọc được bằng PdfSharpCore) hoặc ảnh .jpg/.png (một trang: <paramref name="trangAnh"/>).
        /// Trả về số byte đã ghi.
        /// </summary>
        public static long ApplyTransformAndSave(string tepNguon, IList<ChinhTrang> chinh, string tepDich, int trangAnh = 0)
        {
            var bytes = ApDung(tepNguon, chinh, Path.GetExtension(tepDich), trangAnh);
            var tam = tepDich + "." + Guid.NewGuid().ToString("N")[..8] + ".tam";
            Directory.CreateDirectory(Path.GetDirectoryName(Path.GetFullPath(tepDich))!);
            File.WriteAllBytes(tam, bytes);
            File.Move(tam, tepDich, true);
            return bytes.LongLength;
        }

        /// <summary>Như ApplyTransformAndSave nhưng trả về nội dung (để tải về, không ghi máy chủ).</summary>
        public static byte[] ApDung(string tepNguon, IList<ChinhTrang> chinh, string duoiDich, int trangAnh = 0)
        {
            duoiDich = (duoiDich ?? "").ToLowerInvariant();
            var theo = (chinh ?? new List<ChinhTrang>()).GroupBy(c => c.Trang).ToDictionary(x => x.Key, x => x.Last());
            if (duoiDich != ".pdf")
            {
                if (!DuoiAnh.Contains(duoiDich)) throw new ArgumentException("Chỉ xuất được ảnh JPG / PNG hoặc PDF.");
                var c = theo.TryGetValue(trangAnh, out var y) ? y : new ChinhTrang { Trang = trangAnh };
                using var g = DocTrang(tepNguon, trangAnh, LaPdf(tepNguon) ? CANH_LUU : 8000);
                using var r = NanTrang(g, c.Goc, c.Xoay, c.CheDo);
                return MaHoa(r, duoiDich, 92);
            }

            var soTrang = SoTrang(tepNguon);
            if (soTrang > TOI_DA_TRANG) throw new ArgumentException("Tài liệu quá " + TOI_DA_TRANG + " trang.");
            PdfDocument? goc = null;
            if (LaPdf(tepNguon)) { try { goc = PdfReader.Open(tepNguon, PdfDocumentOpenMode.Import); if (goc.PageCount != soTrang) { goc.Dispose(); goc = null; } } catch (Exception) { goc = null; } }
            try
            {
                using var ra = new PdfDocument();
                for (int t = 0; t < soTrang; t++)
                {
                    var c = theo.TryGetValue(t, out var y) ? y : null;
                    if (goc != null && (c == null || !c.CoChinh)) { ra.AddPage(goc.Pages[t]); continue; }   // trang không chỉnh: giữ nguyên (chữ, chữ ký số hình ảnh…)
                    c ??= new ChinhTrang { Trang = t };
                    using var anh = DocTrang(tepNguon, t, LaPdf(tepNguon) ? CANH_LUU : 6000);
                    using var r = NanTrang(anh, c.Goc, c.Xoay, c.CheDo);
                    // kích thước trang: theo tỉ lệ điểm/pixel của trang gốc (PDF) hoặc 200 dpi (ảnh), cạnh dài không quá 1190 pt (A3)
                    double ptMoiPx = 72.0 / 200;
                    if (goc != null) { var pg = goc.Pages[t]; ptMoiPx = Math.Max(pg.Width.Point, pg.Height.Point) / Math.Max(anh.Width, anh.Height); }
                    else if (LaPdf(tepNguon)) ptMoiPx = 842.0 / Math.Max(anh.Width, anh.Height);
                    var wPt = r.Width * ptMoiPx; var hPt = r.Height * ptMoiPx; var vuot = Math.Max(wPt, hPt) / 1190.0; if (vuot > 1) { wPt /= vuot; hPt /= vuot; }
                    var trang = ra.AddPage(); trang.Width = XUnit.FromPoint(wPt); trang.Height = XUnit.FromPoint(hPt);
                    var jpg = MaHoa(r, ".jpg", 88);
                    using var gfx = XGraphics.FromPdfPage(trang);
                    using var xi = XImage.FromStream(() => new MemoryStream(jpg));
                    gfx.DrawImage(xi, 0, 0, wPt, hPt);
                }
                using var ms = new MemoryStream(); ra.Save(ms, false); return ms.ToArray();
            }
            finally { goc?.Dispose(); }
        }

        // ===================== Phiên bản (lưu đè có bản gốc / lịch sử / phục hồi) =====================
        public const string THU_MUC_PHIENBAN = "Files/_PhienBanTep";
        private static readonly object _khoaPb = new();
        private static string MaTep(string duongTuongDoi) => Convert.ToHexString(System.Security.Cryptography.SHA1.HashData(System.Text.Encoding.UTF8.GetBytes(duongTuongDoi.Replace('\\', '/').TrimStart('/').ToLowerInvariant())))[..20].ToLowerInvariant();
        private static string ThuMucPb(string goc, string duongTuongDoi) => Path.Combine(goc, THU_MUC_PHIENBAN, MaTep(duongTuongDoi));

        public static List<PhienBanTep> DsPhienBan(string goc, string duongTuongDoi)
        {
            var f = Path.Combine(ThuMucPb(goc, duongTuongDoi), "lichsu.json");
            if (!File.Exists(f)) return new List<PhienBanTep>();
            try { return Newtonsoft.Json.JsonConvert.DeserializeObject<List<PhienBanTep>>(File.ReadAllText(f)) ?? new List<PhienBanTep>(); } catch (Exception) { return new List<PhienBanTep>(); }
        }

        /// <summary>Chép bản hiện tại của tệp thành phiên bản cũ kế tiếp (trước khi ghi đè). Trả về số phiên bản.</summary>
        public static int LuuPhienBan(string goc, string duongTuongDoi, string tepThat, string? nguoi, string? lyDo)
        {
            lock (_khoaPb)
            {
                var tm = ThuMucPb(goc, duongTuongDoi); Directory.CreateDirectory(tm);
                var ds = DsPhienBan(goc, duongTuongDoi); var n = ds.Count == 0 ? 1 : ds.Max(x => x.PhienBan) + 1;
                var ten = "v" + n + Path.GetExtension(tepThat).ToLowerInvariant();
                File.Copy(tepThat, Path.Combine(tm, ten), true);
                ds.Add(new PhienBanTep { PhienBan = n, Ten = Path.GetFileName(tepThat), Tep = THU_MUC_PHIENBAN + "/" + MaTep(duongTuongDoi) + "/" + ten, Luc = DateTime.Now, Nguoi = nguoi, LyDo = lyDo, KichThuoc = new FileInfo(tepThat).Length });
                File.WriteAllText(Path.Combine(tm, "lichsu.json"), Newtonsoft.Json.JsonConvert.SerializeObject(ds, Newtonsoft.Json.Formatting.Indented));
                return n;
            }
        }

        /// <summary>Phục hồi phiên bản N: bản đang dùng được lưu thành phiên bản mới trước (không mất gì), rồi chép bản N về chỗ cũ.</summary>
        public static int PhucHoi(string goc, string duongTuongDoi, string tepThat, int phienBan, string? nguoi)
        {
            var pb = DsPhienBan(goc, duongTuongDoi).FirstOrDefault(x => x.PhienBan == phienBan) ?? throw new ArgumentException("Không có phiên bản v" + phienBan + ".");
            var banCu = Path.Combine(goc, pb.Tep!.Replace('/', Path.DirectorySeparatorChar));
            if (!File.Exists(banCu)) throw new ArgumentException("Tệp của phiên bản v" + phienBan + " không còn trên máy chủ.");
            var moi = LuuPhienBan(goc, duongTuongDoi, tepThat, nguoi, "Trước khi phục hồi v" + phienBan);
            var tam = tepThat + "." + Guid.NewGuid().ToString("N")[..8] + ".tam";
            File.Copy(banCu, tam, true); File.Move(tam, tepThat, true);
            return moi;
        }
    }
}
