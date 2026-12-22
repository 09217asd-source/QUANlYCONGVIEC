using Aspose.Cells;
using BE.Helper;
using ENCRYPT;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using MODELS.COMMON;
using System;
using System.Collections.Generic;
using System.Data;
using System.Linq;
using System.Text.Json;

namespace BE.Controllers.QUANLYNHANSU
{
    // 16/12/2026 — «Chấm công – Thu nhập» MỞ RỘNG (chủ dự án «Duyệt, làm Đợt 1»; đề xuất DOCUMENTS/NhanSu/ChamCongThuNhap/MoRong/).
    // Controller MỚI, không đụng luồng cũ. api/thunhap-morong/{lenh}:
    //   quyen → { XuatMoRong, ChuyenKhoan } (sp_HR_TN_MoRong 'quyen', mọi tài khoản đăng nhập — chỉ quyền của chính mình)
    //   kpi   → điểm KPI tháng + ngày công theo nhân sự × tháng (sp_HR_TN_MoRong 'kpi', CHỈ ĐỌC, cắt phạm vi trong SP)
    //   tb-xemtruoc · tb-gui · tb-nhatky → Đợt 2 gửi thông báo Telegram (sp_HR_TN_ThongBao; quyền luong_thunhap_guitelegramcontroller xét trong SP)
    //   kpi-{quytac|luuquytac|duyetquytac|tinh|chot|huychot} → Đợt 3 KPI & điểm thưởng mới song song (sp_HR_KpiMoi)
    //   xuat  → dựng tệp .xlsx bằng Aspose.Cells (thư viện sẵn có) từ bảng số FE đã lấy qua các API cũ (tong-thu-nhap / sltn-ds — giữ nguyên
    //           phạm vi quyền của từng API); BE chỉ định dạng: tiêu đề, đầu cột đậm, tự căn cột, số tiền / giờ, dòng Tổng = SUM, cố định đầu bảng.
    //           Cần quyền SYS_MENU «luong_thunhap_xuatexcelmorongcontroller»; sheet chuyển khoản (LaCK) chỉ giữ khi có quyền «Chuyển khoản MB».
    [Route("api/thunhap-morong")]
    [ApiController]
    public class ThuNhapMoRongController : BaseController<ThuNhapMoRongController>
    {
        public class CotXuat { public string Ten { get; set; } = ""; public string Kieu { get; set; } = "chu"; public double? Rong { get; set; } }
        public class DongTieuDe { public string Chu { get; set; } = ""; public bool Dam { get; set; } public bool Nghieng { get; set; } public int Co { get; set; } = 11; public bool CanGiua { get; set; } }
        public class SheetXuat
        {
            public string Ten { get; set; } = "Sheet";
            public List<DongTieuDe> TieuDe { get; set; } = new();
            public List<CotXuat> Cot { get; set; } = new();
            public List<List<JsonElement>> Dong { get; set; } = new();
            public bool Tong { get; set; }
            public bool LaCK { get; set; }
            public List<string> ChanTrang { get; set; } = new();
        }
        public class XuatRequest { public string TenTep { get; set; } = "ThuNhap_MoRong"; public List<SheetXuat> Sheets { get; set; } = new(); }

        private static readonly HashSet<string> _kpiLenh = new(StringComparer.OrdinalIgnoreCase) { "quytac", "luuquytac", "duyetquytac", "tinh", "chot", "huychot" };

        private string GoiSp(string lenh, string json) => GoiThuTuc("dbo.sp_HR_TN_MoRong", lenh, json);

