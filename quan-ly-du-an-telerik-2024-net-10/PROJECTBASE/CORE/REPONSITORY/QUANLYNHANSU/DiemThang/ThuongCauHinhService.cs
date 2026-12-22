using AutoDependencyRegistration.Attributes;
using ENCRYPT;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using MODELS;
using System;
using System.Collections.Generic;
using System.Data;
using System.Globalization;
using System.Linq;
using System.Text.Json;

namespace REPONSITORY.QUANLYNHANSU.DIEMTHANG
{
    // ===== Cấu hình thưởng động (12/12/2026) — đợt 1: phân giải tham số + bộ tính thưởng + API =====
    // Thiết kế: DOCUMENTS/TaiChinh/ThietKe_CauHinhThuong_Dong_12-12.md · SQL: DOCUMENTS/TaiChinh/thuong_cauhinh_dong_dot1_12-12.sql
    // - Tham số: dbo.THUONG_THAMSO qua dbo.fn_THUONG_ThamSo_Bo (DUAN → LOAIDUAN → PHONGBAN → HETHONG) — quy tắc ưu tiên CHỈ nằm ở SQL.
    // - Công thức: dbo.fn_THUONG_CongThuc; biểu thức tính bằng ThuongBieuThuc (decimal, danh sách trắng).
    // - Quyền: dbo.fn_THUONG_Quyen (0 không · 1 xem · 2 sửa) — SP tự kiểm; giả lập / kiểm thử cần ≥ 1.
    // - Giả lập (what-if): CHỈ ĐỌC — không mở giao dịch ghi, không gọi lệnh DAT/LUU/GHI.
    // Đợt 1 chưa luồng thưởng nào gọi bộ tính này → không đổi số đang chạy.

    public sealed class ThamSoGiaTri
    {
        public string Khoa { get; set; } = "";
        public string? TenBien { get; set; }
        public decimal? So { get; set; }
        public string? Chuoi { get; set; }
        public string Nguon { get; set; } = "MACDINH";       // DUAN | LOAIDUAN | PHONGBAN | HETHONG | MACDINH | GIALAP
        public Guid? PhamViId { get; set; }
        public Guid? ThamSoId { get; set; }
        public DateTime? HieuLucTu { get; set; }
    }

    public interface IPolicyResolverService
    {
        Dictionary<string, ThamSoGiaTri> LayBo(DateTime ngay, Guid? duAnId, IReadOnlyDictionary<string, decimal>? giaLap = null);
        ThuongCongThucDung? LayCongThuc(string ma, DateTime ngay, Guid? duAnId);
        List<string> BienChoPhep();
    }

    public sealed class YeuCauTinhThuong
    {
        public string Ma { get; set; } = "";                  // mã công thức (CHIA_THUONGNAM, CHIA_DUAN_THUCHIEN…)
        public DateTime Ngay { get; set; } = DateTime.Today;  // ngày T phân giải tham số
        public Guid? DuAnId { get; set; }
        public decimal Quy { get; set; }
        public List<ThuongNguoiVao> Nguoi { get; set; } = new();
        public Dictionary<string, decimal>? GiaLap { get; set; }        // TenBien hoặc Khoa → giá trị (chỉ trong bộ nhớ)
        public ThuongCongThucDung? CongThucGiaLap { get; set; }         // thử công thức chưa lưu
    }

    public sealed class KetQuaTinhThuong
    {
        public decimal Quy { get; set; }
        public decimal TongTien { get; set; }
        public ThuongCongThucDung CongThuc { get; set; } = new();
        public List<ThamSoGiaTri> ThamSo { get; set; } = new();
        public List<ThuongNguoiRa> Nguoi { get; set; } = new();
    }

    public interface IBonusCalculationEngine
    {
        KetQuaTinhThuong Tinh(YeuCauTinhThuong yc);
    }

