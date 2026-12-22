using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;

namespace REPONSITORY.QUANLYNHANSU.DIEMTHANG
{
    // ===== Cấu hình thưởng động — bộ tính biểu thức (12/12/2026) =====
    // Thiết kế: DOCUMENTS/TaiChinh/ThietKe_CauHinhThuong_Dong_12-12.md mục 5.3 (chủ dự án chọn tự viết, không NuGet — Q4).
    // - Chỉ số thập phân (decimal), biến trong danh sách trắng, + - * / ( ), so sánh < <= > >= = <>, AND OR NOT,
    //   hàm MIN MAX ROUND ABS IF CLAMP. Không gán, chuỗi, lặp, thuộc tính, gọi phương thức .NET.
    // - Giới hạn: ≤ 2.000 ký tự, ≤ 200 nút, độ sâu ≤ 20. Chia cho 0 → 0 + cảnh báo.
    // - Chiến lược chia: TRUCTIEP (biểu thức ra tiền) · TRONGSO (tiền = Quỹ × w/Σw, w âm coi 0 — không thưởng âm).

    public sealed class BieuThucLoi : Exception { public BieuThucLoi(string m) : base(m) { } }

    public sealed class BieuThucDaBien
    {
        internal BieuThucDaBien(string goc, ThuongNut goc2, IReadOnlyCollection<string> bien) { Goc = goc; Cay = goc2; BienDung = bien; }
        public string Goc { get; }
        internal ThuongNut Cay { get; }
        public IReadOnlyCollection<string> BienDung { get; }
    }

    public sealed class NguCanhTinh
    {
        public NguCanhTinh(IReadOnlyDictionary<string, decimal> bien) { Bien = bien; }
        public IReadOnlyDictionary<string, decimal> Bien { get; }
        public List<string> CanhBao { get; } = new();
    }

    internal abstract class ThuongNut { public abstract decimal Tinh(NguCanhTinh c); }
    internal sealed class NutSo : ThuongNut { public decimal V; public override decimal Tinh(NguCanhTinh c) => V; }
    internal sealed class NutBien : ThuongNut
    {
        public string Ten = "";
        public override decimal Tinh(NguCanhTinh c) => c.Bien.TryGetValue(Ten, out var v) ? v : throw new BieuThucLoi("Thiếu giá trị biến «" + Ten + "».");
    }
    internal sealed class NutMot : ThuongNut
    {
        public string Op = ""; public ThuongNut A = null!;
        public override decimal Tinh(NguCanhTinh c) { var a = A.Tinh(c); return Op == "-" ? -a : Op == "NOT" ? (a == 0 ? 1 : 0) : a; }
    }
    internal sealed class NutHai : ThuongNut
    {
        public string Op = ""; public ThuongNut A = null!, B = null!;
        public override decimal Tinh(NguCanhTinh c)
        {
            if (Op == "AND") return A.Tinh(c) != 0 && B.Tinh(c) != 0 ? 1 : 0;   // ngắn mạch
            if (Op == "OR") return A.Tinh(c) != 0 || B.Tinh(c) != 0 ? 1 : 0;
            var a = A.Tinh(c); var b = B.Tinh(c);
            switch (Op)
            {
                case "+": return a + b;
                case "-": return a - b;
                case "*": return a * b;
                case "/": if (b == 0) { c.CanhBao.Add("Chia cho 0 → 0"); return 0; } return a / b;
                case "<": return a < b ? 1 : 0;
                case "<=": return a <= b ? 1 : 0;
                case ">": return a > b ? 1 : 0;
                case ">=": return a >= b ? 1 : 0;
                case "=": return a == b ? 1 : 0;
                case "<>": return a != b ? 1 : 0;
            }
            throw new BieuThucLoi("Phép toán không hợp lệ: " + Op);
        }
    }
    internal sealed class NutHam : ThuongNut
    {
        public string Ten = ""; public List<ThuongNut> Doi = new();
        public override decimal Tinh(NguCanhTinh c)
        {
            switch (Ten)
            {
                case "MIN": return Doi.Select(x => x.Tinh(c)).Min();
                case "MAX": return Doi.Select(x => x.Tinh(c)).Max();
                case "ABS": return Math.Abs(Doi[0].Tinh(c));
                case "IF": return Doi[0].Tinh(c) != 0 ? Doi[1].Tinh(c) : Doi[2].Tinh(c);
                case "CLAMP": { var x = Doi[0].Tinh(c); var lo = Doi[1].Tinh(c); var hi = Doi[2].Tinh(c); return x < lo ? lo : x > hi ? hi : x; }
                case "ROUND":
                    {
                        var x = Doi[0].Tinh(c); var n = Doi.Count > 1 ? Doi[1].Tinh(c) : 0;
                        if (n != Math.Truncate(n) || n < -9 || n > 12) throw new BieuThucLoi("ROUND: số chữ số phải là số nguyên từ −9 đến 12.");
                        return ThuongBieuThuc.LamTron(x, (int)n);
                    }
            }
            throw new BieuThucLoi("Hàm không được phép: " + Ten);
        }
    }

