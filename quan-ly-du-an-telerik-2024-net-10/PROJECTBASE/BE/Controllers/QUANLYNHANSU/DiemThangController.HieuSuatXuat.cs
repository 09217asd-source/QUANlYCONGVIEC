using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using MODELS.COMMON;
using REPONSITORY.QUANLYNHANSU.DIEMTHANG;
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Text.Json.Nodes;
using System.Text.RegularExpressions;
using AW = Aspose.Words;

namespace BE.Controllers.QUANLYNHANSU
{
    // 15/12/2026 (Đợt 2) — Xuất báo cáo hiệu suất một nhân viên ra Word / PDF.
    // · Số liệu lấy lại từ sp_HR_HieuSuat theo quyền NGƯỜI GỌI (không nhận số từ trình duyệt); mức nào không được xem thì báo cáo không có phần đó.
    // · Chỉ nhận từ trình duyệt đoạn «Nhận xét» do người xuất đã đọc và sửa (NoiDung), in thành chữ thường.
    // · Không đưa thưởng tạm tính vào báo cáo.
    public partial class DiemThangController
    {
        [HttpPost, Route("hieu-suat-xuat")]
        [AttributePermission(Action = ActionType.NONE)]   // quyền kiểm trong sp_HR_HieuSuat
        public IActionResult HieuSuatXuat(DiemThangRequest r)
        {
            try
            {
                r ??= new(); var pdf = string.Equals(r.Loai, "pdf", StringComparison.OrdinalIgnoreCase);
                var thang = r.SoThang is 0 or 3 or 6 or 12 ? r.SoThang.Value : 6;
                var tq = HsLay(r, "tq", thang); if (tq["Thang"]!.AsArray().Count == 0) throw new Exception("Người này chưa có dữ liệu trong kỳ đã chọn.");
                var ct = HsLay(r, "ct", thang);
                var toi = HsLay(new DiemThangRequest(), "ds", thang)["Dong"]!.AsArray().FirstOrDefault(x => (int)So(x!["Nhom"]) == 0);
                var doc = HsVanBan(tq, ct, thang, r.NoiDung, toi?["HoTen"]?.ToString() ?? User.Identity?.Name ?? "");
                using var ms = new MemoryStream(); doc.Save(ms, pdf ? AW.SaveFormat.Pdf : AW.SaveFormat.Docx);
                var ng = tq["Nguoi"]!; var ten = Regex.Replace("Bao cao hieu suat - " + (ng["HoTen"] ?? ng["UserName"]), @"[\\/:*?""<>|\r\n]+", " ").Trim();
                return Ok(new ApiOkResponse(new { TenTep = $"{ten} - {DateTime.Today:yyyy-MM-dd}{(pdf ? ".pdf" : ".docx")}", Data = Convert.ToBase64String(ms.ToArray()) }));
            }
            catch (Exception ex) { return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message)); }
        }

        private static DateTime HsNgay(JsonNode? n) => DateTime.TryParse(n?.ToString(), CultureInfo.InvariantCulture, DateTimeStyles.None, out var d) ? d : DateTime.MinValue;
        private static bool HsDung(JsonNode? n) => n?.ToString() is "true" or "True" or "1";

        private static AW.Document HsVanBan(JsonNode tq, JsonNode ct, int soThang, string? nhanXet, string nguoiLap)
        {
            var ng = tq["Nguoi"]!; var chuTri = ng["Muc"]?.ToString() == "CHUTRI"; var mucTien = (int)So(ng["MucTien"]); var nay = HsNgay(ng["Nay"]); if (nay == DateTime.MinValue) nay = DateTime.Today;
            var T = tq["Thang"]!.AsArray().Select(x => x!).ToList(); DateTime Dau(JsonNode x) => new((int)So(x["Nam"]), (int)So(x["Thang"]), 1);
            var ky = T.Where(x => (int)So(x["Ky"]) == 1).ToList(); var truoc = T.Where(x => (int)So(x["Ky"]) == 2).ToList(); var chay = T.FirstOrDefault(x => (int)So(x["Ky"]) == 0);
            var ca = ky.Concat(chay == null ? Array.Empty<JsonNode>() : new[] { chay }).ToList(); var duAn = ct["DuAn"]!.AsArray().Select(x => x!).ToList(); var ngay = ct["Ngay"]!.AsArray().Select(x => x!).ToList();
            decimal Cong(IEnumerable<JsonNode> ds, string c) => ds.Sum(x => So(x[c]));
            string Tien(decimal v) => Math.Round(v).ToString("#,0", CultureInfo.GetCultureInfo("vi-VN")) + " đ"; string Th(DateTime d) => d == DateTime.MinValue ? "" : d.ToString("MM/yyyy");

            var doc = new AW.Document(); var b = new AW.DocumentBuilder(doc); var ps = b.PageSetup;
            ps.PaperSize = AW.PaperSize.A4; ps.LeftMargin = 62; ps.RightMargin = 50; ps.TopMargin = 50; ps.BottomMargin = 50;
            b.Font.Name = "Times New Roman"; b.Font.Size = 12; b.ParagraphFormat.SpaceAfter = 3;
            void Dong(string s, bool dam = false, bool nghieng = false, double co = 12) { b.Font.Bold = dam; b.Font.Italic = nghieng; b.Font.Size = co; b.Writeln(s); b.Font.Bold = false; b.Font.Italic = false; b.Font.Size = 12; }
            void Muc(string s) { b.ParagraphFormat.SpaceBefore = 8; b.ParagraphFormat.KeepWithNext = true; Dong(s, true, false, 13); b.ParagraphFormat.SpaceBefore = 0; b.ParagraphFormat.KeepWithNext = false; }
            // bảng: rộng theo %, cột có dấu «>» canh phải
            void Bang(double[] rong, string[] tieu, IEnumerable<string[]> dong, double co = 10.5)
            {
                var t = b.StartTable(); var dau = true;
                foreach (var h in new[] { tieu }.Concat(dong))
                {
                    for (int i = 0; i < h.Length; i++)
                    {
                        b.InsertCell(); if (i == 0) { b.RowFormat.HeadingFormat = dau; b.RowFormat.AllowBreakAcrossPages = false; }
                        b.CellFormat.PreferredWidth = AW.Tables.PreferredWidth.FromPercent(rong[i]); b.CellFormat.VerticalAlignment = AW.Tables.CellVerticalAlignment.Center;
                        b.CellFormat.Shading.BackgroundPatternColor = dau ? Color.FromArgb(232, 238, 244) : Color.Empty;
                        b.ParagraphFormat.SpaceAfter = 1; b.ParagraphFormat.SpaceBefore = 1; b.ParagraphFormat.Alignment = tieu[i].StartsWith(">") ? AW.ParagraphAlignment.Right : AW.ParagraphAlignment.Left;
                        b.ParagraphFormat.KeepWithNext = dau; b.Font.Size = co; b.Font.Bold = dau; b.Write(dau ? h[i].TrimStart('>') : h[i] ?? "");
                    }
                    b.EndRow(); dau = false;
                }
                b.EndTable(); t.PreferredWidth = AW.Tables.PreferredWidth.FromPercent(100);
                b.CellFormat.ClearFormatting(); b.RowFormat.ClearFormatting(); b.Font.Bold = false; b.Font.Size = 12; b.ParagraphFormat.KeepWithNext = false; b.ParagraphFormat.Alignment = AW.ParagraphAlignment.Left; b.ParagraphFormat.SpaceAfter = 3; b.ParagraphFormat.SpaceBefore = 0;
            }

            b.ParagraphFormat.Alignment = AW.ParagraphAlignment.Center; Dong("BÁO CÁO HIỆU SUẤT LÀM VIỆC", true, false, 16);
            var tu = HsNgay(ng["Tu"]); if (soThang == 0 && HsNgay(ng["DuLieuTu"]) is var dl && dl > tu) tu = dl;
            Dong($"Kỳ: {(soThang == 0 ? "toàn bộ dữ liệu" : soThang + " tháng gần nhất")}, từ {Th(tu)} đến {nay:dd/MM/yyyy}", false, true); b.ParagraphFormat.Alignment = AW.ParagraphAlignment.Left; b.Writeln();
            void Tt(string n, string? v) { if (string.IsNullOrWhiteSpace(v)) return; b.Write(n + ": "); b.Font.Bold = true; b.Write(v); b.Font.Bold = false; b.Writeln(); }
            Tt("Họ và tên", (ng["HoTen"] ?? ng["UserName"])?.ToString()); Tt("Chức vụ", ng["ChucVu"]?.ToString()); Tt("Phòng ban", ng["PhongBan"]?.ToString());
            if (chuTri) Dong($"Báo cáo này chỉ gồm việc và điểm tích luỹ ở {V(So(ng["SoDuAnCuaToi"]))} dự án do người lập chủ trì. Cột điểm tháng là điểm chung của nhân viên.", false, true);

            // 1. kết quả chính — cùng cách cộng với thẻ số trên màn
            Muc("1. Kết quả chính"); var kq = new List<string[]>(); var tl = Cong(ky, "TichLuy"); string ss;
            if (soThang > 0 && ky.Count > 0 && truoc.Count >= (int)Math.Ceiling(soThang / 2m)) { var p0 = Cong(truoc, "TichLuy") / truoc.Count; var p1 = tl / ky.Count; ss = p0 > 0 ? $"{(p1 < p0 ? "Giảm" : "Tăng")} {V(L(Math.Abs(p1 - p0) / p0 * 100))}% bình quân tháng so với {soThang} tháng trước" : "Kỳ trước không có tích luỹ"; }
            else ss = soThang == 0 ? "" : "Chưa đủ dữ liệu kỳ trước để so";
            kq.Add(new[] { chuTri ? "Tích luỹ ở dự án người lập chủ trì" : "Điểm tích luỹ", ky.Count > 0 ? V(L(tl)) : "Chưa đủ dữ liệu", ky.Count > 0 ? $"{ky.Count} tháng trọn. {ss}" : "Chưa có tháng trọn nào trong kỳ" });
            if (ky.Count > 0) kq.Add(new[] { "Điểm tháng bình quân", V(L(Cong(ky, "Diem") / ky.Count)), "Các tháng trọn trong kỳ" });
            kq.Add(new[] { chuTri ? "Việc xong ở dự án của người lập" : "Việc xong", V(Cong(ca, "SoViec")), chay == null ? "" : "Gồm tháng đang chạy" });
            if (!chuTri)
            {
                decimal han = Cong(ca, "SoCoHan"), dung = Cong(ca, "DungHan"); kq.Add(new[] { "Đúng hạn", han > 0 ? V(L(dung / han * 100, 0)) + "%" : "Chưa đủ dữ liệu", han > 0 ? $"{V(dung)}/{V(han)} việc có hạn{(han < 5 ? ", ít dữ liệu nên chưa kết luận được" : "")}" : "Không có việc nào có hạn được xác nhận xong" });
                var lo = ca.Where(x => Dau(x) >= new DateTime(2026, 2, 1)).ToList(); decimal xet = Cong(lo, "SoXetKL"), lai = xet - Cong(lo, "KhongLoi");
                kq.Add(new[] { "Làm lại / lỗi nghiệm thu", xet > 0 ? V(L(lai / xet * 100, 0)) + "%" : "Chưa đủ dữ liệu", xet > 0 ? $"{V(lai)}/{V(xet)} việc được xét, tính từ 02/2026{(xet < 5 ? ", ít dữ liệu nên chưa kết luận được" : "")}" : "Không có việc nào được xét lỗi trong kỳ" });
            }
            kq.Add(new[] { "Việc đang mở đã quá hạn", V(So(ng["QuaHan"])), "Tại ngày lập báo cáo" });
            if (mucTien > 0)
            {
                var th = tq["Thuong"]!.AsArray().Select(x => x!).ToList();
                kq.Add(new[] { "Thưởng dự án (mọi thời gian)", th.Count > 0 ? Tien(Cong(th, "SoTien")) : mucTien == 1 ? "Chưa có khoản công khai" : "Chưa có phiếu chi", (th.Count > 0 ? $"Đã nhận {Tien(Cong(th, "DaNhan"))}. " : "") + (mucTien == 1 ? "Chỉ gồm khoản đã công khai" : mucTien == 2 ? "Gồm khoản nội bộ và đã công khai" : "Không gồm phần tạm tính") });
            }
            Bang(new double[] { 31, 23, 46 }, new[] { "Chỉ tiêu", ">Kết quả", "Ghi chú" }, kq, 11);

            // 2. xu hướng — trục liên tục, tháng không có điểm để trống
            Muc("2. Xu hướng theo tháng"); var truc = new List<DateTime>(); var dauTruc = ca.Count > 0 ? ca.Min(Dau) : new DateTime(nay.Year, nay.Month, 1); for (var d = dauTruc; d <= nay; d = d.AddMonths(1)) truc.Add(d);
            if (ca.Count > 1)
            {
                var hinh = b.InsertChart(AW.Drawing.Charts.ChartType.Line, 470, 165); var bd = hinh.Chart; bd.Series.Clear(); bd.Title.Show = false; bd.Legend.Position = AW.Drawing.Charts.LegendPosition.Bottom;
                var nhan = truc.Select(d => d.ToString("MM/yy")).ToArray(); double[] Day(IEnumerable<JsonNode> ds, string c) { var m = ds.ToDictionary(Dau); return truc.Select(d => m.TryGetValue(d, out var x) && x[c] != null ? (double)So(x[c]) : double.NaN).ToArray(); }
                var s1 = bd.Series.Add("Điểm tháng", nhan, Day(ca, "Diem")); s1.Format.Stroke.ForeColor = Color.FromArgb(5, 120, 87); s1.Format.Stroke.Weight = 2; s1.Marker.Symbol = AW.Drawing.Charts.MarkerSymbol.Circle; s1.Marker.Size = 6; s1.Marker.Format.Fill.ForeColor = s1.Marker.Format.Stroke.ForeColor = Color.FromArgb(5, 120, 87);
                var tb = tq["TrungBinh"]!.AsArray().Select(x => x!).ToList();
                if (tb.Count > 0 && !chuTri) { var s2 = bd.Series.Add(tb[0]["Loai"]?.ToString() == "PHONG" ? "Trung bình phòng" : "Trung bình công ty", nhan, Day(tb, "Diem")); s2.Format.Stroke.ForeColor = Color.FromArgb(100, 116, 139); s2.Format.Stroke.Weight = 1.5; s2.Format.Stroke.DashStyle = AW.Drawing.DashStyle.Dash; }
                b.Writeln();
            }
            var cot = chuTri ? new[] { "Tháng", ">Điểm", "Loại", ">Tích luỹ", ">Giờ công", ">Việc xong" } : new[] { "Tháng", ">Điểm", "Loại", ">Tích luỹ", ">Giờ công", ">Việc xong", ">Đúng hạn", ">Nghỉ phép" };
            Bang(chuTri ? new double[] { 25, 15, 12, 16, 16, 16 } : new double[] { 22, 10, 9, 12, 12, 12, 12, 11 }, cot, ca.Select(x =>
            {
                var l = new List<string> { Th(Dau(x)) + (x == chay ? " (đang chạy)" : ""), V(So(x["Diem"])), x["XepLoai"]?.ToString() ?? "", V(So(x["TichLuy"])), V(So(x["GioCong"])), V(So(x["SoViec"])) };
                if (!chuTri) { l.Add(So(x["SoCoHan"]) > 0 ? $"{V(So(x["DungHan"]))}/{V(So(x["SoCoHan"]))}" : "–"); l.Add(So(x["NgayNghi"]) > 0 ? V(So(x["NgayNghi"])) + " ngày" : ""); }
                return l.ToArray();
            }));

            // 3. dự án
            Muc("3. Dự án đã tham gia");
            if (duAn.Count == 0) Dong("Không có dữ liệu trong kỳ.");
            else
            {
                string[] CK = { "chưa công khai", "nội bộ", "đã công khai" }; var tieu = new List<string> { "Dự án", "Vai trò", "Thời gian", ">Việc", ">Giờ", ">Tích luỹ" }; if (mucTien > 0) tieu.Add(">Thưởng");
                Bang(mucTien > 0 ? new double[] { 30, 14, 14, 7, 9, 10, 16 } : new double[] { 41, 15, 16, 8, 10, 10 }, tieu.ToArray(), duAn.Select(x =>
                {
                    string a = Th(HsNgay(x["TuThang"])), z = Th(HsNgay(x["DenThang"])); var l = new List<string> { string.Join(" – ", new[] { x["MaDuAn"]?.ToString(), x["TenDuAn"]?.ToString() }.Where(s => !string.IsNullOrWhiteSpace(s))), HsDung(x["LaChuTri"]) ? "Chủ trì" : "Thành viên", a == z ? a : a + " – " + z, V(So(x["SoViec"])), V(So(x["Gio"])), V(So(x["TichLuy"])) };
                    if (mucTien > 0) l.Add(x["TrangThaiCK"] == null ? "" : Tien(So(x["SoTien"])) + " (" + CK[Math.Clamp((int)So(x["TrangThaiCK"]), 0, 2)] + ")");
                    return l.ToArray();
                }), 10);
            }

            // 4. nhịp làm việc
            Muc("4. Nhịp làm việc"); int Dem(Func<JsonNode, bool> f) => ngay.Count(f);
            if (ngay.Count == 0) Dong("Không có dữ liệu trong kỳ.");
            else
            {
                var gio = Dem(x => So(x["Gio"]) + So(x["GioDuyet"]) > 0);
                var y = $"Có {gio} ngày ghi giờ công{(gio > 0 ? $", bình quân {V(L((Cong(ngay, "Gio") + Cong(ngay, "GioDuyet")) / gio))} giờ mỗi ngày có ghi" : "")}.";
                if (!chuTri) y += $" Tăng ca {Dem(x => So(x["Ot"]) > 0)} ngày, chấm ra muộn {Dem(x => So(x["Ra"]) > 0)} ngày, nhập việc khuya {Dem(x => So(x["Khuya"]) > 0)} ngày.";
                var gop = Dem(x => So(x["DongLon"]) > 8); if (gop > 0) y += $" Có {gop} ngày ghi một dòng trên 8 giờ, thường do ghi gộp nhiều ngày.";
                Dong(y + (soThang == 0 ? " Tính trong 12 tháng gần nhất." : ""));
            }

            // 5. nhận xét (người xuất đã đọc, sửa)
            var nx = Regex.Replace(nhanXet ?? "", @"[^\P{C}\n]+", "").Trim(); if (nx.Length > 6000) nx = nx[..6000];
            if (nx != "")
            {
                Muc("5. Nhận xét"); foreach (var d in nx.Split('\n').Select(x => x.TrimEnd()).Where(x => x != "")) { b.ParagraphFormat.LeftIndent = d.StartsWith("- ") ? 14 : 0; Dong(d, d.EndsWith(":")); }
                b.ParagraphFormat.LeftIndent = 0; Dong("Nhận xét do người lập báo cáo xem lại trước khi xuất, dùng để trao đổi, không phải xếp loại chính thức.", false, true, 10);
            }
            b.ParagraphFormat.KeepWithNext = true;   // phần ký không đứng một mình ở trang sau
            Dong("Số liệu lấy từ phần mềm SmartBee theo phạm vi người lập được xem." + (chay != null ? " Tháng đang chạy chưa đủ số liệu." : ""), false, true, 10);

            b.ParagraphFormat.KeepWithNext = false; var tk = b.StartTable(); foreach (var (a, ten) in new[] { ("NHÂN VIÊN", ""), ("NGƯỜI LẬP BÁO CÁO", nguoiLap) })
            {
                b.InsertCell(); b.RowFormat.AllowBreakAcrossPages = false; b.CellFormat.PreferredWidth = AW.Tables.PreferredWidth.FromPercent(50); b.ParagraphFormat.Alignment = AW.ParagraphAlignment.Center; b.ParagraphFormat.SpaceBefore = 10;
                Dong(a, true); b.ParagraphFormat.SpaceBefore = 0; Dong("(Ký, ghi rõ họ tên)", false, true, 11); b.Writeln(); b.Writeln(); b.Font.Bold = true; b.Write(ten); b.Font.Bold = false;
            }
            b.EndRow(); b.EndTable(); tk.ClearBorders(); tk.PreferredWidth = AW.Tables.PreferredWidth.FromPercent(100);
            return doc;
        }
    }
}
