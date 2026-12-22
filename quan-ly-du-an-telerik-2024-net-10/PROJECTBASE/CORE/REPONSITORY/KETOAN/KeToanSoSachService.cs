using AutoDependencyRegistration.Attributes;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.AspNetCore.Http;
using MODELS;
using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Text.Json;

namespace REPONSITORY.KETOAN
{
    // ===== PHÂN HỆ KẾ TOÁN — SỔ SÁCH (30/11/2026) =====
    // Trước đây FE gọi api/ketoan/taikhoan-list | buttoan-* | socai | giathanh | bctc | khauhao-ghiso | ketchuyen
    // nhưng BE C# CHƯA có (chỉ mock demo trả lời) → trên hệ thống thật các màn Kế toán rỗng/lỗi.
    // Dùng bảng sẵn có: KT_TAIKHOAN, KT_BUTTOAN, KT_BUTTOAN_CHITIET (sinh tự động bởi sp_KT_TuDongHachToan), KT_TSCD.
    // Quy ước số dư: Nợ − Có. Bút toán kết chuyển gắn ChungTuGocType = 'KETCHUYEN'; khấu hao = 'KHAUHAO' (DoiTuongType 'TSCD').
    public class KtKyRequest
    {
        public string? CheDo { get; set; }
        public DateTime? TuNgay { get; set; }
        public DateTime? DenNgay { get; set; }
        public string? TaiKhoan { get; set; }
        public string? Loai { get; set; }
        public string? Ids { get; set; }   // ghi sổ hóa đơn CHỌN: danh sách Id (phân cách phẩy). Rỗng = cả kỳ.
    }
    public class KtKhauHaoRequest { public int Thang { get; set; } public int Nam { get; set; } public string? CheDo { get; set; } }
    public class KtKetChuyenRequest { public DateTime DenNgay { get; set; } public string? CheDo { get; set; } }

    public interface IKeToanSoSachService
    {
        BaseResponse<object> TaiKhoan();
        BaseResponse<List<object>> ButToanList(KtKyRequest r);
        BaseResponse<object> ButToanSave(JsonElement payload);
        BaseResponse<object> ButToanDelete(Guid id);
        BaseResponse<List<object>> SoCai(KtKyRequest r);
        BaseResponse<List<object>> GiaThanh(KtKyRequest r);
        BaseResponse<object> BaoCao(KtKyRequest r);
        BaseResponse<object> KhauHaoGhiSo(KtKhauHaoRequest r);
        BaseResponse<object> KetChuyen(KtKetChuyenRequest r);
        BaseResponse<object> PhanBoDoanhThu(KtKhauHaoRequest r);
        BaseResponse<object> GhiSoHoaDon(KtKyRequest r);
        BaseResponse<object> QuanTri(KtKyRequest r);
    }

    [RegisterClassAsTransient]
    public class KeToanSoSachService : IKeToanSoSachService
    {
        private readonly IUnitOfWork _uow;
        private readonly IHttpContextAccessor _ctx;
        public KeToanSoSachService(IUnitOfWork uow, IHttpContextAccessor ctx) { _uow = uow; _ctx = ctx; }
        private string Nguoi => _ctx.HttpContext?.User?.Identity?.Name ?? "";
        private static string CD(string? cd) => string.Equals(cd?.Trim(), "TT133", StringComparison.OrdinalIgnoreCase) ? "TT133" : "TT200";
        private static DateOnly? D(DateTime? d) => d.HasValue ? DateOnly.FromDateTime(d.Value) : null;
        private static string Dmy(DateOnly? d) => d.HasValue ? d.Value.ToString("dd/MM/yyyy", CultureInfo.InvariantCulture) : "";

        // ---------- Dòng định khoản đã ghi (lọc chế độ, kỳ) ----------
        private class Dong
        {
            public Guid ButToanId; public DateOnly? Ngay; public string? SoCT; public string? DienGiai; public string? DienGiaiDong;
            public Guid? DuAnId; public string No = ""; public string Co = ""; public decimal Tien; public string? GocType;
        }
        private List<Dong> DocDong(string cd, DateOnly? tu, DateOnly? den)
        {
            var bt = _uow.GetRepository<KT_BUTTOAN>().GetAll(x => !x.IsDeleted && (x.CheDo == cd || (cd == "TT200" && x.CheDo == null))
                        && (tu == null || x.NgayHachToan >= tu) && (den == null || x.NgayHachToan <= den)).ToList();
            if (bt.Count == 0) return new List<Dong>();
            var ids = bt.Select(x => x.Id).ToList();
            var ct = _uow.GetRepository<KT_BUTTOAN_CHITIET>().GetAll(x => ids.Contains(x.ButToanId)).ToList();
            var map = bt.ToDictionary(x => x.Id);
            return ct.Select(c =>
            {
                var b = map[c.ButToanId];
                return new Dong
                {
                    ButToanId = b.Id, Ngay = b.NgayHachToan ?? b.NgayChungTu, SoCT = b.SoChungTu, DienGiai = b.DienGiai, DienGiaiDong = c.DienGiai,
                    DuAnId = c.DuAnId ?? b.DuAnId, No = (c.TaiKhoanNo ?? "").Trim(), Co = (c.TaiKhoanCo ?? "").Trim(), Tien = c.SoTien, GocType = b.ChungTuGocType
                };
            }).OrderBy(x => x.Ngay).ThenBy(x => x.SoCT).ToList();
        }
        private Dictionary<Guid, string> TenDuAn(IEnumerable<Guid?> ids)
        {
            var l = ids.Where(x => x.HasValue).Select(x => x!.Value).Distinct().ToList();
            if (l.Count == 0) return new Dictionary<Guid, string>();
            return _uow.GetRepository<DUAN_QUANLYDUAN>().GetAll(x => l.Contains(x.Id)).ToList()
                .ToDictionary(x => x.Id, x => string.IsNullOrWhiteSpace(x.MaDuAn) ? x.TenDuAn : x.MaDuAn + " - " + x.TenDuAn);
        }
        private Guid? TimDuAn(string? text)
        {
            if (string.IsNullOrWhiteSpace(text)) return null;
            var t = text.Trim();
            if (Guid.TryParse(t, out var g)) return g;
            var ma = t.Contains(" - ") ? t.Substring(0, t.IndexOf(" - ", StringComparison.Ordinal)).Trim() : t;
            var da = _uow.GetRepository<DUAN_QUANLYDUAN>().Find(x => !x.IsDeleted && (x.MaDuAn == ma || x.MaDuAn == t || x.TenDuAn == t));
            return da?.Id;
        }
        private static bool La(string tk, params string[] dau) => dau.Any(d => tk.StartsWith(d, StringComparison.Ordinal));

        // ===== Hệ thống tài khoản: { TT200: [...], TT133: [...] } =====
        public BaseResponse<object> TaiKhoan()
        {
            var res = new BaseResponse<object>();
            try
            {
                var ds = _uow.GetRepository<KT_TAIKHOAN>().GetAll(x => !x.IsDeleted).ToList().OrderBy(x => x.CheDo).ThenBy(x => x.SoHieu, StringComparer.Ordinal);
                var o = new Dictionary<string, List<object>> { ["TT200"] = new(), ["TT133"] = new() };
                foreach (var x in ds)
                {
                    if (!o.ContainsKey(x.CheDo)) o[x.CheDo] = new();
                    o[x.CheDo].Add(new { sh = x.SoHieu, ten = x.Ten, cap = x.CapTK, cha = x.SoHieuCha, loai = x.LoaiTK, tc = x.TinhChat, th = x.IsTongHop });
                }
                res.Data = o;
            }
            catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }

        // ===== Nhật ký chung: 1 dòng / định khoản =====
        public BaseResponse<List<object>> ButToanList(KtKyRequest r)
        {
            var res = new BaseResponse<List<object>>();
            try
            {
                var l = DocDong(CD(r.CheDo), D(r.TuNgay), D(r.DenNgay));
                var ten = TenDuAn(l.Select(x => x.DuAnId));
                res.Data = l.OrderByDescending(x => x.Ngay).ThenBy(x => x.SoCT).Select(x => (object)new
                {
                    ButToanId = x.ButToanId, Ngay = Dmy(x.Ngay), SoChungTu = x.SoCT, DienGiai = x.DienGiai, DienGiaiDong = x.DienGiaiDong,
                    TenDuAn = x.DuAnId.HasValue && ten.TryGetValue(x.DuAnId.Value, out var t) ? t : null,
                    TaiKhoanNo = x.No, TaiKhoanCo = x.Co, SoTien = x.Tien, ChungTuGocType = x.GocType
                }).ToList();
            }
            catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }

        private static string? S(JsonElement e, string k) => e.ValueKind == JsonValueKind.Object && e.TryGetProperty(k, out var v) && v.ValueKind != JsonValueKind.Null
            ? (v.ValueKind == JsonValueKind.String ? v.GetString() : v.ToString()) : null;
        private static decimal N(JsonElement e, string k)
        {
            var s = S(e, k);
            return decimal.TryParse((s ?? "").Replace(",", ""), NumberStyles.Any, CultureInfo.InvariantCulture, out var d) ? d : 0;
        }

        // ===== Lưu bút toán (thêm / sửa thay toàn bộ dòng) =====
        public BaseResponse<object> ButToanSave(JsonElement p)
        {
            var res = new BaseResponse<object>();
            try
            {
                var cd = CD(S(p, "CheDo"));
                var ngay = DateOnly.TryParse(S(p, "NgayChungTu"), CultureInfo.InvariantCulture, DateTimeStyles.None, out var nd) ? nd : DateOnly.FromDateTime(DateTime.Today);
                var lines = new List<(string no, string co, decimal tien, string? dg)>();
                if (p.TryGetProperty("ChiTiet", out var ctArr) && ctArr.ValueKind == JsonValueKind.Array)
                    foreach (var c in ctArr.EnumerateArray())
                    {
                        var no = (S(c, "TaiKhoanNo") ?? "").Trim(); var co = (S(c, "TaiKhoanCo") ?? "").Trim(); var tien = N(c, "SoTien");
                        if (tien <= 0 && no == "" && co == "") continue;
                        if (no == "" || co == "") throw new Exception("Dòng định khoản thiếu tài khoản Nợ hoặc Có.");
                        if (tien <= 0) throw new Exception("Số tiền định khoản phải lớn hơn 0.");
                        if (no == co) throw new Exception("TK Nợ và TK Có không được trùng (" + no + ").");
                        lines.Add((no, co, Math.Round(tien, 0), S(c, "DienGiai")));
                    }
                if (lines.Count == 0) throw new Exception("Bút toán chưa có dòng định khoản.");
                // Tài khoản phải có trong hệ thống tài khoản của chế độ và là TK chi tiết
                var tks = _uow.GetRepository<KT_TAIKHOAN>().GetAll(x => !x.IsDeleted && x.CheDo == cd).ToList().ToDictionary(x => x.SoHieu, x => x.IsTongHop);
                foreach (var tk in lines.SelectMany(x => new[] { x.no, x.co }).Distinct())
                {
                    if (!tks.TryGetValue(tk, out var tongHop)) throw new Exception("Tài khoản " + tk + " không có trong hệ thống tài khoản " + cd + ".");
                    if (tongHop && tks.Keys.Any(k => k != tk && k.StartsWith(tk, StringComparison.Ordinal))) throw new Exception("Tài khoản " + tk + " là TK tổng hợp — hãy chọn TK chi tiết.");
                }
                var repo = _uow.GetRepository<KT_BUTTOAN>(); var rct = _uow.GetRepository<KT_BUTTOAN_CHITIET>();
                Guid.TryParse(S(p, "Id"), out var id);
                var bt = id == Guid.Empty ? null : repo.Find(x => x.Id == id && !x.IsDeleted);
                if (id != Guid.Empty && bt == null) throw new Exception("Không tìm thấy bút toán.");
                if (bt != null && (bt.ChungTuGocType == "KETCHUYEN")) throw new Exception("Bút toán kết chuyển không sửa tay — hãy xóa rồi kết chuyển lại.");
                var duAn = TimDuAn(S(p, "DuAn"));
                var soCT = (S(p, "SoChungTu") ?? "").Trim();
                if (soCT == "") soCT = "BT-" + ngay.ToString("yyyyMMdd", CultureInfo.InvariantCulture) + "-" + Guid.NewGuid().ToString("N").Substring(0, 4).ToUpperInvariant();
                bool moi = bt == null;
                if (moi)
                {
                    bt = new KT_BUTTOAN { Id = Guid.NewGuid(), NguoiTao = Nguoi, NgayTao = DateTime.Now, IsDeleted = false };
                    var loai = (S(p, "ChungTuGocType") ?? "").Trim();
                    bt.ChungTuGocType = loai == "" ? "THUCONG" : loai;
                }
                else
                {
                    var cu = rct.GetAll(x => x.ButToanId == bt.Id).ToList();
                    if (cu.Count > 0) rct.DeleteRange(cu);
                }
                bt.SoChungTu = soCT; bt.NgayChungTu = ngay; bt.NgayHachToan = ngay; bt.DienGiai = S(p, "DienGiai"); bt.CheDo = cd;
                bt.DuAnId = duAn; bt.TongTien = lines.Sum(x => x.tien);
                if (moi) repo.Add(bt); else repo.Update(bt);
                int i = 0;
                foreach (var l in lines)
                    rct.Add(new KT_BUTTOAN_CHITIET { Id = Guid.NewGuid(), ButToanId = bt.Id, Dong = ++i, TaiKhoanNo = l.no, TaiKhoanCo = l.co, SoTien = l.tien, DuAnId = duAn, DienGiai = l.dg });
                _uow.Commit();
                res.Data = new { bt.Id, bt.SoChungTu, bt.TongTien };
            }
            catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }

        public BaseResponse<object> ButToanDelete(Guid id)
        {
            var res = new BaseResponse<object>();
            try
            {
                var bt = _uow.GetRepository<KT_BUTTOAN>().Find(x => x.Id == id && !x.IsDeleted) ?? throw new Exception("Không tìm thấy bút toán.");
                // Xóa bút toán khấu hao → trả lại giá trị đã khấu hao của tài sản
                if (bt.ChungTuGocType == "KHAUHAO")
                {
                    var rts = _uow.GetRepository<KT_TSCD>();
                    foreach (var c in _uow.GetRepository<KT_BUTTOAN_CHITIET>().GetAll(x => x.ButToanId == bt.Id && x.DoiTuongType == "TSCD" && x.DoiTuongId != null).ToList())
                    {
                        var ts = rts.Find(x => x.Id == c.DoiTuongId);
                        if (ts != null) { ts.GiaTriDaKH = Math.Max(0, ts.GiaTriDaKH - c.SoTien); rts.Update(ts); }
                    }
                }
                bt.IsDeleted = true;
                _uow.GetRepository<KT_BUTTOAN>().Update(bt);
                _uow.Commit();
                res.Data = id.ToString();
            }
            catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }

        // ===== Sổ cái 1 tài khoản (gồm TK con): dòng "Số dư đầu kỳ" + phát sinh =====
        public BaseResponse<List<object>> SoCai(KtKyRequest r)
        {
            var res = new BaseResponse<List<object>>();
            try
            {
                var tk = (r.TaiKhoan ?? "").Trim();
                if (tk == "") throw new Exception("Chọn tài khoản.");
                var cd = CD(r.CheDo); var tu = D(r.TuNgay); var den = D(r.DenNgay);
                var tat = DocDong(cd, null, den);
                decimal dau = 0;
                if (tu.HasValue)
                    foreach (var x in tat.Where(x => x.Ngay < tu)) { if (x.No.StartsWith(tk, StringComparison.Ordinal)) dau += x.Tien; if (x.Co.StartsWith(tk, StringComparison.Ordinal)) dau -= x.Tien; }
                var kq = new List<object>();
                if (dau != 0) kq.Add(new { Ngay = tu.HasValue ? Dmy(tu) : "", SoChungTu = "", DienGiai = "Số dư đầu kỳ", TkDoiUng = "", PsNo = dau > 0 ? dau : 0, PsCo = dau < 0 ? -dau : 0 });
                foreach (var x in tat.Where(x => !tu.HasValue || x.Ngay >= tu))
                {
                    bool no = x.No.StartsWith(tk, StringComparison.Ordinal), co = x.Co.StartsWith(tk, StringComparison.Ordinal);
                    if (no == co) continue; // định khoản nội bộ trong cùng TK → không ảnh hưởng số dư
                    kq.Add(new { Ngay = Dmy(x.Ngay), SoChungTu = x.SoCT, DienGiai = x.DienGiaiDong ?? x.DienGiai, TkDoiUng = no ? x.Co : x.No, PsNo = no ? x.Tien : 0, PsCo = co ? x.Tien : 0 });
                }
                res.Data = kq;
            }
            catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }

        // ===== Giá thành theo dự án: phát sinh Nợ 621/622/623/627/632 (+154 trực tiếp ở TT133) =====
        public BaseResponse<List<object>> GiaThanh(KtKyRequest r)
        {
            var res = new BaseResponse<List<object>>();
            try
            {
                var l = DocDong(CD(r.CheDo), D(r.TuNgay), D(r.DenNgay)).Where(x => x.DuAnId.HasValue && x.GocType != "KETCHUYEN").ToList();
                var ten = TenDuAn(l.Select(x => x.DuAnId));
                res.Data = l.GroupBy(x => x.DuAnId!.Value).Select(g =>
                {
                    decimal f(string dau) => g.Where(x => x.No.StartsWith(dau, StringComparison.Ordinal) && !x.Co.StartsWith(dau, StringComparison.Ordinal)).Sum(x => x.Tien);
                    var t154 = g.Where(x => x.No.StartsWith("154", StringComparison.Ordinal) && !La(x.Co, "621", "622", "623", "627", "154")).Sum(x => x.Tien);
                    decimal a = f("621"), b = f("622"), c = f("623"), d = f("627"), gv = f("632");
                    return new { DuAnId = g.Key, TenDuAn = ten.TryGetValue(g.Key, out var t) ? t : g.Key.ToString(), NvlTrucTiep = a, NhanCong = b, MayThiCong = c, ChiPhiChung = d, ChiPhiTrucTiep154 = t154, GiaVon = gv, Tong = a + b + c + d + t154 };
                }).Where(x => x.Tong != 0 || x.GiaVon != 0).OrderByDescending(x => x.Tong).Cast<object>().ToList();
            }
            catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }

        // ===== Báo cáo tài chính: CDKT | KQKD | LCTT =====
        private static object Dg(string ten, decimal tien, bool bold = false, bool indent = false) => new { Ten = ten, SoTien = tien, Bold = bold, Indent = indent };
        public BaseResponse<object> BaoCao(KtKyRequest r)
        {
            var res = new BaseResponse<object>();
            try
            {
                var cd = CD(r.CheDo); var tu = D(r.TuNgay); var den = D(r.DenNgay);
                var loai = (r.Loai ?? "CDKT").Trim().ToUpperInvariant();
                if (loai == "KQKD") { res.Data = KQKD(DocDong(cd, tu, den)); return res; }
                if (loai == "LCTT") { res.Data = LCTT(cd, tu, den); return res; }
                res.Data = CDKT(DocDong(cd, null, den));
            }
            catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }
        private static Dictionary<string, decimal> SoDu(List<Dong> l)
        {
            var d = new Dictionary<string, decimal>();
            foreach (var x in l) { d[x.No] = d.GetValueOrDefault(x.No) + x.Tien; d[x.Co] = d.GetValueOrDefault(x.Co) - x.Tien; }
            return d;
        }
        private static decimal Tong(Dictionary<string, decimal> sd, params string[] dau) => sd.Where(k => La(k.Key, dau)).Sum(k => k.Value);
        private object CDKT(List<Dong> l)
        {
            var sd = SoDu(l);
            decimal tien = Tong(sd, "111", "112", "113"), dtnh = Tong(sd, "121", "128"), pthu = Math.Max(0, Tong(sd, "131")), thue133 = Tong(sd, "133"),
                pthuKhac = Tong(sd, "136", "138", "141"), htk = Tong(sd, "151", "152", "153", "154", "155", "156", "157"),
                tscd = Tong(sd, "211", "212", "213"), hmon = Tong(sd, "214"), xdcb = Tong(sd, "241"), cptt = Tong(sd, "242"), dtdh = Tong(sd, "221", "222", "228", "229"), khac = Tong(sd, "244", "243");
            decimal nganHan = tien + dtnh + pthu + thue133 + pthuKhac + htk, daiHan = tscd + hmon + xdcb + cptt + dtdh + khac;
            decimal ntra = -Tong(sd, "331"), khTraTruoc = -Math.Min(0, Tong(sd, "131")), thue = -Tong(sd, "333"), luong = -Tong(sd, "334"), cpPhaiTra = -Tong(sd, "335"),
                ptKhac = -Tong(sd, "336", "337", "338", "344", "352", "353", "356", "357"), vay = -Tong(sd, "341"), dtChuaTH = 0;
            decimal von = -Tong(sd, "411"), quy = -Tong(sd, "412", "413", "414", "418", "419"),
                loiNhuan = -Tong(sd, "421", "5", "6", "7", "8", "911"); // gồm lãi/lỗ kỳ chưa kết chuyển
            decimal noPT = ntra + khTraTruoc + thue + luong + cpPhaiTra + ptKhac + vay + dtChuaTH, vcsh = von + quy + loiNhuan;
            return new
            {
                TaiSan = new[]
                {
                    Dg("A. TÀI SẢN NGẮN HẠN", nganHan, true),
                    Dg("Tiền và các khoản tương đương tiền (111, 112, 113)", tien, false, true),
                    Dg("Đầu tư tài chính ngắn hạn (121, 128)", dtnh, false, true),
                    Dg("Phải thu của khách hàng (131)", pthu, false, true),
                    Dg("Thuế GTGT được khấu trừ (133)", thue133, false, true),
                    Dg("Phải thu khác, tạm ứng (136, 138, 141)", pthuKhac, false, true),
                    Dg("Hàng tồn kho, chi phí SXKD dở dang (15x)", htk, false, true),
                    Dg("B. TÀI SẢN DÀI HẠN", daiHan, true),
                    Dg("Nguyên giá TSCĐ (211, 212, 213)", tscd, false, true),
                    Dg("Giá trị hao mòn lũy kế (214)", hmon, false, true),
                    Dg("Xây dựng cơ bản dở dang (241)", xdcb, false, true),
                    Dg("Chi phí trả trước dài hạn (242)", cptt, false, true),
                    Dg("Đầu tư tài chính dài hạn, tài sản khác (22x, 243, 244)", dtdh + khac, false, true),
                },
                NguonVon = new[]
                {
                    Dg("C. NỢ PHẢI TRẢ", noPT, true),
                    Dg("Phải trả người bán (331)", ntra, false, true),
                    Dg("Người mua trả tiền trước (131 dư Có)", khTraTruoc, false, true),
                    Dg("Thuế và các khoản phải nộp Nhà nước (333)", thue, false, true),
                    Dg("Phải trả người lao động (334)", luong, false, true),
                    Dg("Chi phí phải trả (335)", cpPhaiTra, false, true),
                    Dg("Phải trả khác, dự phòng, quỹ (336–357)", ptKhac, false, true),
                    Dg("Vay và nợ thuê tài chính (341)", vay, false, true),
                    Dg("D. VỐN CHỦ SỞ HỮU", vcsh, true),
                    Dg("Vốn góp của chủ sở hữu (411)", von, false, true),
                    Dg("Chênh lệch, các quỹ thuộc vốn CSH (412–419)", quy, false, true),
                    Dg("Lợi nhuận sau thuế chưa phân phối (421 + lãi/lỗ kỳ chưa kết chuyển)", loiNhuan, false, true),
                },
                TongTaiSan = nganHan + daiHan,
                TongNguonVon = noPT + vcsh
            };
        }
        private object KQKD(List<Dong> l0)
        {
            var l = l0.Where(x => x.GocType != "KETCHUYEN" && !x.No.StartsWith("911", StringComparison.Ordinal) && !x.Co.StartsWith("911", StringComparison.Ordinal)).ToList();
            decimal co(string dau) => l.Where(x => x.Co.StartsWith(dau, StringComparison.Ordinal)).Sum(x => x.Tien) - l.Where(x => x.No.StartsWith(dau, StringComparison.Ordinal)).Sum(x => x.Tien);
            decimal no(string dau) => -co(dau);
            decimal dt = co("511"), giam = no("521"), dtt = dt - giam, gv = no("632"), lng = dtt - gv, dttc = co("515"), cptc = no("635"),
                cpbh = no("641"), cpql = no("642"), lnt = lng + dttc - cptc - cpbh - cpql, tnk = co("711"), cpk = no("811"), lnk = tnk - cpk,
                lntt = lnt + lnk, thue = no("821"), lnst = lntt - thue;
            return new
            {
                Rows = new[]
                {
                    Dg("1. Doanh thu bán hàng và cung cấp dịch vụ (511)", dt),
                    Dg("2. Các khoản giảm trừ doanh thu (521)", giam),
                    Dg("3. Doanh thu thuần (10 = 01 − 02)", dtt, true),
                    Dg("4. Giá vốn hàng bán (632)", gv),
                    Dg("5. Lợi nhuận gộp (20 = 10 − 11)", lng, true),
                    Dg("6. Doanh thu hoạt động tài chính (515)", dttc),
                    Dg("7. Chi phí tài chính (635)", cptc),
                    Dg("8. Chi phí bán hàng (641)", cpbh),
                    Dg("9. Chi phí quản lý doanh nghiệp (642)", cpql),
                    Dg("10. Lợi nhuận thuần từ hoạt động kinh doanh", lnt, true),
                    Dg("11. Thu nhập khác (711)", tnk),
                    Dg("12. Chi phí khác (811)", cpk),
                    Dg("13. Lợi nhuận khác", lnk, true),
                    Dg("14. Tổng lợi nhuận kế toán trước thuế", lntt, true),
                    Dg("15. Chi phí thuế TNDN (821)", thue),
                    Dg("16. Lợi nhuận sau thuế TNDN", lnst, true),
                }
            };
        }
        private object LCTT(string cd, DateOnly? tu, DateOnly? den)
        {
            bool tienTk(string tk) => La(tk, "111", "112", "113");
            var truoc = tu.HasValue ? DocDong(cd, null, tu.Value.AddDays(-1)) : new List<Dong>();
            decimal dauKy = truoc.Where(x => tienTk(x.No) != tienTk(x.Co)).Sum(x => tienTk(x.No) ? x.Tien : -x.Tien);
            var l = DocDong(cd, tu, den).Where(x => tienTk(x.No) != tienTk(x.Co)).ToList(); // bỏ chuyển tiền nội bộ 111↔112
            decimal vao(params string[] dau) => l.Where(x => tienTk(x.No) && La(x.Co, dau)).Sum(x => x.Tien);
            decimal ra(params string[] dau) => l.Where(x => tienTk(x.Co) && La(x.No, dau)).Sum(x => x.Tien);
            decimal thuBan = vao("511", "131", "3331", "515"), chiNcc = ra("331", "15", "621", "623", "627", "641", "642", "133", "242"),
                chiNld = ra("334"), chiThue = ra("333"), chiLai = ra("635"), thuKhac = vao("711", "138", "141", "338", "344"), chiKhac = ra("811", "138", "141", "338", "344");
            decimal kd = thuBan - chiNcc - chiNld - chiThue - chiLai + thuKhac - chiKhac;
            decimal muaTs = ra("211", "212", "213", "241", "221", "222", "228", "128", "121"), banTs = vao("211", "212", "213", "221", "222", "228", "128", "121");
            decimal dtu = banTs - muaTs;
            decimal gopVon = vao("411"), vayVao = vao("341"), traNo = ra("341"), chiaLn = ra("421", "411");
            decimal tc = gopVon + vayVao - traNo - chiaLn;
            decimal tong = l.Sum(x => tienTk(x.No) ? x.Tien : -x.Tien);
            decimal khacKd = tong - kd - dtu - tc; // dòng tiền chưa phân loại → đưa vào HĐKD để khớp số dư
            kd += khacKd;
            return new
            {
                Rows = new[]
                {
                    Dg("I. LƯU CHUYỂN TIỀN TỪ HOẠT ĐỘNG KINH DOANH", kd, true),
                    Dg("Tiền thu từ bán hàng, cung cấp dịch vụ", thuBan, false, true),
                    Dg("Tiền chi trả người cung cấp hàng hóa, dịch vụ", -chiNcc, false, true),
                    Dg("Tiền chi trả cho người lao động", -chiNld, false, true),
                    Dg("Tiền lãi vay đã trả", -chiLai, false, true),
                    Dg("Thuế đã nộp", -chiThue, false, true),
                    Dg("Tiền thu, chi khác cho hoạt động kinh doanh", thuKhac - chiKhac + khacKd, false, true),
                    Dg("II. LƯU CHUYỂN TIỀN TỪ HOẠT ĐỘNG ĐẦU TƯ", dtu, true),
                    Dg("Tiền chi mua sắm, xây dựng TSCĐ và đầu tư", -muaTs, false, true),
                    Dg("Tiền thu thanh lý TSCĐ và thu hồi đầu tư", banTs, false, true),
                    Dg("III. LƯU CHUYỂN TIỀN TỪ HOẠT ĐỘNG TÀI CHÍNH", tc, true),
                    Dg("Tiền thu từ góp vốn, đi vay", gopVon + vayVao, false, true),
                    Dg("Tiền trả nợ gốc vay, chia lợi nhuận", -(traNo + chiaLn), false, true),
                    Dg("Lưu chuyển tiền thuần trong kỳ", tong, true),
                    Dg("Tiền và tương đương tiền đầu kỳ", dauKy),
                    Dg("Tiền và tương đương tiền cuối kỳ", dauKy + tong, true),
                }
            };
        }

