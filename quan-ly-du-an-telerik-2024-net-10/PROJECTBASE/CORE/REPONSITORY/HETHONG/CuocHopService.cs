using AutoDependencyRegistration.Attributes;
using ENCRYPT;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using MODELS;
using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;

namespace REPONSITORY.HETHONG
{
    // ===== BIÊN BẢN CUỘC HỌP (01/12/2026) — Base Meeting, 1Office =====
    // HT_CUOCHOP + HT_CUOCHOP_VIEC (phase32). Việc cần làm → «Tạo công việc» sinh 1 việc trong DUAN_QUANLYCONGVIEC (cần dự án của cuộc họp).
    // Sửa: người tạo, chủ trì, thư ký hoặc admin/ceo; đã chốt thì chỉ admin/ceo mở lại.
    public class CuocHopRequest
    {
        public Guid? Id { get; set; }
        public string? TieuDe { get; set; }
        public DateTime? ThoiGian { get; set; }
        public string? DiaDiem { get; set; }
        public Guid? DatPhongId { get; set; }
        public Guid? DuAnId { get; set; }
        public Guid? ChuTriId { get; set; }
        public Guid? ThuKyId { get; set; }
        public string? ThanhPhan { get; set; }
        public string? ChuongTrinh { get; set; }
        public string? NoiDung { get; set; }
        public string? KetLuan { get; set; }
        public int? TrangThai { get; set; }
        public string? TuKhoa { get; set; }
        // Việc cần làm
        public Guid? CuocHopId { get; set; }
        public Guid? ViecId { get; set; }
        public Guid? NguoiThucHienId { get; set; }
        public DateTime? HanXuLy { get; set; }
    }

    public interface ICuocHopService
    {
        BaseResponse<object> DanhSach(CuocHopRequest r);
        BaseResponse<object> ChiTiet(CuocHopRequest r);
        BaseResponse<object> Luu(CuocHopRequest r);
        BaseResponse<object> Xoa(CuocHopRequest r);
        BaseResponse<object> ViecLuu(CuocHopRequest r);
        BaseResponse<object> ViecXoa(CuocHopRequest r);
        BaseResponse<object> TaoCongViec(CuocHopRequest r);
        BaseResponse<object> DatPhong(CuocHopRequest r);
    }

    [RegisterClassAsTransient]
    public class CuocHopService : ICuocHopService
    {
        private readonly IHttpContextAccessor _ctx; private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config;
        public CuocHopService(IHttpContextAccessor ctx, IEncryptDecrypt enc, IConfiguration config) { _ctx = ctx; _enc = enc; _config = config; }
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
        private int Ghi(string sql, params (string, object?)[] p)
        {
            using var cn = Mo(); using var cmd = new SqlCommand(sql, cn) { CommandTimeout = 60 };
            foreach (var (t, g) in p) cmd.Parameters.AddWithValue(t, g ?? DBNull.Value);
            return cmd.ExecuteNonQuery();
        }
        private Guid? Toi() => Doc("SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted,0) = 0", ("@u", Nguoi)).FirstOrDefault()?["Id"] as Guid?;
        private static string? Cat(string? s, int n) { s = s?.Trim(); return string.IsNullOrEmpty(s) ? null : (s.Length > n ? s[..n] : s); }
        private const string TEN = "LTRIM(ISNULL({0}.HoLot,'') + ' ' + ISNULL({0}.Ten,''))";
        // Quyền sửa: trả về null nếu được sửa, ngược lại là thông báo lỗi
        private string? KiemSua(Guid? id, bool moChot = false)
        {
            var h = Doc("SELECT NguoiTao, ChuTriId, ThuKyId, TrangThai FROM dbo.HT_CUOCHOP WHERE Id = @id AND IsDeleted = 0", ("@id", id)).FirstOrDefault();
            if (h == null) return "Không tìm thấy cuộc họp.";
            var toi = Toi();
            var duoc = LaQuanTri || string.Equals(h["NguoiTao"]?.ToString(), Nguoi, StringComparison.OrdinalIgnoreCase) || (toi != null && (h["ChuTriId"] as Guid? == toi || h["ThuKyId"] as Guid? == toi));
            if (!duoc) return "Chỉ người tạo, chủ trì, thư ký hoặc quản trị được sửa biên bản.";
            if (Convert.ToInt32(h["TrangThai"]) == 1 && !LaQuanTri && !moChot) return "Biên bản đã chốt — chỉ quản trị được sửa.";
            return null;
        }

