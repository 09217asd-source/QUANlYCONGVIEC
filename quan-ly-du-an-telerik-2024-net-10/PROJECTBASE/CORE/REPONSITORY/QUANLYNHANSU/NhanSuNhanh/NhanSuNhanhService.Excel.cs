using Microsoft.Data.SqlClient;
using MODELS;
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Text;

namespace REPONSITORY.QUANLYNHANSU.NHANSUNHANH
{
    // 03/12/2026 — Nhân sự › Quản lý nhanh: XUẤT EXCEL → điền / sửa → NHẬP LẠI.
    // Máy chủ tự so với dữ liệu hiện tại (không tin dữ liệu gửi lên), xem trước từng ô đổi; ô trống = KHÔNG ĐỔI.
    // Ghi qua sp_HR_NSN_Luu có sẵn (cùng kiểm tra + nhật ký như sửa tay), gom theo (trường, giá trị); các lô ghi vào HR_NHANSU_NHAPEXCEL
    // → hoàn tác cả lần nhập. SQL: DOCUMENTS/NhanSu/QuanLyNhanh/nhansu_xuatnhap_excel_03-12.sql.
    public partial class NhanSuNhanhService
    {
        private const string COT_ID = "Mã hệ thống";

        public BaseResponse<object> XuatCot(NhanSuNhanhRequest r)
        {
            try { return Ok(T(Goi("dbo.sp_HR_NSN_XuatCot", ("@iIds", r.Ids), ("@iCots", r.Cot)), 0)); }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> NhapExcelDs()
        {
            try { return Ok(T(Goi("dbo.sp_HR_NSN_NhapExcel_Ds", ("@iSo", 30)), 0)); }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> NhapExcelHoanTac(NhanSuNhanhRequest r)
        {
            try { return Ok(T(Goi("dbo.sp_HR_NSN_NhapExcel_HoanTac", ("@iUserName", Nguoi), ("@iNhapId", r.LoId)), 0).FirstOrDefault()); }
            catch (Exception ex) { return Loi(ex); }
        }

        private static string Chuan(string? s)
        {
            var n = (s ?? "").Trim().ToLowerInvariant().Replace('đ', 'd').Normalize(NormalizationForm.FormD);
            var sb = new StringBuilder();
            foreach (var c in n) if (CharUnicodeInfo.GetUnicodeCategory(c) != UnicodeCategory.NonSpacingMark && char.IsLetterOrDigit(c)) sb.Append(c);
            return sb.ToString();
        }
        private static string? SoChuan(string s)
        {
            s = new string((s ?? "").Where(c => char.IsDigit(c) || c == ',' || c == '.' || c == '-').ToArray());
            if (s == "") return null;
            if (s.Contains(',') && s.Contains('.')) s = s.LastIndexOf(',') > s.LastIndexOf('.') ? s.Replace(".", "").Replace(',', '.') : s.Replace(",", "");
            else if (s.Contains(',')) s = s.Count(c => c == ',') > 1 || s.Length - s.LastIndexOf(',') == 4 ? s.Replace(",", "") : s.Replace(',', '.');
            else if (s.Count(c => c == '.') > 1 || (s.Contains('.') && s.Length - s.LastIndexOf('.') == 4)) s = s.Replace(".", "");
            return decimal.TryParse(s, NumberStyles.Number, CultureInfo.InvariantCulture, out var d) ? d.ToString("0.####", CultureInfo.InvariantCulture) : null;
        }
        private static string? NgayChuan(string s)
        {
            s = (s ?? "").Trim(); if (s == "") return null;
            string[] f = { "dd/MM/yyyy", "d/M/yyyy", "dd-MM-yyyy", "d-M-yyyy", "yyyy-MM-dd", "dd.MM.yyyy", "dd/MM/yyyy HH:mm:ss" };
            return DateTime.TryParseExact(s, f, CultureInfo.InvariantCulture, DateTimeStyles.None, out var d) ? d.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture) : null;
        }

        /// r.GiaTri = nội dung tệp base64, r.GhiChu = tên tệp, r.ChiXem = xem trước (mặc định). Ghi thật: r.ChiXem = false.
        public BaseResponse<object> NhapExcel(NhanSuNhanhRequest r)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(r.GiaTri)) throw new Exception("Chưa chọn tệp.");
                var b64 = r.GiaTri; var phay = b64.IndexOf(','); if (b64.StartsWith("data:") && phay > 0) b64 = b64[(phay + 1)..];
                var data = Convert.FromBase64String(b64);
                if (data.Length > 15 * 1024 * 1024) throw new Exception("Tệp quá lớn (tối đa 15 MB).");
                var tenFile = (r.GhiChu ?? "nhap.xlsx").Trim();