        // ===== Khấu hao tháng: Nợ TK chi phí / Có 214 (TSCĐ) hoặc 242 (CCDC phân bổ) — 1 bút toán / tháng / chế độ =====
        public BaseResponse<object> KhauHaoGhiSo(KtKhauHaoRequest r)
        {
            var res = new BaseResponse<object>();
            try
            {
                if (r.Thang < 1 || r.Thang > 12 || r.Nam < 2000 || r.Nam > 2100) throw new Exception("Tháng/năm không hợp lệ.");
                var cd = CD(r.CheDo);
                var cuoi = new DateOnly(r.Nam, r.Thang, DateTime.DaysInMonth(r.Nam, r.Thang));
                var soCT = "KH-" + r.Nam + r.Thang.ToString("00") + (cd == "TT133" ? "-133" : "");
                var rbt = _uow.GetRepository<KT_BUTTOAN>();
                if (rbt.GetAll(x => !x.IsDeleted && x.ChungTuGocType == "KHAUHAO" && x.SoChungTu == soCT).Any())
                    throw new Exception("Tháng " + r.Thang + "/" + r.Nam + " đã ghi sổ khấu hao (" + soCT + "). Xóa bút toán đó nếu cần ghi lại.");
                var rts = _uow.GetRepository<KT_TSCD>();
                var ds = rts.GetAll(x => !x.IsDeleted && x.NguyenGia > 0 && x.SoKyKhauHao > 0 && x.NgaySuDung != null && x.NgaySuDung <= cuoi
                                         && x.GiaTriDaKH < x.NguyenGia && (x.CheDo == cd || (cd == "TT200" && x.CheDo == null))).ToList()
                    .Where(x => !string.Equals(x.TrangThai, "Thanh lý", StringComparison.OrdinalIgnoreCase) && !string.Equals(x.TrangThai, "Đã thanh lý", StringComparison.OrdinalIgnoreCase)).ToList();
                var bt = new KT_BUTTOAN { Id = Guid.NewGuid(), SoChungTu = soCT, NgayChungTu = cuoi, NgayHachToan = cuoi, CheDo = cd, ChungTuGocType = "KHAUHAO",
                    DienGiai = "Trích khấu hao TSCĐ, phân bổ CCDC tháng " + r.Thang.ToString("00") + "/" + r.Nam, NguoiTao = Nguoi, NgayTao = DateTime.Now, IsDeleted = false };
                var rct = _uow.GetRepository<KT_BUTTOAN_CHITIET>();
                int i = 0; decimal tong = 0;
                foreach (var ts in ds)
                {
                    var muc = Math.Round(ts.NguyenGia / ts.SoKyKhauHao, 0);
                    var tien = Math.Min(muc, ts.NguyenGia - ts.GiaTriDaKH);
                    if (tien <= 0) continue;
                    bool ccdc = string.Equals(ts.Loai, "CCDC", StringComparison.OrdinalIgnoreCase);
                    var tkCo = string.IsNullOrWhiteSpace(ts.TaiKhoanKH) ? (ccdc ? "242" : "214") : ts.TaiKhoanKH!.Trim();
                    var tkNo = string.IsNullOrWhiteSpace(ts.TaiKhoanChiPhi) ? "642" : ts.TaiKhoanChiPhi!.Trim();
                    rct.Add(new KT_BUTTOAN_CHITIET { Id = Guid.NewGuid(), ButToanId = bt.Id, Dong = ++i, TaiKhoanNo = tkNo, TaiKhoanCo = tkCo, SoTien = tien,
                        DoiTuongId = ts.Id, DoiTuongType = "TSCD", DuAnId = ts.DuAnId, DienGiai = (ccdc ? "Phân bổ " : "Khấu hao ") + (ts.Ma ?? "") + " " + ts.Ten });
                    ts.GiaTriDaKH += tien; rts.Update(ts);
                    tong += tien;
                }
                if (i == 0) throw new Exception("Không có tài sản nào cần trích khấu hao trong tháng " + r.Thang + "/" + r.Nam + ".");
                bt.TongTien = tong;
                rbt.Add(bt);
                _uow.Commit();
                res.Data = new { Message = "Đã ghi sổ khấu hao " + i + " tài sản", SoChungTu = soCT, TongTien = tong, SoTaiSan = i };
            }
            catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }

        // ===== Kết chuyển cuối kỳ: 5xx, 7xx (dư Có) và 6xx, 8xx (dư Nợ) → 911 → 421 (TT200: 4212) =====
        public BaseResponse<object> KetChuyen(KtKetChuyenRequest r)
        {
            var res = new BaseResponse<object>();
            try
            {
                var cd = CD(r.CheDo); var den = DateOnly.FromDateTime(r.DenNgay);
                var tks = _uow.GetRepository<KT_TAIKHOAN>().GetAll(x => !x.IsDeleted && x.CheDo == cd).Select(x => x.SoHieu).ToList();
                string tk421 = tks.Contains("4212") ? "4212" : "421", tk911 = "911";
                var sd = SoDu(DocDong(cd, null, den));
                var ketQua = sd.Where(k => k.Value != 0 && La(k.Key, "5", "6", "7", "8")).OrderBy(k => k.Key, StringComparer.Ordinal).ToList();
                if (ketQua.Count == 0) throw new Exception("Không còn số dư doanh thu/chi phí cần kết chuyển đến " + den.ToString("dd/MM/yyyy") + ".");
                var bt = new KT_BUTTOAN { Id = Guid.NewGuid(), SoChungTu = "KC-" + den.ToString("yyyyMMdd") + (cd == "TT133" ? "-133" : ""), NgayChungTu = den, NgayHachToan = den, CheDo = cd,
                    ChungTuGocType = "KETCHUYEN", DienGiai = "Kết chuyển xác định kết quả kinh doanh đến " + den.ToString("dd/MM/yyyy"), NguoiTao = Nguoi, NgayTao = DateTime.Now, IsDeleted = false };
                var rct = _uow.GetRepository<KT_BUTTOAN_CHITIET>();
                int i = 0; decimal tong = 0, lai = 0;
                void them(string no, string co, decimal tien, string dg) { rct.Add(new KT_BUTTOAN_CHITIET { Id = Guid.NewGuid(), ButToanId = bt.Id, Dong = ++i, TaiKhoanNo = no, TaiKhoanCo = co, SoTien = tien, DienGiai = dg }); tong += tien; }
                foreach (var k in ketQua)
                {
                    if (k.Value < 0) { them(k.Key, tk911, -k.Value, "Kết chuyển " + k.Key); lai += -k.Value; } // dư Có (doanh thu, thu nhập) → Nợ TK / Có 911
                    else { them(tk911, k.Key, k.Value, "Kết chuyển " + k.Key); lai -= k.Value; }         // dư Nợ (chi phí, giảm trừ 521) → Nợ 911 / Có TK
                }
                if (lai > 0) them(tk911, tk421, lai, "Kết chuyển lãi");
                else if (lai < 0) them(tk421, tk911, -lai, "Kết chuyển lỗ");
                bt.TongTien = tong;
                _uow.GetRepository<KT_BUTTOAN>().Add(bt);
                _uow.Commit();
                res.Data = new { Message = "Đã kết chuyển đến " + den.ToString("dd/MM/yyyy") + " — " + (lai >= 0 ? "lãi " : "lỗ ") + Math.Abs(lai).ToString("N0", new CultureInfo("vi-VN")) + " đ (" + bt.SoChungTu + ")", bt.SoChungTu, LaiLo = lai };
            }
            catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }
    