        public BaseResponse<object> DanhSach(CuocHopRequest r)
        {
            try
            {
                var k = "%" + (r.TuKhoa ?? "").Trim() + "%";
                return Ok(Doc($@"SELECT TOP 300 h.Id, h.TieuDe, h.ThoiGian, h.DiaDiem, h.DuAnId, da.MaDuAn, da.TenDuAn, h.ChuTriId, {string.Format(TEN, "ct")} AS ChuTri, h.TrangThai, h.NguoiTao,
                        (SELECT COUNT(*) FROM dbo.HT_CUOCHOP_VIEC v WHERE v.CuocHopId = h.Id AND v.IsDeleted = 0) AS SoViec,
                        (SELECT COUNT(*) FROM dbo.HT_CUOCHOP_VIEC v WHERE v.CuocHopId = h.Id AND v.IsDeleted = 0 AND v.CongViecId IS NOT NULL) AS SoViecDaGiao
                    FROM dbo.HT_CUOCHOP h LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = h.DuAnId LEFT JOIN dbo.TAIKHOAN ct ON ct.Id = h.ChuTriId
                    WHERE h.IsDeleted = 0 AND (@k = '%%' OR h.TieuDe LIKE @k OR h.ThanhPhan LIKE @k OR h.KetLuan LIKE @k OR da.TenDuAn LIKE @k)
                    ORDER BY h.ThoiGian DESC", ("@k", k)));
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> ChiTiet(CuocHopRequest r)
        {
            try
            {
                var h = Doc($@"SELECT h.*, da.MaDuAn, da.TenDuAn, {string.Format(TEN, "ct")} AS ChuTri, {string.Format(TEN, "tk")} AS ThuKy
                               FROM dbo.HT_CUOCHOP h LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = h.DuAnId LEFT JOIN dbo.TAIKHOAN ct ON ct.Id = h.ChuTriId LEFT JOIN dbo.TAIKHOAN tk ON tk.Id = h.ThuKyId
                               WHERE h.Id = @id AND h.IsDeleted = 0", ("@id", r.Id)).FirstOrDefault();
                if (h == null) return Loi("Không tìm thấy cuộc họp.");
                var v = Doc($@"SELECT v.Id, v.NoiDung, v.NguoiThucHienId, {string.Format(TEN, "t")} AS NguoiThucHien, v.HanXuLy, v.CongViecId, c.TrangThaiId, c.TienDo
                               FROM dbo.HT_CUOCHOP_VIEC v LEFT JOIN dbo.TAIKHOAN t ON t.Id = v.NguoiThucHienId LEFT JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = v.CongViecId
                               WHERE v.CuocHopId = @id AND v.IsDeleted = 0 ORDER BY v.ThuTu", ("@id", r.Id));
                return Ok(new { CuocHop = h, Viec = v, DuocSua = KiemSua(r.Id) == null, QuanTri = LaQuanTri });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> Luu(CuocHopRequest r)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(r.TieuDe)) return Loi("Nhập tiêu đề cuộc họp.");
                if (r.ThoiGian == null) return Loi("Nhập thời gian họp.");
                var p = new (string, object?)[] { ("@td", Cat(r.TieuDe, 300)), ("@tg", r.ThoiGian), ("@dd", Cat(r.DiaDiem, 300)), ("@dp", r.DatPhongId), ("@da", r.DuAnId), ("@ct", r.ChuTriId), ("@tk", r.ThuKyId),
                    ("@tp", Cat(r.ThanhPhan, 2000)), ("@chg", r.ChuongTrinh), ("@nd", r.NoiDung), ("@kl", r.KetLuan), ("@u", Nguoi) };
                if (r.Id == null || r.Id == Guid.Empty)
                {
                    var id = Guid.NewGuid();
                    Ghi(@"INSERT dbo.HT_CUOCHOP (Id, TieuDe, ThoiGian, DiaDiem, DatPhongId, DuAnId, ChuTriId, ThuKyId, ThanhPhan, ChuongTrinh, NoiDung, KetLuan, TrangThai, NgayTao, NguoiTao, IsDeleted)
                          VALUES (@id, @td, @tg, @dd, @dp, @da, @ct, @tk, @tp, @chg, @nd, @kl, 0, GETDATE(), @u, 0)", p.Append(("@id", (object?)id)).ToArray());
                    return Ok(new { Id = id });
                }
                var loi = KiemSua(r.Id, r.TrangThai == 0); if (loi != null) return Loi(loi);
                Ghi(@"UPDATE dbo.HT_CUOCHOP SET TieuDe = @td, ThoiGian = @tg, DiaDiem = @dd, DatPhongId = @dp, DuAnId = @da, ChuTriId = @ct, ThuKyId = @tk, ThanhPhan = @tp, ChuongTrinh = @chg,
                      NoiDung = @nd, KetLuan = @kl, TrangThai = ISNULL(@tt, TrangThai), NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @id",
                    p.Concat(new (string, object?)[] { ("@id", r.Id), ("@tt", r.TrangThai) }).ToArray());
                return Ok(new { r.Id });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> Xoa(CuocHopRequest r)
        {
            try
            {
                var loi = KiemSua(r.Id); if (loi != null) return Loi(loi);
                Ghi("UPDATE dbo.HT_CUOCHOP SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @id", ("@id", r.Id), ("@u", Nguoi));
                return Ok(new { r.Id });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> ViecLuu(CuocHopRequest r)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(r.NoiDung)) return Loi("Nhập nội dung việc cần làm.");
                var loi = KiemSua(r.CuocHopId); if (loi != null) return Loi(loi);
                if (r.ViecId == null)
                {
                    var id = Guid.NewGuid();
                    Ghi(@"INSERT dbo.HT_CUOCHOP_VIEC (Id, CuocHopId, NoiDung, NguoiThucHienId, HanXuLy, ThuTu, IsDeleted)
                          VALUES (@id, @ch, @nd, @th, @han, (SELECT ISNULL(MAX(ThuTu),0) + 1 FROM dbo.HT_CUOCHOP_VIEC WHERE CuocHopId = @ch), 0)",
                        ("@id", id), ("@ch", r.CuocHopId), ("@nd", Cat(r.NoiDung, 500)), ("@th", r.NguoiThucHienId), ("@han", r.HanXuLy?.Date));
                    return Ok(new { Id = id });
                }
                Ghi("UPDATE dbo.HT_CUOCHOP_VIEC SET NoiDung = @nd, NguoiThucHienId = @th, HanXuLy = @han WHERE Id = @id AND CuocHopId = @ch AND IsDeleted = 0",
                    ("@id", r.ViecId), ("@ch", r.CuocHopId), ("@nd", Cat(r.NoiDung, 500)), ("@th", r.NguoiThucHienId), ("@han", r.HanXuLy?.Date));
                return Ok(new { Id = r.ViecId });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> ViecXoa(CuocHopRequest r)
        {
            try
            {
                var loi = KiemSua(r.CuocHopId); if (loi != null) return Loi(loi);
                Ghi("UPDATE dbo.HT_CUOCHOP_VIEC SET IsDeleted = 1 WHERE Id = @id AND CuocHopId = @ch", ("@id", r.ViecId), ("@ch", r.CuocHopId));
                return Ok(new { Id = r.ViecId });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        // Tạo công việc QLCV từ một mục việc cần làm (hoặc mọi mục chưa giao nếu ViecId null)
        public BaseResponse<object> TaoCongViec(CuocHopRequest r)
        {
            try
            {
                var loi = KiemSua(r.CuocHopId, true); if (loi != null) return Loi(loi);
                var h = Doc("SELECT TieuDe, ThoiGian, DuAnId FROM dbo.HT_CUOCHOP WHERE Id = @id", ("@id", r.CuocHopId)).First();
                if (h["DuAnId"] == null) return Loi("Chọn dự án cho cuộc họp trước khi giao việc (công việc QLCV luôn thuộc một dự án).");
                var ds = Doc("SELECT Id, NoiDung, NguoiThucHienId, HanXuLy FROM dbo.HT_CUOCHOP_VIEC WHERE CuocHopId = @ch AND IsDeleted = 0 AND CongViecId IS NULL AND (@v IS NULL OR Id = @v)",
                    ("@ch", r.CuocHopId), ("@v", r.ViecId));
                if (ds.Count == 0) return Loi("Không còn việc nào chưa giao.");
                var ngayHop = (DateTime)h["ThoiGian"]!;
                int dem = 0;
                foreach (var v in ds)
                {
                    var cv = Guid.NewGuid(); var th = v["NguoiThucHienId"] as Guid?;
                    var han = v["HanXuLy"] as DateTime? ?? ngayHop.Date.AddDays(7);
                    using var cn = Mo(); using var tx = cn.BeginTransaction();
                    try
                    {
                        using (var c1 = new SqlCommand(@"INSERT dbo.DUAN_QUANLYCONGVIEC (Id, TenCongViec, DuAnId, GhiChu, NguoiThucHienId, AssignTo, TrangThaiId, DuKienTuNgay, DuKienDenNgay, TienDo, NgayTao, NguoiTao, IsActived, IsDeleted, IsXacNhan)
                                VALUES (@id, @ten, @da, @gc, @th, @th, @tt, @tu, @den, 0, GETDATE(), @u, 1, 0, 0)", cn, tx))
                        {
                            c1.Parameters.AddWithValue("@id", cv); c1.Parameters.AddWithValue("@ten", v["NoiDung"]); c1.Parameters.AddWithValue("@da", h["DuAnId"]);
                            c1.Parameters.AddWithValue("@gc", "Từ biên bản họp «" + h["TieuDe"] + "» ngày " + ngayHop.ToString("dd/MM/yyyy", CultureInfo.InvariantCulture));
                            c1.Parameters.AddWithValue("@th", (object?)th ?? DBNull.Value); c1.Parameters.AddWithValue("@tt", th == null ? 1 : 2);
                            c1.Parameters.AddWithValue("@tu", DateTime.Today > ngayHop.Date ? DateTime.Today : ngayHop.Date); c1.Parameters.AddWithValue("@den", han); c1.Parameters.AddWithValue("@u", Nguoi);
                            c1.ExecuteNonQuery();
                        }
                        using (var c2 = new SqlCommand("UPDATE dbo.HT_CUOCHOP_VIEC SET CongViecId = @cv WHERE Id = @id AND CongViecId IS NULL", cn, tx))
                        { c2.Parameters.AddWithValue("@cv", cv); c2.Parameters.AddWithValue("@id", v["Id"]); if (c2.ExecuteNonQuery() == 0) { tx.Rollback(); continue; } }
                        tx.Commit(); dem++;
                    }
                    catch { tx.Rollback(); throw; }
                }
                return Ok(new { SoViec = dem });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        // Lượt đặt phòng gần đây (để gắn cuộc họp)
        public BaseResponse<object> DatPhong(CuocHopRequest r)
        {
            try
            {
                return Ok(Doc(@"SELECT TOP 50 d.Id, d.TieuDe, d.TuLuc, d.DenLuc, p.Ten AS Phong FROM dbo.HT_PHONGHOP_DAT d JOIN dbo.HT_PHONGHOP p ON p.Id = d.PhongId
                                WHERE d.TrangThai = 1 AND d.TuLuc >= DATEADD(day, -30, GETDATE()) ORDER BY d.TuLuc DESC"));
            }
            catch (Exception ex) { return Loi(ex); }
        }
    }
}
