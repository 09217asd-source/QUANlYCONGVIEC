using AutoDependencyRegistration.Attributes;
using ENCRYPT;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using MODELS;
using System;
using System.Collections.Generic;
using System.Linq;

namespace REPONSITORY.HETHONG
{
    // ===== ĐỀ XUẤT & PHÊ DUYỆT NHIỀU CẤP DÙNG CHUNG (01/12/2026) — như 1Office «Đề xuất», Base Request, AMIS, Odoo Approvals, Jira Service requests =====
    // Bảng HT_DEXUAT + HT_DEXUAT_BUOC (phase26). Người đề xuất chọn danh sách người duyệt theo thứ tự; duyệt lần lượt từng bước.
    // Từ chối ở bất kỳ bước nào → đề xuất kết thúc (3). Duyệt bước cuối → đã duyệt (2). Người đề xuất rút lại khi chưa xong (4).
    public class DeXuatRequest
    {
        public Guid? Id { get; set; }
        public string? Loai { get; set; }
        public string? TieuDe { get; set; }
        public string? NoiDung { get; set; }
        public decimal? SoTien { get; set; }
        public DateTime? TuNgay { get; set; }
        public DateTime? DenNgay { get; set; }
        public Guid? DuAnId { get; set; }
        public List<Guid>? NguoiDuyet { get; set; }
        public bool? GuiLuon { get; set; }
        public string? YKien { get; set; }
        public bool? DongY { get; set; }
        public string? Hop { get; set; }       // cua-toi | can-duyet | da-duyet | tat-ca (admin/ceo)
        public string? TuKhoa { get; set; }
    }

    public interface IDeXuatService
    {
        BaseResponse<object> DanhSach(DeXuatRequest r);
        BaseResponse<object> ChiTiet(DeXuatRequest r);
        BaseResponse<object> Luu(DeXuatRequest r);
        BaseResponse<object> Duyet(DeXuatRequest r);
        BaseResponse<object> RutLai(DeXuatRequest r);
        BaseResponse<object> Xoa(DeXuatRequest r);
        BaseResponse<object> Dem(DeXuatRequest r);
    }

    [RegisterClassAsTransient]
    public class DeXuatService : IDeXuatService
    {
        private readonly IHttpContextAccessor _ctx; private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config;
        public DeXuatService(IHttpContextAccessor ctx, IEncryptDecrypt enc, IConfiguration config) { _ctx = ctx; _enc = enc; _config = config; }
        private string Nguoi => (_ctx.HttpContext?.User?.Identity?.Name ?? "system").Trim();
        private bool LaQuanTri => global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.LaQuanTriHoacCeo(_ctx.HttpContext);   // 12/12/2026: trước Nguoi is "admin" or "ceo" — nay + người có «Toàn quyền như admin»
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
        private const string TEN = "LTRIM(ISNULL({0}.HoLot,'') + ' ' + ISNULL({0}.Ten,''))";

        private const string COT = @"d.Id, d.SoDeXuat, d.Loai, d.TieuDe, d.NoiDung, d.SoTien, d.TuNgay, d.DenNgay, d.DuAnId, da.MaDuAn, da.TenDuAn, d.NguoiDeXuatId,
            LTRIM(ISNULL(n.HoLot,'') + ' ' + ISNULL(n.Ten,'')) AS NguoiDeXuat, d.TrangThai, d.BuocHienTai, d.NgayGui, d.NgayKetThuc, d.NgayTao,
            (SELECT COUNT(*) FROM dbo.HT_DEXUAT_BUOC b WHERE b.DeXuatId = d.Id) AS SoBuoc,
            (SELECT TOP 1 LTRIM(ISNULL(t.HoLot,'') + ' ' + ISNULL(t.Ten,'')) FROM dbo.HT_DEXUAT_BUOC b JOIN dbo.TAIKHOAN t ON t.Id = b.NguoiDuyetId WHERE b.DeXuatId = d.Id AND b.Buoc = d.BuocHienTai) AS NguoiDuyetHienTai";
        private const string NOI = "FROM dbo.HT_DEXUAT d JOIN dbo.TAIKHOAN n ON n.Id = d.NguoiDeXuatId LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = d.DuAnId";