        /// <summary>Gọi thủ tục (@iLenh, @iJson, @iNguoi = người đăng nhập), lấy tập JSON cuối cùng.</summary>
        private string GoiThuTuc(string thuTuc, string lenh, string json)
        {
            var enc = HttpContext.RequestServices.GetRequiredService<IEncryptDecrypt>();
            var cfg = HttpContext.RequestServices.GetRequiredService<IConfiguration>();
            using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
            cn.Open();
            using var cmd = new SqlCommand(thuTuc, cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 300 };
            cmd.Parameters.Add("@iLenh", SqlDbType.VarChar, 20).Value = lenh;
            cmd.Parameters.Add("@iJson", SqlDbType.NVarChar, -1).Value = (object?)json ?? DBNull.Value;
            cmd.Parameters.Add("@iNguoi", SqlDbType.NVarChar, 200).Value = (User?.Identity?.Name ?? "").Trim();
            var sb = new System.Text.StringBuilder();
            using (var rd = cmd.ExecuteReader())
                do   // thủ tục có thể trả tập phụ → lấy tập JSON cuối cùng (FOR JSON có thể chia nhiều dòng)
                {
                    var t = new System.Text.StringBuilder();
                    while (rd.Read()) if (rd.FieldCount > 0 && !rd.IsDBNull(0) && rd.GetFieldType(0) == typeof(string)) t.Append(rd.GetString(0));
                    if (t.Length > 0 && (t[0] == '{' || t[0] == '[')) { sb.Clear(); sb.Append(t); }
                } while (rd.NextResult());
            return sb.ToString();
        }