    public static class ThuongBieuThuc
    {
        public const int DaiToiDa = 2000, NutToiDa = 200, SauToiDa = 20;
        // hàm trắng: tên → (số đối tối thiểu, tối đa)
        private static readonly Dictionary<string, (int Min, int Max)> HAM = new(StringComparer.OrdinalIgnoreCase)
        { ["MIN"] = (2, 20), ["MAX"] = (2, 20), ["ROUND"] = (1, 2), ["ABS"] = (1, 1), ["IF"] = (3, 3), ["CLAMP"] = (3, 3) };
        private static readonly HashSet<string> TU_KHOA = new(StringComparer.OrdinalIgnoreCase) { "AND", "OR", "NOT" };

        /// <summary>Làm tròn giống SQL ROUND (xa số 0); n âm = làm tròn tới hàng chục / trăm / nghìn…</summary>
        public static decimal LamTron(decimal x, int n)
        {
            if (n >= 0) return Math.Round(x, Math.Min(n, 28), MidpointRounding.AwayFromZero);
            var p = 1m; for (int i = 0; i < -n; i++) p *= 10;
            return Math.Round(x / p, 0, MidpointRounding.AwayFromZero) * p;
        }

        /// <summary>Phân tích + kiểm danh sách trắng. bienChoPhep NULL = không kiểm tên biến (chỉ dùng nội bộ).</summary>
        public static BieuThucDaBien PhanTich(string? bieuThuc, IReadOnlyCollection<string>? bienChoPhep)
        {
            var s = (bieuThuc ?? "").Trim();
            if (s.Length == 0) throw new BieuThucLoi("Biểu thức trống.");
            if (s.Length > DaiToiDa) throw new BieuThucLoi("Biểu thức quá dài (tối đa " + DaiToiDa + " ký tự).");
            var p = new BoPhanTich(Tach(s), bienChoPhep);
            var cay = p.Bieu(0);
            if (!p.Het) throw new BieuThucLoi("Thừa ký hiệu gần «" + p.HienTai + "».");
            return new BieuThucDaBien(s, cay, p.Bien.ToList());
        }

        public static decimal Tinh(BieuThucDaBien bt, IReadOnlyDictionary<string, decimal> bien, List<string>? canhBao = null)
        {
            var c = new NguCanhTinh(new Dictionary<string, decimal>(bien, StringComparer.OrdinalIgnoreCase));
            try { var v = bt.Cay.Tinh(c); canhBao?.AddRange(c.CanhBao); return v; }
            catch (OverflowException) { throw new BieuThucLoi("Kết quả vượt giới hạn số."); }
        }

        // ---------- tách ký hiệu ----------
        private enum Loai { So, Ten, Op, Mo, Dong, Phay }
        private readonly struct KyHieu { public KyHieu(Loai l, string g) { L = l; G = g; } public Loai L { get; } public string G { get; } public override string ToString() => G; }

