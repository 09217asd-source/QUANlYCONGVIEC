using AutoDependencyRegistration.Attributes;
using ENCRYPT;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using MODELS;
using System;
using System.Collections.Generic;
using System.Linq;

namespace REPONSITORY.QUANLYTAISAN
{
    // ===== BẢO TRÌ TÀI SẢN (01/12/2026) — tương đương Maintenance của Odoo; xe là một loại tài sản nên dùng chung =====
    // Bảng TS_BAOTRI_KEHOACH (định kỳ) + TS_BAOTRI_PHIEU (phiếu bảo trì / sửa chữa), FK THONGTINTAISAN.Id, TAIKHOAN.Id.
    // Đóng phiếu định kỳ (TrangThai 2) → kế hoạch tự dời NgayKeTiep = ngày hoàn thành + chu kỳ.
    public class BaoTriRequest
    {
        public Guid? Id { get; set; }
        public Guid? TaiSanId { get; set; }
        public Guid? KeHoachId { get; set; }
        public string? NoiDung { get; set; }
        public int? ChuKy { get; set; }
        public string? DonViChuKy { get; set; }
        public DateTime? NgayKeTiep { get; set; }
        public Guid? NguoiPhuTrachId { get; set; }
        public decimal? ChiPhiDuKien { get; set; }
        public string? GhiChu { get; set; }
        public bool? IsActived { get; set; }
        // Phiếu
        public string? Loai { get; set; }
        public string? TieuDe { get; set; }
        public string? MoTa { get; set; }
        public int? MucUuTien { get; set; }
        public int? TrangThai { get; set; }
        public Guid? NguoiXuLyId { get; set; }
        public string? DonViSuaChua { get; set; }
        public decimal? ChiPhi { get; set; }
        public decimal? SoGioNgung { get; set; }
        public string? KetQua { get; set; }
        public string? TuKhoa { get; set; }
        public int? SoNgayToi { get; set; }
    }

    public interface IBaoTriTaiSanService
    {
        BaseResponse<object> TongQuan(BaoTriRequest r);
        BaseResponse<object> TaiSan(BaoTriRequest r);
        BaseResponse<object> KeHoachDs(BaoTriRequest r);
        BaseResponse<object> KeHoachLuu(BaoTriRequest r);
        BaseResponse<object> KeHoachXoa(BaoTriRequest r);
        BaseResponse<object> PhieuDs(BaoTriRequest r);
        BaseResponse<object> PhieuLuu(BaoTriRequest r);
        BaseResponse<object> PhieuChuyen(BaoTriRequest r);
        BaseResponse<object> PhieuXoa(BaoTriRequest r);
        BaseResponse<object> TaoPhieuTuKeHoach(BaoTriRequest r);
    }