        [HttpPost, Route("{lenh}")]
        [AttributePermission(Action = ActionType.NONE)]
        public IActionResult Goi(string lenh, [FromBody] JsonElement thamSo)
        {
            try
            {
                if (string.IsNullOrEmpty(User?.Identity?.Name)) throw new Exception("Chưa đăng nhập.");
                lenh = (lenh ?? "").ToLowerInvariant();
                if (lenh == "quyen" || lenh == "kpi")
                {
                    var js = GoiSp(lenh, thamSo.ValueKind == JsonValueKind.Undefined ? "{}" : thamSo.GetRawText());
                    return Ok(new ApiOkResponse(string.IsNullOrWhiteSpace(js) ? null : JsonSerializer.Deserialize<JsonElement>(js)));
                }
                if (lenh == "tb-xemtruoc" || lenh == "tb-gui" || lenh == "tb-nhatky")
                {
                    // Đợt 2 — gửi thông báo Telegram (sp_HR_TN_ThongBao). Nguồn TIENCONG: số lấy lại ở máy chủ từ sp_CL_SANLUONG_THUNHAP 'ds'
                    // (chạy với người đăng nhập → quyền dự án xét ở đó), không nhận số từ trình duyệt.
                    var raw = thamSo.ValueKind == JsonValueKind.Object ? thamSo.GetRawText() : "{}";
                    var lenhSp = lenh.Substring(3);
                    if (lenhSp != "nhatky") raw = BoSungTienCong(raw);
                    var js = GoiThuTuc("dbo.sp_HR_TN_ThongBao", lenhSp, raw);
                    return Ok(new ApiOkResponse(string.IsNullOrWhiteSpace(js) ? null : JsonSerializer.Deserialize<JsonElement>(js)));
                }
                if (lenh.StartsWith("kpi-") && _kpiLenh.Contains(lenh.Substring(4)))
                {
                    // Đợt 3 — KPI & điểm thưởng mới song song (sp_HR_KpiMoi; quyền luong_thunhap_kpimoicontroller + phạm vi xét trong SP; chỉ ghi bảng HR_KPIMOI_*)
                    var js = GoiThuTuc("dbo.sp_HR_KpiMoi", lenh.Substring(4), thamSo.ValueKind == JsonValueKind.Object ? thamSo.GetRawText() : "{}");
                    return Ok(new ApiOkResponse(string.IsNullOrWhiteSpace(js) ? null : JsonSerializer.Deserialize<JsonElement>(js)));
                }
                if (lenh == "xuat")
                {
                    var q = JsonSerializer.Deserialize<JsonElement>(GoiSp("quyen", "{}"));
                    if (!q.TryGetProperty("XuatMoRong", out var x) || x.ValueKind != JsonValueKind.True)
                        throw new Exception("Bạn chưa được phân quyền «Xuất Excel (mẫu mở rộng)».");
                    var ck = q.TryGetProperty("ChuyenKhoan", out var c) && c.ValueKind == JsonValueKind.True;
                    var req = JsonSerializer.Deserialize<XuatRequest>(thamSo.GetRawText(), new JsonSerializerOptions { PropertyNameCaseInsensitive = true }) ?? new XuatRequest();
                    var tep = DungTep(req, ck);
                    var ten = TenTepAnToan(req.TenTep) + ".xlsx";
                    return Ok(new ApiOkResponse(new { TenTep = ten, Base64 = Convert.ToBase64String(tep) }));
                }
                throw new Exception("Lệnh không hợp lệ.");
            }
            catch (SqlException ex) when (ex.Number == 2812)
            {
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, "Chức năng chưa được cài trên CSDL (sp_HR_TN_MoRong)."));
            }
            catch (Exception ex)
            {
                LogError($"{User?.Identity?.Name} / thunhap-morong/{lenh}", ex);
                return Ok(new ApiResponse(false, (int)MODELS.COMMON.StatusCode.InternalError, ex.Message));
            }
        }

        /// <summary>Nguồn TIENCONG: thay mảng Dong bằng số của sp_CL_SANLUONG_THUNHAP 'ds' (DongBo 0, chỉ đọc) cho đúng các NhanSuId được chọn.</summary>
        private string BoSungTienCong(string raw)
        {
            var node = System.Text.Json.Nodes.JsonNode.Parse(raw) as System.Text.Json.Nodes.JsonObject ?? new System.Text.Json.Nodes.JsonObject();
            if (!string.Equals(node["Nguon"]?.ToString(), "TIENCONG", StringComparison.OrdinalIgnoreCase)) return raw;
            var da = node["DuAnId"]?.ToString(); var ky = node["Ky"]?.ToString();
            if (!Guid.TryParse(da, out _) || string.IsNullOrEmpty(ky)) throw new Exception("Thiếu dự án / tháng.");
            var chon = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
            if (node["NhanSuIds"] is System.Text.Json.Nodes.JsonArray a) foreach (var x in a) if (x != null) chon.Add(x.ToString());
            var ds = GoiThuTuc("dbo.sp_CL_SANLUONG_THUNHAP", "ds", JsonSerializer.Serialize(new { DuAnId = da, Thang = ky, DongBo = 0 }));
            var dong = new System.Text.Json.Nodes.JsonArray();
            if (!string.IsNullOrWhiteSpace(ds))
            {
                var d = JsonSerializer.Deserialize<JsonElement>(ds);
                if (d.ValueKind == JsonValueKind.Object && d.TryGetProperty("Nguoi", out var ng) && ng.ValueKind == JsonValueKind.Array)
                    foreach (var p in ng.EnumerateArray())
                    {
                        var id = p.TryGetProperty("NhanSuId", out var v) ? v.ToString() : "";
                        if (string.IsNullOrEmpty(id) || (chon.Count > 0 && !chon.Contains(id))) continue;
                        double So(string k) => p.TryGetProperty(k, out var e) && e.ValueKind == JsonValueKind.Number ? e.GetDouble() : 0;
                        dong.Add(new System.Text.Json.Nodes.JsonObject
                        {
                            ["NhanSuId"] = id, ["SoNgay"] = So("SoNgay"), ["Gio"] = So("Gio"), ["OT"] = So("OT"), ["ThanhTien"] = So("ThanhTien"),
                            ["ConLai"] = p.TryGetProperty("ConLai", out var cl) && cl.ValueKind == JsonValueKind.Number ? cl.GetDouble() : null,
                            ["DaKhoa"] = p.TryGetProperty("DaKhoa", out var dk) && (dk.ValueKind == JsonValueKind.True || (dk.ValueKind == JsonValueKind.Number && dk.GetDouble() != 0))
                        });
                    }
            }
            node["Dong"] = dong;
            return node.ToJsonString();
        }

        private static string TenTepAnToan(string? s)
        {
            var t = new string((s ?? "").Where(ch => char.IsLetterOrDigit(ch) || ch == '_' || ch == '-' || ch == '.').ToArray()).Trim('.');
            return string.IsNullOrEmpty(t) ? "ThuNhap_MoRong" : (t.Length > 120 ? t[..120] : t);
        }

        private static string TenSheet(string? s, HashSet<string> daCo)
        {
            var t = new string((s ?? "Sheet").Where(ch => "[]:*?/\\".IndexOf(ch) < 0).ToArray()).Trim().Trim('\'');
            if (string.IsNullOrEmpty(t)) t = "Sheet";
            if (t.Length > 31) t = t[..31];
            var goc = t; var i = 2;
            while (daCo.Contains(t.ToLowerInvariant())) { var hau = " (" + i++ + ")"; t = (goc.Length + hau.Length > 31 ? goc[..(31 - hau.Length)] : goc) + hau; }
            daCo.Add(t.ToLowerInvariant());
            return t;
        }

        private static readonly Dictionary<string, string> DINH_DANG = new(StringComparer.OrdinalIgnoreCase)
        {
            ["tien"] = "#,##0", ["dongia"] = "#,##0", ["gio"] = "#,##0.00", ["so"] = "#,##0.##", ["pt"] = "0.0%", ["diem"] = "#,##0.0"
        };
        private static bool LaSo(string k) => DINH_DANG.ContainsKey(k ?? "");

        /// <summary>Dựng tệp xlsx. Giới hạn: ≤ 60 sheet, ≤ 60 cột / sheet, ≤ 60.000 dòng tổng.</summary>
        private static byte[] DungTep(XuatRequest req, bool coCk)
        {
            var sheets = (req.Sheets ?? new()).Where(s => s != null && (!s.LaCK || coCk)).Take(60).ToList();
            if (sheets.Count == 0) throw new Exception("Không có dữ liệu để xuất.");
            if (sheets.Sum(s => s.Dong?.Count ?? 0) > 60000) throw new Exception("Quá nhiều dòng (tối đa 60.000) — thu hẹp kỳ hoặc phạm vi.");
            var wb = new Workbook();
            wb.Worksheets.Clear();
            var daCo = new HashSet<string>();
            var mauDau = System.Drawing.Color.FromArgb(0xE8, 0xEE, 0xF9);
            var mauTong = System.Drawing.Color.FromArgb(0xF2, 0xF5, 0xF9);
            foreach (var s in sheets)
            {
                var ws = wb.Worksheets[wb.Worksheets.Add()];
                ws.Name = TenSheet(s.Ten, daCo);
                var cot = (s.Cot ?? new()).Take(60).ToList();
                var nc = Math.Max(1, cot.Count);
                int r = 0;
                foreach (var td in s.TieuDe ?? new())
                {
                    var cell = ws.Cells[r, 0];
                    cell.PutValue(td.Chu ?? "");
                    var st = cell.GetStyle();
                    st.Font.IsBold = td.Dam; st.Font.IsItalic = td.Nghieng; st.Font.Size = td.Co is >= 8 and <= 24 ? td.Co : 11;
                    if (td.CanGiua) { st.HorizontalAlignment = TextAlignmentType.Center; if (nc > 1) ws.Cells.Merge(r, 0, 1, nc); }
                    cell.SetStyle(st);
                    r++;
                }
                if ((s.TieuDe?.Count ?? 0) > 0) r++;
                int dongDau = r;
                for (int j = 0; j < cot.Count; j++)
                {
                    var cell = ws.Cells[r, j];
                    cell.PutValue(cot[j].Ten ?? "");
                    var st = cell.GetStyle();
                    st.Font.IsBold = true; st.IsTextWrapped = true;
                    st.HorizontalAlignment = TextAlignmentType.Center; st.VerticalAlignment = TextAlignmentType.Center;
                    st.Pattern = BackgroundType.Solid; st.ForegroundColor = mauDau;
                    VienMong(st);
                    cell.SetStyle(st);
                }
                ws.Cells.SetRowHeight(r, 32);
                r++;
                int dongDl = r;
                var kieuStyle = new Dictionary<string, Style>();
                Style LayStyle(string k)
                {
                    if (kieuStyle.TryGetValue(k, out var x)) return x;
                    var st = wb.CreateStyle();
                    if (DINH_DANG.TryGetValue(k, out var dd)) { st.Custom = dd; st.HorizontalAlignment = TextAlignmentType.Right; }
                    else if (k == "stt") st.HorizontalAlignment = TextAlignmentType.Center;
                    VienMong(st);
                    kieuStyle[k] = st; return st;
                }
                foreach (var dong in s.Dong ?? new())
                {
                    for (int j = 0; j < cot.Count && j < dong.Count; j++)
                    {
                        var v = dong[j]; var k = cot[j].Kieu ?? "chu"; var cell = ws.Cells[r, j];
                        if (v.ValueKind == JsonValueKind.Number && v.TryGetDouble(out var d)) cell.PutValue(d);
                        else if (v.ValueKind == JsonValueKind.String)
                        {
                            var chu = v.GetString() ?? "";
                            if (LaSo(k) && double.TryParse(chu, System.Globalization.NumberStyles.Float, System.Globalization.CultureInfo.InvariantCulture, out var d2)) cell.PutValue(d2);
                            else cell.PutValue(chu.StartsWith("=") ? "'" + chu : chu);   // không cho chèn công thức từ dữ liệu
                        }
                        else if (v.ValueKind == JsonValueKind.True || v.ValueKind == JsonValueKind.False) cell.PutValue(v.ValueKind == JsonValueKind.True ? "Có" : "");
                        cell.SetStyle(LayStyle(k));
                    }
                    for (int j = dong.Count; j < cot.Count; j++) ws.Cells[r, j].SetStyle(LayStyle(cot[j].Kieu ?? "chu"));
                    r++;
                }
                if (s.Tong && r > dongDl && cot.Count > 0)
                {
                    int jNhan = cot.FindIndex(c => !LaSo(c.Kieu) && c.Kieu != "stt"); if (jNhan < 0) jNhan = 0;
                    for (int j = 0; j < cot.Count; j++)
                    {
                        var cell = ws.Cells[r, j];
                        var k = cot[j].Kieu ?? "chu";
                        if (j == jNhan) cell.PutValue("Tổng cộng");
                        else if (LaSo(k) && k != "pt" && k != "diem" && k != "dongia")
                            cell.Formula = "=SUBTOTAL(9," + CellsHelper.CellIndexToName(dongDl, j) + ":" + CellsHelper.CellIndexToName(r - 1, j) + ")";
                        var st = wb.CreateStyle(); st.Copy(LayStyle(k));
                        st.Font.IsBold = true; st.Pattern = BackgroundType.Solid; st.ForegroundColor = mauTong;
                        cell.SetStyle(st);
                    }
                    r++;
                }
                foreach (var ct in s.ChanTrang ?? new())
                {
                    r++;
                    var cell = ws.Cells[r, 0]; cell.PutValue(ct ?? "");
                    var st = cell.GetStyle(); st.Font.IsItalic = true; cell.SetStyle(st);
                }
                ws.AutoFitColumns(dongDau, 0, Math.Max(dongDau, r - 1), Math.Max(0, cot.Count - 1));
                for (int j = 0; j < cot.Count; j++)
                {
                    var w = cot[j].Rong.HasValue ? cot[j].Rong.Value : ws.Cells.GetColumnWidth(j);
                    ws.Cells.SetColumnWidth(j, Math.Min(60, Math.Max(cot[j].Kieu == "stt" ? 5 : 9, w + 1)));
                }
                if (cot.Count > 0) ws.FreezePanes(dongDl, Math.Min(2, cot.Count), dongDl, Math.Min(2, cot.Count));
                if (r > dongDl) ws.AutoFilter.Range = CellsHelper.CellIndexToName(dongDau, 0) + ":" + CellsHelper.CellIndexToName(dongDl + (s.Dong?.Count ?? 0) - 1, Math.Max(0, cot.Count - 1));
                ws.PageSetup.Orientation = PageOrientationType.Landscape;
                ws.PageSetup.FitToPagesWide = 1; ws.PageSetup.FitToPagesTall = 0;
            }
            wb.Worksheets.ActiveSheetIndex = 0;
            using var ms = new System.IO.MemoryStream();
            wb.Save(ms, SaveFormat.Xlsx);
            return ms.ToArray();
        }

        private static void VienMong(Style st)
        {
            var mau = System.Drawing.Color.FromArgb(0xC8, 0xD0, 0xDC);
            st.SetBorder(BorderType.TopBorder, CellBorderType.Thin, mau);
            st.SetBorder(BorderType.BottomBorder, CellBorderType.Thin, mau);
            st.SetBorder(BorderType.LeftBorder, CellBorderType.Thin, mau);
            st.SetBorder(BorderType.RightBorder, CellBorderType.Thin, mau);
        }
    }
}