        private static List<KyHieu> Tach(string s)
        {
            var ds = new List<KyHieu>(); int i = 0;
            while (i < s.Length)
            {
                var ch = s[i];
                if (char.IsWhiteSpace(ch)) { i++; continue; }
                if (char.IsDigit(ch) || (ch == '.' && i + 1 < s.Length && char.IsDigit(s[i + 1])))
                {
                    int j = i; bool cham = false;
                    while (j < s.Length && (char.IsDigit(s[j]) || (s[j] == '.' && !cham))) { if (s[j] == '.') cham = true; j++; }
                    ds.Add(new KyHieu(Loai.So, s.Substring(i, j - i))); i = j; continue;
                }
                if (ch < 128 && (char.IsLetter(ch) || ch == '_'))
                {
                    int j = i; while (j < s.Length && s[j] < 128 && (char.IsLetterOrDigit(s[j]) || s[j] == '_')) j++;
                    var t = s.Substring(i, j - i);
                    ds.Add(TU_KHOA.Contains(t) ? new KyHieu(Loai.Op, t.ToUpperInvariant()) : new KyHieu(Loai.Ten, t)); i = j; continue;
                }
                if (ch == '(') { ds.Add(new KyHieu(Loai.Mo, "(")); i++; continue; }
                if (ch == ')') { ds.Add(new KyHieu(Loai.Dong, ")")); i++; continue; }
                if (ch == ',') { ds.Add(new KyHieu(Loai.Phay, ",")); i++; continue; }
                if (ch == '<' || ch == '>')
                {
                    if (i + 1 < s.Length && (s[i + 1] == '=' || (ch == '<' && s[i + 1] == '>'))) { ds.Add(new KyHieu(Loai.Op, s.Substring(i, 2))); i += 2; }
                    else { ds.Add(new KyHieu(Loai.Op, ch.ToString())); i++; }
                    continue;
                }
                if ("+-*/=".IndexOf(ch) >= 0) { ds.Add(new KyHieu(Loai.Op, ch.ToString())); i++; continue; }
                throw new BieuThucLoi("Ký tự không được phép: «" + ch + "» (chỉ số, tên biến, + − × ÷, so sánh, ngoặc, dấu phẩy).");
            }
            return ds;
        }

