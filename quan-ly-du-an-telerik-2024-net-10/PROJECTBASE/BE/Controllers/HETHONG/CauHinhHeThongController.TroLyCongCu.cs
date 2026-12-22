using Anthropic.Models.Messages;
using BE.Controllers.DUAN;
using BE.Helper;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using MODELS.COMMON;
using MODELS.DUAN.LaiLoDuAn;
using System.Data;
using System.Text.Encodings.Web;
using System.Text.Json;
using System.Text.RegularExpressions;

namespace BE.Controllers.NHOMCHUCNANGQUANLYHETHONG
{
    // 15/12/2026 — 5 CÔNG CỤ CHỈ ĐỌC của trợ lý AI (dùng ở CauHinhHeThongController.TroLyHoiDap.cs).
    // Mỗi công cụ trả HAI bản: «ChoAi» (điểm, giờ, %, hạn; tên người đã đổi thành mã; không tiền) và «The» (thẻ số liệu đầy đủ theo quyền, gửi thẳng trình duyệt).
    public partial class CauHinhHeThongController
    {
        private static readonly Dictionary<string, string> HD_TEN_CC = new()
        {
            ["diem_cua_toi"] = "Đang xem điểm của bạn", ["cham_cong_cua_toi"] = "Đang xem chấm công của bạn", ["du_an"] = "Đang xem dự án",
            ["viec_va_nhom"] = "Đang xem công việc", ["huong_dan"] = "Đang tra hướng dẫn & quy chế",
        };

        private static readonly List<AiCongCu.CongCu> _hdCongCu = new()
        {
            CongCu("diem_cua_toi", "Điểm KPI tháng, điểm tích luỹ năm, xếp loại, tỷ lệ việc đúng hạn của CHÍNH người đang hỏi. Tiền thưởng hiện trong thẻ, không trả về đây. Không xem được của người khác.",
                new() { ["nam"] = new { type = "integer", description = "Năm, bỏ trống = năm nay" } }),
            CongCu("cham_cong_cua_toi", "Chấm công một tháng của CHÍNH người đang hỏi: ngày có công, ngày thiếu công, đi muộn, nghỉ phép còn lại, giờ có mặt và giờ đã khai. Không xem được của người khác.",
                new() { ["thang"] = new { type = "string", description = "Dạng yyyy-MM, bỏ trống = tháng này" } }),
            CongCu("du_an", "Sức khoẻ dự án: tiến độ, % ngân sách đã dùng, giờ đã làm so với quỹ giờ, cảnh báo. Có tu_khoa thì xem một dự án; bỏ trống thì liệt kê các dự án đang có cảnh báo trong phạm vi người hỏi.",
                new() { ["tu_khoa"] = new { type = "string", description = "Tên hoặc mã dự án" } }),
            CongCu("viec_va_nhom", "Công việc còn lại. pham_vi: toi = việc của người hỏi; nhom = tải việc, quá hạn từng người (chỉ người quản lý); diem_danh = điểm danh hôm nay của nhóm (chỉ người quản lý). Có nguoi thì xem danh sách việc của một người trong nhóm.",
                new()
                {
                    ["pham_vi"] = new { type = "string", @enum = new[] { "toi", "nhom", "diem_danh" } },
                    ["loai"] = new { type = "string", @enum = new[] { "mo", "quahan", "homnay", "tuannay" }, description = "Lọc danh sách việc, mặc định mo = mọi việc chưa xong" },
                    ["nguoi"] = new { type = "string", description = "Mã [NV1] hoặc họ tên người trong nhóm" },
                }, "pham_vi"),
            CongCu("huong_dan", "Tra tài liệu hướng dẫn phần mềm, quy trình và quy chế công ty (chấm công, KPI, thưởng, nghỉ phép, tạm ứng…). Dùng cho câu hỏi cách làm hoặc quy định.",
                new() { ["tu_khoa"] = new { type = "string", description = "Các từ chính của câu hỏi" } }, "tu_khoa"),
        };

        private static AiCongCu.CongCu CongCu(string ten, string mota, Dictionary<string, object> ts, params string[] batBuoc) => new(ten, mota, ts, batBuoc);
        private static readonly List<ToolUnion> _hdCongCuClaude = _hdCongCu.Select(c => (ToolUnion)new Tool
        {
            Name = c.Ten, Description = c.MoTa,
            InputSchema = new InputSchema { Properties = c.ThamSo.ToDictionary(x => x.Key, x => JsonSerializer.SerializeToElement(x.Value)), Required = c.BatBuoc },
        }).ToList();

        private sealed class HdKetQua { public string ChoAi = ""; public bool Loi; public List<HdThe> The = new(); }
        private sealed class HdThe
        {
            public string TieuDe { get; set; } = "";
            public string? Ghi { get; set; }
            public List<object> So { get; set; } = new();        // {Nhan, Gia, Muc}
            public List<string> Cot { get; set; } = new();
            public List<List<string>> Dong { get; set; } = new();
            public List<object> Nut { get; set; } = new();       // {Chu, Url}
            public HdThe O(string nhan, string gia, string muc = "") { So.Add(new { Nhan = nhan, Gia = gia, Muc = muc }); return this; }
            public HdThe B(string chu, string url) { Nut.Add(new { Chu = chu, Url = url }); return this; }
        }

        private static readonly JsonSerializerOptions HD_JSON = new() { Encoder = JavaScriptEncoder.UnsafeRelaxedJsonEscaping };
        private static HdKetQua TraAi(object x, params HdThe[] the) => new() { ChoAi = "<du_lieu>" + Sach(AiGoogle.Che(JsonSerializer.Serialize(x, HD_JSON))) + "</du_lieu>", The = the.ToList() };
        private static HdKetQua KhongDuoc(string chu) => new() { ChoAi = chu };
        private bool HdXem(params string[] man) => man.Any(m => AttributePermission.CoQuyen(HttpContext, m, ActionType.XEM));