    public interface IThuongCauHinhService
    {
        BaseResponse<object> ThamSo(JsonElement r);      // {Lenh: DOC|BO|DAT|HUY|LS|PHUCHOI, ...} → sp_THUONG_ThamSo
        BaseResponse<object> CongThuc(JsonElement r);    // {Lenh: DOC|LUU|DUYET|NGUNG, ...} → kiểm (LUU) rồi sp_THUONG_CongThuc
        BaseResponse<object> Kiem(JsonElement r);        // {BieuThuc, CachChia, LamTron, DonLe, LamTronTyLe, CaThu:[...]} — chỉ đọc
        BaseResponse<object> GiaLap(JsonElement r);      // {Ma, Ngay, DuAnId, Quy, Nguoi:[{Ma, Bien:{}}], GiaLap:{}, CongThuc?} — chỉ đọc
        BaseResponse<object> Chot(JsonElement r);        // {Lenh: DOC|MOKHOA, ...} → sp_THUONG_Chot (GHI chỉ từ luồng chốt, không mở qua API)
        BaseResponse<object> GiuLai(JsonElement r);      // đợt 10: {Lenh: DOC|GIAINGAN|KHONGTRA|HOANTAC, DuAnId, DongIds, LyDo} → sp_THUONG_GiuLai
        BaseResponse<object> GiaLapDuAn(JsonElement r);  // đợt 12: {Lenh: QUYEN|CHAY, PhamVi, PhamViId, Ngay, De:{}} → sp_THUONG_GiaLapDuAn (chỉ đọc, quyền theo cấp)
    }

    [RegisterClassAsTransient]
    public class ThuongCauHinhService : IPolicyResolverService, IBonusCalculationEngine, IThuongCauHinhService
    {
        private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config; private readonly IHttpContextAccessor _ctx;
        private static readonly IBonusDistributionStrategy[] CHIENLUOC = { new ChiaTrongSo(), new ChiaTrucTiep() };
        public ThuongCauHinhService(IEncryptDecrypt enc, IConfiguration config, IHttpContextAccessor ctx) { _enc = enc; _config = config; _ctx = ctx; }
        private string Nguoi => (_ctx.HttpContext?.User?.Identity?.Name ?? "").Trim();

