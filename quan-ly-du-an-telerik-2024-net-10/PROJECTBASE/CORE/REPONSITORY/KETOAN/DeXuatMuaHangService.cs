using AutoDependencyRegistration.Attributes;
using ENCRYPT;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using MODELS;
using System;
using System.Collections.Generic;
using System.Linq;

namespace REPONSITORY.KETOAN
{
    // ===== ĐỀ XUẤT MUA HÀNG (04/12/2026) — màn /KeToan/DeXuatMuaHang (mẫu QuanLyTamUng) =====
    // Bảng có sẵn từ Script_MuaHang_KhachHang.sql (DEV + PROD): DM_DEXUATMUAHANG + _CHITIET + _LICHSU. Không đổi cấu trúc CSDL.
    // TrangThaiId: 0 nháp, 1 chờ duyệt, 2 đã duyệt, 3 trả về, 4 đã đặt hàng, 5 đã nhận hàng, 6 huỷ. DoUuTien: 1 gấp, 2 thường, 3 không gấp.
    // Quyền thêm/sửa/duyệt/xoá kiểm ở FE (KeToanController.DeXuatMuaHang.cs, quyền phân hệ Kế toán); ở đây chỉ kiểm bước chuyển trạng thái hợp lệ.
    public class DeXuatMuaHangDong
    {
        public string? TenHang { get; set; }
        public string? QuyCach { get; set; }
        public string? DonViTinh { get; set; }
        public decimal? SoLuong { get; set; }
        public decimal? DonGia { get; set; }
        public decimal? ThueVAT { get; set; }
        public decimal? SoLuongNhan { get; set; }
        public string? GhiChu { get; set; }
    }
    public class DeXuatMuaHangRequest
    {
        public Guid? Id { get; set; }
        public DateTime? TuNgay { get; set; }
        public DateTime? DenNgay { get; set; }
        public DateTime? NgayDeXuat { get; set; }
        public Guid? DuAnId { get; set; }
        public string? TieuDe { get; set; }
        public string? LyDo { get; set; }
        public DateTime? NgayCanHang { get; set; }
        public int? DoUuTien { get; set; }
        public Guid? NhaCungCapId { get; set; }
        public string? GhiChu { get; set; }
        public List<DeXuatMuaHangDong>? ChiTiet { get; set; }
        public bool? GuiLuon { get; set; }
        public string? Hanh { get; set; }   // gui | duyet | tra-ve | dat-hang | nhan-hang | huy
        public string? YKien { get; set; }
    }

    public interface IDeXuatMuaHangService
    {
        BaseResponse<object> DanhSach(DeXuatMuaHangRequest r);
        BaseResponse<object> ChiTiet(DeXuatMuaHangRequest r);
        BaseResponse<object> DanhMuc(DeXuatMuaHangRequest r);
        BaseResponse<object> Luu(DeXuatMuaHangRequest r);
        BaseResponse<object> TrangThai(DeXuatMuaHangRequest r);
        BaseResponse<object> Xoa(DeXuatMuaHangRequest r);
    }

    [RegisterClassAsTransient]
    public class DeXuatMuaHangService : IDeXuatMuaHangService
    {
        private readonly IHttpContextAccessor _ctx; private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config;
        public DeXuatMuaHangService(IHttpContextAccessor ctx, IEncryptDecrypt enc, IConfiguration config) { _ctx = ctx; _enc = enc; _config = config; }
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
        private void GiaoDich(Action<SqlConnection, SqlTransaction> f)
        {
            using var cn = Mo(); using var tx = cn.BeginTransaction();
            try { f(cn, tx); tx.Commit(); } catch { tx.Rollback(); throw; }
        }
        private static int Ghi(SqlConnection cn, SqlTransaction tx, string sql, params (string, object?)[] p)
        {
            using var cmd = new SqlCommand(sql, cn, tx) { CommandTimeout = 60 };
            foreach (var (t, g) in p) cmd.Parameters.AddWithValue(t, g ?? DBNull.Value);
            return cmd.ExecuteNonQuery();
        }
        private Guid? Toi() => Doc("SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted,0) = 0", ("@u", Nguoi)).FirstOrDefault()?["Id"] as Guid?;
        private static string? Cat(string? s, int n) { s = s?.Trim(); return string.IsNullOrEmpty(s) ? null : (s.Length > n ? s[..n] : s); }
        private static void LichSu(SqlConnection cn, SqlTransaction tx, Guid id, string hanh, Guid? toi, string? yKien) =>
            Ghi(cn, tx, "INSERT dbo.DM_DEXUATMUAHANG_LICHSU (Id, DeXuatId, NgayTao, [Action], IsTrangThai, NguoiThaoTacId, LyDoTraVe) VALUES (NEWID(), @d, GETDATE(), @a, 1, @n, @y)",
                ("@d", id), ("@a", hanh), ("@n", toi), ("@y", Cat(yKien, 500)));