        private async Task<HdKetQua> HdGoiCongCu(string ten, Dictionary<string, JsonElement> ts, HdPhien phien, string nguoi, CancellationToken huy)
        {
            string T(string k) => ts.TryGetValue(k, out var v) ? Cat(v.ValueKind == JsonValueKind.String ? v.GetString() : v.ValueKind == JsonValueKind.Number ? v.GetRawText() : "", 120) : "";
            try
            {
                var kq = ten switch
                {
                    "diem_cua_toi" => await HdDiem(T("nam"), nguoi, huy),
                    "cham_cong_cua_toi" => await HdChamCong(T("thang"), nguoi, huy),
                    "du_an" => await HdDuAn(T("tu_khoa"), phien, nguoi),
                    "viec_va_nhom" => await HdViec(T("pham_vi"), T("loai"), T("nguoi"), phien, nguoi, huy),
                    "huong_dan" => await HdHuongDan(T("tu_khoa"), huy),
                    _ => new HdKetQua { ChoAi = "Không có công cụ này.", Loi = true },
                };
                kq.ChoAi = phien.CheTen(kq.ChoAi);   // tên người nằm trong tên việc, nội dung cảnh báo…
                return kq;
            }
            // 5xxxx = câu từ chối có chủ ý của thủ tục (ngoài phạm vi, không quản lý ai…): nói lại được cho người dùng
            catch (SqlException ex) when (ex.Number >= 50000) { return KhongDuoc("Không có quyền / không thực hiện được: " + Cat(ex.Message, 200)); }
            catch (OperationCanceledException) when (huy.IsCancellationRequested) { throw; }
            catch (Exception ex) { LogError(nguoi + " / Trợ lý công cụ " + ten, ex); return new HdKetQua { ChoAi = "Không lấy được dữ liệu lúc này.", Loi = true }; }
        }

