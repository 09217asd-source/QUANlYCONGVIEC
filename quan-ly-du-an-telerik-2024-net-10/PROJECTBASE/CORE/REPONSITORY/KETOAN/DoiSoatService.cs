using AutoDependencyRegistration.Attributes;
using ENCRYPT;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using MODELS;
using MODELS.TAICHINH.QUANLYTHU.Requests;
using REPONSITORY.TAICHINH.QUANLYTHU;
using System;
using System.Collections.Generic;
using System.Data;
using System.Globalization;
using System.Linq;
using System.Security.Cryptography;
using System.Text;

namespace REPONSITORY.KETOAN
{
    // ===== Phase 17 (30/11/2026): ĐỐI SOÁT SAO KÊ NGÂN HÀNG → PHIẾU THU NHÁP =====
    // Khớp nội dung CK với mã VietQR in ra (sb-vietqr.js): "TT HD <số HĐ>" (hóa đơn bán ra) / "TT <số hợp đồng> DOT <n>" (đợt thanh toán),
    // không khớp chữ thì gợi ý theo số tiền. Tạo phiếu thu bằng QUANLYTHUService.Insert (nháp — kế toán duyệt mới ghi sổ Nợ 112 / Có 131).
    // Khớp đợt → gắn phiếu vào hợp đồng + cấn trừ đợt (sp_KT_THUTRUOC_*). Giao dịch đã xử lý lưu ở KT_SAOKE_GIAODICH (chống trùng).
    public class SaoKeDong
    {
        public int I { get; set; }
        public DateTime? Ngay { get; set; }
        public decimal SoTien { get; set; }
        public string? NoiDung { get; set; }
        public string? SoGiaoDich { get; set; }
        // khi ghi
        public string? HanhDong { get; set; }        // THU | BOQUA
        public Guid? DuAnId { get; set; }
        public Guid? HoaDonId { get; set; }
        public Guid? DotThanhToanId { get; set; }
        public string? GhiChu { get; set; }
    }
    public class SaoKeRequest
    {
        public Guid? TaiKhoanChuyenId { get; set; }
        public List<SaoKeDong> Dong { get; set; } = new();
    }

    public interface IDoiSoatService
    {
        BaseResponse<object> GoiY(SaoKeRequest r);
        BaseResponse<object> Ghi(SaoKeRequest r);
    }

    [RegisterClassAsTransient]
    public class DoiSoatService : IDoiSoatService
    {
        private readonly IEncryptDecrypt _enc;
        private readonly IConfiguration _config;
        private readonly IHttpContextAccessor _ctx;
        private readonly IQUANLYTHUService _thu;
        public DoiSoatService(IEncryptDecrypt enc, IConfiguration config, IHttpContextAccessor ctx, IQUANLYTHUService thu) { _enc = enc; _config = config; _ctx = ctx; _thu = thu; }
        private string Nguoi => _ctx.HttpContext?.User?.Identity?.Name ?? "";