        // ---------- phân tích cú pháp (đệ quy xuống) ----------
        private sealed class BoPhanTich
        {
            private readonly List<KyHieu> _k; private int _i, _nut; private readonly IReadOnlyCollection<string>? _cho;
            public readonly HashSet<string> Bien = new(StringComparer.OrdinalIgnoreCase);
            public BoPhanTich(List<KyHieu> k, IReadOnlyCollection<string>? cho) { _k = k; _cho = cho; }
            public bool Het => _i >= _k.Count;
            public string HienTai => Het ? "cuối" : _k[_i].G;
            private bool La(string op) => !Het && _k[_i].L == Loai.Op && _k[_i].G == op;
            private T Dem<T>(T n, int sau) where T : ThuongNut
            {
                if (++_nut > NutToiDa) throw new BieuThucLoi("Biểu thức quá phức tạp (tối đa " + NutToiDa + " phần tử).");
                if (sau > SauToiDa) throw new BieuThucLoi("Biểu thức lồng quá sâu (tối đa " + SauToiDa + " cấp).");
                return n;
            }
            private static void Sau(int d) { if (d > SauToiDa) throw new BieuThucLoi("Biểu thức lồng quá sâu (tối đa " + SauToiDa + " cấp)."); }   // chặn trước khi đệ quy (không tràn ngăn xếp)
            public ThuongNut Bieu(int d) { Sau(d); return Hoac(d); }
            private ThuongNut Hoac(int d) { var a = Va(d); while (La("OR")) { _i++; a = Dem(new NutHai { Op = "OR", A = a, B = Va(d + 1) }, d); } return a; }
            private ThuongNut Va(int d) { var a = Khong(d); while (La("AND")) { _i++; a = Dem(new NutHai { Op = "AND", A = a, B = Khong(d + 1) }, d); } return a; }
            private ThuongNut Khong(int d) { Sau(d); if (La("NOT")) { _i++; return Dem(new NutMot { Op = "NOT", A = Khong(d + 1) }, d); } return SoSanh(d); }
            private ThuongNut SoSanh(int d)
            {
                var a = Cong(d);
                foreach (var op in new[] { "<=", ">=", "<>", "<", ">", "=" })
                    if (La(op)) { _i++; return Dem(new NutHai { Op = op, A = a, B = Cong(d + 1) }, d); }
                return a;
            }
            private ThuongNut Cong(int d) { var a = Nhan(d); while (La("+") || La("-")) { var op = _k[_i++].G; a = Dem(new NutHai { Op = op, A = a, B = Nhan(d + 1) }, d); } return a; }
            private ThuongNut Nhan(int d) { var a = MotNgoi(d); while (La("*") || La("/")) { var op = _k[_i++].G; a = Dem(new NutHai { Op = op, A = a, B = MotNgoi(d + 1) }, d); } return a; }
            private ThuongNut MotNgoi(int d)
            {
                Sau(d);
                if (La("-") || La("+")) { var op = _k[_i++].G; return Dem(new NutMot { Op = op, A = MotNgoi(d + 1) }, d); }
                return Goc(d);
            }
            private ThuongNut Goc(int d)
            {
                if (Het) throw new BieuThucLoi("Biểu thức kết thúc giữa chừng.");
                var k = _k[_i];
                if (k.L == Loai.So)
                {
                    _i++;
                    if (!decimal.TryParse(k.G, NumberStyles.AllowDecimalPoint, CultureInfo.InvariantCulture, out var v)) throw new BieuThucLoi("Số không hợp lệ: " + k.G);
                    return Dem(new NutSo { V = v }, d);
                }
                if (k.L == Loai.Mo)
                {
                    _i++; var e = Bieu(d + 1);
                    if (Het || _k[_i].L != Loai.Dong) throw new BieuThucLoi("Thiếu dấu «)».");
                    _i++; return e;
                }
                if (k.L == Loai.Ten)
                {
                    _i++;
                    if (!Het && _k[_i].L == Loai.Mo)
                    {
                        if (!HAM.TryGetValue(k.G, out var sd)) throw new BieuThucLoi("Hàm không được phép: «" + k.G + "» (chỉ MIN, MAX, ROUND, ABS, IF, CLAMP).");
                        _i++; var f = new NutHam { Ten = k.G.ToUpperInvariant() };
                        if (!Het && _k[_i].L == Loai.Dong) _i++;
                        else
                        {
                            while (true)
                            {
                                f.Doi.Add(Bieu(d + 1));
                                if (Het) throw new BieuThucLoi("Thiếu dấu «)» của hàm " + f.Ten + ".");
                                if (_k[_i].L == Loai.Phay) { _i++; continue; }
                                if (_k[_i].L == Loai.Dong) { _i++; break; }
                                throw new BieuThucLoi("Sai cú pháp trong hàm " + f.Ten + " gần «" + _k[_i].G + "».");
                            }
                        }
                        if (f.Doi.Count < sd.Min || f.Doi.Count > sd.Max) throw new BieuThucLoi("Hàm " + f.Ten + " cần " + (sd.Min == sd.Max ? sd.Min.ToString() : sd.Min + "–" + sd.Max) + " đối số.");
                        return Dem(f, d);
                    }
                    if (_cho != null && !_cho.Contains(k.G, StringComparer.OrdinalIgnoreCase))
                        throw new BieuThucLoi("Biến không được phép: «" + k.G + "». Chỉ dùng các biến trong danh sách.");
                    var ten = _cho?.First(x => string.Equals(x, k.G, StringComparison.OrdinalIgnoreCase)) ?? k.G;
                    Bien.Add(ten);
                    return Dem(new NutBien { Ten = ten }, d);
                }
                throw new BieuThucLoi("Sai cú pháp gần «" + k.G + "».");
            }
        }
    }

    // ===== Chiến lược chia quỹ (Strategy) =====
    public sealed class ThuongNguoiVao
    {
        public string Ma { get; set; } = "";                                   // TaiKhoanId hoặc khoá dòng
        public Dictionary<string, decimal> Bien { get; set; } = new(StringComparer.OrdinalIgnoreCase);
    }
    public sealed class ThuongNguoiRa
    {
        public string Ma { get; set; } = "";
        public decimal TrongSo { get; set; }
        public decimal? TyLe { get; set; }
        public decimal SoTien { get; set; }
        public List<string> CanhBao { get; set; } = new();
    }
    public sealed class ThuongCongThucDung
    {
        public Guid? Id { get; set; }
        public string Ma { get; set; } = "";
        public int PhienBan { get; set; }
        public string BieuThuc { get; set; } = "";
        public string CachChia { get; set; } = "TRONGSO";
        public int LamTron { get; set; }
        public bool DonLe { get; set; }
        public int? LamTronTyLe { get; set; }
        public string Nguon { get; set; } = "HETHONG";
    }