        /* ---------- đọc SP: mỗi bảng kết quả = danh sách dòng ---------- */
        private async Task<List<List<Dictionary<string, object?>>>> HdDoc(CancellationToken huy, string sql, params (string, object?)[] p)
        {
            using var cn = HdMo(); using var cmd = new SqlCommand(sql, cn) { CommandTimeout = 30 };
            foreach (var (n, v) in p) cmd.Parameters.AddWithValue(n, v ?? DBNull.Value);
            var kq = new List<List<Dictionary<string, object?>>>();
            using var rd = await cmd.ExecuteReaderAsync(huy);
            do
            {
                if (rd.FieldCount == 0) continue;
                var b = new List<Dictionary<string, object?>>();
                while (await rd.ReadAsync(huy)) { var d = new Dictionary<string, object?>(StringComparer.OrdinalIgnoreCase); for (int i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd[i]; b.Add(d); }
                kq.Add(b);
            } while (await rd.NextResultAsync(huy));
            return kq;
        }
        private async Task<JsonElement> HdJson(CancellationToken huy, string sp, string lenh, object ts, string nguoi)
        {
            var b = await HdDoc(huy, "EXEC dbo." + sp + " @iLenh = @l, @iJson = @j, @iNguoi = @n", ("@l", lenh), ("@j", JsonSerializer.Serialize(ts)), ("@n", nguoi));
            var s = string.Concat((b.FirstOrDefault() ?? new()).Select(x => x.Values.FirstOrDefault()?.ToString()));
            return JsonSerializer.Deserialize<JsonElement>(s.Length == 0 ? "{}" : s);
        }
        private static double N(object? v) { try { return v == null ? 0 : Convert.ToDouble(v); } catch { return 0; } }
        private static double N(JsonElement e, string ten) => e.ValueKind == JsonValueKind.Object && e.TryGetProperty(ten, out var v) ? v.ValueKind == JsonValueKind.Number ? v.GetDouble() : v.ValueKind == JsonValueKind.True ? 1 : 0 : 0;
        private static bool Co(JsonElement e, string ten) => e.ValueKind == JsonValueKind.Object && e.TryGetProperty(ten, out var v) && v.ValueKind != JsonValueKind.Null;
        private static readonly System.Globalization.CultureInfo VI = System.Globalization.CultureInfo.GetCultureInfo("vi-VN");
        private static string So(double v) => Math.Round(v, 1, MidpointRounding.AwayFromZero).ToString("#,0.#", VI);
        private static string Tien(double v) => Math.Round(v).ToString("#,0", VI) + " đ";
        private static string Ngay(object? v) => v is DateTime d || DateTime.TryParse(v?.ToString(), System.Globalization.CultureInfo.InvariantCulture, System.Globalization.DateTimeStyles.None, out d) ? d.ToString("dd/MM/yyyy") : "";

        /* ---------- 1. Điểm & thưởng của tôi ---------- */
        private async Task<HdKetQua> HdDiem(string namStr, string nguoi, CancellationToken huy)
        {
            int nam = int.TryParse(namStr, out var n0) && n0 is >= 2020 and <= 2100 ? n0 : DateTime.Now.Year;
            const string TOI = "DECLARE @t UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @n AND ISNULL(IsDeleted, 0) = 0); ";
            var d = (await HdDoc(huy, TOI + "EXEC dbo.sp_DIEMTHANG_CaNhan @t, @nam", ("@n", nguoi), ("@nam", nam))).FirstOrDefault()?.FirstOrDefault();
            if (d == null) return KhongDuoc("Chưa có điểm năm " + nam + ".");
            // tỷ lệ đúng hạn: số việc đã lưu khi tính điểm (không tính lại)
            var sl = (await HdDoc(huy, TOI + "SELECT Thang, NgayTinh, CoHan = TRY_CAST(JSON_VALUE(ChiTietJson, '$.SoLieu.SoCoHan') AS FLOAT), Dung = ISNULL(TRY_CAST(JSON_VALUE(ChiTietJson, '$.SoLieu.DungHan') AS FLOAT), 0) + ISNULL(TRY_CAST(JSON_VALUE(ChiTietJson, '$.SoLieu.SomHan') AS FLOAT), 0) FROM dbo.HR_DIEMTHANG WHERE TaiKhoanId = @t AND Nam = @nam ORDER BY Thang", ("@n", nguoi), ("@nam", nam))).FirstOrDefault() ?? new();
            double coHan = sl.Sum(x => N(x["CoHan"])), dung = sl.Sum(x => N(x["Dung"]));
            var luc = sl.Select(x => x["NgayTinh"] as DateTime?).Max();
            var thuong = (await HdDoc(huy, TOI + "EXEC dbo.sp_DUAN_ChiThuong_CuaToi @t", ("@n", nguoi))).FirstOrDefault() ?? new();

            var thang = new List<object>();
            foreach (var x in JsonSerializer.Deserialize<JsonElement>(d.GetValueOrDefault("CacThang") as string ?? "[]").EnumerateArray())
                thang.Add(new { thang = N(x, "Thang"), diem = N(x, "Diem"), xep_loai = Lam(x, "XepLoai"), tich_luy = N(x, "DiemTichLuy") });
            string hang = d.GetValueOrDefault("XepHangTichLuy") == null ? "" : So(N(d["XepHangTichLuy"])) + "/" + So(N(d["SoNguoi"]));
            bool namNay = nam == DateTime.Now.Year;
            var the = new HdThe { TieuDe = "Điểm của tôi năm " + nam, Ghi = luc == null ? null : "Số đã tính lúc " + luc.Value.ToString("HH:mm dd/MM/yyyy") };
            if (namNay) the.O("Điểm tháng này", d["DiemThangNay"] == null ? "—" : So(N(d["DiemThangNay"])) + " · " + (d["XepLoaiThangNay"] ?? "—"));
            the.O("Tích luỹ năm", So(N(d["TichLuyNam"])));
            if (hang != "") the.O("Xếp hạng tích luỹ", hang);
            if (coHan > 0) the.O("Việc đúng hạn", So(dung / coHan * 100) + "% (" + So(dung) + "/" + So(coHan) + ")");
            bool coTien = false;
            if (d.GetValueOrDefault("ThuongDaChot") is string ch && ch.StartsWith("{") && JsonSerializer.Deserialize<JsonElement>(ch) is var cj && N(cj, "SoTien") > 0) { the.O("Thưởng cuối năm đã chốt", Tien(N(cj, "SoTien"))); coTien = true; }
            if (thuong.Count > 0)
            {
                coTien = true; the.O("Thưởng dự án đã công bố", Tien(thuong.Sum(x => N(x["SoTien"])))).O("Còn được nhận", Tien(thuong.Sum(x => N(x["ConLai"]))));
                the.Cot = new() { "Dự án", "Thưởng", "Còn lại" };
                the.Dong = thuong.Take(5).Select(x => new List<string> { x["MaDuAn"]?.ToString() ?? x["TenDuAn"]?.ToString() ?? "", Tien(N(x["SoTien"])), Tien(N(x["ConLai"])) }).ToList();
            }
            the.B("Mở KPI của tôi", "/ThongTinNhanSu/DiemDanhGia?tab=toi");
            return TraAi(new
            {
                nam, diem_thang_nay = namNay ? d["DiemThangNay"] : null, xep_loai_thang_nay = namNay ? d["XepLoaiThangNay"] : null, diem_tich_luy_nam = d["TichLuyNam"], diem_binh_quan = So(N(d["DiemBinhQuan"])),
                xep_hang_tich_luy = hang, viec_co_han = coHan, viec_dung_han = dung, ty_le_dung_han = coHan > 0 ? So(dung / coHan * 100) + "%" : "chưa có việc có hạn", cac_thang = thang,
                so_tinh_luc = luc?.ToString("dd/MM/yyyy HH:mm"), co_tien_trong_the = coTien, thuong = coTien ? "số tiền ở trong thẻ" : "chưa có khoản thưởng nào được công bố",
            }, the);
        }

        /* ---------- 2. Chấm công của tôi (cùng cách đếm với «Công của tôi» — sb-chamnhanh.js laThieu / tong) ---------- */
        private async Task<HdKetQua> HdChamCong(string thang, string nguoi, CancellationToken huy)
        {
            if (!DateTime.TryParseExact(thang + "-01", "yyyy-MM-dd", null, System.Globalization.DateTimeStyles.None, out var t1)) t1 = new DateTime(DateTime.Now.Year, DateTime.Now.Month, 1);
            var th = t1.ToString("yyyy-MM"); var hn = DateTime.Today.ToString("yyyy-MM-dd");
            if (t1 > DateTime.Today) return KhongDuoc("Tháng " + t1.ToString("MM/yyyy") + " chưa tới.");
            var d = await HdJson(huy, "sp_CL_CHAMNHANH", "ct-thang", new { Thang = th }, nguoi);
            JsonElement x; try { x = await HdJson(huy, "sp_CC_CongTy_TheoDoi", "ctytd-cuatoi", new { Thang = th }, nguoi); } catch (SqlException) { x = default; }
            var them = Mang(x, "Ngay").ToDictionary(e => Lam(e, "Ngay"), e => e);
            int cong = 0, muon = 0, thieu = 0, nghi = 0, cho = 0; var ngayThieu = new List<string>(); var ngayMuon = new List<string>(); string homNay = "chưa chấm công";
            foreach (var y in Mang(d, "Ngay"))
            {
                var ng = Lam(y, "Ngay"); var e = them.GetValueOrDefault(ng); bool vao = Lam(y, "GioVao") != "";
                double bs = Co(y, "BoSung") ? N(y, "BoSung") : -1;
                bool lam = e.ValueKind == JsonValueKind.Object ? N(e, "HeSo") > 0 : N(y, "T0") <= 4;
                bool laThieu = N(y, "TuongLai") == 0 && ng != hn && lam && !vao && N(y, "Nghi") != 2 && N(y, "Wfh") != 2 && bs != 0 && bs != 1;
                if (ng == hn) homNay = vao ? "vào " + Lam(y, "GioVao") + (Lam(y, "GioRa") != "" ? ", ra " + Lam(y, "GioRa") : ", chưa chấm ra") : lam ? "chưa chấm công" : "ngày nghỉ";
                if (vao) cong++;
                if (N(y, "Muon") > 0) { muon++; ngayMuon.Add(ng[8..] + "/" + ng[5..7] + " (" + N(y, "Muon") + " phút)"); }
                if (laThieu || N(y, "ThieuRa") > 0) { thieu++; ngayThieu.Add(ng[8..] + "/" + ng[5..7] + (laThieu ? "" : " (thiếu giờ ra)")); }
                if (N(y, "Nghi") == 2) nghi++;
                if (bs == 0) cho++;
            }
            // giờ có mặt / giờ đã khai: cùng nguồn «Bảng giờ công tuần», chỉ lấy dòng của chính mình
            double? coMat = null, daKhai = null;
            try
            {
                var den = t1.AddMonths(1).AddDays(-1); if (den > DateTime.Today) den = DateTime.Today;
                var g = await HdJson(huy, "sp_CV_BangGioTuan", "bgt-ds", new { TuNgay = th + "-01", DenNgay = den.ToString("yyyy-MM-dd") }, nguoi);
                var toi = Mang(g, "Nguoi").FirstOrDefault(v => string.Equals(Lam(v, "UserName"), nguoi, StringComparison.OrdinalIgnoreCase));
                if (toi.ValueKind == JsonValueKind.Object) { coMat = N(toi, "CoMat"); daKhai = N(toi, "Khai") + N(toi, "OT"); }
            }
            catch (SqlException) { }
            var phep = Co(x, "PhepNam") ? x.GetProperty("PhepNam") : default;
            var the = new HdThe { TieuDe = "Chấm công của tôi tháng " + t1.ToString("MM/yyyy") }.O("Ngày có công", cong.ToString()).O("Thiếu công / giờ ra", thieu.ToString(), thieu > 0 ? "do" : "").O("Đi muộn", muon.ToString(), muon > 0 ? "cam" : "").O("Nghỉ phép", nghi.ToString());
            if (coMat != null) the.O("Giờ có mặt", So(coMat.Value)); if (daKhai != null) the.O("Giờ đã khai", So(daKhai.Value));
            if (phep.ValueKind == JsonValueKind.Object) the.O("Phép còn lại (giờ)", So(N(phep, "ConLai")));
            the.B("Mở Công của tôi", "/Home/Index?tab=congtoi");
            return TraAi(new
            {
                thang = t1.ToString("MM/yyyy"), hom_nay = th == DateTime.Today.ToString("yyyy-MM") ? homNay : null, ngay_co_cong = cong, so_ngay_thieu = thieu, ngay_thieu = ngayThieu, so_lan_muon = muon, ngay_muon = ngayMuon, ngay_nghi_phep = nghi, don_bo_sung_cho_duyet = cho,
                gio_co_mat = coMat, gio_da_khai = daKhai, so_ngay_bi_tru_diem = Co(x, "SoNgayTru") ? N(x, "SoNgayTru") : (double?)null, diem_tru = Co(x, "DiemTru") ? N(x, "DiemTru") : (double?)null,
                phep_con_lai_gio = phep.ValueKind == JsonValueKind.Object ? N(phep, "ConLai") : (double?)null, nghi_bu_con_lai_gio = Co(x, "NghiBuConLai") ? N(x, "NghiBuConLai") : (double?)null,
            }, the);
        }

        /* ---------- 3. Sức khoẻ dự án: đi qua đúng lệnh của ChiPhiDuAnController để dùng nguyên cách xét quyền 3 mức (giờ · ngân sách · tài chính đầy đủ) ---------- */
        private JsonElement HdChiPhi(Func<ChiPhiDuAnController, IActionResult> goi)
        {
            var c = ActivatorUtilities.CreateInstance<ChiPhiDuAnController>(HttpContext.RequestServices);
            c.ControllerContext = ControllerContext;   // quyền + danh tính lấy từ yêu cầu hiện tại
            return goi(c) is OkObjectResult { Value: ApiOkResponse { Result: not null } ok } ? JsonSerializer.SerializeToElement(ok.Result) : default;
        }
        private static readonly Dictionary<string, string> HD_DEN = new() { ["XANH"] = "bình thường", ["VANG"] = "sắp vượt", ["DO"] = "vượt ngân sách" };

        private async Task<HdKetQua> HdDuAn(string tuKhoa, HdPhien phien, string nguoi)
        {
            bool xemDa = HdXem("quanlyduan"), xemCv = HdXem("quanlycongviec");
            if (!xemDa && !xemCv) return KhongDuoc("Người dùng không có quyền xem dự án.");
            var chuoi = HttpContext.RequestServices.GetRequiredService<ENCRYPT.IEncryptDecrypt>().DecryptText(HttpContext.RequestServices.GetRequiredService<IConfiguration>().GetConnectionString("DatabaseContext")!);
            JsonElement cb = xemCv ? HdChiPhi(c => c.CanhBaoDs(new LaiLoDuAnRequest())) : default;   // SP lọc theo 3 chức năng «Cảnh báo dự án · …»
            static string Nhom(string m) => m switch { "TIENDO" => "tiến độ", "CHIPHI" => "chi phí", "DONGTIEN" => "dòng tiền", _ => m.ToLowerInvariant() };
            // nội dung cảnh báo chi phí / dòng tiền có số tiền → AI chỉ nhận tên nhóm
            static string ChoAi(JsonElement v) => Lam(v, "Nhom") == "TIENDO" ? Lam(v, "NoiDung") : "có cảnh báo " + Nhom(Lam(v, "Nhom")) + " (số tiền ở trong thẻ)";
            string MoDa(string id) => xemDa ? "/QuanLyDuAn/Index#sbxem=" + id : "";

            if (tuKhoa.Length < 2)
            {
                var nhom = Mang(cb, "Ds").GroupBy(v => Lam(v, "DuAnId")).OrderByDescending(g => g.Count(v => Lam(v, "Muc") == "DO")).ToList();
                if (nhom.Count == 0) return KhongDuoc("Không có dự án nào đang cảnh báo trong phạm vi người dùng được xem. Muốn xem một dự án cụ thể thì cần tên hoặc mã dự án.");
                var t0 = new HdThe { TieuDe = "Dự án đang cảnh báo", Cot = new() { "Dự án", "Cảnh báo" }, Ghi = nhom.Count > 8 ? "Hiện 8 / " + nhom.Count + " dự án" : null };
                foreach (var g in nhom.Take(8)) t0.Dong.Add(new() { Lam(g.First(), "MaDuAn") + " — " + Lam(g.First(), "TenDuAn"), string.Join("; ", g.Take(3).Select(v => Lam(v, "NoiDung"))) });
                if (HdXem("kehoachchiphi")) t0.B("Mở Kế hoạch chi phí", "/KeHoachChiPhi/Index"); if (xemDa) t0.B("Mở danh sách dự án", "/QuanLyDuAn/Index");
                return TraAi(new { tong_du_an_canh_bao = nhom.Count, du_an = nhom.Take(8).Select(g => new { ma = Lam(g.First(), "MaDuAn"), ten = Lam(g.First(), "TenDuAn"), chu_tri = Lam(g.First(), "ChuTri") == "" ? null : phien.Ma(Lam(g.First(), "ChuTri")), canh_bao = g.Take(4).Select(v => new { muc = Lam(v, "Muc") == "DO" ? "cao" : "vừa", noi_dung = ChoAi(v) }) }), co_tien_trong_the = nhom.Take(8).Any(g => g.Any(v => Lam(v, "Nhom") != "TIENDO")) }, t0);
            }

            var co = CoTimToanCuc();
            // người chỉ có màn Công việc: vẫn chỉ ra dự án trong phạm vi được phân công (DaHet = false)
            var tim = new Dictionary<string, bool>(co) { ["DuAn"] = true, ["DaHet"] = co.GetValueOrDefault("DaHet"), ["HopDong"] = false, ["QuyThuong"] = false };
            var tu = TachTuTim(tuKhoa);
            if (tu.Length == 0) return KhongDuoc("Từ khoá quá ngắn, cần tên hoặc mã dự án.");
            var ds = Mang(await GoiTim(chuoi, nguoi, new { Nhom = "da", Tu = tu, So = 5, Co = tim }), "DuAn");
            if (ds.Count == 0)
            {
                var (gan, _) = await GanDung(chuoi, nguoi, tim, tu, true, false);
                if (gan.Length > 0) ds = Mang(await GoiTim(chuoi, nguoi, new { Nhom = "da", So = 5, Co = tim, DaIds = gan }), "DuAn");
            }
            if (ds.Count == 0) return KhongDuoc("Không thấy dự án nào khớp trong phạm vi người dùng được xem.");
            var dung = ds.Where(v => string.Equals(Lam(v, "MaDuAn"), tuKhoa, StringComparison.OrdinalIgnoreCase)).ToList();
            if (ds.Count > 1 && dung.Count != 1)
            {
                var tn = new HdThe { TieuDe = "Dự án khớp «" + tuKhoa + "»", Cot = new() { "Mã", "Tên dự án", "Tiến độ" } };
                foreach (var v in ds) tn.Dong.Add(new() { Lam(v, "MaDuAn"), Lam(v, "TenDuAn"), Co(v, "TienDo") ? So(N(v, "TienDo")) + "%" : "—" });
                return TraAi(new { nhieu_du_an_khop = true, can_lam = "Hỏi người dùng muốn xem dự án nào, nêu mã và tên.", du_an = ds.Select(v => new { ma = Lam(v, "MaDuAn"), ten = Lam(v, "TenDuAn"), tien_do = N(v, "TienDo") }) }, tn);
            }
            var da = dung.Count == 1 ? dung[0] : ds[0]; var id = Guid.Parse(Lam(da, "Id"));
            var q = HdChiPhi(c => xemDa ? c.QuanTriDuAn(new LaiLoDuAnRequest { DuAnId = id }) : c.QuanTriDuAnCv(new LaiLoDuAnRequest { DuAnId = id }));
            var cbDa = Mang(cb, "Ds").Where(v => Guid.TryParse(Lam(v, "DuAnId"), out var g) && g == id).ToList();
            double? tienDo = Co(q, "TienDo") ? N(q, "TienDo") : Co(da, "TienDo") ? N(da, "TienDo") : null;
            var the = new HdThe { TieuDe = Lam(da, "MaDuAn") + " — " + Lam(da, "TenDuAn") };
            if (tienDo != null) the.O("Tiến độ", So(tienDo.Value) + "%");
            if (Co(q, "PhanTramDung")) the.O("Ngân sách đã dùng", So(N(q, "PhanTramDung")) + "%", Lam(q, "Den") == "DO" ? "do" : Lam(q, "Den") == "VANG" ? "cam" : "");
            if (Co(q, "GioDaLam")) the.O("Giờ đã làm", So(N(q, "GioDaLam")) + (Co(q, "QuyGio") ? " / " + So(N(q, "QuyGio")) : ""));
            if (Co(q, "EACGio")) the.O("Dự báo giờ khi xong", So(N(q, "EACGio")));
            // các ô tiền: thủ tục đã bỏ khỏi JSON khi người dùng không đủ mức xem
            bool coTien = false;
            foreach (var (k, nhan) in new[] { ("GiaTri", "Giá trị hợp đồng"), ("KeHoach", "Kế hoạch chi"), ("ChiPhiThucTe", "Đã chi"), ("ConLai", "Còn lại"), ("LoiNhuanTrienKhai", "Lợi nhuận triển khai"), ("LoiNhuanRong", "Lợi nhuận ròng") })
                if (Co(q, k)) { the.O(nhan, Tien(N(q, k)), N(q, k) < 0 ? "do" : ""); coTien = true; }
            if (cbDa.Count > 0) { the.Cot = new() { "Cảnh báo" }; the.Dong = cbDa.Take(5).Select(v => new List<string> { Lam(v, "NoiDung") }).ToList(); coTien |= cbDa.Any(v => Lam(v, "Nhom") != "TIENDO"); }
            if (xemDa) the.B("Mở dự án", MoDa(id.ToString())); if (HdXem("kehoachchiphi")) the.B("Kế hoạch chi phí", "/KeHoachChiPhi/Index?duAnId=" + id);
            return TraAi(new
            {
                ma = Lam(da, "MaDuAn"), ten = Lam(da, "TenDuAn"), da_dong = N(da, "DaDong") > 0, tien_do_phan_tram = tienDo, du_tru_chi_phi = Lam(q, "TrangThai") == "CHUADUTRU" ? "chưa lập dự trù" : "đã có dự trù",
                phan_tram_ngan_sach_da_dung = Co(q, "PhanTramDung") ? N(q, "PhanTramDung") : (double?)null, tinh_trang_ngan_sach = HD_DEN.GetValueOrDefault(Lam(q, "Den")), gio_da_lam = Co(q, "GioDaLam") ? N(q, "GioDaLam") : (double?)null, quy_gio = Co(q, "QuyGio") ? N(q, "QuyGio") : (double?)null,
                phan_tram_quy_gio = Co(q, "PhanTramGio") ? N(q, "PhanTramGio") : (double?)null, du_bao_gio_khi_xong = Co(q, "EACGio") ? N(q, "EACGio") : (double?)null, gio_7_ngay_qua = Co(q, "Gio7Ngay") ? N(q, "Gio7Ngay") : (double?)null, so_nguoi_lam = Co(q, "SoNguoi") ? N(q, "SoNguoi") : (double?)null,
                canh_bao = cbDa.Take(6).Select(ChoAi), co_tien_trong_the = coTien, quyen_xem_tien = coTien ? "có" : "người dùng không có quyền xem tiền của dự án này hoặc chưa có số",
            }, the);
        }

        /* ---------- 4. Công việc của tôi / tải việc nhóm / điểm danh nhóm ---------- */
        private static readonly Dictionary<string, string> HD_LOAI = new() { ["mo"] = "chưa xong", ["quahan"] = "quá hạn", ["homnay"] = "đến hạn hôm nay", ["tuannay"] = "đến hạn tuần này" };
        private async Task<HdKetQua> HdViec(string phamVi, string loai, string ai, HdPhien phien, string nguoi, CancellationToken huy)
        {
            if (!HdXem("quanlycongviec", "xulycongviec")) return KhongDuoc("Người dùng không có quyền xem công việc.");
            if (!HD_LOAI.ContainsKey(loai)) loai = "mo";
            Task<List<List<Dictionary<string, object?>>>> Goi(string lenh, object dl) => HdDoc(huy, "EXEC dbo.sp_QCV_ConLai @iUserName = @n, @iLenh = @l, @iDuLieu = @d", ("@n", nguoi), ("@l", lenh), ("@d", JsonSerializer.Serialize(dl)));

            if (phamVi == "diem_danh")
            {
                var r = await HdJson(huy, "sp_CC_CongTy_TheoDoi", "ctytd-tongquan", new { }, nguoi);   // 51391 khi không quản lý ai
                var goc = Co(r, "Goc") ? r.GetProperty("Goc") : default; var tong = Co(goc, "Tong") ? goc.GetProperty("Tong") : default;
                var chua = Mang(goc, "Ds").Where(v => Lam(v, "TrangThai") == "CHUA").ToList(); var muonDs = Mang(goc, "Ds").Where(v => N(v, "Muon") > 0).ToList();
                var t = new HdThe { TieuDe = "Điểm danh nhóm hôm nay", Cot = new() { "Người", "Tình trạng" } }
                    .O("Nhân viên", So(N(tong, "NhanVien"))).O("Đã chấm", So(N(tong, "DaCham"))).O("Chưa chấm", So(N(tong, "ChuaCham")), N(tong, "ChuaCham") > 0 ? "do" : "").O("Đi muộn", So(N(tong, "DiMuon")), N(tong, "DiMuon") > 0 ? "cam" : "").O("Nghỉ phép", So(N(tong, "NghiPhep")));
                foreach (var v in chua.Take(10)) t.Dong.Add(new() { Lam(v, "HoTen"), "Chưa chấm công" });
                foreach (var v in muonDs.Take(10)) t.Dong.Add(new() { Lam(v, "HoTen"), "Muộn " + So(N(v, "Muon")) + " phút" });
                if (HdXem("quanlychamcong")) t.B("Mở Quản lý chấm công", "/QuanLyChamCong/Index");
                return TraAi(new { nhan_vien = N(tong, "NhanVien"), da_cham = N(tong, "DaCham"), chua_cham = N(tong, "ChuaCham"), di_muon = N(tong, "DiMuon"), nghi_phep = N(tong, "NghiPhep"), lam_tai_nha = N(tong, "LamTaiNha"), nguoi_chua_cham = chua.Take(15).Select(v => phien.Ma(Lam(v, "HoTen"))), nguoi_di_muon = muonDs.Take(15).Select(v => new { nguoi = phien.Ma(Lam(v, "HoTen")), phut = N(v, "Muon") }) }, t);
            }

            if (phamVi == "nhom" || ai != "")
            {
                var b = await Goi("nhom", new { TaiViec = 1 });
                var tong = b.FirstOrDefault()?.FirstOrDefault(); var ds = b.Count > 1 ? b[1] : new();
                // bảng tải việc chỉ có tên gọi («Nhi») → ghép họ tên đầy đủ theo tài khoản để phân biệt người trùng tên
                foreach (var v in ds) if (phien.HoTen.TryGetValue(v["UserName"]?.ToString() ?? "", out var ht)) v["Ten"] = ht;
                if (tong == null || (tong["PhamVi"]?.ToString() ?? "CANHAN") == "CANHAN") return KhongDuoc("Người dùng không quản lý ai nên chỉ xem được việc của mình.");
                if (ai != "")
                {
                    var ten = phien.TraTen(Regex.Replace(ai, @"^\[?\s*(NV\d+)\s*\]?$", m => "[" + m.Groups[1].Value.ToUpperInvariant() + "]", RegexOptions.IgnoreCase)); var tk = BoDauTim(ten).Split(' ', StringSplitOptions.RemoveEmptyEntries);
                    var kh = ds.Where(v => string.Equals(v["Ten"]?.ToString(), ten, StringComparison.OrdinalIgnoreCase)).ToList();
                    if (kh.Count == 0) kh = ds.Where(v => { var t = BoDauTim(v["Ten"]?.ToString() ?? "").Split(' '); return tk.Length > 0 && tk.All(t.Contains); }).ToList();
                    if (kh.Count == 0) return KhongDuoc("Không thấy người này trong nhóm người dùng quản lý.");
                    if (kh.Count > 1) return TraAi(new { nhieu_nguoi_khop = kh.Take(8).Select(v => new { nguoi = phien.Ma(v["Ten"]?.ToString() ?? ""), phong = v["PhongBan"] }), can_lam = "Hỏi người dùng muốn xem ai." });
                    var d1 = kh[0]; var ma = phien.Ma(d1["Ten"]?.ToString() ?? "");
                    return DanhSach((await Goi("ds", new { Loai = loai, Nguoi = d1["UserName"] })).FirstOrDefault() ?? new(), "Việc " + HD_LOAI[loai] + " của " + d1["Ten"], ma, new { mo = d1["Mo"], qua_han = d1["QuaHan"], phan_tram_tai = d1["PhanTramTai"] });
                }
                var xep = ds.OrderByDescending(v => N(v["QuaHan"])).ThenByDescending(v => N(v["PhanTramTai"])).ToList();
                var t = new HdThe { TieuDe = "Tải việc nhóm tuần này", Cot = new() { "Người", "Chưa xong", "Quá hạn", "Tải" }, Ghi = xep.Count > 10 ? "Hiện 10 / " + xep.Count + " người, nhiều việc quá hạn trước" : null }
                    .O("Việc chưa xong", So(N(tong["TongMo"]))).O("Quá hạn", So(N(tong["TongQuaHan"])), N(tong["TongQuaHan"]) > 0 ? "do" : "").O("Lâu không cập nhật", So(N(tong["TongKhongDong"])));
                foreach (var v in xep.Take(10)) t.Dong.Add(new() { v["Ten"]?.ToString() ?? "", So(N(v["Mo"])), So(N(v["QuaHan"])), v["PhanTramTai"] == null ? "—" : So(N(v["PhanTramTai"])) + "%" });
                t.B("Mở Phân việc", "/QuanLyCongViec/Index");
                return TraAi(new { tong_chua_xong = tong["TongMo"], tong_qua_han = tong["TongQuaHan"], tong_lau_khong_cap_nhat = tong["TongKhongDong"], so_nguoi = ds.Count, tinh_den = Ngay(tong["DenTai"]), nguoi = xep.Take(12).Select(v => new { nguoi = phien.Ma(v["Ten"]?.ToString() ?? ""), phong = v["PhongBan"], chua_xong = v["Mo"], qua_han = v["QuaHan"], phan_tram_tai = v["PhanTramTai"], dang_nghi = v["MucTai"]?.ToString() == "NGHI" }) }, t);
            }

            var toi = (await Goi("toi", new { })).FirstOrDefault()?.FirstOrDefault() ?? new();
            return DanhSach((await Goi("ds", new { Loai = loai })).FirstOrDefault() ?? new(), "Việc " + HD_LOAI[loai] + " của tôi", "người đang hỏi",
                new { chua_xong = toi.GetValueOrDefault("Mo"), qua_han = toi.GetValueOrDefault("QuaHan"), hom_nay = toi.GetValueOrDefault("HomNay"), tuan_nay = toi.GetValueOrDefault("TuanNay"), gio_tuan_nay = toi.GetValueOrDefault("GioTuan"), gio_hom_nay = toi.GetValueOrDefault("GioHomNay") });

            HdKetQua DanhSach(List<Dictionary<string, object?>> v, string tieuDe, string cua, object so)
            {
                var t = new HdThe { TieuDe = tieuDe, Cot = new() { "Công việc", "Hạn", "Dự án" }, Ghi = v.Count > 8 ? "Hiện 8 / " + v.Count + " việc" : v.Count == 0 ? "Không có việc nào." : null };
                foreach (var x in v.Take(8)) t.Dong.Add(new() { x["TenCongViec"]?.ToString() ?? "", Ngay(x["Han"]) is var h && h != "" ? h + (N(x["TreNgay"]) > 0 ? " (trễ " + So(N(x["TreNgay"])) + " ngày)" : "") : "Chưa có hạn", x["DuAn"]?.ToString() ?? "" });
                foreach (var x in v.Take(2)) t.B("Mở: " + Cat(x["TenCongViec"]?.ToString(), 28), "/QuanLyCongViec/Index?moViec=" + x["Id"]);
                t.B(cua.StartsWith("[") ? "Mở Phân việc" : "Mở Việc của tôi", cua.StartsWith("[") ? "/QuanLyCongViec/Index" : "/XuLyCongViec/Index");
                return TraAi(new { cua, tong_hop = so, loc = HD_LOAI[loai], so_viec = v.Count, viec = v.Take(15).Select(x => new { ten = Cat(x["TenCongViec"]?.ToString(), 160), du_an = x["DuAn"], han = Ngay(x["Han"]), tre_ngay = x["TreNgay"], gio_da_khai = x["GioDaKhai"], gio_du_kien = x["GioDuKien"], dang_cho_duyet = x["CoTrinh"] }) }, t);
            }
        }

        /* ---------- 5. Hướng dẫn & quy chế (tài liệu trong CSDL, mọi người đọc được) ---------- */
        private async Task<HdKetQua> HdHuongDan(string tuKhoa, CancellationToken huy)
        {
            var boQua = new HashSet<string> { "la", "cua", "cho", "toi", "minh", "the", "nao", "lam", "sao", "cach", "gi", "o", "va", "de", "co", "duoc", "khong", "cac", "mot", "trong", "khi" };
            var tu = Regex.Split(BoDauTim(tuKhoa), "[^a-z0-9]+").Where(x => x.Length > 1 && !boQua.Contains(x)).Distinct().ToList();
            if (tu.Count == 0) return KhongDuoc("Cần từ khoá cụ thể hơn.");
            var cap = tu.Zip(tu.Skip(1), (a, b) => a + " " + b).ToList();
            var ds = (await HdDoc(huy, "EXEC dbo.sp_HETHONG_HuongDan_GetList @DaXoa = 0, @CoNoiDung = 1")).FirstOrDefault() ?? new();
            string S(Dictionary<string, object?> d, string k) => d.GetValueOrDefault(k)?.ToString() ?? "";
            var kq = ds.Where(d => !S(d, "Ma").StartsWith("phien-ban-")).Select(d =>   // ghi chú phiên bản nhắc mọi thứ → lấn bài quy chế
            {
                string td = BoDauTim(S(d, "TieuDe")), tk = BoDauTim(S(d, "TuKhoa") + " " + S(d, "MoTa") + " " + S(d, "Nhom")), nd = BoDauTim(S(d, "NoiDung")); double diem = 0;
                foreach (var x in tu) diem += (td.Contains(x) ? 3 : 0) + (tk.Contains(x) ? 2 : 0) + (nd.Contains(x) ? 1 : 0);
                foreach (var x in cap) diem += (td.Contains(x) ? 8 : 0) + (tk.Contains(x) ? 6 : 0) + (nd.Contains(x) ? 4 : 0);
                return (d, diem);
            }).Where(x => x.diem >= 3).OrderByDescending(x => x.diem).Take(3).ToList();
            if (kq.Count == 0) return KhongDuoc("Không có tài liệu nào nói về việc này.");
            var the = new HdThe { TieuDe = "Tài liệu liên quan" };
            foreach (var (d, _) in kq) the.B(S(d, "TieuDe"), "/Home/HuongDan?ma=" + Uri.EscapeDataString(S(d, "Ma")));
            return TraAi(new { tai_lieu = kq.Select(x => new { tieu_de = S(x.d, "TieuDe"), noi_dung = Doan(S(x.d, "NoiDung")) }) }, the);

            // giữ các đoạn (theo đầu mục) trúng nhiều từ nhất, tối đa ~3.500 chữ mỗi bài
            string Doan(string s)
            {
                if (s.Length <= 3500) return s;
                var m = Regex.Split(s, @"(?m)^(?=#{1,4}\s)|\n\s*\n").Where(x => x.Trim().Length > 0).Select((x, i) => (x, i, d: cap.Count(BoDauTim(x).Contains) * 3 + tu.Count(BoDauTim(x).Contains))).ToList();
                var giu = new List<(string x, int i)>(); int dai = 0;
                foreach (var v in m.OrderByDescending(v => v.d).ThenBy(v => v.i)) { if (dai + v.x.Length > 3500) continue; giu.Add((v.x, v.i)); dai += v.x.Length; }
                return string.Join("\n\n", giu.OrderBy(v => v.i).Select(v => v.x.Trim()));
            }
        }
    }
}