        private const string COT = @"d.Id, d.SoDeXuat, d.NgayDeXuat, d.DuAnId, da.MaDuAn, da.TenDuAn, d.NguoiDeNghiId,
            LTRIM(ISNULL(n.HoLot,'') + ' ' + ISNULL(n.Ten,'')) AS NguoiDeNghi, d.TieuDe, d.LyDo, d.NgayCanHang, d.DoUuTien,
            d.NhaCungCapId, ncc.TenGoi AS TenNhaCungCap, d.TongTien, d.TrangThaiId, d.IsDuyet, d.NgayDuyet,
            LTRIM(ISNULL(nd.HoLot,'') + ' ' + ISNULL(nd.Ten,'')) AS NguoiDuyet, d.GhiChu, d.NgayTao, d.NguoiTao,
            (SELECT COUNT(*) FROM dbo.DM_DEXUATMUAHANG_CHITIET c WHERE c.DeXuatId = d.Id AND c.IsDeleted = 0) AS SoMatHang";
        private const string NOI = @"FROM dbo.DM_DEXUATMUAHANG d LEFT JOIN dbo.TAIKHOAN n ON n.Id = d.NguoiDeNghiId LEFT JOIN dbo.TAIKHOAN nd ON nd.Id = d.NguoiDuyetId
            LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = d.DuAnId LEFT JOIN dbo.DM_NHACUNGCAP ncc ON ncc.Id = d.NhaCungCapId";