        // ===== Phase 11: doanh thu thu trước (thuê bao nhiều tháng) =====
        // (a) Hóa đơn có kỳ dịch vụ (KyTu/KyDen) chưa ghi sổ → Nợ 131 / Có 3387 (trước thuế) + Nợ 131 / Có 33311 (thuế GTGT)
        // (b) Phân bổ tháng: Nợ 3387 / Có 5113 = TienTruocThue / số tháng của kỳ; tháng cuối nhận phần còn lại (theo sổ, không vượt).
        // 1 bút toán phân bổ / tháng / chế độ (PB-yyyyMM). Xóa bút toán đó để ghi lại.
        public BaseResponse<object> PhanBoDoanhThu(KtKhauHaoRequest r)
        {
            var res = new BaseResponse<object>();
            try
            {
                if (r.Thang < 1 || r.Thang > 12 || r.Nam < 2000 || r.Nam > 2100) throw new Exception("Tháng/năm không hợp lệ.");
                var cd = CD(r.CheDo);
                var dau = new DateOnly(r.Nam, r.Thang, 1); var cuoi = dau.AddMonths(1).AddDays(-1);
                var soCT = "PB-" + r.Nam + r.Thang.ToString("00") + (cd == "TT133" ? "-133" : "");
                var rbt = _uow.GetRepository<KT_BUTTOAN>(); var rct = _uow.GetRepository<KT_BUTTOAN_CHITIET>();
                if (rbt.GetAll(x => !x.IsDeleted && x.ChungTuGocType == "PHANBO3387" && x.SoChungTu == soCT).Any())
                    throw new Exception("Tháng " + r.Thang + "/" + r.Nam + " đã phân bổ (" + soCT + "). Xóa bút toán đó nếu cần ghi lại.");
                var tks = _uow.GetRepository<KT_TAIKHOAN>().GetAll(x => !x.IsDeleted && x.CheDo == cd).Select(x => x.SoHieu).ToList();
                if (!tks.Contains("3387")) throw new Exception("Hệ thống tài khoản " + cd + " chưa có TK 3387 (chạy phase11_giaidoan2_phanbo3387_goigio.sql).");
                string tkDT = tks.Contains("5113") ? "5113" : "511", tkVat = tks.Contains("33311") ? "33311" : "3331";
                var rhd = _uow.GetRepository<KT_HOADON>();
                var hds = rhd.GetAll(x => !x.IsDeleted && x.Loai == "RA" && x.TrangThai != "Hủy" && x.KyTu != null && x.KyDen != null
                                         && x.KyTu <= cuoi && x.KyDen >= dau && (x.CheDo == cd || (cd == "TT200" && x.CheDo == null))).ToList();
                if (hds.Count == 0) throw new Exception("Không có hóa đơn thuê bao nào có kỳ dịch vụ trong tháng " + r.Thang + "/" + r.Nam + ".");
                int ghiNhan = 0;
                // (a) ghi nhận hóa đơn chưa có bút toán
                foreach (var h in hds)
                {
                    if (h.ButToanId.HasValue && rbt.GetAll(x => x.Id == h.ButToanId && !x.IsDeleted).Any()) continue;
                    var ngay = h.NgayLap ?? h.KyTu!.Value;
                    var b = new KT_BUTTOAN { Id = Guid.NewGuid(), SoChungTu = "HD-" + (string.IsNullOrWhiteSpace(h.SoHoaDon) ? h.Id.ToString("N").Substring(0, 8).ToUpperInvariant() : h.SoHoaDon),
                        NgayChungTu = ngay, NgayHachToan = ngay, CheDo = cd, DuAnId = h.DuAnId, ChungTuGocId = h.Id, ChungTuGocType = "HOADON",
                        DienGiai = "Ghi nhận hóa đơn thu trước: " + h.NoiDung, TongTien = h.TongThanhToan, NguoiTao = Nguoi, NgayTao = DateTime.Now, IsDeleted = false };
                    rbt.Add(b);
                    rct.Add(new KT_BUTTOAN_CHITIET { Id = Guid.NewGuid(), ButToanId = b.Id, Dong = 1, TaiKhoanNo = "131", TaiKhoanCo = "3387", SoTien = h.TienTruocThue, DuAnId = h.DuAnId, DoiTuongId = h.Id, DoiTuongType = "HOADON", DienGiai = "Doanh thu chưa thực hiện" });
                    if (h.TienThue > 0) rct.Add(new KT_BUTTOAN_CHITIET { Id = Guid.NewGuid(), ButToanId = b.Id, Dong = 2, TaiKhoanNo = "131", TaiKhoanCo = tkVat, SoTien = h.TienThue, DuAnId = h.DuAnId, DoiTuongId = h.Id, DoiTuongType = "HOADON", DienGiai = "Thuế GTGT đầu ra" });
                    h.ButToanId = b.Id; rhd.Update(h); ghiNhan++;
                }
                // (b) phân bổ tháng
                var ids = hds.Select(x => (Guid?)x.Id).ToList();
                var pbIds = rbt.GetAll(x => !x.IsDeleted && x.ChungTuGocType == "PHANBO3387").Select(x => x.Id).ToList();
                var daPB = rct.GetAll(x => pbIds.Contains(x.ButToanId) && x.DoiTuongType == "HOADON" && ids.Contains(x.DoiTuongId)).ToList()
                    .GroupBy(x => x.DoiTuongId!.Value).ToDictionary(g => g.Key, g => g.Sum(x => x.SoTien));
                var bt = new KT_BUTTOAN { Id = Guid.NewGuid(), SoChungTu = soCT, NgayChungTu = cuoi, NgayHachToan = cuoi, CheDo = cd, ChungTuGocType = "PHANBO3387",
                    DienGiai = "Phân bổ doanh thu chưa thực hiện tháng " + r.Thang.ToString("00") + "/" + r.Nam, NguoiTao = Nguoi, NgayTao = DateTime.Now, IsDeleted = false };
                int i = 0; decimal tong = 0;
                foreach (var h in hds)
                {
                    int soThang = (h.KyDen!.Value.Year - h.KyTu!.Value.Year) * 12 + h.KyDen.Value.Month - h.KyTu.Value.Month + 1;
                    var da = daPB.GetValueOrDefault(h.Id); var con = h.TienTruocThue - da;
                    if (con <= 0) continue;
                    bool thangCuoi = h.KyDen.Value.Year == r.Nam && h.KyDen.Value.Month == r.Thang;
                    var tien = thangCuoi ? con : Math.Min(con, Math.Round(h.TienTruocThue / Math.Max(1, soThang), 0));
                    if (tien <= 0) continue;
                    rct.Add(new KT_BUTTOAN_CHITIET { Id = Guid.NewGuid(), ButToanId = bt.Id, Dong = ++i, TaiKhoanNo = "3387", TaiKhoanCo = TkDoanhThu(tks, h.NhomDoanhThu, cd), SoTien = tien, DuAnId = h.DuAnId,
                        DoiTuongId = h.Id, DoiTuongType = "HOADON", DienGiai = "Phân bổ " + (h.SoHoaDon ?? "HĐ nháp") + " (" + soThang + " tháng)" });
                    tong += tien;
                }
                if (i > 0) { bt.TongTien = tong; rbt.Add(bt); }
                if (i == 0 && ghiNhan == 0) throw new Exception("Các hóa đơn trong tháng đã phân bổ hết.");
                _uow.Commit();
                res.Data = new { Message = "Đã phân bổ " + tong.ToString("N0", new CultureInfo("vi-VN")) + " đ doanh thu (" + i + " hóa đơn)" + (ghiNhan > 0 ? "; ghi nhận " + ghiNhan + " hóa đơn vào 3387" : ""),
                                 SoChungTu = i > 0 ? soCT : null, TongTien = tong, SoHoaDon = i, GhiNhan = ghiNhan };
            }
            catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }
    
