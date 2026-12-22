using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using MODELS.DUAN.LaiLoDuAn;
using System.Globalization;
using System.Text.Json.Nodes;
using System.Text.RegularExpressions;
using AW = Aspose.Words;

namespace BE.Controllers.DUAN
{
    /// <summary>
    /// 12/12/2026 — văn bản «KẾ HOẠCH TRIỂN KHAI» theo mẫu tệp mô tả «Cập nhật dư an.docx» (hình 4 «Xem trước &amp; Xuất văn bản»),
    /// thay mẫu bảng ngang 11/12 (chủ dự án chọn «Thay mẫu cũ»). Nguồn sp_DUAN_KHTK_VanBan (chỉ đọc, KHÔNG giá HĐ / ngân sách / chi phí / khoán).
    /// Khổ A4 dọc: đơn vị + số văn bản | quốc hiệu, tiêu ngữ, địa danh ngày; tên văn bản + gói thầu; căn cứ hợp đồng;
    /// I. Kế hoạch triển khai (1. thời gian · 2. khối lượng + bảng danh mục dịch vụ từ – đến · 3…n. giao nộp từng đợt theo khối lượng hạng mục);
    /// II. Mục đích yêu cầu; III. Kiến nghị; phụ lục tiến độ / bố trí nhân sự – thiết bị (tuỳ chọn); nơi nhận + chữ ký.
    /// request.DanhSach = JSON thiết lập { Dang: html|docx|pdf, SoVB, NgayBanHanh, DiaDanh, DonVi, TenGoiThau, SoHD, NgayKyHD, NguoiKy, ChucVu,
    ///   NoiNhan, CanCu, ThoiGian, BangKL, MocNT, MucDich, KienNghi, Gantt, NhanSu }. «html» trả bản xem trước dựng từ chính tài liệu Word
    /// (xem trước = tệp xuất) + dữ liệu nguồn để màn «Kiểm tra dữ liệu».
    /// </summary>
    public partial class ChiPhiDuAnController
    {
        [HttpPost, Route("khcp-ke-hoach-trien-khai-word")]
        [AttributePermission(Action = ActionType.XEM)]
        public IActionResult KhcpKeHoachTrienKhaiWord(LaiLoDuAnRequest request)
        {
            try
            {
                var (muc, chiPhanCong) = QuyenLaiLo();
                var kq = LaiLo.KhtkVanBan(request.DuAnId, muc, TaiKhoanHienTai(), chiPhanCong);
                if (kq.Error) throw new Exception(kq.Message);
                JsonNode? tl = null;
                try { if (!string.IsNullOrWhiteSpace(request.DanhSach)) tl = JsonNode.Parse(request.DanhSach!); } catch { }
                var dang = (tl?["Dang"]?.ToString() ?? "docx").ToLowerInvariant();
                var (doc, tenGoc) = DungVanBanKhtk(kq.Data, tl);

                if (dang == "html")
                {
                    var o = new AW.Saving.HtmlSaveOptions(AW.SaveFormat.Html)
                    {
                        ExportImagesAsBase64 = true, CssStyleSheetType = AW.Saving.CssStyleSheetType.Inline,
                        ExportHeadersFootersMode = AW.Saving.ExportHeadersFootersMode.None, PrettyFormat = false
                    };
                    string html;
                    using (var ms = new MemoryStream()) { doc.Save(ms, o); html = System.Text.Encoding.UTF8.GetString(ms.ToArray()); }
                    var m = Regex.Match(html, "<body[^>]*>(.*)</body>", RegexOptions.Singleline | RegexOptions.IgnoreCase);
                    return Ok(new ApiOkResponse(new { Html = m.Success ? m.Groups[1].Value : html, DuLieu = kq.Data.ToJsonString() }));
                }
                var pdf = dang == "pdf";
                string base64;
                using (var ms = new MemoryStream()) { doc.Save(ms, pdf ? AW.SaveFormat.Pdf : AW.SaveFormat.Docx); base64 = Convert.ToBase64String(ms.ToArray()); }
                return Ok(new ApiOkResponse(new { TenTep = tenGoc + (pdf ? ".pdf" : ".docx"), Data = base64 }));
            }
            catch (Exception ex)
            {
                LogError(string.Format("{0} / Lỗi {1}", HttpContext.User.Identity?.Name, "KhcpKeHoachTrienKhaiWord"), ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        private static (AW.Document Doc, string TenTep) DungVanBanKhtk(JsonNode d, JsonNode? tl)
        {
            var vi = new CultureInfo("vi-VN");
            var da = d["DuAn"] ?? new JsonObject();
            string S(JsonNode? n, string k) => n?[k]?.ToString()?.Trim() ?? "";
            double? So(JsonNode? n, string k) => double.TryParse(n?[k]?.ToString(), NumberStyles.Any, CultureInfo.InvariantCulture, out var v) ? v : null;
            string Sx(double? v) => v.HasValue ? v.Value.ToString("#,##0.##", vi) : "";
            DateTime? Ng(string iso) => DateTime.TryParse(iso, CultureInfo.InvariantCulture, DateTimeStyles.None, out var t) ? t : null;
            string N(DateTime? t) => t?.ToString("dd/MM/yyyy") ?? "…/…/……";
            string T(string k, string macDinh) { var v = S(tl, k); return v == "" ? macDinh : v; }
            bool Co(string k, bool macDinh) { var v = tl?[k]; if (v == null) return macDinh; return v.ToString().ToLowerInvariant() is "true" or "1"; }
            List<JsonNode> Ds(string k) => (d[k] as JsonArray)?.Where(x => x != null).Select(x => x!).ToList() ?? new();

            var donVi = T("DonVi", S(da, "DonVi") != "" ? S(da, "DonVi") : S(da, "NhaThau"));
            var chuDauTu = S(da, "ChuDauTu");
            var goiThau = T("TenGoiThau", S(da, "TenGoiThau") != "" ? S(da, "TenGoiThau") : S(da, "TenDuAn"));
            var soHd = T("SoHD", S(da, "SoHopDong"));
            var ngayKy = Ng(T("NgayKyHD", S(da, "NgayKy")));
            var ngayBh = Ng(T("NgayBanHanh", S(da, "NgayXuat"))) ?? DateTime.Today;
            var diaDanh = T("DiaDanh", S(da, "DiaDanh") != "" ? S(da, "DiaDanh") : S(da, "TinhThanh"));
            var nguoiKy = T("NguoiKy", S(da, "NguoiDaiDien"));
            var chucVu = T("ChucVu", S(da, "ChucVuDaiDien") != "" ? S(da, "ChucVuDaiDien") : "Tổng Giám đốc");
            var soVb = T("SoVB", "……/KHTK");

            var kh = Ds("KeHoach");
            var cha = kh.Where(x => S(x, "ChaId") == "").ToList();
            List<JsonNode> Con(JsonNode c) => kh.Where(x => S(x, "ChaId") == S(c, "Id")).ToList();
            DateTime? Min(IEnumerable<JsonNode> xs, string k) => xs.Select(x => Ng(S(x, k))).Where(x => x.HasValue).DefaultIfEmpty().Min();
            DateTime? Max(IEnumerable<JsonNode> xs, string k) => xs.Select(x => Ng(S(x, k))).Where(x => x.HasValue).DefaultIfEmpty().Max();
            var bd = Min(kh, "TuNgay") ?? Ng(S(da, "BatDau"));
            var kt = Max(kh, "DenNgay") ?? Ng(S(da, "KetThuc"));

            var doc = new AW.Document();
            var b = new AW.DocumentBuilder(doc);
            var ps = b.PageSetup;
            ps.PaperSize = AW.PaperSize.A4; ps.Orientation = AW.Orientation.Portrait;
            ps.LeftMargin = 85; ps.RightMargin = 57; ps.TopMargin = 57; ps.BottomMargin = 57;
            b.Font.Name = "Times New Roman"; b.Font.Size = 13;
            b.ParagraphFormat.SpaceAfter = 3; b.ParagraphFormat.LineSpacing = 15;

            void Doan(string chu, bool dam = false, bool nghieng = false, AW.ParagraphAlignment canh = AW.ParagraphAlignment.Justify, double thut = 0, double co = 13)
            {
                b.ParagraphFormat.Alignment = canh; b.ParagraphFormat.FirstLineIndent = thut;
                b.Font.Bold = dam; b.Font.Italic = nghieng; b.Font.Size = co; b.Writeln(chu);
                b.Font.Bold = false; b.Font.Italic = false; b.Font.Size = 13; b.ParagraphFormat.FirstLineIndent = 0;
            }
            void O(double rong, Action ve)
            {
                b.InsertCell(); b.CellFormat.PreferredWidth = AW.Tables.PreferredWidth.FromPercent(rong);
                b.CellFormat.VerticalAlignment = AW.Tables.CellVerticalAlignment.Top; ve();
            }
            void KhongVien(AW.Tables.Table t) { t.ClearBorders(); t.PreferredWidth = AW.Tables.PreferredWidth.FromPercent(100); }

            // ── đầu văn bản: đơn vị | quốc hiệu ──
            var tDau = b.StartTable();
            O(42, () =>
            {
                b.ParagraphFormat.Alignment = AW.ParagraphAlignment.Center; b.ParagraphFormat.SpaceAfter = 0;
                b.Font.Bold = true; b.Font.Size = 12; b.Writeln(donVi.ToUpper(vi)); b.Font.Bold = false;
                b.Writeln("———"); b.Font.Size = 13; b.Write("Số: " + soVb);
            });
            O(58, () =>
            {
                b.ParagraphFormat.Alignment = AW.ParagraphAlignment.Center; b.Font.Bold = true; b.Font.Size = 12;
                b.Writeln("CỘNG HÒA XÃ HỘI CHỦ NGHĨA VIỆT NAM"); b.Font.Size = 13; b.Font.Underline = AW.Underline.Single;
                b.Writeln("Độc lập - Tự do - Hạnh phúc"); b.Font.Underline = AW.Underline.None; b.Font.Bold = false; b.Writeln();
                b.Font.Italic = true;
                b.Write((diaDanh == "" ? "……" : diaDanh) + ", ngày " + ngayBh.ToString("dd") + " tháng " + ngayBh.ToString("MM") + " năm " + ngayBh.Year);
                b.Font.Italic = false;
            });
            b.EndRow(); b.EndTable(); KhongVien(tDau);
            b.ParagraphFormat.SpaceAfter = 3; b.Writeln();

            Doan("KẾ HOẠCH TRIỂN KHAI", true, false, AW.ParagraphAlignment.Center, 0, 14);
            Doan(goiThau, true, false, AW.ParagraphAlignment.Center);
            b.Writeln();

            if (Co("CanCu", true))
            {
                Doan("Căn cứ Hợp đồng kinh tế số " + (soHd == "" ? "……" : soHd) + " ký ngày " + N(ngayKy) + " giữa " + (chuDauTu == "" ? "……" : chuDauTu)
                     + " và " + (donVi == "" ? "……" : donVi) + " về việc " + goiThau + ";", false, true, AW.ParagraphAlignment.Justify, 36);
                Doan("Nhằm đảm bảo tiến độ, chất lượng và hiệu quả thực hiện " + goiThau + ", " + (donVi == "" ? "đơn vị thực hiện" : donVi)
                     + " xây dựng kế hoạch triển khai như sau:", false, false, AW.ParagraphAlignment.Justify, 36);
            }

            Doan("I. KẾ HOẠCH TRIỂN KHAI", true);
            int muc = 0;
            if (Co("ThoiGian", true))
            {
                var soNgay = bd.HasValue && kt.HasValue ? (kt.Value - bd.Value).Days + 1 : (int?)null;
                Doan((++muc) + ". Thời gian thực hiện", true);
                Doan("- Thời gian thực hiện: " + (soNgay.HasValue ? soNgay + " ngày" : "…… ngày") + ".", false, false, AW.ParagraphAlignment.Justify, 36);
                Doan("- Ngày bắt đầu: " + N(bd) + ".", false, false, AW.ParagraphAlignment.Justify, 36);
                Doan("- Ngày hoàn thành: " + N(kt) + ".", false, false, AW.ParagraphAlignment.Justify, 36);
            }

            var hmHd = Ds("HangMucHd");
            if (Co("BangKL", true))
            {
                Doan((++muc) + ". Khối lượng công việc", true);
                var tongKl = hmHd.Count > 0
                    ? string.Join(", ", hmHd.Select(x => Sx(So(x, "SoLuong")) + " " + S(x, "DVT")).Where(x => x.Trim() != ""))
                    : string.Join(", ", cha.Where(x => So(x, "KhoiLuong") > 0).Select(x => Sx(So(x, "KhoiLuong")) + " " + S(x, "DVT")));
                Doan("Trong thời gian thực hiện, " + (donVi == "" ? "đơn vị" : donVi) + " sẽ hoàn thành đạt: " + (tongKl == "" ? "……" : tongKl) + ", cụ thể:",
                     false, false, AW.ParagraphAlignment.Justify, 36);
                var t = b.StartTable();
                var dau = new[] { ("STT", 10.0), ("Danh mục dịch vụ", 54.0), ("Từ ngày", 18.0), ("Đến ngày", 18.0) };
                foreach (var (ten, r) in dau)
                    O(r, () => { b.CellFormat.Shading.BackgroundPatternColor = System.Drawing.Color.FromArgb(242, 242, 242); b.ParagraphFormat.Alignment = AW.ParagraphAlignment.Center; b.Font.Bold = true; b.Write(ten); });
                b.EndRow(); b.Font.Bold = false; b.CellFormat.Shading.BackgroundPatternColor = System.Drawing.Color.Empty;
                void Hang(string stt, string ten, DateTime? tu, DateTime? den, bool dam)
                {
                    b.Font.Bold = dam;
                    O(10, () => { b.ParagraphFormat.Alignment = AW.ParagraphAlignment.Center; b.Write(stt); });
                    O(54, () => { b.ParagraphFormat.Alignment = AW.ParagraphAlignment.Left; b.Write(ten); });
                    O(18, () => { b.ParagraphFormat.Alignment = AW.ParagraphAlignment.Center; b.Write(tu?.ToString("dd/MM/yyyy") ?? ""); });
                    O(18, () => { b.ParagraphFormat.Alignment = AW.ParagraphAlignment.Center; b.Write(den?.ToString("dd/MM/yyyy") ?? ""); });
                    b.EndRow(); b.Font.Bold = false;
                }
                int i = 0;
                foreach (var c in cha)
                {
                    i++; var con = Con(c);
                    var kl = So(c, "KhoiLuong") > 0 ? " (" + Sx(So(c, "KhoiLuong")) + " " + S(c, "DVT") + ")" : "";
                    Hang(i.ToString(), S(c, "TenGoi") + kl, Ng(S(c, "TuNgay")) ?? Min(con, "TuNgay"), Ng(S(c, "DenNgay")) ?? Max(con, "DenNgay"), con.Count > 0);
                    int j = 0;
                    foreach (var x in con)
                        Hang(i + "." + (++j), S(x, "TenGoi"), Ng(S(x, "TuNgay")), Ng(S(x, "DenNgay")), false);
                }
                if (cha.Count == 0) Hang("", "(Chưa lập kế hoạch thực hiện cho dự án)", null, null, false);
                b.EndTable(); t.PreferredWidth = AW.Tables.PreferredWidth.FromPercent(100);
                b.Writeln();
            }

            var dot = Ds("Dot");
            if (Co("MocNT", true) && dot.Count > 0)
            {
                for (int k = 0; k < dot.Count; k++)
                {
                    var x = dot[k]; var cuoi = k == dot.Count - 1;
                    var tyLe = So(x, "TyLe");
                    Doan((++muc) + ". Kế hoạch giao nộp hoàn thành đợt " + S(x, "SoDot") + " ("
                         + (cuoi && k > 0 ? "100% khối lượng còn lại" : (tyLe.HasValue ? Sx(tyLe) + "% khối lượng" : "khối lượng theo hợp đồng")) + ")", true);
                    var kl = (x["KL"] as JsonArray)?.Where(z => z != null).Select(z => z!).ToList() ?? new();
                    if (kl.Count == 0) Doan("- " + (S(x, "MocDieuKien") != "" ? S(x, "MocDieuKien") : "Khối lượng theo hợp đồng") + ".", false, false, AW.ParagraphAlignment.Justify, 36);
                    foreach (var z in kl)
                        Doan("- " + S(z, "NoiDung") + ": " + Sx(So(z, "KhoiLuong")) + " " + S(z, "DVT") + ";", false, false, AW.ParagraphAlignment.Justify, 36);
                    if (Ng(S(x, "NgayDuKien")) is DateTime nd)
                        Doan("- Thời gian giao nộp dự kiến: " + nd.ToString("dd/MM/yyyy") + ".", false, false, AW.ParagraphAlignment.Justify, 36);
                }
            }

            void KhoiHtml(string html, string[] macDinh)
            {
                var tho = Regex.Replace(html ?? "", "<[^>]+>|&nbsp;", "").Trim();
                if (tho != "")
                {
                    try { b.InsertHtml(html, true); }
                    catch { Doan(System.Net.WebUtility.HtmlDecode(Regex.Replace(html, "<[^>]+>", " ")), false, false, AW.ParagraphAlignment.Justify, 36); }
                    b.Font.Name = "Times New Roman"; b.Font.Size = 13; b.Font.Bold = false; b.Font.Italic = false;
                }
                else foreach (var s in macDinh) Doan(s, s.Length < 40 && char.IsDigit(s[0]), false, AW.ParagraphAlignment.Justify, char.IsDigit(s[0]) ? 0 : 36);
            }
            int la = 1;
            string LaMa(int n) => n switch { 1 => "I", 2 => "II", 3 => "III", 4 => "IV", 5 => "V", _ => n.ToString() };
            if (Co("MucDich", true))
            {
                Doan(LaMa(++la) + ". MỤC ĐÍCH YÊU CẦU", true);
                KhoiHtml(S(da, "MucDichYeuCau"), new[] {
                    "1. Mục đích",
                    "- Triển khai thực hiện " + goiThau + " đúng tiến độ, chất lượng theo hợp đồng đã ký kết.",
                    "- Đảm bảo sự phối hợp chặt chẽ, nhịp nhàng giữa các bên liên quan trong suốt quá trình triển khai.",
                    "2. Yêu cầu",
                    "- Bố trí đủ nhân lực, máy móc thiết bị theo kế hoạch; tuân thủ quy trình, định mức kỹ thuật.",
                    "- Giao nộp sản phẩm theo đúng các mốc nghiệm thu đã thống nhất." });
            }
            if (Co("KienNghi", true))
            {
                Doan(LaMa(++la) + ". KIẾN NGHỊ", true);
                KhoiHtml(S(da, "KienNghi"), new[] {
                    "Đề nghị " + (chuDauTu == "" ? "Chủ đầu tư" : chuDauTu) + " tạo điều kiện bố trí mặt bằng, bàn giao tài liệu và phối hợp kiểm tra, nghiệm thu theo kế hoạch." });
                Doan("Trên đây là Kế hoạch triển khai " + goiThau + ". " + (donVi == "" ? "Đơn vị thực hiện" : donVi)
                     + " kính đề nghị " + (chuDauTu == "" ? "Chủ đầu tư" : chuDauTu) + " xem xét, phối hợp thực hiện./.", false, false, AW.ParagraphAlignment.Justify, 36);
            }
            b.Writeln();

            // ── nơi nhận | ký ──
            var tKy = b.StartTable();
            O(45, () =>
            {
                b.ParagraphFormat.Alignment = AW.ParagraphAlignment.Left; b.ParagraphFormat.SpaceAfter = 0;
                b.Font.Bold = true; b.Font.Italic = true; b.Font.Size = 12; b.Writeln("Nơi nhận:"); b.Font.Bold = false; b.Font.Size = 11;
                var nn = T("NoiNhan", "- " + (chuDauTu == "" ? "Chủ đầu tư" : chuDauTu) + ";\n- Lưu: VT.");
                var dong = nn.Replace("\r", "").Split('\n');
                for (int i = 0; i < dong.Length; i++) { if (i < dong.Length - 1) b.Writeln(dong[i]); else b.Write(dong[i]); }
                b.Font.Italic = false; b.Font.Size = 13;
            });
            O(55, () =>
            {
                b.ParagraphFormat.Alignment = AW.ParagraphAlignment.Center; b.Font.Bold = true;
                b.Writeln("ĐẠI DIỆN HỢP PHÁP CỦA"); b.Writeln((donVi == "" ? "ĐƠN VỊ THỰC HIỆN" : donVi).ToUpper(vi));
                b.Writeln(chucVu.ToUpper(vi)); b.Writeln(); b.Writeln(); b.Writeln(); b.Writeln(); b.Write(nguoiKy);
                b.Font.Bold = false;
            });
            b.EndRow(); b.EndTable(); KhongVien(tKy);

            // ── phụ lục (tuỳ chọn) ──
            if (Co("Gantt", false) && kh.Count > 0)
            {
                b.InsertBreak(AW.BreakType.PageBreak);
                Doan("PHỤ LỤC: TIẾN ĐỘ CHI TIẾT", true, false, AW.ParagraphAlignment.Center);
                var t = b.StartTable(); b.Font.Size = 11;
                var dau = new[] { ("STT", 7.0), ("Hạng mục / Công việc", 33.0), ("Khối lượng", 13.0), ("ĐVT", 9.0), ("Năng suất / ngày", 12.0), ("Từ ngày", 13.0), ("Đến ngày", 13.0) };
                foreach (var (ten, r) in dau) O(r, () => { b.ParagraphFormat.Alignment = AW.ParagraphAlignment.Center; b.Font.Bold = true; b.Write(ten); });
                b.EndRow(); b.Font.Bold = false;
                int i = 0;
                foreach (var c in cha)
                {
                    i++; int j = 0;
                    foreach (var (x, stt) in new[] { (c, i.ToString()) }.Concat(Con(c).Select(y => (y, i + "." + (++j)))))
                    {
                        b.Font.Bold = x == c && Con(c).Count > 0;
                        O(7, () => { b.ParagraphFormat.Alignment = AW.ParagraphAlignment.Center; b.Write(stt); });
                        O(33, () => { b.ParagraphFormat.Alignment = AW.ParagraphAlignment.Left; b.Write(S(x, "TenGoi")); });
                        O(13, () => { b.ParagraphFormat.Alignment = AW.ParagraphAlignment.Right; b.Write(Sx(So(x, "KhoiLuong"))); });
                        O(9, () => { b.ParagraphFormat.Alignment = AW.ParagraphAlignment.Center; b.Write(S(x, "DVT")); });
                        O(12, () => { b.ParagraphFormat.Alignment = AW.ParagraphAlignment.Right; b.Write(Sx(So(x, "NangSuat"))); });
                        O(13, () => { b.ParagraphFormat.Alignment = AW.ParagraphAlignment.Center; b.Write(Ng(S(x, "TuNgay"))?.ToString("dd/MM/yyyy") ?? ""); });
                        O(13, () => { b.ParagraphFormat.Alignment = AW.ParagraphAlignment.Center; b.Write(Ng(S(x, "DenNgay"))?.ToString("dd/MM/yyyy") ?? ""); });
                        b.EndRow(); b.Font.Bold = false;
                    }
                }
                b.EndTable(); t.PreferredWidth = AW.Tables.PreferredWidth.FromPercent(100); b.Font.Size = 13;
            }
            if (Co("NhanSu", false) && kh.Count > 0)
            {
                b.InsertBreak(AW.BreakType.PageBreak);
                Doan("PHỤ LỤC: BỐ TRÍ NHÂN SỰ, THIẾT BỊ", true, false, AW.ParagraphAlignment.Center);
                var t = b.StartTable(); b.Font.Size = 11;
                var dau = new[] { ("STT", 8.0), ("Hạng mục / Công việc", 52.0), ("Nhân sự (người)", 20.0), ("Máy móc, thiết bị", 20.0) };
                foreach (var (ten, r) in dau) O(r, () => { b.ParagraphFormat.Alignment = AW.ParagraphAlignment.Center; b.Font.Bold = true; b.Write(ten); });
                b.EndRow(); b.Font.Bold = false;
                int i = 0; double tongNs = 0, tongMm = 0;
                foreach (var x in kh.Where(x => S(x, "ChaId") != "" || Con(x).Count == 0))
                {
                    tongNs += So(x, "NhanSu") ?? 0; tongMm += So(x, "MayMoc") ?? 0;
                    O(8, () => { b.ParagraphFormat.Alignment = AW.ParagraphAlignment.Center; b.Write((++i).ToString()); });
                    O(52, () => { b.ParagraphFormat.Alignment = AW.ParagraphAlignment.Left; b.Write(S(x, "TenGoi")); });
                    O(20, () => { b.ParagraphFormat.Alignment = AW.ParagraphAlignment.Right; b.Write(Sx(So(x, "NhanSu"))); });
                    O(20, () => { b.ParagraphFormat.Alignment = AW.ParagraphAlignment.Right; b.Write(Sx(So(x, "MayMoc"))); });
                    b.EndRow();
                }
                b.Font.Bold = true;
                O(8, () => b.Write("")); O(52, () => { b.ParagraphFormat.Alignment = AW.ParagraphAlignment.Left; b.Write("Tổng"); });
                O(20, () => { b.ParagraphFormat.Alignment = AW.ParagraphAlignment.Right; b.Write(Sx(tongNs)); });
                O(20, () => { b.ParagraphFormat.Alignment = AW.ParagraphAlignment.Right; b.Write(Sx(tongMm)); });
                b.EndRow(); b.Font.Bold = false;
                b.EndTable(); t.PreferredWidth = AW.Tables.PreferredWidth.FromPercent(100); b.Font.Size = 13;
            }

            var tenTep = "KeHoachTrienKhai_" + Regex.Replace(S(da, "MaDuAn") == "" ? "DuAn" : S(da, "MaDuAn"), @"[^\w\-\.]", "_");
            return (doc, tenTep);
        }
    }
}