                // danh mục trường + giá trị chọn
                var dmA = Goi("dbo.sp_HR_NSN_DanhMuc");
                var truong = T(dmA, 0); var giaTri = T(dmA, 1);
                string S(Dictionary<string, object?> d, string k) => d.TryGetValue(k, out var v) && v != null ? Convert.ToString(v, CultureInfo.InvariantCulture) ?? "" : "";
                bool B(Dictionary<string, object?> d, string k) => d.TryGetValue(k, out var v) && v != null && (v is bool bb ? bb : Convert.ToInt32(v) != 0);
                var theoTen = new Dictionary<string, Dictionary<string, object?>>();
                foreach (var f in truong) { theoTen[Chuan(S(f, "Nhan"))] = f; theoTen[Chuan(S(f, "Cot"))] = f; }
                var nguonTheoGT = giaTri.GroupBy(x => S(x, "Nguon")).ToDictionary(g => g.Key, g => g.ToList());

                // đọc bảng tính
                using var ms = new MemoryStream(data);
                var wb = tenFile.EndsWith(".csv", StringComparison.OrdinalIgnoreCase) ? new Aspose.Cells.Workbook(ms, new Aspose.Cells.LoadOptions(Aspose.Cells.LoadFormat.Csv)) : new Aspose.Cells.Workbook(ms);
                var cells = wb.Worksheets[0].Cells; int maxR = cells.MaxDataRow, maxC = cells.MaxDataColumn;
                int hdr = -1, cId = -1;
                for (int i = 0; i <= Math.Min(9, maxR) && hdr < 0; i++)
                    for (int c = 0; c <= maxC; c++) if (Chuan(cells[i, c].StringValue).StartsWith(Chuan(COT_ID))) { hdr = i; cId = c; break; }
                if (hdr < 0) throw new Exception("Không thấy cột «" + COT_ID + "» — hãy dùng tệp xuất từ «Xuất Excel» của Quản lý nhanh.");
                var cot = new Dictionary<int, Dictionary<string, object?>>(); var boQuaCot = new List<string>();
                for (int c = 0; c <= maxC; c++)
                {
                    if (c == cId) continue; var ten = cells[hdr, c].StringValue; if (string.IsNullOrWhiteSpace(ten) || Chuan(ten).Contains("thamkhao")) continue;   // cột «(tham khảo)» chỉ để nhìn
                    if (theoTen.TryGetValue(Chuan(ten), out var f) && B(f, "ChoSua") && !cot.Values.Contains(f)) cot[c] = f; else boQuaCot.Add(ten.Trim());
                }
                if (cot.Count == 0) throw new Exception("Không có cột nào khớp trường được phép sửa.");
                if (maxR - hdr > 10000) throw new Exception("Tối đa 10.000 dòng mỗi lần nhập.");