        // ===== Phase 14: ghi sổ hóa đơn theo nhóm doanh thu =====
        // Bản quyền phần mềm (LICENSE) → 5111; tư vấn / triển khai / bảo trì / khác → 5113 (TT200 & TT133 đều có 2 tiểu khoản).
        // Phase 15: tài khoản lấy từ danh mục nhóm doanh thu (KT_NHOMDOANHTHU) theo chế độ
        private string TkDoanhThu(ICollection<string> tks, string? nhom, string cd) => NhomDoanhThuService.TaiKhoan(_uow, tks, nhom, cd);
        // Hóa đơn đã lập (không Nháp/Hủy), chưa có bút toán, KHÔNG phải thuê bao có kỳ (thuê bao ghi qua phân bổ 3387):
        //  - Đầu ra: Nợ 131 / Có 5111|5113 (trước thuế) + Nợ 131 / Có 33311 (thuế)
        //  - Đầu vào: Nợ TK chi phí (mặc định 642 · TT133 6422; có dự án → 154 nếu chọn) + Nợ 1331 (thuế) / Có 331
        public BaseResponse<object> GhiSoHoaDon(KtKyRequest r)
        {
            var res = new BaseResponse<object>();
            try
            {
                var cd = CD(r.CheDo); var tu = D(r.TuNgay); var den = D(r.DenNgay);
                // Ghi sổ HÓA ĐƠN CHỌN: lọc theo danh sách Id (giữ nguyên mọi điều kiện/định khoản). Rỗng = cả kỳ như cũ.
                var idSet = string.IsNullOrWhiteSpace(r.Ids) ? null
                    : r.Ids.Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries)
                           .Select(s => Guid.TryParse(s, out var g) ? g : Guid.Empty).Where(g => g != Guid.Empty).ToHashSet();
                var tks = _uow.GetRepository<KT_TAIKHOAN>().GetAll(x => !x.IsDeleted && x.CheDo == cd).ToList();
                var chiTiet = tks.Where(x => !x.IsTongHop || !tks.Any(c => c.SoHieu != x.SoHieu && c.SoHieu.StartsWith(x.SoHieu, StringComparison.Ordinal))).Select(x => x.SoHieu).ToHashSet();
                string tkCpMacDinh = chiTiet.Contains("642") ? "642" : "6422", tkVatRa = chiTiet.Contains("33311") ? "33311" : "3331", tkVatVao = chiTiet.Contains("1331") ? "1331" : "133";
                var rhd = _uow.GetRepository<KT_HOADON>(); var rbt = _uow.GetRepository<KT_BUTTOAN>(); var rct = _uow.GetRepository<KT_BUTTOAN_CHITIET>();
                var ds = rhd.GetAll(x => !x.IsDeleted && x.TrangThai != "Nháp" && x.TrangThai != "Hủy" && x.TongThanhToan > 0
                                         && (idSet == null || idSet.Contains(x.Id))
                                         && (tu == null || x.NgayLap >= tu) && (den == null || x.NgayLap <= den)
                                         && (x.CheDo == cd || (cd == "TT200" && x.CheDo == null))
                                         && !(x.ChungTuGocType == "THUEBAO" && x.KyTu != null)).ToList();
                var daCo = ds.Where(x => x.ButToanId.HasValue).Select(x => x.ButToanId!.Value).ToList();
                var conHieuLuc = daCo.Count == 0 ? new HashSet<Guid>() : rbt.GetAll(x => daCo.Contains(x.Id) && !x.IsDeleted).Select(x => x.Id).ToHashSet();
                int ra = 0, vao = 0; decimal tong = 0; var loi = new List<string>();
                foreach (var h in ds.Where(x => !x.ButToanId.HasValue || !conHieuLuc.Contains(x.ButToanId.Value)))
                {
                    var ngay = h.NgayLap ?? DateOnly.FromDateTime(DateTime.Today);
                    var bt = new KT_BUTTOAN { Id = Guid.NewGuid(), SoChungTu = (h.Loai == "RA" ? "HDR-" : "HDV-") + (string.IsNullOrWhiteSpace(h.SoHoaDon) ? h.Id.ToString("N").Substring(0, 8).ToUpperInvariant() : h.SoHoaDon),
                        NgayChungTu = ngay, NgayHachToan = ngay, CheDo = cd, DuAnId = h.DuAnId, ChungTuGocId = h.Id, ChungTuGocType = "HOADON",
                        DienGiai = (h.Loai == "RA" ? "Doanh thu theo HĐ " : "Chi phí theo HĐ đầu vào ") + (h.SoHoaDon ?? "") + " — " + (h.DoiTac ?? "") + (string.IsNullOrWhiteSpace(h.NoiDung) ? "" : ": " + h.NoiDung),
                        TongTien = h.TongThanhToan, NguoiTao = Nguoi, NgayTao = DateTime.Now, IsDeleted = false };
                    int d = 0;
                    void dong(string no, string co, decimal tien, string dg) { if (tien > 0) rct.Add(new KT_BUTTOAN_CHITIET { Id = Guid.NewGuid(), ButToanId = bt.Id, Dong = ++d, TaiKhoanNo = no, TaiKhoanCo = co, SoTien = tien, DuAnId = h.DuAnId, DoiTuongId = h.Id, DoiTuongType = "HOADON", DienGiai = dg }); }
                    if (h.Loai == "RA")
                    {
                        dong("131", TkDoanhThu(chiTiet, h.NhomDoanhThu, cd), h.TienTruocThue, "Doanh thu " + (h.NhomDoanhThu ?? "").ToLowerInvariant());
                        dong("131", tkVatRa, h.TienThue, "Thuế GTGT đầu ra");
                        ra++;
                    }
                    else
                    {
                        var tkCp = string.IsNullOrWhiteSpace(h.TaiKhoanChiPhi) ? tkCpMacDinh : h.TaiKhoanChiPhi!.Trim();
                        if (!chiTiet.Contains(tkCp)) { loi.Add((h.SoHoaDon ?? "?") + ": TK chi phí " + tkCp + " không hợp lệ"); continue; }
                        dong(tkCp, "331", h.TienTruocThue, "Chi phí mua vào");
                        dong(tkVatVao, "331", h.TienThue, "Thuế GTGT được khấu trừ");
                        vao++;
                    }
                    rbt.Add(bt); h.ButToanId = bt.Id; rhd.Update(h); tong += h.TongThanhToan;
                }
                if (ra + vao == 0 && loi.Count == 0) throw new Exception("Không có hóa đơn đã lập nào chưa ghi sổ trong kỳ (hóa đơn Nháp/Hủy và thuê bao có kỳ không ghi ở đây).");
                _uow.Commit();
                res.Data = new { Message = "Đã ghi sổ " + ra + " hóa đơn đầu ra, " + vao + " hóa đơn đầu vào — " + tong.ToString("N0", new CultureInfo("vi-VN")) + " đ" + (loi.Count > 0 ? ". Bỏ qua: " + string.Join("; ", loi) : ""), SoRa = ra, SoVao = vao, TongTien = tong };
            }
            catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }

        // ===== Phase 14: kế toán quản trị — doanh thu / chi phí theo khách hàng hoặc theo nhóm doanh thu (từ sổ) =====
        // Doanh thu = PS Có 511x (trừ kết chuyển) − PS Nợ 511x; Chi phí = PS Nợ 154, 621–627, 632, 635, 641, 642, 811 (trừ kết chuyển).
        // Chiều khách hàng: dòng bút toán → dự án → chủ đầu tư (DM_CHUDAUTU), không gắn dự án = "Chung / không phân bổ".
        public BaseResponse<object> QuanTri(KtKyRequest r)
        {
            var res = new BaseResponse<object>();
            try
            {
                var l = DocDong(CD(r.CheDo), D(r.TuNgay), D(r.DenNgay)).Where(x => x.GocType != "KETCHUYEN" && !x.No.StartsWith("911") && !x.Co.StartsWith("911")).ToList();
                bool laDT(string tk) => tk.StartsWith("511", StringComparison.Ordinal);
                bool laCP(string tk) => La(tk, "154", "621", "622", "623", "627", "632", "635", "641", "642", "811");
                var theo = (r.Loai ?? "KHACHHANG").ToUpperInvariant();
                if (theo == "NHOMDT")
                {
                    var tenTk = _uow.GetRepository<KT_TAIKHOAN>().GetAll(x => !x.IsDeleted && x.SoHieu.StartsWith("511")).ToList().GroupBy(x => x.SoHieu).ToDictionary(g => g.Key, g => g.First().Ten);
                    res.Data = l.SelectMany(x => new[] { (tk: x.Co, tien: laDT(x.Co) ? x.Tien : 0m), (tk: x.No, tien: laDT(x.No) ? -x.Tien : 0m) })
                        .Where(x => x.tien != 0).GroupBy(x => x.tk).Select(g => (object)new { Nhom = g.Key + " — " + tenTk.GetValueOrDefault(g.Key, "Doanh thu"), DoanhThu = g.Sum(x => x.tien) })
                        .OrderBy(x => x.ToString()).ToList();
                    return res;
                }
                var daIds = l.Where(x => x.DuAnId.HasValue).Select(x => x.DuAnId!.Value).Distinct().ToList();
                if (theo == "PHONGBAN")
                {
                    // Phòng ban = phòng ban của người chủ trì dự án (dự án chưa có cột phòng ban)
                    var daPb = daIds.Count == 0 ? new List<DUAN_QUANLYDUAN>() : _uow.GetRepository<DUAN_QUANLYDUAN>().GetAll(x => daIds.Contains(x.Id)).ToList();
                    var ctIds = daPb.Where(x => x.NguoiChuTriId.HasValue).Select(x => x.NguoiChuTriId!.Value).Distinct().ToList();
                    var tkPb = ctIds.Count == 0 ? new Dictionary<Guid, Guid?>() : _uow.GetRepository<TAIKHOAN>().GetAll(x => ctIds.Contains(x.Id)).ToList().ToDictionary(x => x.Id, x => x.PhongBanId);
                    var pbIds = tkPb.Values.Where(x => x.HasValue).Select(x => x!.Value).Distinct().ToList();
                    var tenPb = pbIds.Count == 0 ? new Dictionary<Guid, string>() : _uow.GetRepository<DM_PHONGBAN>().GetAll(x => pbIds.Contains(x.Id)).ToList().ToDictionary(x => x.Id, x => x.TenGoi);
                    var daMapPb = daPb.ToDictionary(x => x.Id, x => x.NguoiChuTriId.HasValue && tkPb.TryGetValue(x.NguoiChuTriId.Value, out var pb) && pb.HasValue && tenPb.TryGetValue(pb.Value, out var t) ? t : "(Dự án chưa có phòng ban chủ trì)");
                    string phong(Dong x) => x.DuAnId.HasValue && daMapPb.TryGetValue(x.DuAnId.Value, out var k) ? k : "Chung / không phân bổ";
                    res.Data = l.GroupBy(phong).Select(g =>
                    {
                        decimal dt = g.Where(x => laDT(x.Co)).Sum(x => x.Tien) - g.Where(x => laDT(x.No)).Sum(x => x.Tien);
                        decimal cp = g.Where(x => laCP(x.No) && !laCP(x.Co)).Sum(x => x.Tien) - g.Where(x => laCP(x.Co) && !laCP(x.No)).Sum(x => x.Tien);
                        return new { KhachHang = g.Key, SoDuAn = g.Where(x => x.DuAnId.HasValue).Select(x => x.DuAnId).Distinct().Count(), DoanhThu = dt, ChiPhi = cp, LaiGop = dt - cp, TyLe = dt != 0 ? Math.Round((dt - cp) * 100 / dt, 1) : (decimal?)null };
                    }).Where(x => x.DoanhThu != 0 || x.ChiPhi != 0).OrderByDescending(x => x.DoanhThu).ThenByDescending(x => x.ChiPhi).Cast<object>().ToList();
                    return res;
                }
                var da = daIds.Count == 0 ? new List<DUAN_QUANLYDUAN>() : _uow.GetRepository<DUAN_QUANLYDUAN>().GetAll(x => daIds.Contains(x.Id)).ToList();
                var cdtIds = da.Where(x => x.ChuDauTuId.HasValue).Select(x => x.ChuDauTuId!.Value).Distinct().ToList();
                var cdt = cdtIds.Count == 0 ? new Dictionary<Guid, string>() : _uow.GetRepository<DM_CHUDAUTU>().GetAll(x => cdtIds.Contains(x.Id)).ToList().ToDictionary(x => x.Id, x => x.TenToChuc);
                var daMap = da.ToDictionary(x => x.Id, x => x.ChuDauTuId.HasValue && cdt.TryGetValue(x.ChuDauTuId.Value, out var t) ? t : (string.IsNullOrWhiteSpace(x.ChuDauTu) ? "(Dự án chưa gắn khách hàng)" : x.ChuDauTu!));
                string khach(Dong x) => x.DuAnId.HasValue && daMap.TryGetValue(x.DuAnId.Value, out var k) ? k : "Chung / không phân bổ";
                res.Data = l.GroupBy(khach).Select(g =>
                {
                    decimal dt = g.Where(x => laDT(x.Co)).Sum(x => x.Tien) - g.Where(x => laDT(x.No)).Sum(x => x.Tien);
                    decimal cp = g.Where(x => laCP(x.No) && !laCP(x.Co)).Sum(x => x.Tien) - g.Where(x => laCP(x.Co) && !laCP(x.No)).Sum(x => x.Tien);
                    return new { KhachHang = g.Key, SoDuAn = g.Where(x => x.DuAnId.HasValue).Select(x => x.DuAnId).Distinct().Count(), DoanhThu = dt, ChiPhi = cp, LaiGop = dt - cp, TyLe = dt != 0 ? Math.Round((dt - cp) * 100 / dt, 1) : (decimal?)null };
                }).Where(x => x.DoanhThu != 0 || x.ChiPhi != 0).OrderByDescending(x => x.DoanhThu).ThenByDescending(x => x.ChiPhi).Cast<object>().ToList();
            }
            catch (Exception ex) { res.Error = true; res.Message = ex.Message; }
            return res;
        }
    }
}