        public BaseResponse<object> DanhSach(DeXuatMuaHangRequest r)
        {
            try
            {
                return Ok(Doc($"SELECT {COT} {NOI} WHERE d.IsDeleted = 0 AND (@tu IS NULL OR d.NgayDeXuat >= @tu) AND (@den IS NULL OR d.NgayDeXuat < DATEADD(DAY, 1, @den)) ORDER BY d.NgayDeXuat DESC, d.SoDeXuat DESC",
                    ("@tu", r.TuNgay?.Date), ("@den", r.DenNgay?.Date)));
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> ChiTiet(DeXuatMuaHangRequest r)
        {
            try
            {
                if (r.Id == null) return Loi("Thiếu phiếu đề xuất.");
                var p = Doc($"SELECT {COT} {NOI} WHERE d.Id = @id AND d.IsDeleted = 0", ("@id", r.Id)).FirstOrDefault();
                if (p == null) return Loi("Không tìm thấy phiếu đề xuất (có thể đã bị xoá).");
                p["ChiTiet"] = Doc("SELECT Id, STT, TenHang, QuyCach, DonViTinh, SoLuong, DonGia, ThueVAT, ThanhTien, SoLuongNhan, GhiChu FROM dbo.DM_DEXUATMUAHANG_CHITIET WHERE DeXuatId = @id AND IsDeleted = 0 ORDER BY STT", ("@id", r.Id));
                p["LichSu"] = Doc(@"SELECT l.NgayTao, l.[Action] AS HanhDong, l.LyDoTraVe AS YKien, LTRIM(ISNULL(t.HoLot,'') + ' ' + ISNULL(t.Ten,'')) AS NguoiThaoTac
                    FROM dbo.DM_DEXUATMUAHANG_LICHSU l LEFT JOIN dbo.TAIKHOAN t ON t.Id = l.NguoiThaoTacId WHERE l.DeXuatId = @id ORDER BY l.NgayTao DESC", ("@id", r.Id));
                return Ok(p);
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> DanhMuc(DeXuatMuaHangRequest r)
        {
            try
            {
                return Ok(new
                {
                    DuAn = Doc("SELECT Id, MaDuAn, TenDuAn FROM dbo.DUAN_QUANLYDUAN WHERE ISNULL(IsDeleted,0) = 0 ORDER BY MaDuAn"),
                    NhaCungCap = Doc("SELECT Id, TenGoi FROM dbo.DM_NHACUNGCAP WHERE ISNULL(IsDeleted,0) = 0 ORDER BY TenGoi")
                });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> Luu(DeXuatMuaHangRequest r)
        {
            try
            {
                var tieuDe = Cat(r.TieuDe, 500);
                if (tieuDe == null) return Loi("Nhập tiêu đề đề xuất.");
                var dong = (r.ChiTiet ?? new()).Where(x => !string.IsNullOrWhiteSpace(x.TenHang)).ToList();
                if (dong.Count == 0) return Loi("Nhập ít nhất một mặt hàng.");
                foreach (var x in dong)
                {
                    if ((x.SoLuong ?? 0) <= 0) return Loi("Số lượng của «" + x.TenHang!.Trim() + "» phải lớn hơn 0.");
                    if ((x.DonGia ?? 0) < 0 || (x.ThueVAT ?? 0) < 0 || (x.ThueVAT ?? 0) > 100 || (x.SoLuongNhan ?? 0) < 0) return Loi("Đơn giá / thuế / số lượng nhận của «" + x.TenHang!.Trim() + "» không hợp lệ.");
                }
                var tong = dong.Sum(x => Math.Round((x.SoLuong ?? 0) * (x.DonGia ?? 0) * (1 + (x.ThueVAT ?? 0) / 100m), 0));
                var uuTien = (byte)Math.Clamp(r.DoUuTien ?? 2, 1, 3);
                var toi = Toi();
                if (toi == null) return Loi("Không xác định được tài khoản đang đăng nhập.");
                Guid id = r.Id ?? Guid.Empty; string so = "";
                bool moi = r.Id == null;
                if (!moi)
                {
                    var cu = Doc("SELECT TrangThaiId, SoDeXuat FROM dbo.DM_DEXUATMUAHANG WHERE Id = @id AND IsDeleted = 0", ("@id", id)).FirstOrDefault();
                    if (cu == null) return Loi("Không tìm thấy phiếu đề xuất.");
                    var tt = Convert.ToInt32(cu["TrangThaiId"]);
                    if (tt != 0 && tt != 3) return Loi("Chỉ sửa được phiếu nháp hoặc bị trả về.");
                    so = cu["SoDeXuat"]!.ToString()!;
                }
                else
                {
                    id = Guid.NewGuid();
                    var ngay = r.NgayDeXuat ?? DateTime.Today;
                    var dau = "MH" + ngay.ToString("yyMM") + "-";
                    var cuoi = Doc("SELECT MAX(SoDeXuat) M FROM dbo.DM_DEXUATMUAHANG WHERE SoDeXuat LIKE @d", ("@d", dau + "%")).First()["M"]?.ToString();
                    int stt = 1; if (cuoi != null && int.TryParse(cuoi[dau.Length..], out var n)) stt = n + 1;
                    so = dau + stt.ToString("000");
                }
                var gui = r.GuiLuon == true;
                GiaoDich((cn, tx) =>
                {
                    if (moi)
                        Ghi(cn, tx, @"INSERT dbo.DM_DEXUATMUAHANG (Id, SoDeXuat, NgayDeXuat, DuAnId, NguoiDeNghiId, TieuDe, LyDo, NgayCanHang, DoUuTien, NhaCungCapId, TongTien, TrangThaiId, GhiChu, NgayTao, NguoiTao, IsActived, IsDeleted)
                            VALUES (@id, @so, @ngay, @da, @nd, @td, @ld, @nch, @ut, @ncc, @tong, @tt, @gc, GETDATE(), @u, 1, 0)",
                            ("@id", id), ("@so", so), ("@ngay", (r.NgayDeXuat ?? DateTime.Now)), ("@da", r.DuAnId), ("@nd", toi), ("@td", tieuDe), ("@ld", Cat(r.LyDo, 4000)),
                            ("@nch", r.NgayCanHang?.Date), ("@ut", uuTien), ("@ncc", r.NhaCungCapId), ("@tong", tong), ("@tt", (byte)(gui ? 1 : 0)), ("@gc", Cat(r.GhiChu, 1000)), ("@u", Nguoi));
                    else
                    {
                        Ghi(cn, tx, @"UPDATE dbo.DM_DEXUATMUAHANG SET NgayDeXuat = ISNULL(@ngay, NgayDeXuat), DuAnId = @da, TieuDe = @td, LyDo = @ld, NgayCanHang = @nch, DoUuTien = @ut, NhaCungCapId = @ncc,
                            TongTien = @tong, GhiChu = @gc, TrangThaiId = CASE WHEN @gui = 1 THEN 1 ELSE TrangThaiId END, NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @id",
                            ("@id", id), ("@ngay", r.NgayDeXuat), ("@da", r.DuAnId), ("@td", tieuDe), ("@ld", Cat(r.LyDo, 4000)), ("@nch", r.NgayCanHang?.Date), ("@ut", uuTien),
                            ("@ncc", r.NhaCungCapId), ("@tong", tong), ("@gc", Cat(r.GhiChu, 1000)), ("@gui", gui ? 1 : 0), ("@u", Nguoi));
                        Ghi(cn, tx, "UPDATE dbo.DM_DEXUATMUAHANG_CHITIET SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = @u WHERE DeXuatId = @id AND IsDeleted = 0", ("@id", id), ("@u", Nguoi));
                    }
                    int i = 0;
                    foreach (var x in dong)
                        Ghi(cn, tx, @"INSERT dbo.DM_DEXUATMUAHANG_CHITIET (Id, DeXuatId, STT, TenHang, QuyCach, DonViTinh, SoLuong, DonGia, ThueVAT, SoLuongNhan, GhiChu, NgayTao, NguoiTao, IsActived, IsDeleted)
                            VALUES (NEWID(), @d, @stt, @ten, @qc, @dvt, @sl, @dg, @vat, @sln, @gc, GETDATE(), @u, 1, 0)",
                            ("@d", id), ("@stt", ++i), ("@ten", Cat(x.TenHang, 500)), ("@qc", Cat(x.QuyCach, 1000)), ("@dvt", Cat(x.DonViTinh, 100)), ("@sl", x.SoLuong ?? 0),
                            ("@dg", x.DonGia ?? 0), ("@vat", x.ThueVAT ?? 0), ("@sln", x.SoLuongNhan ?? 0), ("@gc", Cat(x.GhiChu, 500)), ("@u", Nguoi));
                    LichSu(cn, tx, id, moi ? "Tạo phiếu" : "Sửa phiếu", toi, null);
                    if (gui) LichSu(cn, tx, id, "Gửi duyệt", toi, null);
                });
                return Ok(new { Id = id, SoDeXuat = so });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        // Bước chuyển hợp lệ: hành động → (trạng thái được phép, trạng thái mới, nhãn lịch sử)
        private static readonly Dictionary<string, (int[] Tu, byte Den, string Nhan)> _buoc = new(StringComparer.OrdinalIgnoreCase)
        {
            ["gui"] = (new[] { 0, 3 }, 1, "Gửi duyệt"),
            ["duyet"] = (new[] { 1 }, 2, "Duyệt"),
            ["tra-ve"] = (new[] { 1 }, 3, "Trả về"),
            ["dat-hang"] = (new[] { 2 }, 4, "Đã đặt hàng"),
            ["nhan-hang"] = (new[] { 4 }, 5, "Đã nhận hàng"),
            ["huy"] = (new[] { 0, 1, 2, 3, 4 }, 6, "Huỷ"),
        };

        public BaseResponse<object> TrangThai(DeXuatMuaHangRequest r)
        {
            try
            {
                if (r.Id == null) return Loi("Thiếu phiếu đề xuất.");
                if (string.IsNullOrWhiteSpace(r.Hanh) || !_buoc.TryGetValue(r.Hanh.Trim(), out var b)) return Loi("Thao tác không hợp lệ.");
                var cu = Doc("SELECT TrangThaiId FROM dbo.DM_DEXUATMUAHANG WHERE Id = @id AND IsDeleted = 0", ("@id", r.Id)).FirstOrDefault();
                if (cu == null) return Loi("Không tìm thấy phiếu đề xuất.");
                var tt = Convert.ToInt32(cu["TrangThaiId"]);
                if (!b.Tu.Contains(tt)) return Loi("Phiếu đang ở trạng thái không cho phép «" + b.Nhan + "».");
                if (r.Hanh!.Trim().Equals("tra-ve", StringComparison.OrdinalIgnoreCase) && string.IsNullOrWhiteSpace(r.YKien)) return Loi("Nhập lý do trả về.");
                var toi = Toi(); var duyet = b.Den == 2;
                GiaoDich((cn, tx) =>
                {
                    var n = Ghi(cn, tx, @"UPDATE dbo.DM_DEXUATMUAHANG SET TrangThaiId = @den, NgaySua = GETDATE(), NguoiSua = @u,
                        IsDuyet = CASE WHEN @den = 2 THEN 1 WHEN @den = 3 THEN 0 ELSE IsDuyet END,
                        NguoiDuyetId = CASE WHEN @den IN (2, 3) THEN @toi ELSE NguoiDuyetId END,
                        NgayDuyet = CASE WHEN @den IN (2, 3) THEN GETDATE() ELSE NgayDuyet END
                        WHERE Id = @id AND IsDeleted = 0 AND TrangThaiId = @tu",
                        ("@den", b.Den), ("@u", Nguoi), ("@toi", toi), ("@id", r.Id), ("@tu", (byte)tt));
                    if (n != 1) throw new Exception("Phiếu vừa được người khác cập nhật, hãy tải lại.");
                    if (b.Den == 5)   // nhận hàng: dòng chưa ghi số nhận → nhận đủ
                        Ghi(cn, tx, "UPDATE dbo.DM_DEXUATMUAHANG_CHITIET SET SoLuongNhan = SoLuong, NgaySua = GETDATE(), NguoiSua = @u WHERE DeXuatId = @id AND IsDeleted = 0 AND SoLuongNhan = 0", ("@id", r.Id), ("@u", Nguoi));
                    LichSu(cn, tx, r.Id.Value, b.Nhan, toi, r.YKien);
                });
                return Ok(new { Id = r.Id, TrangThaiId = b.Den, Duyet = duyet });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> Xoa(DeXuatMuaHangRequest r)
        {
            try
            {
                if (r.Id == null) return Loi("Thiếu phiếu đề xuất.");
                var cu = Doc("SELECT TrangThaiId FROM dbo.DM_DEXUATMUAHANG WHERE Id = @id AND IsDeleted = 0", ("@id", r.Id)).FirstOrDefault();
                if (cu == null) return Loi("Không tìm thấy phiếu đề xuất.");
                var tt = Convert.ToInt32(cu["TrangThaiId"]);
                if (tt is not (0 or 3 or 6)) return Loi("Chỉ xoá được phiếu nháp, bị trả về hoặc đã huỷ.");
                GiaoDich((cn, tx) =>
                {
                    Ghi(cn, tx, "UPDATE dbo.DM_DEXUATMUAHANG SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = @u WHERE Id = @id", ("@id", r.Id), ("@u", Nguoi));
                    Ghi(cn, tx, "UPDATE dbo.DM_DEXUATMUAHANG_CHITIET SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = @u WHERE DeXuatId = @id AND IsDeleted = 0", ("@id", r.Id), ("@u", Nguoi));
                });
                return Ok(new { Id = r.Id });
            }
            catch (Exception ex) { return Loi(ex); }
        }
    }
}