                var loi = new List<object>(); var dong = new List<(int Dong, Guid Id, Dictionary<string, string> Moi)>();
                for (int i = hdr + 1; i <= maxR; i++)
                {
                    var sid = cells[i, cId].StringValue?.Trim(); if (string.IsNullOrEmpty(sid)) continue;
                    if (!Guid.TryParse(sid, out var id)) { loi.Add(new { Dong = i + 1, Truong = COT_ID, Loi = "Mã hệ thống không hợp lệ" }); continue; }
                    var moi = new Dictionary<string, string>();
                    foreach (var (c, f) in cot)
                    {
                        var o = cells[i, c]; var cotTen = S(f, "Cot"); var kieu = S(f, "Kieu"); string? v;
                        if (o.Type == Aspose.Cells.CellValueType.IsNull || string.IsNullOrWhiteSpace(o.StringValue)) continue;   // ô trống = không đổi
                        if (kieu == "date") v = o.Type == Aspose.Cells.CellValueType.IsDateTime ? o.DateTimeValue.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture)
                                              : o.Type == Aspose.Cells.CellValueType.IsNumeric ? DateTime.FromOADate(o.DoubleValue).ToString("yyyy-MM-dd", CultureInfo.InvariantCulture) : NgayChuan(o.StringValue);
                        else if (kieu == "so") v = o.Type == Aspose.Cells.CellValueType.IsNumeric ? o.DoubleValue.ToString("0.####", CultureInfo.InvariantCulture) : SoChuan(o.StringValue);
                        else if (kieu == "bit") { var x = Chuan(o.StringValue); v = x is "co" or "1" or "x" or "true" or "yes" ? "1" : x is "khong" or "0" or "false" or "no" ? "0" : null; }
                        else if (kieu == "chon")
                        {
                            var txt = o.StringValue.Trim(); var ds = nguonTheoGT.TryGetValue(S(f, "Nguon"), out var l) ? l : new();
                            var hit = ds.FirstOrDefault(x => string.Equals(S(x, "Value"), txt, StringComparison.OrdinalIgnoreCase)) ?? ds.FirstOrDefault(x => Chuan(S(x, "Text")) == Chuan(txt));
                            v = hit == null ? null : S(hit, "Value");
                        }
                        else v = (o.Type == Aspose.Cells.CellValueType.IsNumeric ? o.DoubleValue.ToString("0.####", CultureInfo.InvariantCulture) : o.StringValue).Trim();
                        if (v == null) { loi.Add(new { Dong = i + 1, Truong = S(f, "Nhan"), Loi = "Giá trị «" + o.StringValue.Trim() + "» không hợp lệ" + (kieu == "chon" ? " (không có trong danh mục)" : kieu == "date" ? " (dd/MM/yyyy)" : "") }); continue; }
                        moi[cotTen] = v;
                    }
                    if (moi.Count > 0) dong.Add((i + 1, id, moi));
                }