        #region ADO
        private SqlConnection Mo() { var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext"))); cn.Open(); return cn; }
        private static object Db(object? v) => v == null ? DBNull.Value : v is string s ? (string.IsNullOrWhiteSpace(s) ? DBNull.Value : s) : v;
        private List<Dictionary<string, object?>> Doc(string sql, CommandType kieu, params (string, object?)[] p)
        {
            using var cn = Mo(); using var cmd = new SqlCommand(sql, cn) { CommandType = kieu, CommandTimeout = 120 };
            foreach (var (t, g) in p) cmd.Parameters.AddWithValue(t, Db(g));
            using var rd = cmd.ExecuteReader(); var ds = new List<Dictionary<string, object?>>();
            while (rd.Read()) { var d = new Dictionary<string, object?>(StringComparer.Ordinal); for (int i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i); ds.Add(d); }
            return ds;
        }
        private static BaseResponse<object> Ok(object? d) => new() { Data = d };
        private static BaseResponse<object> Loi(Exception ex) => new() { Error = true, Message = ex is SqlException s ? s.Errors.Cast<SqlError>().FirstOrDefault()?.Message ?? s.Message : ex.Message };
        // SP trả một dòng gồm các cột JSON (FOR JSON) → mở thành đối tượng
        private static object? MoDong(Dictionary<string, object?>? d)
        {
            if (d == null) return null;
            var kq = new Dictionary<string, object?>(StringComparer.Ordinal);
            foreach (var kv in d)
                kq[kv.Key] = kv.Value is string s && s.Length > 1 && (s[0] == '[' || s[0] == '{') ? TryParse(s) : kv.Value;
            return kq;
        }
        private static object? TryParse(string s) { try { return JsonDocument.Parse(s).RootElement.Clone(); } catch { return s; } }
        private object? GoiSp(string sp, string lenh, string json)
            => MoDong(Doc(sp, CommandType.StoredProcedure, ("@iLenh", lenh), ("@iJson", json), ("@iUserName", Nguoi)).FirstOrDefault());
        private int Quyen(Guid? duAnId)
            => Convert.ToInt32(Doc("SELECT dbo.fn_THUONG_Quyen(@u, @pv, @d) Q", CommandType.Text, ("@u", Nguoi), ("@pv", duAnId.HasValue ? "DUAN" : "HETHONG"), ("@d", duAnId)).First()["Q"] ?? 0);
        private static string? Str(JsonElement r, string k) => r.ValueKind == JsonValueKind.Object && r.TryGetProperty(k, out var v) && v.ValueKind != JsonValueKind.Null ? (v.ValueKind == JsonValueKind.String ? v.GetString() : v.GetRawText()) : null;
        private static decimal? Dec(JsonElement r, string k)
        {
            if (r.ValueKind != JsonValueKind.Object || !r.TryGetProperty(k, out var v)) return null;
            if (v.ValueKind == JsonValueKind.Number) return v.GetDecimal();
            return v.ValueKind == JsonValueKind.String && decimal.TryParse(v.GetString(), NumberStyles.Number, CultureInfo.InvariantCulture, out var d) ? d : null;
        }
        private static Guid? Gid(JsonElement r, string k) => Guid.TryParse(Str(r, k), out var g) ? g : null;
        private static Dictionary<string, decimal> BangSo(JsonElement r, string k)
        {
            var d = new Dictionary<string, decimal>(StringComparer.OrdinalIgnoreCase);
            if (r.ValueKind == JsonValueKind.Object && r.TryGetProperty(k, out var o) && o.ValueKind == JsonValueKind.Object)
                foreach (var p in o.EnumerateObject())
                {
                    if (p.Value.ValueKind == JsonValueKind.Number) d[p.Name] = p.Value.GetDecimal();
                    else if (p.Value.ValueKind == JsonValueKind.String && decimal.TryParse(p.Value.GetString(), NumberStyles.Number, CultureInfo.InvariantCulture, out var x)) d[p.Name] = x;
                }
            return d;
        }
        #endregion

        #region IPolicyResolverService
        public Dictionary<string, ThamSoGiaTri> LayBo(DateTime ngay, Guid? duAnId, IReadOnlyDictionary<string, decimal>? giaLap = null)
        {
            var bo = Doc("SELECT Khoa, TenBien, GiaTri, GiaTriChuoi, Nguon, PhamViId, ThamSoId, HieuLucTu FROM dbo.fn_THUONG_ThamSo_Bo(@n, @d)", CommandType.Text,
                         ("@n", ngay.Date), ("@d", duAnId))
                .ToDictionary(x => (string)x["Khoa"]!, x => new ThamSoGiaTri
                {
                    Khoa = (string)x["Khoa"]!, TenBien = x["TenBien"] as string, So = x["GiaTri"] as decimal?, Chuoi = x["GiaTriChuoi"] as string,
                    Nguon = (string)x["Nguon"]!, PhamViId = x["PhamViId"] as Guid?, ThamSoId = x["ThamSoId"] as Guid?, HieuLucTu = x["HieuLucTu"] as DateTime?
                }, StringComparer.OrdinalIgnoreCase);
            if (giaLap != null)
                foreach (var kv in giaLap)
                {
                    var t = bo.Values.FirstOrDefault(x => string.Equals(x.Khoa, kv.Key, StringComparison.OrdinalIgnoreCase) || string.Equals(x.TenBien, kv.Key, StringComparison.OrdinalIgnoreCase));
                    if (t == null) continue;                       // khoá lạ bỏ qua (không tạo biến mới)
                    t.So = kv.Value; t.Nguon = "GIALAP";
                }
            return bo;
        }

        public ThuongCongThucDung? LayCongThuc(string ma, DateTime ngay, Guid? duAnId)
        {
            var d = Doc("SELECT Id, Ma, Nguon, PhienBan, BieuThuc, CachChia, LamTron, DonLe, LamTronTyLe FROM dbo.fn_THUONG_CongThuc(@m, @n, @d)", CommandType.Text,
                        ("@m", ma), ("@n", ngay.Date), ("@d", duAnId)).FirstOrDefault();
            if (d == null) return null;
            return new ThuongCongThucDung
            {
                Id = d["Id"] as Guid?, Ma = (string)d["Ma"]!, Nguon = (string)d["Nguon"]!, PhienBan = Convert.ToInt32(d["PhienBan"]), BieuThuc = (string)d["BieuThuc"]!,
                CachChia = (string)d["CachChia"]!, LamTron = Convert.ToInt32(d["LamTron"]), DonLe = d["DonLe"] is true, LamTronTyLe = d["LamTronTyLe"] is int l ? l : null
            };
        }

        public List<string> BienChoPhep()
            => Doc("SELECT TenBien FROM dbo.THUONG_KHOA WHERE IsActived = 1 AND LaBien = 1 AND TenBien IS NOT NULL", CommandType.Text).Select(x => (string)x["TenBien"]!).ToList();
        #endregion

        #region IBonusCalculationEngine
        public KetQuaTinhThuong Tinh(YeuCauTinhThuong yc)
        {
            var ct = yc.CongThucGiaLap ?? LayCongThuc(yc.Ma, yc.Ngay, yc.DuAnId) ?? throw new BieuThucLoi("Chưa có công thức hiệu lực cho mã «" + yc.Ma + "» tại ngày " + yc.Ngay.ToString("dd/MM/yyyy") + ".");
            var bt = ThuongBieuThuc.PhanTich(ct.BieuThuc, BienChoPhep());
            var bo = LayBo(yc.Ngay, yc.DuAnId, yc.GiaLap);
            var thamSo = bo.Values.Where(x => x.TenBien != null && x.So.HasValue).ToDictionary(x => x.TenBien!, x => x.So!.Value, StringComparer.OrdinalIgnoreCase);
            var cl = CHIENLUOC.FirstOrDefault(x => x.Ma == ct.CachChia) ?? throw new BieuThucLoi("Cách chia không hợp lệ: " + ct.CachChia);
            var ra = cl.Chia(yc.Quy, yc.Nguoi, bt, ct, thamSo);
            return new KetQuaTinhThuong
            {
                Quy = yc.Quy, CongThuc = ct, Nguoi = ra, TongTien = ra.Sum(x => x.SoTien),
                ThamSo = bo.Values.Where(x => bt.BienDung.Contains(x.TenBien ?? "", StringComparer.OrdinalIgnoreCase) || x.Nguon == "GIALAP").ToList()
            };
        }
        #endregion

        #region API
        public BaseResponse<object> ThamSo(JsonElement r)
        {
            try
            {
                var lenh = (Str(r, "Lenh") ?? "DOC").ToUpperInvariant();
                if (!new[] { "DOC", "BO", "DAT", "HUY", "LS", "PHUCHOI" }.Contains(lenh)) throw new Exception("Lệnh không hợp lệ.");
                return Ok(GoiSp("dbo.sp_THUONG_ThamSo", lenh, r.GetRawText()));
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> Chot(JsonElement r)
        {
            try
            {
                var lenh = (Str(r, "Lenh") ?? "DOC").ToUpperInvariant();
                if (lenh != "DOC" && lenh != "MOKHOA") throw new Exception("Lệnh không hợp lệ.");
                return Ok(GoiSp("dbo.sp_THUONG_Chot", lenh, r.GetRawText()));
            }
            catch (Exception ex) { return Loi(ex); }
        }

        // 12/12/2026 đợt 10 — giải ngân phần thưởng giữ lại (quyền + điều kiện kiểm ở SQL)
        public BaseResponse<object> GiuLai(JsonElement r)
        {
            try
            {
                var lenh = (Str(r, "Lenh") ?? "DOC").ToUpperInvariant();
                if (!new[] { "DOC", "GIAINGAN", "KHONGTRA", "HOANTAC" }.Contains(lenh)) throw new Exception("Lệnh không hợp lệ.");
                var da = Gid(r, "DuAnId") ?? throw new Exception("Thiếu dự án.");
                return Ok(MoDong(Doc("dbo.sp_THUONG_GiuLai", CommandType.StoredProcedure, ("@iLenh", lenh), ("@iDuAnId", da), ("@iJson", r.GetRawText()), ("@iUserName", Nguoi)).FirstOrDefault()));
            }
            catch (Exception ex) { return Loi(ex); }
        }

        // 12/12/2026 đợt 12 — giả lập chi thưởng dự án theo cấp + thẩm quyền quản lý (CHỈ ĐỌC)
        public BaseResponse<object> GiaLapDuAn(JsonElement r)
        {
            try
            {
                var lenh = (Str(r, "Lenh") ?? "QUYEN").ToUpperInvariant();
                if (lenh != "QUYEN" && lenh != "CHAY") throw new Exception("Lệnh không hợp lệ.");
                return Ok(GoiSp("dbo.sp_THUONG_GiaLapDuAn", lenh, r.GetRawText()));
            }
            catch (Exception ex) { return Loi(ex); }
        }

        /// <summary>Kiểm công thức: cú pháp + danh sách trắng + mọi ca thử. Không ghi.</summary>
        private (bool Dat, List<string> BienDung, List<object> Ca) KiemCongThuc(ThuongCongThucDung ct, JsonElement caThu)
        {
            var bt = ThuongBieuThuc.PhanTich(ct.BieuThuc, BienChoPhep());
            var cl = CHIENLUOC.FirstOrDefault(x => x.Ma == ct.CachChia) ?? throw new BieuThucLoi("Cách chia phải là TRONGSO hoặc TRUCTIEP.");
            var ca = new List<object>(); bool dat = true; int i = 0;
            if (caThu.ValueKind != JsonValueKind.Array || caThu.GetArrayLength() == 0) throw new BieuThucLoi("Cần ít nhất một ca thử.");
            foreach (var c in caThu.EnumerateArray())
            {
                i++;
                try
                {
                    if (c.TryGetProperty("Nguoi", out var ng) && ng.ValueKind == JsonValueKind.Array)
                    {
                        var vao = ng.EnumerateArray().Select((n, j) => new ThuongNguoiVao { Ma = (j + 1).ToString(), Bien = BangSoTu(n) }).ToList();
                        var ra = cl.Chia(Dec(c, "Quy") ?? 0, vao, bt, ct, BangSo(c, "ThamSo"));
                        var mong = c.TryGetProperty("KetQua", out var kq) && kq.ValueKind == JsonValueKind.Array ? kq.EnumerateArray().Select(x => x.GetDecimal()).ToList() : new List<decimal>();
                        var ok = mong.Count == ra.Count && mong.Zip(ra, (a, b) => a == b.SoTien).All(x => x);
                        dat &= ok; ca.Add(new { Ca = i, Dat = ok, MongDoi = mong, KetQua = ra.Select(x => x.SoTien).ToList() });
                    }
                    else
                    {
                        var cb = new List<string>();
                        var v = ChiaChung.Tien(ThuongBieuThuc.Tinh(bt, BangSo(c, "Bien"), cb), ct.LamTron);
                        var mong = Dec(c, "KetQua");
                        var ok = mong.HasValue && mong.Value == v;
                        dat &= ok; ca.Add(new { Ca = i, Dat = ok, MongDoi = mong, KetQua = v, CanhBao = cb });
                    }
                }
                catch (BieuThucLoi ex) { dat = false; ca.Add(new { Ca = i, Dat = false, Loi = ex.Message }); }
            }
            return (dat, bt.BienDung.ToList(), ca);
        }
        private static Dictionary<string, decimal> BangSoTu(JsonElement o)
        {
            var d = new Dictionary<string, decimal>(StringComparer.OrdinalIgnoreCase);
            if (o.ValueKind == JsonValueKind.Object) foreach (var p in o.EnumerateObject()) if (p.Value.ValueKind == JsonValueKind.Number) d[p.Name] = p.Value.GetDecimal();
            return d;
        }
        private static ThuongCongThucDung DocCongThuc(JsonElement r) => new()
        {
            Ma = (Str(r, "Ma") ?? "THU").ToUpperInvariant(), BieuThuc = Str(r, "BieuThuc") ?? "", CachChia = (Str(r, "CachChia") ?? "TRONGSO").ToUpperInvariant(),
            LamTron = (int)(Dec(r, "LamTron") ?? 0), DonLe = Str(r, "DonLe") is "true" or "1", LamTronTyLe = Dec(r, "LamTronTyLe") is decimal l ? (int)l : null, Nguon = "GIALAP"
        };

        public BaseResponse<object> Kiem(JsonElement r)
        {
            try
            {
                if (Quyen(null) < 1) throw new Exception("Bạn không có quyền xem chính sách thưởng.");
                try
                {
                    var (dat, bien, ca) = KiemCongThuc(DocCongThuc(r), r.TryGetProperty("CaThu", out var c) ? c : default);
                    return Ok(new { Dat = dat, BienDung = bien, Ca = ca });
                }
                catch (BieuThucLoi ex) { return Ok(new { Dat = false, Loi = ex.Message }); }
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> CongThuc(JsonElement r)
        {
            try
            {
                var lenh = (Str(r, "Lenh") ?? "DOC").ToUpperInvariant();
                if (lenh == "LUU")
                {
                    // BE kiểm trước (SP không tự chạy biểu thức được) → gửi BienDungJson + CaThuJson + DaKiem
                    var ct = DocCongThuc(r);
                    var caThu = r.TryGetProperty("CaThu", out var c) ? c : default;
                    var (dat, bien, ca) = KiemCongThuc(ct, caThu);
                    if (!dat) return Ok(new { Dat = false, Ca = ca, Loi = "Có ca thử không đạt — chưa lưu." });
                    var json = JsonSerializer.Serialize(new
                    {
                        ct.Ma, Ten = Str(r, "Ten"), PhamVi = Str(r, "PhamVi") ?? "HETHONG", PhamViId = Str(r, "PhamViId"), ct.BieuThuc, ct.CachChia, ct.LamTron,
                        DonLe = ct.DonLe, ct.LamTronTyLe, BienDungJson = bien, CaThuJson = JsonSerializer.Deserialize<JsonElement>(caThu.GetRawText()),
                        HieuLucTu = Str(r, "HieuLucTu"), LyDo = Str(r, "LyDo"), DaKiem = true
                    });
                    return Ok(new { Dat = true, Ca = ca, Luu = GoiSp("dbo.sp_THUONG_CongThuc", "LUU", json) });
                }
                if (!new[] { "DOC", "DUYET", "NGUNG" }.Contains(lenh)) throw new Exception("Lệnh không hợp lệ.");
                return Ok(GoiSp("dbo.sp_THUONG_CongThuc", lenh, r.GetRawText()));
            }
            catch (BieuThucLoi ex) { return Ok(new { Dat = false, Loi = ex.Message }); }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> GiaLap(JsonElement r)
        {
            try
            {
                var duAnId = Gid(r, "DuAnId");
                if (Quyen(duAnId) < 1) throw new Exception("Bạn không có quyền xem chính sách thưởng.");
                var yc = new YeuCauTinhThuong
                {
                    Ma = (Str(r, "Ma") ?? "").ToUpperInvariant(), Ngay = DateTime.TryParse(Str(r, "Ngay"), CultureInfo.InvariantCulture, DateTimeStyles.None, out var n) ? n : DateTime.Today,
                    DuAnId = duAnId, Quy = Dec(r, "Quy") ?? 0, GiaLap = BangSo(r, "GiaLap"),
                    CongThucGiaLap = r.TryGetProperty("CongThuc", out var ctj) && ctj.ValueKind == JsonValueKind.Object ? DocCongThuc(ctj) : null,
                    Nguoi = r.TryGetProperty("Nguoi", out var ng) && ng.ValueKind == JsonValueKind.Array
                        ? ng.EnumerateArray().Select((x, i) => new ThuongNguoiVao { Ma = Str(x, "Ma") ?? (i + 1).ToString(), Bien = x.TryGetProperty("Bien", out var b) ? BangSoTu(b) : new() }).ToList()
                        : new()
                };
                // giả lập: hiện tại (không đè) + giả lập (đè) để so — đều chỉ đọc
                var hienTai = Tinh(new YeuCauTinhThuong { Ma = yc.Ma, Ngay = yc.Ngay, DuAnId = yc.DuAnId, Quy = yc.Quy, Nguoi = yc.Nguoi });
                var giaLap = Tinh(yc);
                return Ok(new { HienTai = hienTai, GiaLap = giaLap, ChenhLech = giaLap.TongTien - hienTai.TongTien });
            }
            catch (BieuThucLoi ex) { return Ok(new { Loi = ex.Message }); }
            catch (Exception ex) { return Loi(ex); }
        }
        #endregion
    }
}