        #region ADO
        private SqlConnection Mo() { var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext"))); cn.Open(); return cn; }
        private static object Db(object? v) => v ?? DBNull.Value;
        private List<Dictionary<string, object?>> Doc(string sql, params (string, object?)[] p)
        {
            using var cn = Mo(); using var cmd = new SqlCommand(sql, cn) { CommandTimeout = 120 };
            foreach (var (t, g) in p) cmd.Parameters.AddWithValue(t, Db(g));
            using var rd = cmd.ExecuteReader(); var ds = new List<Dictionary<string, object?>>();
            while (rd.Read()) { var d = new Dictionary<string, object?>(StringComparer.Ordinal); for (int i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i); ds.Add(d); }
            return ds;
        }
        private void Chay(string sql, CommandType kieu, params (string, object?)[] p)
        {
            using var cn = Mo(); using var cmd = new SqlCommand(sql, cn) { CommandTimeout = 120, CommandType = kieu };
            foreach (var (t, g) in p) cmd.Parameters.AddWithValue(t, Db(g));
            cmd.ExecuteNonQuery();
        }
        private static string LoiSql(Exception ex) => ex is SqlException s ? s.Errors.Cast<SqlError>().FirstOrDefault()?.Message ?? s.Message : ex.Message;
        private static Guid? G(object? o) => o is Guid g ? g : null;
        private static decimal M(object? o) => o == null ? 0 : Convert.ToDecimal(o, CultureInfo.InvariantCulture);
        private static string S(object? o) => o?.ToString() ?? "";
        #endregion

        // Chuẩn hóa so khớp: bỏ dấu, chữ hoa, chỉ giữ A-Z 0-9 (ngân hàng hay đổi/bỏ khoảng trắng, dấu câu).
        public static string ChuanHoa(string? s)
        {
            if (string.IsNullOrEmpty(s)) return "";
            var t = s.Replace('đ', 'd').Replace('Đ', 'D').Normalize(NormalizationForm.FormD);
            var sb = new StringBuilder(t.Length);
            foreach (var ch in t)
            {
                if (CharUnicodeInfo.GetUnicodeCategory(ch) == UnicodeCategory.NonSpacingMark) continue;
                var u = char.ToUpperInvariant(ch);
                if ((u >= 'A' && u <= 'Z') || (u >= '0' && u <= '9')) sb.Append(u);
            }
            return sb.ToString();
        }
        // Có chứa khóa, và ký tự ngay sau khóa không phải chữ số (tránh "DOT1" khớp "DOT12", "HD12" khớp "HD123").
        private static bool Chua(string van, string khoa)
        {
            if (khoa.Length < 4) return false;
            for (int i = van.IndexOf(khoa, StringComparison.Ordinal); i >= 0; i = van.IndexOf(khoa, i + 1, StringComparison.Ordinal))
            {
                int sau = i + khoa.Length;
                if (sau >= van.Length || !char.IsDigit(van[sau])) return true;
            }
            return false;
        }
        public static string KhoaTrung(DateTime ngay, decimal tien, string? soGd, string? noiDung)
        {
            var s = ngay.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture) + "|" + tien.ToString("0.##", CultureInfo.InvariantCulture) + "|" + (soGd ?? "").Trim() + "|" + (noiDung ?? "").Trim();
            return Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(s)));
        }

        private class UngVien
        {
            public string Loai = ""; public string MoTa = ""; public string Khoa = ""; public decimal ConPhaiThu;
            public Guid? DuAnId; public string? TenDuAn; public Guid? HoaDonId; public Guid? HopDongId; public Guid? DotId; public string? DoiTac;
        }
        private List<UngVien> NapUngVien()
        {
            var ds = new List<UngVien>();
            // Đợt thanh toán chưa thanh toán xong — còn phải thu = số tiền − đã cấn trừ (phase 16)
            foreach (var d in Doc(@"SELECT d.Id, d.SoDot, d.TenDot, h.Id AS HopDongId, h.SoHopDong, h.DuAnId, a.TenDuAn,
                    ISNULL(d.SoTien,0) - ISNULL((SELECT SUM(k.SoTien) FROM dbo.KT_HOPDONG_THUTRUOC k WHERE k.DotThanhToanId = d.Id AND k.IsDeleted = 0),0) AS ConLai
                FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN d JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = d.HopDongId
                LEFT JOIN dbo.DUAN_QUANLYDUAN a ON a.Id = h.DuAnId
                WHERE ISNULL(d.IsDeleted,0) = 0 AND ISNULL(h.IsDeleted,0) = 0 AND ISNULL(d.DaThanhToan,0) = 0"))
            {
                var so = ChuanHoa(S(d["SoHopDong"]));
                ds.Add(new UngVien
                {
                    Loai = "DOT", Khoa = so.Length > 0 && d["SoDot"] != null ? so + "DOT" + Convert.ToInt32(d["SoDot"]) : "",
                    MoTa = "HĐ " + S(d["SoHopDong"]) + " · Đợt " + S(d["SoDot"]) + (string.IsNullOrWhiteSpace(S(d["TenDot"])) ? "" : " — " + S(d["TenDot"])),
                    ConPhaiThu = M(d["ConLai"]), DuAnId = G(d["DuAnId"]), TenDuAn = S(d["TenDuAn"]), HopDongId = G(d["HopDongId"]), DotId = G(d["Id"])
                });
            }
            // Hóa đơn bán ra đã có số (không hủy) — còn phải thu = tổng − đã nhận qua đối soát
            foreach (var h in Doc(@"SELECT h.Id, h.SoHoaDon, h.KyHieu, h.DoiTac, h.DuAnId, a.TenDuAn, h.TongThanhToan, h.ChungTuGocType, h.ChungTuGocId,
                    h.TongThanhToan - ISNULL((SELECT SUM(g.SoTien) FROM dbo.KT_SAOKE_GIAODICH g WHERE g.HoaDonId = h.Id AND g.TrangThai = 'THU'),0) AS ConLai
                FROM dbo.KT_HOADON h LEFT JOIN dbo.DUAN_QUANLYDUAN a ON a.Id = h.DuAnId
                WHERE h.IsDeleted = 0 AND h.Loai = 'RA' AND ISNULL(h.TrangThai,N'') NOT IN (N'Hủy', N'Huy') AND NULLIF(LTRIM(h.SoHoaDon),'') IS NOT NULL"))
            {
                var uv = new UngVien
                {
                    Loai = "HOADON", Khoa = "HD" + ChuanHoa(S(h["SoHoaDon"])), MoTa = "HĐ " + S(h["KyHieu"]) + " số " + S(h["SoHoaDon"]) + (string.IsNullOrWhiteSpace(S(h["DoiTac"])) ? "" : " — " + S(h["DoiTac"])),
                    ConPhaiThu = M(h["ConLai"]), DuAnId = G(h["DuAnId"]), TenDuAn = S(h["TenDuAn"]), HoaDonId = G(h["Id"]), DoiTac = S(h["DoiTac"])
                };
                if (S(h["ChungTuGocType"]) == "DOTTHANHTOAN" && G(h["ChungTuGocId"]) is Guid dotId)
                {
                    var dot = ds.FirstOrDefault(x => x.DotId == dotId);
                    if (dot != null) { uv.DotId = dot.DotId; uv.HopDongId = dot.HopDongId; uv.ConPhaiThu = Math.Min(uv.ConPhaiThu, dot.ConPhaiThu); }
                }
                ds.Add(uv);
            }
            return ds;
        }

        public BaseResponse<object> GoiY(SaoKeRequest r)
        {
            try
            {
                var dong = (r.Dong ?? new()).Where(x => x.SoTien > 0 && x.Ngay.HasValue).ToList();
                if (dong.Count == 0) throw new Exception("Không có dòng tiền vào hợp lệ (cần ngày giao dịch và số tiền > 0).");
                if (dong.Count > 2000) throw new Exception("Tối đa 2.000 dòng mỗi lần.");
                var uv = NapUngVien();
                var khoa = dong.ToDictionary(x => x.I, x => KhoaTrung(x.Ngay!.Value, x.SoTien, x.SoGiaoDich, x.NoiDung));
                var daCo = new Dictionary<string, Dictionary<string, object?>>();
                foreach (var lo in khoa.Values.Distinct().Chunk(500))
                {
                    var thamSo = lo.Select((k, i) => ("@k" + i, (object?)k)).ToArray();
                    foreach (var x in Doc("SELECT g.KhoaTrung, g.TrangThai, p.SoPhieu, CONVERT(varchar(10), g.NgayTao, 103) AS Ngay FROM dbo.KT_SAOKE_GIAODICH g LEFT JOIN dbo.TAICHINH_QUANLYTHU p ON p.Id = g.PhieuThuId WHERE g.KhoaTrung IN (" + string.Join(",", thamSo.Select(t => t.Item1)) + ")", thamSo))
                        daCo[S(x["KhoaTrung"]).Trim()] = x;
                }
                var kq = dong.Select(d =>
                {
                    var nd = ChuanHoa(d.NoiDung);
                    var chu = uv.Where(u => u.Khoa.Length > 0 && Chua(nd, u.Khoa)).OrderBy(u => u.Loai == "DOT" ? 0 : 1).ToList();
                    UngVien? chon = null; string doTin = "";
                    if (chu.Count > 0) { chon = chu.FirstOrDefault(u => u.ConPhaiThu == d.SoTien) ?? chu[0]; doTin = "NOIDUNG"; }
                    else
                    {
                        var tien = uv.Where(u => u.ConPhaiThu > 0 && u.ConPhaiThu == d.SoTien).ToList();
                        // hóa đơn sinh từ đợt và chính đợt đó là cùng một khoản → chỉ tính 1
                        tien = tien.Where(u => !(u.Loai == "DOT" && tien.Any(h => h.Loai == "HOADON" && h.DotId == u.DotId))).ToList();
                        if (tien.Count == 1) { chon = tien[0]; doTin = "SOTIEN"; }
                    }
                    daCo.TryGetValue(khoa[d.I], out var da);
                    return new
                    {
                        d.I, KhoaTrung = khoa[d.I],
                        DaXuLy = da == null ? null : new { TrangThai = S(da["TrangThai"]), SoPhieu = S(da["SoPhieu"]), Ngay = S(da["Ngay"]) },
                        Khop = chon == null ? null : new { chon.Loai, DoTin = doTin, chon.MoTa, chon.DuAnId, chon.TenDuAn, chon.HoaDonId, chon.HopDongId, DotThanhToanId = chon.DotId, chon.ConPhaiThu, LechTien = d.SoTien - chon.ConPhaiThu }
                    };
                }).ToList();
                var duAn = Doc("SELECT Id, MaDuAn, TenDuAn FROM dbo.DUAN_QUANLYDUAN WHERE ISNULL(IsDeleted,0) = 0 ORDER BY TenDuAn")
                    .Select(x => new { Id = G(x["Id"]), Ten = (string.IsNullOrWhiteSpace(S(x["MaDuAn"])) ? "" : S(x["MaDuAn"]) + " — ") + S(x["TenDuAn"]) }).ToList();
                return new() { Data = new { Dong = kq, DuAn = duAn } };
            }
            catch (Exception ex) { return new() { Error = true, Message = LoiSql(ex) }; }
        }

        public BaseResponse<object> Ghi(SaoKeRequest r)
        {
            try
            {
                var dong = (r.Dong ?? new()).Where(x => x.SoTien > 0 && x.Ngay.HasValue && (x.HanhDong == "THU" || x.HanhDong == "BOQUA")).ToList();
                if (dong.Count == 0) throw new Exception("Chưa chọn dòng nào để xử lý.");
                Dictionary<string, object?>? tk = null;
                if (r.TaiKhoanChuyenId.HasValue)
                    tk = Doc("SELECT Id, NganHangId, SoTaiKhoan FROM dbo.DM_TAIKHOANCHUYEN WHERE Id = @id AND ISNULL(IsDeleted,0) = 0", ("@id", r.TaiKhoanChuyenId)).FirstOrDefault()
                         ?? throw new Exception("Tài khoản nhận không hợp lệ.");
                var uv = NapUngVien();
                var ketQua = new List<object>(); int soThu = 0, soBoQua = 0; decimal tong = 0;
                foreach (var d in dong)
                {
                    var ngay = d.Ngay!.Value.Date; var k = KhoaTrung(ngay, d.SoTien, d.SoGiaoDich, d.NoiDung);
                    try
                    {
                        if (Doc("SELECT 1 x FROM dbo.KT_SAOKE_GIAODICH WHERE KhoaTrung = @k", ("@k", k)).Count > 0) throw new Exception("Giao dịch đã xử lý trước đó.");
                        if (d.HanhDong == "BOQUA")
                        {
                            Chay(@"INSERT INTO dbo.KT_SAOKE_GIAODICH (Id, KhoaTrung, NgayGiaoDich, SoTien, NoiDung, SoGiaoDich, TaiKhoanChuyenId, TrangThai, GhiChu, NguoiTao)
                                   VALUES (NEWID(), @k, @ngay, @tien, @nd, @gd, @tk, 'BOQUA', @gc, @u)", CommandType.Text,
                                 ("@k", k), ("@ngay", ngay), ("@tien", d.SoTien), ("@nd", Cat(d.NoiDung, 500)), ("@gd", Cat(d.SoGiaoDich, 100)), ("@tk", r.TaiKhoanChuyenId), ("@gc", Cat(d.GhiChu, 500)), ("@u", Nguoi));
                            soBoQua++; ketQua.Add(new { d.I, Ok = true, ThongBao = "Đã đánh dấu bỏ qua" }); continue;
                        }
                        var dot = d.DotThanhToanId.HasValue ? uv.FirstOrDefault(x => x.Loai == "DOT" && x.DotId == d.DotThanhToanId) : null;
                        var hd = d.HoaDonId.HasValue ? uv.FirstOrDefault(x => x.Loai == "HOADON" && x.HoaDonId == d.HoaDonId) : null;
                        if (d.DotThanhToanId.HasValue && dot == null) throw new Exception("Đợt thanh toán đã thanh toán đủ hoặc không còn.");
                        var duAnId = dot?.DuAnId ?? hd?.DuAnId ?? d.DuAnId;
                        if (!duAnId.HasValue) throw new Exception("Chọn dự án cho phiếu thu.");
                        var hdRow = hd == null ? null : Doc("SELECT KyHieu, SoHoaDon, NgayLap FROM dbo.KT_HOADON WHERE Id = @id", ("@id", hd.HoaDonId)).FirstOrDefault();
                        var soHopDong = dot?.HopDongId != null ? S(Doc("SELECT SoHopDong FROM dbo.DUAN_QUANLYDUAN_HOPDONG WHERE Id = @id", ("@id", dot.HopDongId)).FirstOrDefault()?["SoHopDong"]) : null;
                        var noiDung = "Thu chuyển khoản" + (dot != null ? " — " + dot.MoTa : hd != null ? " — " + hd.MoTa : "") + ": " + (d.NoiDung ?? "").Trim();
                        var req = new PostQuanLyThuRequest
                        {
                            Id = Guid.NewGuid(), DuAnId = duAnId, SoPhieu = SoPhieuMoi(ngay), NgayChungTu = ngay, TongThu = d.SoTien,
                            IsChuyenKhoan = true, IsTienMat = false, SoTienChuyenKhoan = (double)d.SoTien, SoTienMat = 0, PhuongThucThanhToan = 1, // 1 = Chuyển khoản (SYS_CONFIG.PHUONG_THUC_THANH_TOAN)
                            NoiDungThu = Cat(noiDung, 500), LyDo = Cat(noiDung, 500), NguoiNopTien = hd?.DoiTac,
                            TaiKhoanChuyenId = G(tk?["Id"]), NganHangId = G(tk?["NganHangId"]), TaiKhoanNganHang = tk == null ? null : S(tk["SoTaiKhoan"]),
                            SoGiaoDich = Cat(d.SoGiaoDich, 50), NgayGiaoDich = ngay, SoHopDong = soHopDong,
                            HoaDonKyHieu = hdRow == null ? null : S(hdRow["KyHieu"]), HoaDonSo = hdRow == null ? null : S(hdRow["SoHoaDon"]),
                            HoaDonNgay = hdRow?["NgayLap"] is DateTime nl ? nl : (DateTime?)null,
                            GuiDuyet = false
                        };
                        var ins = _thu.Insert(req);
                        if (ins.Error) throw new Exception("Không tạo được phiếu thu: " + ins.Message);
                        Chay(@"INSERT INTO dbo.KT_SAOKE_GIAODICH (Id, KhoaTrung, NgayGiaoDich, SoTien, NoiDung, SoGiaoDich, TaiKhoanChuyenId, TrangThai, PhieuThuId, DuAnId, HoaDonId, HopDongId, DotThanhToanId, GhiChu, NguoiTao)
                               VALUES (NEWID(), @k, @ngay, @tien, @nd, @gd, @tk, 'THU', @pt, @da, @hd, @hdg, @dot, @gc, @u)", CommandType.Text,
                             ("@k", k), ("@ngay", ngay), ("@tien", d.SoTien), ("@nd", Cat(d.NoiDung, 500)), ("@gd", Cat(d.SoGiaoDich, 100)), ("@tk", r.TaiKhoanChuyenId),
                             ("@pt", req.Id), ("@da", duAnId), ("@hd", hd?.HoaDonId), ("@hdg", dot?.HopDongId), ("@dot", dot?.DotId), ("@gc", Cat(d.GhiChu, 500)), ("@u", Nguoi));
                        string them = "";
                        if (dot != null)
                        {
                            try
                            {
                                Chay("dbo.sp_KT_THUTRUOC_GanPhieuThu", CommandType.StoredProcedure, ("@HopDongId", dot.HopDongId), ("@PhieuThuId", req.Id), ("@SoTien", d.SoTien), ("@GhiChu", "Đối soát sao kê"), ("@Nguoi", Nguoi));
                                var tru = Math.Min(d.SoTien, dot.ConPhaiThu);
                                if (tru > 0)
                                {
                                    Chay("dbo.sp_KT_THUTRUOC_CanTru", CommandType.StoredProcedure, ("@HopDongId", dot.HopDongId), ("@DotThanhToanId", dot.DotId), ("@SoTien", tru), ("@Ngay", ngay), ("@GhiChu", "Đối soát sao kê"), ("@Nguoi", Nguoi));
                                    dot.ConPhaiThu -= tru;
                                    them = " · cấn trừ " + tru.ToString("N0", new CultureInfo("vi-VN")) + " đ vào đợt" + (dot.ConPhaiThu <= 0 ? " (đủ — đã thanh toán)" : "");
                                }
                            }
                            catch (Exception e2) { them = " · chưa cấn trừ được đợt: " + LoiSql(e2); }
                        }
                        if (hd != null) hd.ConPhaiThu -= d.SoTien;
                        soThu++; tong += d.SoTien;
                        ketQua.Add(new { d.I, Ok = true, SoPhieu = req.SoPhieu, ThongBao = "Phiếu thu nháp " + req.SoPhieu + them });
                    }
                    catch (Exception e) { ketQua.Add(new { d.I, Ok = false, ThongBao = LoiSql(e) }); }
                }
                return new()
                {
                    Data = new
                    {
                        Dong = ketQua, SoThu = soThu, SoBoQua = soBoQua, TongThu = tong,
                        Message = "Đã tạo " + soThu + " phiếu thu nháp (" + tong.ToString("N0", new CultureInfo("vi-VN")) + " đ)" + (soBoQua > 0 ? ", bỏ qua " + soBoQua + " giao dịch" : "") + ". Duyệt phiếu ở Tài chính › Quản lý thu để ghi sổ."
                    }
                };
            }
            catch (Exception ex) { return new() { Error = true, Message = LoiSql(ex) }; }
        }

        private static string? Cat(string? s, int n) { if (string.IsNullOrWhiteSpace(s)) return null; s = s.Trim(); return s.Length > n ? s[..n] : s; }
        // Số phiếu: PT-SK-yyMMdd-001… (không trùng phiếu thu nào còn hiệu lực)
        private string SoPhieuMoi(DateTime ngay)
        {
            var dau = "PT-SK-" + ngay.ToString("yyMMdd", CultureInfo.InvariantCulture) + "-";
            var ds = Doc("SELECT SoPhieu FROM dbo.TAICHINH_QUANLYTHU WHERE SoPhieu LIKE @p AND IsDeleted = 0", ("@p", dau + "%")).Select(x => S(x["SoPhieu"])).ToHashSet();
            for (int i = 1; ; i++) { var so = dau + i.ToString("000"); if (!ds.Contains(so)) return so; }
        }
    }
}