                // giá trị hiện tại (máy chủ tự đọc)
                var hienTai = new Dictionary<Guid, Dictionary<string, object?>>();
                var cotDs = string.Join(",", cot.Values.Select(f => S(f, "Cot")));
                foreach (var lo in dong.Select(x => x.Id).Distinct().Chunk(1000))
                    foreach (var h in T(Goi("dbo.sp_HR_NSN_XuatCot", ("@iIds", string.Join(",", lo)), ("@iCots", cotDs)), 0))
                        if (Guid.TryParse(S(h, "Id"), out var g)) hienTai[g] = h;
                string HienThi(Dictionary<string, object?> f, string? v)
                {
                    if (string.IsNullOrEmpty(v)) return "";
                    var k = S(f, "Kieu");
                    if (k == "chon") { var ds = nguonTheoGT.TryGetValue(S(f, "Nguon"), out var l) ? l : new(); var hit = ds.FirstOrDefault(x => string.Equals(S(x, "Value"), v, StringComparison.OrdinalIgnoreCase)); return hit == null ? v : S(hit, "Text"); }
                    if (k == "bit") return v == "1" || v.Equals("true", StringComparison.OrdinalIgnoreCase) ? "Có" : "Không";
                    if (k == "date" && DateTime.TryParse(v, CultureInfo.InvariantCulture, DateTimeStyles.None, out var d)) return d.ToString("dd/MM/yyyy");
                    return v;
                }
                var doi = new List<(Guid Id, string HoTen, string Cot, string Nhan, string Cu, string Moi, string GiaTri)>();
                var khongThay = 0;
                foreach (var (dn, id, moi) in dong)
                {
                    if (!hienTai.TryGetValue(id, out var h)) { khongThay++; loi.Add(new { Dong = dn, Truong = COT_ID, Loi = "Không tìm thấy hồ sơ (đã xoá?)" }); continue; }
                    foreach (var (cotTen, v) in moi)
                    {
                        var f = cot.Values.First(x => S(x, "Cot") == cotTen); var cu = S(h, cotTen); var k = S(f, "Kieu");
                        bool giong = k == "so" ? SoChuan(cu) == SoChuan(v) : k == "bit" ? (cu == "1" || cu.Equals("true", StringComparison.OrdinalIgnoreCase) ? "1" : cu == "" ? "" : "0") == v
                                   : string.Equals(cu.Trim(), v.Trim(), k == "chon" ? StringComparison.OrdinalIgnoreCase : StringComparison.Ordinal);
                        if (!giong) doi.Add((id, S(h, "HoTen"), cotTen, S(f, "Nhan"), HienThi(f, cu), HienThi(f, v), v));
                    }
                }
                var tongHop = new
                {
                    TenFile = tenFile, SoDong = dong.Count, SoNguoiDoi = doi.Select(x => x.Id).Distinct().Count(), SoODoi = doi.Count, SoLoi = loi.Count,
                    CotNhan = cot.Values.Select(f => S(f, "Nhan")).ToList(), CotBoQua = boQuaCot,
                    TheoTruong = doi.GroupBy(x => x.Nhan).Select(g => new { Truong = g.Key, SoO = g.Count() }).OrderByDescending(x => x.SoO).ToList()
                };
                if (r.ChiXem != false)
                    return Ok(new { TongHop = tongHop, Doi = doi.Take(1000).Select(x => new { Id = x.Id.ToString(), x.HoTen, x.Nhan, x.Cu, x.Moi }), Loi = loi.Take(500) });

                // GHI: gom theo (trường, giá trị) → sp_HR_NSN_Luu (tối đa 2.000 người / lần)
                var nhapId = Guid.NewGuid(); var soO = 0; var loiGhi = new List<object>();
                foreach (var g in doi.GroupBy(x => (x.Cot, x.GiaTri)))
                    foreach (var lo in g.Select(x => x.Id).Distinct().Chunk(2000))
                    {
                        try
                        {
                            var kq = T(Goi("dbo.sp_HR_NSN_Luu", ("@iUserName", Nguoi), ("@iIds", string.Join(",", lo)), ("@iCot", g.Key.Cot), ("@iGiaTri", g.Key.GiaTri), ("@iGhiChu", "Nhập Excel: " + tenFile)), 0).FirstOrDefault();
                            var loId = kq != null && kq.TryGetValue("LoId", out var li) ? Convert.ToString(li) : null; var n = kq != null && kq.TryGetValue("SoDoi", out var sd) && sd != null ? Convert.ToInt32(sd) : 0;
                            if (Guid.TryParse(loId, out var lg) && n > 0) { Goi("dbo.sp_HR_NSN_NhapExcel_GhiLo", ("@iUserName", Nguoi), ("@iNhapId", nhapId), ("@iLoId", lg), ("@iTenFile", tenFile), ("@iSoO", n)); soO += n; }
                        }
                        catch (SqlException ex) { loiGhi.Add(new { Truong = g.First().Nhan, GiaTri = g.First().Moi, SoNguoi = lo.Length, Loi = ex.Errors.Cast<SqlError>().FirstOrDefault()?.Message ?? ex.Message }); }
                    }
                return Ok(new { TongHop = new { NhapId = nhapId.ToString(), SoODaGhi = soO, SoNhomLoi = loiGhi.Count }, Loi = loiGhi });
            }
            catch (Exception ex) { return Loi(ex); }
        }
    }
}