    [RegisterClassAsTransient]
    public class BaoTriTaiSanService : IBaoTriTaiSanService
    {
        private readonly IHttpContextAccessor _ctx; private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config;
        public BaoTriTaiSanService(IHttpContextAccessor ctx, IEncryptDecrypt enc, IConfiguration config) { _ctx = ctx; _enc = enc; _config = config; }
        private string Nguoi => (_ctx.HttpContext?.User?.Identity?.Name ?? "system").Trim();
        private static BaseResponse<object> Ok(object? d) => new() { Data = d };
        private static BaseResponse<object> Loi(string m) => new() { Error = true, Message = m };
        private static BaseResponse<object> Loi(Exception ex) => new() { Error = true, Message = ex is SqlException s ? s.Errors.Cast<SqlError>().FirstOrDefault()?.Message ?? s.Message : ex.Message };
        private SqlConnection Mo() { var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext"))); cn.Open(); return cn; }
        private List<Dictionary<string, object?>> Doc(string sql, params (string, object?)[] p)
        {
            using var cn = Mo(); using var cmd = new SqlCommand(sql, cn) { CommandTimeout = 60 };
            foreach (var (t, g) in p) cmd.Parameters.AddWithValue(t, g ?? DBNull.Value);
            using var rd = cmd.ExecuteReader(); var l = new List<Dictionary<string, object?>>();
            while (rd.Read()) { var d = new Dictionary<string, object?>(StringComparer.OrdinalIgnoreCase); for (int i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i); l.Add(d); }
            return l;
        }
        private int Ghi(string sql, params (string, object?)[] p)
        {
            using var cn = Mo(); using var cmd = new SqlCommand(sql, cn) { CommandTimeout = 60 };
            foreach (var (t, g) in p) cmd.Parameters.AddWithValue(t, g ?? DBNull.Value);
            return cmd.ExecuteNonQuery();
        }
        private static string? Cat(string? s, int n) { s = s?.Trim(); return string.IsNullOrEmpty(s) ? null : (s.Length > n ? s[..n] : s); }
        private const string TEN_TK = "LTRIM(ISNULL({0}.HoLot,'') + ' ' + ISNULL({0}.Ten,''))";

        public BaseResponse<object> TongQuan(BaoTriRequest r)
        {
            try
            {
                var toi = r.SoNgayToi ?? 7;
                var d = Doc(@"SELECT
                    (SELECT COUNT(*) FROM dbo.TS_BAOTRI_KEHOACH k WHERE k.IsDeleted = 0 AND k.IsActived = 1 AND k.NgayKeTiep < CAST(GETDATE() AS date)) AS KeHoachQuaHan,
                    (SELECT COUNT(*) FROM dbo.TS_BAOTRI_KEHOACH k WHERE k.IsDeleted = 0 AND k.IsActived = 1 AND k.NgayKeTiep BETWEEN CAST(GETDATE() AS date) AND DATEADD(day, @n, CAST(GETDATE() AS date))) AS KeHoachSapDen,
                    (SELECT COUNT(*) FROM dbo.TS_BAOTRI_PHIEU p WHERE p.IsDeleted = 0 AND p.TrangThai IN (0,1)) AS PhieuMo,
                    (SELECT ISNULL(SUM(p.ChiPhi),0) FROM dbo.TS_BAOTRI_PHIEU p WHERE p.IsDeleted = 0 AND p.TrangThai = 2 AND YEAR(p.NgayHoanThanh) = YEAR(GETDATE())) AS ChiPhiNam,
                    (SELECT COUNT(*) FROM dbo.TS_BAOTRI_KEHOACH k WHERE k.IsDeleted = 0 AND k.IsActived = 1) AS SoKeHoach", ("@n", toi)).First();
                return Ok(d);
            }
            catch (Exception ex) { return Loi(ex); }
        }

        // Chọn tài sản (gõ để tìm theo mã / tên)
        public BaseResponse<object> TaiSan(BaoTriRequest r)
        {
            try
            {
                var k = "%" + (r.TuKhoa ?? "").Trim() + "%";
                return Ok(Doc(@"SELECT TOP 50 Id, MaTaiSan, TenTaiSan FROM dbo.THONGTINTAISAN
                                WHERE ISNULL(IsDeleted,0) = 0 AND (MaTaiSan LIKE @k OR TenTaiSan LIKE @k) ORDER BY TenTaiSan", ("@k", k)));
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> KeHoachDs(BaoTriRequest r)
        {
            try
            {
                var rows = Doc($@"SELECT k.Id, k.TaiSanId, ts.MaTaiSan, ts.TenTaiSan, k.NoiDung, k.ChuKy, k.DonViChuKy, k.NgayKeTiep, k.NguoiPhuTrachId,
                        {string.Format(TEN_TK, "t")} AS NguoiPhuTrach, k.ChiPhiDuKien, k.GhiChu, k.IsActived,
                        DATEDIFF(day, CAST(GETDATE() AS date), k.NgayKeTiep) AS ConNgay,
                        (SELECT COUNT(*) FROM dbo.TS_BAOTRI_PHIEU p WHERE p.KeHoachId = k.Id AND p.IsDeleted = 0 AND p.TrangThai IN (0,1)) AS PhieuMo
                    FROM dbo.TS_BAOTRI_KEHOACH k JOIN dbo.THONGTINTAISAN ts ON ts.Id = k.TaiSanId LEFT JOIN dbo.TAIKHOAN t ON t.Id = k.NguoiPhuTrachId
                    WHERE k.IsDeleted = 0 AND (@ts IS NULL OR k.TaiSanId = @ts) ORDER BY k.IsActived DESC, k.NgayKeTiep", ("@ts", r.TaiSanId));
                return Ok(rows);
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> KeHoachLuu(BaoTriRequest r)
        {
            try
            {
                if (r.TaiSanId == null) return Loi("Chọn tài sản.");
                if (string.IsNullOrWhiteSpace(r.NoiDung)) return Loi("Nhập nội dung bảo trì.");
                if ((r.ChuKy ?? 0) <= 0) return Loi("Chu kỳ phải lớn hơn 0.");
                if (r.NgayKeTiep == null) return Loi("Nhập ngày bảo trì kế tiếp.");
                var dv = string.Equals(r.DonViChuKy, "N", StringComparison.OrdinalIgnoreCase) ? "N" : "T";
                if (r.Id == null || r.Id == Guid.Empty)
                {
                    var id = Guid.NewGuid();
                    Ghi(@"INSERT dbo.TS_BAOTRI_KEHOACH (Id, TaiSanId, NoiDung, ChuKy, DonViChuKy, NgayKeTiep, NguoiPhuTrachId, ChiPhiDuKien, GhiChu, IsActived, NgayTao, NguoiTao, IsDeleted)
                          VALUES (@id, @ts, @nd, @ck, @dv, @nk, @pt, @cp, @gc, ISNULL(@act,1), GETDATE(), @u, 0)",
                        ("@id", id), ("@ts", r.TaiSanId), ("@nd", Cat(r.NoiDung, 500)), ("@ck", r.ChuKy), ("@dv", dv), ("@nk", r.NgayKeTiep.Value.Date), ("@pt", r.NguoiPhuTrachId),
                        ("@cp", r.ChiPhiDuKien), ("@gc", Cat(r.GhiChu, 1000)), ("@act", r.IsActived), ("@u", Nguoi));
                    return Ok(new { Id = id });
                }
                var n = Ghi(@"UPDATE dbo.TS_BAOTRI_KEHOACH SET TaiSanId = @ts, NoiDung = @nd, ChuKy = @ck, DonViChuKy = @dv, NgayKeTiep = @nk, NguoiPhuTrachId = @pt,
                                ChiPhiDuKien = @cp, GhiChu = @gc, IsActived = ISNULL(@act, IsActived), NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @id AND IsDeleted = 0",
                    ("@id", r.Id), ("@ts", r.TaiSanId), ("@nd", Cat(r.NoiDung, 500)), ("@ck", r.ChuKy), ("@dv", dv), ("@nk", r.NgayKeTiep.Value.Date), ("@pt", r.NguoiPhuTrachId),
                    ("@cp", r.ChiPhiDuKien), ("@gc", Cat(r.GhiChu, 1000)), ("@act", r.IsActived), ("@u", Nguoi));
                return n == 0 ? Loi("Không tìm thấy kế hoạch.") : Ok(new { r.Id });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> KeHoachXoa(BaoTriRequest r)
        {
            try
            {
                if (r.Id == null) return Loi("Thiếu kế hoạch.");
                var n = Ghi("UPDATE dbo.TS_BAOTRI_KEHOACH SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @id AND IsDeleted = 0", ("@id", r.Id), ("@u", Nguoi));
                return n == 0 ? Loi("Không tìm thấy kế hoạch.") : Ok(new { r.Id });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> PhieuDs(BaoTriRequest r)
        {
            try
            {
                var k = "%" + (r.TuKhoa ?? "").Trim() + "%";
                var rows = Doc($@"SELECT TOP 1000 p.Id, p.SoPhieu, p.TaiSanId, ts.MaTaiSan, ts.TenTaiSan, p.KeHoachId, p.Loai, p.TieuDe, p.MoTa, p.MucUuTien, p.TrangThai,
                        p.NgayYeuCau, p.NgayBatDau, p.NgayHoanThanh, p.SoGioNgung, p.NguoiXuLyId, {string.Format(TEN_TK, "t")} AS NguoiXuLy, p.DonViSuaChua, p.ChiPhi, p.KetQua,
                        p.NgayTao, p.NguoiTao
                    FROM dbo.TS_BAOTRI_PHIEU p JOIN dbo.THONGTINTAISAN ts ON ts.Id = p.TaiSanId LEFT JOIN dbo.TAIKHOAN t ON t.Id = p.NguoiXuLyId
                    WHERE p.IsDeleted = 0 AND (@tt IS NULL OR p.TrangThai = @tt OR (@tt = 9 AND p.TrangThai IN (0,1))) AND (@ts IS NULL OR p.TaiSanId = @ts)
                      AND (@kk = '%%' OR p.SoPhieu LIKE @kk OR p.TieuDe LIKE @kk OR ts.TenTaiSan LIKE @kk OR ts.MaTaiSan LIKE @kk)
                    ORDER BY CASE WHEN p.TrangThai IN (0,1) THEN 0 ELSE 1 END, p.MucUuTien DESC, p.NgayYeuCau DESC",
                    ("@tt", r.TrangThai), ("@ts", r.TaiSanId), ("@kk", k));
                return Ok(rows);
            }
            catch (Exception ex) { return Loi(ex); }
        }

        private string SoPhieuMoi()
        {
            var dau = "BT" + DateTime.Now.ToString("yyMM") + "-";
            var cuoi = Doc("SELECT MAX(SoPhieu) M FROM dbo.TS_BAOTRI_PHIEU WHERE SoPhieu LIKE @d", ("@d", dau + "%")).First()["M"]?.ToString();
            var so = cuoi != null && int.TryParse(cuoi[dau.Length..], out var x) ? x + 1 : 1;
            return dau + so.ToString("000");
        }

        public BaseResponse<object> PhieuLuu(BaoTriRequest r)
        {
            try
            {
                if (r.TaiSanId == null) return Loi("Chọn tài sản.");
                if (string.IsNullOrWhiteSpace(r.TieuDe)) return Loi("Nhập tiêu đề phiếu.");
                var loai = string.Equals(r.Loai, "DINHKY", StringComparison.OrdinalIgnoreCase) ? "DINHKY" : "SUACHUA";
                var ut = Math.Clamp(r.MucUuTien ?? 2, 1, 4);
                if (r.ChiPhi < 0) return Loi("Chi phí không được âm.");
                if (r.Id == null || r.Id == Guid.Empty)
                {
                    var id = Guid.NewGuid(); var so = SoPhieuMoi();
                    Ghi(@"INSERT dbo.TS_BAOTRI_PHIEU (Id, SoPhieu, TaiSanId, KeHoachId, Loai, TieuDe, MoTa, MucUuTien, TrangThai, NgayYeuCau, NguoiXuLyId, DonViSuaChua, ChiPhi, NgayTao, NguoiTao, IsDeleted)
                          VALUES (@id, @so, @ts, @kh, @l, @td, @mt, @ut, 0, GETDATE(), @xl, @dv, @cp, GETDATE(), @u, 0)",
                        ("@id", id), ("@so", so), ("@ts", r.TaiSanId), ("@kh", r.KeHoachId), ("@l", loai), ("@td", Cat(r.TieuDe, 500)), ("@mt", r.MoTa?.Trim()), ("@ut", ut),
                        ("@xl", r.NguoiXuLyId), ("@dv", Cat(r.DonViSuaChua, 300)), ("@cp", r.ChiPhi), ("@u", Nguoi));
                    return Ok(new { Id = id, SoPhieu = so });
                }
                var n = Ghi(@"UPDATE dbo.TS_BAOTRI_PHIEU SET TaiSanId = @ts, Loai = @l, TieuDe = @td, MoTa = @mt, MucUuTien = @ut, NguoiXuLyId = @xl, DonViSuaChua = @dv,
                                ChiPhi = @cp, SoGioNgung = COALESCE(@ng, SoGioNgung), KetQua = COALESCE(@kq, KetQua), NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @id AND IsDeleted = 0",
                    ("@id", r.Id), ("@ts", r.TaiSanId), ("@l", loai), ("@td", Cat(r.TieuDe, 500)), ("@mt", r.MoTa?.Trim()), ("@ut", ut), ("@xl", r.NguoiXuLyId),
                    ("@dv", Cat(r.DonViSuaChua, 300)), ("@cp", r.ChiPhi), ("@ng", r.SoGioNgung), ("@kq", Cat(r.KetQua, 2000)), ("@u", Nguoi));
                return n == 0 ? Loi("Không tìm thấy phiếu.") : Ok(new { r.Id });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        // Chuyển trạng thái: 1 bắt đầu xử lý · 2 hoàn thành (dời kế hoạch) · 3 huỷ · 0 mở lại
        public BaseResponse<object> PhieuChuyen(BaoTriRequest r)
        {
            try
            {
                if (r.Id == null || r.TrangThai == null || r.TrangThai < 0 || r.TrangThai > 3) return Loi("Trạng thái không hợp lệ.");
                var p = Doc("SELECT TrangThai, KeHoachId, Loai FROM dbo.TS_BAOTRI_PHIEU WHERE Id = @id AND IsDeleted = 0", ("@id", r.Id)).FirstOrDefault();
                if (p == null) return Loi("Không tìm thấy phiếu.");
                var tt = r.TrangThai.Value; var cu = Convert.ToInt32(p["TrangThai"]);
                if (cu == 2 && tt == 2) return Loi("Phiếu đã hoàn thành.");
                Ghi(@"UPDATE dbo.TS_BAOTRI_PHIEU SET TrangThai = @tt,
                        NgayBatDau = CASE WHEN @tt = 1 AND NgayBatDau IS NULL THEN GETDATE() ELSE NgayBatDau END,
                        NgayHoanThanh = CASE WHEN @tt = 2 THEN GETDATE() WHEN @tt = 0 THEN NULL ELSE NgayHoanThanh END,
                        ChiPhi = COALESCE(@cp, ChiPhi), SoGioNgung = COALESCE(@ng, SoGioNgung), KetQua = COALESCE(@kq, KetQua), NgaySua = GETDATE(), NguoiSua = @u
                      WHERE Id = @id",
                    ("@id", r.Id), ("@tt", tt), ("@cp", r.ChiPhi), ("@ng", r.SoGioNgung), ("@kq", Cat(r.KetQua, 2000)), ("@u", Nguoi));
                // Hoàn thành phiếu của kế hoạch định kỳ → dời ngày kế tiếp tính từ hôm nay
                if (tt == 2 && p["KeHoachId"] is Guid kh)
                    Ghi(@"UPDATE dbo.TS_BAOTRI_KEHOACH SET NgayKeTiep = CASE WHEN DonViChuKy = 'N' THEN DATEADD(day, ChuKy, CAST(GETDATE() AS date)) ELSE DATEADD(month, ChuKy, CAST(GETDATE() AS date)) END,
                                 NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @kh AND IsDeleted = 0", ("@kh", kh), ("@u", Nguoi));
                return Ok(new { r.Id, TrangThai = tt });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> PhieuXoa(BaoTriRequest r)
        {
            try
            {
                if (r.Id == null) return Loi("Thiếu phiếu.");
                var n = Ghi("UPDATE dbo.TS_BAOTRI_PHIEU SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @id AND IsDeleted = 0 AND TrangThai <> 2", ("@id", r.Id), ("@u", Nguoi));
                return n == 0 ? Loi("Không xóa được (không tìm thấy hoặc phiếu đã hoàn thành — chỉ huỷ được phiếu chưa xong).") : Ok(new { r.Id });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> TaoPhieuTuKeHoach(BaoTriRequest r)
        {
            try
            {
                if (r.KeHoachId == null) return Loi("Thiếu kế hoạch.");
                var k = Doc("SELECT TaiSanId, NoiDung, NguoiPhuTrachId, ChiPhiDuKien, NgayKeTiep FROM dbo.TS_BAOTRI_KEHOACH WHERE Id = @id AND IsDeleted = 0", ("@id", r.KeHoachId)).FirstOrDefault();
                if (k == null) return Loi("Không tìm thấy kế hoạch.");
                var mo = Doc("SELECT TOP 1 SoPhieu FROM dbo.TS_BAOTRI_PHIEU WHERE KeHoachId = @id AND IsDeleted = 0 AND TrangThai IN (0,1)", ("@id", r.KeHoachId)).FirstOrDefault();
                if (mo != null) return Loi("Kế hoạch này đang có phiếu " + mo["SoPhieu"] + " chưa xong.");
                var ngay = k["NgayKeTiep"] is DateTime d ? d.ToString("dd/MM/yyyy") : "";
                return PhieuLuu(new BaoTriRequest
                {
                    TaiSanId = k["TaiSanId"] as Guid?, KeHoachId = r.KeHoachId, Loai = "DINHKY", TieuDe = k["NoiDung"]?.ToString() + (ngay != "" ? " (kỳ " + ngay + ")" : ""),
                    NguoiXuLyId = k["NguoiPhuTrachId"] as Guid?, ChiPhi = k["ChiPhiDuKien"] as decimal?, MucUuTien = 2
                });
            }
            catch (Exception ex) { return Loi(ex); }
        }
    }
}
