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
    // ===== ĐẶT PHÒNG HỌP / THIẾT BỊ DÙNG CHUNG (01/12/2026) — Base, MISA AMIS, 1Office =====
    // Bảng HT_PHONGHOP (tài nguyên) + HT_PHONGHOP_DAT (lượt đặt), phase27. Chặn trùng giờ cùng tài nguyên (khoá UPDLOCK trong giao dịch).
    // Quản lý danh mục tài nguyên: admin/ceo. Đặt/huỷ: mọi người dùng; huỷ/sửa lượt của người khác: admin/ceo.
    public class PhongHopRequest
    {
        public Guid? Id { get; set; }
        public Guid? PhongId { get; set; }
        public string? Ten { get; set; }
        public string? Loai { get; set; }
        public string? ViTri { get; set; }
        public int? SucChua { get; set; }
        public string? ThietBi { get; set; }
        public string? Mau { get; set; }
        public bool? IsActived { get; set; }
        public string? TieuDe { get; set; }
        public DateTime? TuLuc { get; set; }
        public DateTime? DenLuc { get; set; }
        public string? ThanhPhan { get; set; }
        public string? GhiChu { get; set; }
    }

    public interface IPhongHopService
    {
        BaseResponse<object> Phong(PhongHopRequest r);
        BaseResponse<object> PhongLuu(PhongHopRequest r);
        BaseResponse<object> Lich(PhongHopRequest r);
        BaseResponse<object> Dat(PhongHopRequest r);
        BaseResponse<object> Huy(PhongHopRequest r);
    }

    [RegisterClassAsTransient]
    public class PhongHopService : IPhongHopService
    {
        private readonly IHttpContextAccessor _ctx; private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config;
        public PhongHopService(IHttpContextAccessor ctx, IEncryptDecrypt enc, IConfiguration config) { _ctx = ctx; _enc = enc; _config = config; }
        private string Nguoi => (_ctx.HttpContext?.User?.Identity?.Name ?? "system").Trim();
        private bool LaQuanTri => global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.LaQuanTriHoacCeo(_ctx.HttpContext);   // 12/12/2026: trước Nguoi is "admin" or "ceo" — nay + người có «Toàn quyền như admin»
        private static BaseResponse<object> Ok(object? d) => new() { Data = d };
        private static BaseResponse<object> Loi(string m) => new() { Error = true, Message = m };
        private static BaseResponse<object> Loi(Exception ex) => new() { Error = true, Message = ex is SqlException s ? s.Errors.Cast<SqlError>().FirstOrDefault()?.Message ?? s.Message : ex.Message };
        private SqlConnection Mo() { var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext"))); cn.Open(); return cn; }
        private static List<Dictionary<string, object?>> Doc(SqlConnection cn, SqlTransaction? tx, string sql, params (string, object?)[] p)
        {
            using var cmd = new SqlCommand(sql, cn, tx) { CommandTimeout = 60 };
            foreach (var (t, g) in p) cmd.Parameters.AddWithValue(t, g ?? DBNull.Value);
            using var rd = cmd.ExecuteReader(); var l = new List<Dictionary<string, object?>>();
            while (rd.Read()) { var d = new Dictionary<string, object?>(StringComparer.OrdinalIgnoreCase); for (int i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i); l.Add(d); }
            return l;
        }
        private List<Dictionary<string, object?>> Doc(string sql, params (string, object?)[] p) { using var cn = Mo(); return Doc(cn, null, sql, p); }
        private static int Ghi(SqlConnection cn, SqlTransaction? tx, string sql, params (string, object?)[] p)
        {
            using var cmd = new SqlCommand(sql, cn, tx) { CommandTimeout = 60 };
            foreach (var (t, g) in p) cmd.Parameters.AddWithValue(t, g ?? DBNull.Value);
            return cmd.ExecuteNonQuery();
        }
        private Guid? Toi() => Doc("SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted,0) = 0", ("@u", Nguoi)).FirstOrDefault()?["Id"] as Guid?;
        private static string? Cat(string? s, int n) { s = s?.Trim(); return string.IsNullOrEmpty(s) ? null : (s.Length > n ? s[..n] : s); }

        public BaseResponse<object> Phong(PhongHopRequest r)
        {
            try { return Ok(new { Ds = Doc("SELECT Id, Ten, Loai, ViTri, SucChua, ThietBi, Mau, IsActived, ThuTu FROM dbo.HT_PHONGHOP WHERE IsDeleted = 0 ORDER BY IsActived DESC, ThuTu, Ten"), QuanTri = LaQuanTri }); }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> PhongLuu(PhongHopRequest r)
        {
            try
            {
                if (!LaQuanTri) return Loi("Chỉ quản trị (admin/ceo) được sửa danh mục phòng, thiết bị.");
                if (string.IsNullOrWhiteSpace(r.Ten)) return Loi("Nhập tên.");
                using var cn = Mo();
                var p = new (string, object?)[] { ("@ten", Cat(r.Ten, 200)), ("@l", Cat(r.Loai, 50) ?? "Phòng họp"), ("@vt", Cat(r.ViTri, 300)), ("@sc", r.SucChua), ("@tb", Cat(r.ThietBi, 500)),
                    ("@m", Cat(r.Mau, 10)), ("@act", r.IsActived ?? true), ("@u", Nguoi), ("@id", r.Id) };
                if (r.Id == null || r.Id == Guid.Empty)
                {
                    var id = Guid.NewGuid(); p[^1] = ("@id", id);
                    Ghi(cn, null, "INSERT dbo.HT_PHONGHOP (Id, Ten, Loai, ViTri, SucChua, ThietBi, Mau, IsActived, NgayTao, NguoiTao, IsDeleted) VALUES (@id, @ten, @l, @vt, @sc, @tb, @m, @act, GETDATE(), @u, 0)", p);
                    return Ok(new { Id = id });
                }
                Ghi(cn, null, "UPDATE dbo.HT_PHONGHOP SET Ten = @ten, Loai = @l, ViTri = @vt, SucChua = @sc, ThietBi = @tb, Mau = @m, IsActived = @act WHERE Id = @id AND IsDeleted = 0", p);
                return Ok(new { r.Id });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> Lich(PhongHopRequest r)
        {
            try
            {
                var tu = r.TuLuc ?? DateTime.Today.AddDays(-7); var den = r.DenLuc ?? DateTime.Today.AddDays(42);
                if ((den - tu).TotalDays > 120) den = tu.AddDays(120);
                var toi = Toi();
                var rows = Doc(@"SELECT d.Id, d.PhongId, d.TieuDe, d.TuLuc, d.DenLuc, d.NguoiDatId, LTRIM(ISNULL(t.HoLot,'') + ' ' + ISNULL(t.Ten,'')) AS NguoiDat,
                                  d.ThanhPhan, d.GhiChu, CAST(CASE WHEN d.NguoiDatId = @toi OR @qt = 1 THEN 1 ELSE 0 END AS bit) AS DuocSua
                           FROM dbo.HT_PHONGHOP_DAT d JOIN dbo.TAIKHOAN t ON t.Id = d.NguoiDatId
                           WHERE d.TrangThai = 1 AND d.TuLuc < @den AND d.DenLuc > @tu ORDER BY d.TuLuc",
                    ("@tu", tu), ("@den", den), ("@toi", toi), ("@qt", LaQuanTri ? 1 : 0));
                return Ok(rows);
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> Dat(PhongHopRequest r)
        {
            try
            {
                if (r.PhongId == null) return Loi("Chọn phòng / thiết bị.");
                if (string.IsNullOrWhiteSpace(r.TieuDe)) return Loi("Nhập nội dung cuộc họp.");
                if (r.TuLuc == null || r.DenLuc == null || r.DenLuc <= r.TuLuc) return Loi("Thời gian kết thúc phải sau thời gian bắt đầu.");
                if ((r.DenLuc.Value - r.TuLuc.Value).TotalHours > 24 * 14) return Loi("Một lượt đặt tối đa 14 ngày.");
                if (r.DenLuc < DateTime.Now.AddMinutes(-5) && (r.Id == null || r.Id == Guid.Empty)) return Loi("Không đặt lùi vào thời gian đã qua.");
                var toi = Toi() ?? throw new Exception("Không xác định được tài khoản đăng nhập.");
                using var cn = Mo(); using var tx = cn.BeginTransaction(System.Data.IsolationLevel.Serializable);
                try
                {
                    var phong = Doc(cn, tx, "SELECT Ten, IsActived FROM dbo.HT_PHONGHOP WITH (UPDLOCK, HOLDLOCK) WHERE Id = @p AND IsDeleted = 0", ("@p", r.PhongId)).FirstOrDefault();
                    if (phong == null || !(bool)phong["IsActived"]!) { tx.Rollback(); return Loi("Phòng / thiết bị không tồn tại hoặc đã ngừng dùng."); }
                    var trung = Doc(cn, tx, @"SELECT TOP 1 d.TieuDe, d.TuLuc, d.DenLuc, LTRIM(ISNULL(t.HoLot,'') + ' ' + ISNULL(t.Ten,'')) AS NguoiDat
                                              FROM dbo.HT_PHONGHOP_DAT d JOIN dbo.TAIKHOAN t ON t.Id = d.NguoiDatId
                                              WHERE d.PhongId = @p AND d.TrangThai = 1 AND d.TuLuc < @den AND d.DenLuc > @tu AND (@id IS NULL OR d.Id <> @id)",
                        ("@p", r.PhongId), ("@tu", r.TuLuc), ("@den", r.DenLuc), ("@id", r.Id == Guid.Empty ? null : r.Id)).FirstOrDefault();
                    if (trung != null)
                    {
                        tx.Rollback();
                        return Loi($"{phong["Ten"]} đã có lịch «{trung["TieuDe"]}» ({((DateTime)trung["TuLuc"]!):dd/MM HH:mm}–{((DateTime)trung["DenLuc"]!):HH:mm}, {trung["NguoiDat"]}).");
                    }
                    Guid id;
                    if (r.Id == null || r.Id == Guid.Empty)
                    {
                        id = Guid.NewGuid();
                        Ghi(cn, tx, @"INSERT dbo.HT_PHONGHOP_DAT (Id, PhongId, TieuDe, TuLuc, DenLuc, NguoiDatId, ThanhPhan, GhiChu, TrangThai, NgayTao, NguoiTao)
                                      VALUES (@id, @p, @td, @tu, @den, @ng, @tp, @gc, 1, GETDATE(), @u)",
                            ("@id", id), ("@p", r.PhongId), ("@td", Cat(r.TieuDe, 300)), ("@tu", r.TuLuc), ("@den", r.DenLuc), ("@ng", toi), ("@tp", Cat(r.ThanhPhan, 1000)), ("@gc", Cat(r.GhiChu, 1000)), ("@u", Nguoi));
                    }
                    else
                    {
                        id = r.Id.Value;
                        var n = Ghi(cn, tx, @"UPDATE dbo.HT_PHONGHOP_DAT SET PhongId = @p, TieuDe = @td, TuLuc = @tu, DenLuc = @den, ThanhPhan = @tp, GhiChu = @gc, NgaySua = GETDATE(), NguoiSua = @u
                                              WHERE Id = @id AND TrangThai = 1 AND (NguoiDatId = @ng OR @qt = 1)",
                            ("@id", id), ("@p", r.PhongId), ("@td", Cat(r.TieuDe, 300)), ("@tu", r.TuLuc), ("@den", r.DenLuc), ("@tp", Cat(r.ThanhPhan, 1000)), ("@gc", Cat(r.GhiChu, 1000)),
                            ("@u", Nguoi), ("@ng", toi), ("@qt", LaQuanTri ? 1 : 0));
                        if (n == 0) { tx.Rollback(); return Loi("Chỉ người đặt (hoặc quản trị) được sửa lượt đặt này."); }
                    }
                    tx.Commit();
                    return Ok(new { Id = id });
                }
                catch { try { tx.Rollback(); } catch { } throw; }
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> Huy(PhongHopRequest r)
        {
            try
            {
                var toi = Toi();
                using var cn = Mo();
                var n = Ghi(cn, null, "UPDATE dbo.HT_PHONGHOP_DAT SET TrangThai = 2, NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @id AND TrangThai = 1 AND (NguoiDatId = @ng OR @qt = 1)",
                    ("@id", r.Id), ("@u", Nguoi), ("@ng", toi), ("@qt", LaQuanTri ? 1 : 0));
                return n == 0 ? Loi("Chỉ người đặt (hoặc quản trị) được huỷ lượt đặt này.") : Ok(new { r.Id });
            }
            catch (Exception ex) { return Loi(ex); }
        }
    }
}