        public BaseResponse<object> DanhSach(DeXuatRequest r)
        {
            try
            {
                var toi = Toi();
                var hop = (r.Hop ?? "cua-toi").ToLowerInvariant();
                var dk = hop switch
                {
                    "can-duyet" => "d.TrangThai = 1 AND EXISTS (SELECT 1 FROM dbo.HT_DEXUAT_BUOC b WHERE b.DeXuatId = d.Id AND b.Buoc = d.BuocHienTai AND b.NguoiDuyetId = @toi AND b.KetQua = 0)",
                    "da-duyet" => "EXISTS (SELECT 1 FROM dbo.HT_DEXUAT_BUOC b WHERE b.DeXuatId = d.Id AND b.NguoiDuyetId = @toi AND b.KetQua IN (1,2))",
                    "tat-ca" => LaQuanTri ? "1 = 1" : "d.NguoiDeXuatId = @toi",
                    _ => "d.NguoiDeXuatId = @toi"
                };
                var tim = string.IsNullOrWhiteSpace(r.TuKhoa) ? "" : " AND (d.TieuDe LIKE @k OR d.SoDeXuat LIKE @k OR d.Loai LIKE @k)";
                return Ok(Doc($"SELECT TOP 500 {COT} {NOI} WHERE d.IsDeleted = 0 AND {dk}{tim} ORDER BY d.NgayTao DESC", ("@toi", toi), ("@k", "%" + (r.TuKhoa ?? "").Trim() + "%")));
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> Dem(DeXuatRequest r)
        {
            try
            {
                var toi = Toi();
                var d = Doc(@"SELECT
                    (SELECT COUNT(*) FROM dbo.HT_DEXUAT d JOIN dbo.HT_DEXUAT_BUOC b ON b.DeXuatId = d.Id AND b.Buoc = d.BuocHienTai
                      WHERE d.IsDeleted = 0 AND d.TrangThai = 1 AND b.NguoiDuyetId = @toi AND b.KetQua = 0) AS CanDuyet,
                    (SELECT COUNT(*) FROM dbo.HT_DEXUAT d WHERE d.IsDeleted = 0 AND d.TrangThai = 1 AND d.NguoiDeXuatId = @toi) AS DangCho", ("@toi", toi)).First();
                return Ok(d);
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> ChiTiet(DeXuatRequest r)
        {
            try
            {
                if (r.Id == null) return Loi("Thiếu đề xuất.");
                var d = Doc($"SELECT {COT} {NOI} WHERE d.Id = @id AND d.IsDeleted = 0", ("@id", r.Id)).FirstOrDefault();
                if (d == null) return Loi("Không tìm thấy đề xuất.");
                var buoc = Doc($@"SELECT b.Id, b.Buoc, b.NguoiDuyetId, {string.Format(TEN, "t")} AS NguoiDuyet, b.KetQua, b.YKien, b.NgayDuyet
                                 FROM dbo.HT_DEXUAT_BUOC b JOIN dbo.TAIKHOAN t ON t.Id = b.NguoiDuyetId WHERE b.DeXuatId = @id ORDER BY b.Buoc", ("@id", r.Id));
                var toi = Toi();
                var laNguoiDe = toi != null && d["NguoiDeXuatId"] as Guid? == toi;
                var duocDuyet = Convert.ToInt32(d["TrangThai"]) == 1 && buoc.Any(b => Convert.ToInt32(b["Buoc"]) == Convert.ToInt32(d["BuocHienTai"]) && b["NguoiDuyetId"] as Guid? == toi && Convert.ToInt32(b["KetQua"]) == 0);
                if (!laNguoiDe && !LaQuanTri && !buoc.Any(b => b["NguoiDuyetId"] as Guid? == toi)) return Loi("Bạn không có quyền xem đề xuất này.");
                return Ok(new { DeXuat = d, Buoc = buoc, LaNguoiDeXuat = laNguoiDe, DuocDuyet = duocDuyet });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> Luu(DeXuatRequest r)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(r.TieuDe)) return Loi("Nhập tiêu đề đề xuất.");
                var ds = (r.NguoiDuyet ?? new List<Guid>()).Where(x => x != Guid.Empty).ToList();
                if (ds.Count == 0) return Loi("Chọn ít nhất một người duyệt.");
                if (ds.Distinct().Count() != ds.Count) return Loi("Một người không được duyệt hai bước.");
                if (ds.Count > 6) return Loi("Tối đa 6 bước duyệt.");
                var toi = Toi() ?? throw new Exception("Không xác định được tài khoản đăng nhập.");
                if (ds.Contains(toi)) return Loi("Người đề xuất không tự duyệt đề xuất của mình.");
                if (r.SoTien < 0) return Loi("Số tiền không được âm.");
                var gui = r.GuiLuon != false;
                Guid id = r.Id ?? Guid.Empty; string so = "";
                if (id != Guid.Empty)
                {
                    var cu = Doc("SELECT NguoiDeXuatId, TrangThai, SoDeXuat FROM dbo.HT_DEXUAT WHERE Id = @id AND IsDeleted = 0", ("@id", id)).FirstOrDefault();
                    if (cu == null) return Loi("Không tìm thấy đề xuất.");
                    if (cu["NguoiDeXuatId"] as Guid? != toi) return Loi("Chỉ người đề xuất được sửa.");
                    var tt = Convert.ToInt32(cu["TrangThai"]);
                    if (tt != 0 && tt != 4) return Loi("Chỉ sửa được đề xuất nháp hoặc đã rút lại.");
                    so = cu["SoDeXuat"]!.ToString()!;
                }
                else
                {
                    var dau = "DX" + DateTime.Now.ToString("yyMM") + "-";
                    var cuoi = Doc("SELECT MAX(SoDeXuat) M FROM dbo.HT_DEXUAT WHERE SoDeXuat LIKE @d", ("@d", dau + "%")).First()["M"]?.ToString();
                    so = dau + ((cuoi != null && int.TryParse(cuoi[dau.Length..], out var x) ? x + 1 : 1)).ToString("000");
                    id = Guid.NewGuid();
                }
                var moi = r.Id == null || r.Id == Guid.Empty;
                GiaoDich((cn, tx) =>
                {
                    var p = new (string, object?)[] { ("@id", id), ("@so", so), ("@l", Cat(r.Loai, 100) ?? "Khác"), ("@td", Cat(r.TieuDe, 500)), ("@nd", r.NoiDung?.Trim()), ("@st", r.SoTien),
                        ("@tu", r.TuNgay?.Date), ("@den", r.DenNgay?.Date), ("@da", r.DuAnId), ("@ng", toi), ("@tt", gui ? 1 : 0), ("@u", Nguoi) };
                    if (moi)
                        Ghi(cn, tx, @"INSERT dbo.HT_DEXUAT (Id, SoDeXuat, Loai, TieuDe, NoiDung, SoTien, TuNgay, DenNgay, DuAnId, NguoiDeXuatId, TrangThai, BuocHienTai, NgayGui, NgayTao, NguoiTao, IsDeleted)
                                      VALUES (@id, @so, @l, @td, @nd, @st, @tu, @den, @da, @ng, @tt, 1, CASE WHEN @tt = 1 THEN GETDATE() END, GETDATE(), @u, 0)", p);
                    else
                        Ghi(cn, tx, @"UPDATE dbo.HT_DEXUAT SET Loai = @l, TieuDe = @td, NoiDung = @nd, SoTien = @st, TuNgay = @tu, DenNgay = @den, DuAnId = @da, TrangThai = @tt,
                                      BuocHienTai = 1, NgayGui = CASE WHEN @tt = 1 THEN GETDATE() ELSE NgayGui END, NgayKetThuc = NULL, NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @id", p);
                    Ghi(cn, tx, "DELETE dbo.HT_DEXUAT_BUOC WHERE DeXuatId = @id", ("@id", id));
                    for (int i = 0; i < ds.Count; i++)
                        Ghi(cn, tx, "INSERT dbo.HT_DEXUAT_BUOC (Id, DeXuatId, Buoc, NguoiDuyetId, KetQua) VALUES (NEWID(), @id, @b, @n, 0)", ("@id", id), ("@b", i + 1), ("@n", ds[i]));
                });
                return Ok(new { Id = id, SoDeXuat = so });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> Duyet(DeXuatRequest r)
        {
            try
            {
                if (r.Id == null || r.DongY == null) return Loi("Thiếu thông tin duyệt.");
                if (r.DongY == false && string.IsNullOrWhiteSpace(r.YKien)) return Loi("Từ chối phải ghi lý do.");
                var toi = Toi();
                var d = Doc("SELECT TrangThai, BuocHienTai FROM dbo.HT_DEXUAT WHERE Id = @id AND IsDeleted = 0", ("@id", r.Id)).FirstOrDefault();
                if (d == null) return Loi("Không tìm thấy đề xuất.");
                if (Convert.ToInt32(d["TrangThai"]) != 1) return Loi("Đề xuất không còn chờ duyệt.");
                var buoc = Convert.ToInt32(d["BuocHienTai"]);
                var b = Doc("SELECT Id FROM dbo.HT_DEXUAT_BUOC WHERE DeXuatId = @id AND Buoc = @b AND NguoiDuyetId = @toi AND KetQua = 0", ("@id", r.Id), ("@b", buoc), ("@toi", toi)).FirstOrDefault();
                if (b == null) return Loi("Chưa đến lượt bạn duyệt đề xuất này.");
                var soBuoc = Convert.ToInt32(Doc("SELECT COUNT(*) N FROM dbo.HT_DEXUAT_BUOC WHERE DeXuatId = @id", ("@id", r.Id)).First()["N"]);
                int ttMoi = r.DongY == true ? (buoc >= soBuoc ? 2 : 1) : 3;
                GiaoDich((cn, tx) =>
                {
                    Ghi(cn, tx, "UPDATE dbo.HT_DEXUAT_BUOC SET KetQua = @kq, YKien = @yk, NgayDuyet = GETDATE() WHERE Id = @bid",
                        ("@kq", r.DongY == true ? 1 : 2), ("@yk", Cat(r.YKien, 2000)), ("@bid", b["Id"]));
                    Ghi(cn, tx, @"UPDATE dbo.HT_DEXUAT SET TrangThai = @tt, BuocHienTai = CASE WHEN @tt = 1 THEN BuocHienTai + 1 ELSE BuocHienTai END,
                                  NgayKetThuc = CASE WHEN @tt IN (2,3) THEN GETDATE() END, NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @id",
                        ("@tt", ttMoi), ("@id", r.Id), ("@u", Nguoi));
                });
                return Ok(new { r.Id, TrangThai = ttMoi });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> RutLai(DeXuatRequest r)
        {
            try
            {
                var toi = Toi();
                var n = Doc(@"UPDATE dbo.HT_DEXUAT SET TrangThai = 4, NgaySua = GETDATE(), NguoiSua = @u OUTPUT inserted.Id
                              WHERE Id = @id AND IsDeleted = 0 AND NguoiDeXuatId = @toi AND TrangThai = 1", ("@id", r.Id), ("@toi", toi), ("@u", Nguoi)).Count;
                return n == 0 ? Loi("Chỉ người đề xuất rút lại được đề xuất đang chờ duyệt.") : Ok(new { r.Id });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> Xoa(DeXuatRequest r)
        {
            try
            {
                var toi = Toi();
                var n = Doc(@"UPDATE dbo.HT_DEXUAT SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @u OUTPUT inserted.Id
                              WHERE Id = @id AND IsDeleted = 0 AND (NguoiDeXuatId = @toi OR @qt = 1) AND TrangThai IN (0,3,4)", ("@id", r.Id), ("@toi", toi), ("@u", Nguoi), ("@qt", LaQuanTri ? 1 : 0)).Count;
                return n == 0 ? Loi("Chỉ xoá được đề xuất nháp, bị từ chối hoặc đã rút lại của chính bạn.") : Ok(new { r.Id });
            }
            catch (Exception ex) { return Loi(ex); }
        }
    }
}