    public interface IBonusDistributionStrategy
    {
        string Ma { get; }
        List<ThuongNguoiRa> Chia(decimal quy, IReadOnlyList<ThuongNguoiVao> nguoi, BieuThucDaBien bt, ThuongCongThucDung ct, IReadOnlyDictionary<string, decimal> thamSo);
    }

    internal static class ChiaChung
    {
        public static Dictionary<string, decimal> Gop(IReadOnlyDictionary<string, decimal> thamSo, Dictionary<string, decimal> rieng, decimal quy)
        {
            var d = new Dictionary<string, decimal>(thamSo, StringComparer.OrdinalIgnoreCase);
            foreach (var kv in rieng) d[kv.Key] = kv.Value;            // biến của người ưu tiên hơn tham số
            if (!d.ContainsKey("Quy")) d["Quy"] = quy;
            return d;
        }
        // lớp tiền: LamTron = số chữ số thập phân bỏ đi (0 = đồng, 3 = nghìn đồng)
        public static decimal Tien(decimal x, int lamTron) => ThuongBieuThuc.LamTron(x, -lamTron);
    }

    /// <summary>TRUCTIEP: biểu thức của từng người ra tiền luôn (vd «Quy * TyLeQuanLy / 100»).</summary>
    public sealed class ChiaTrucTiep : IBonusDistributionStrategy
    {
        public string Ma => "TRUCTIEP";
        public List<ThuongNguoiRa> Chia(decimal quy, IReadOnlyList<ThuongNguoiVao> nguoi, BieuThucDaBien bt, ThuongCongThucDung ct, IReadOnlyDictionary<string, decimal> thamSo)
            => nguoi.Select(n =>
            {
                var cb = new List<string>();
                var v = ThuongBieuThuc.Tinh(bt, ChiaChung.Gop(thamSo, n.Bien, quy), cb);
                return new ThuongNguoiRa { Ma = n.Ma, TrongSo = v, SoTien = ChiaChung.Tien(v, ct.LamTron), CanhBao = cb };
            }).ToList();
    }

    /// <summary>TRONGSO: w = biểu thức (âm → 0); tiền = Quỹ × w/Σw (tỷ lệ làm tròn LamTronTyLe nếu có); DonLe dồn phần lẻ.</summary>
    public sealed class ChiaTrongSo : IBonusDistributionStrategy
    {
        public string Ma => "TRONGSO";
        public List<ThuongNguoiRa> Chia(decimal quy, IReadOnlyList<ThuongNguoiVao> nguoi, BieuThucDaBien bt, ThuongCongThucDung ct, IReadOnlyDictionary<string, decimal> thamSo)
        {
            var ra = nguoi.Select(n =>
            {
                var cb = new List<string>();
                var w = ThuongBieuThuc.Tinh(bt, ChiaChung.Gop(thamSo, n.Bien, quy), cb);
                if (w < 0) { cb.Add("Trọng số âm → 0 (không thưởng âm)"); w = 0; }
                return new ThuongNguoiRa { Ma = n.Ma, TrongSo = w, CanhBao = cb };
            }).ToList();
            var tong = ra.Sum(x => x.TrongSo);
            foreach (var x in ra)
            {
                if (tong <= 0) { x.TyLe = 0; x.SoTien = 0; continue; }
                var tl = x.TrongSo / tong;
                if (ct.LamTronTyLe.HasValue) tl = ThuongBieuThuc.LamTron(tl, ct.LamTronTyLe.Value);
                x.TyLe = tl;
                x.SoTien = ChiaChung.Tien(quy * tl, ct.LamTron);
            }
            if (ct.DonLe && tong > 0 && ra.Count > 0)
            {
                var le = ChiaChung.Tien(quy, ct.LamTron) - ra.Sum(x => x.SoTien);
                if (le != 0) ra.OrderByDescending(x => x.TrongSo).First().SoTien += le;
            }
            return ra;
        }
    }
}
