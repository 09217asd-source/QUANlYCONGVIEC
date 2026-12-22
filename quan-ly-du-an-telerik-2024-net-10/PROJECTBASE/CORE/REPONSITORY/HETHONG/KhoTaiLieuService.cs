using AutoDependencyRegistration.Attributes;
using ENCRYPT;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using MODELS;
using System;
using System.Collections.Generic;
using System.Data;
using System.IO;
using System.Linq;

namespace REPONSITORY.HETHONG
{
    // ===== KHO TÀI LIỆU CHUNG (01/12/2026) — Odoo Documents, 1Office, Base Drive =====
    // HT_TAILIEU_THUMUC (cây, phạm vi kế thừa từ thư mục gốc) + HT_TAILIEU (tệp varbinary, phiên bản). Phase29.
    // Xem: CONGTY mọi người · PHONGBAN người cùng TAIKHOAN.PhongBanId · RIENG người tạo; admin/ceo xem tất cả.
    // Tạo thư mục gốc CONGTY: admin/ceo. Tải lên: ai xem được thư mục. Xoá tệp/thư mục: người tạo hoặc admin/ceo.
    public class KhoTaiLieuRequest
    {
        public Guid? Id { get; set; }
        public Guid? ThuMucId { get; set; }
        public Guid? ChaId { get; set; }
        public string? Ten { get; set; }
        public string? PhamVi { get; set; }
        public string? TenFile { get; set; }
        public string? LoaiFile { get; set; }
        public string? NoiDungBase64 { get; set; }
        public string? MoTa { get; set; }
        public string? TuKhoa { get; set; }
    }

    public interface IKhoTaiLieuService
    {
        BaseResponse<object> Cay(KhoTaiLieuRequest r);
        BaseResponse<object> Tep(KhoTaiLieuRequest r);
        BaseResponse<object> ThuMucLuu(KhoTaiLieuRequest r);
        BaseResponse<object> ThuMucXoa(KhoTaiLieuRequest r);
        BaseResponse<object> TaiLen(KhoTaiLieuRequest r);
        BaseResponse<object> TaiVe(KhoTaiLieuRequest r);
        BaseResponse<object> PhienBan(KhoTaiLieuRequest r);
        BaseResponse<object> TepXoa(KhoTaiLieuRequest r);
    }

    [RegisterClassAsTransient]
    public class KhoTaiLieuService : IKhoTaiLieuService
    {
        private const long TOI_DA = 30L * 1024 * 1024;
        private readonly IHttpContextAccessor _ctx; private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config;
        public KhoTaiLieuService(IHttpContextAccessor ctx, IEncryptDecrypt enc, IConfiguration config) { _ctx = ctx; _enc = enc; _config = config; }
        private string Nguoi => (_ctx.HttpContext?.User?.Identity?.Name ?? "system").Trim();
        private bool LaQuanTri => global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.LaQuanTriHoacCeo(_ctx.HttpContext);   // 12/12/2026: trước Nguoi is "admin" or "ceo" — nay + người có «Toàn quyền như admin»
        private static BaseResponse<object> Ok(object? d) => new() { Data = d };
        private static BaseResponse<object> Loi(string m) => new() { Error = true, Message = m };
        private static BaseResponse<object> Loi(Exception ex) => new() { Error = true, Message = ex is SqlException s ? s.Errors.Cast<SqlError>().FirstOrDefault()?.Message ?? s.Message : ex.Message };
        private SqlConnection Mo() { var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext"))); cn.Open(); return cn; }
        private List<Dictionary<string, object?>> Doc(string sql, params (string, object?)[] p)
        {
            using var cn = Mo(); using var cmd = new SqlCommand(sql, cn) { CommandTimeout = 120 };
            foreach (var (t, g) in p) cmd.Parameters.AddWithValue(t, g ?? DBNull.Value);
            using var rd = cmd.ExecuteReader(); var l = new List<Dictionary<string, object?>>();
            while (rd.Read()) { var d = new Dictionary<string, object?>(StringComparer.OrdinalIgnoreCase); for (int i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i); l.Add(d); }
            return l;
        }
        private int Ghi(string sql, params (string, object?)[] p)
        {
            using var cn = Mo(); using var cmd = new SqlCommand(sql, cn) { CommandTimeout = 120 };
            foreach (var (t, g) in p) { if (g is byte[] b) cmd.Parameters.Add(t, SqlDbType.VarBinary, -1).Value = b; else cmd.Parameters.AddWithValue(t, g ?? DBNull.Value); }
            return cmd.ExecuteNonQuery();
        }
        private static string? Cat(string? s, int n) { s = s?.Trim(); return string.IsNullOrEmpty(s) ? null : (s.Length > n ? s[..n] : s); }
        private Guid? PhongBanToi() => Doc("SELECT TOP 1 PhongBanId FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted,0) = 0", ("@u", Nguoi)).FirstOrDefault()?["PhongBanId"] as Guid?;
        // Điều kiện xem thư mục (alias t)
        private const string DK_XEM = "(@qt = 1 OR t.PhamVi = 'CONGTY' OR (t.PhamVi = 'PHONGBAN' AND t.PhongBanId = @pb) OR (t.PhamVi = 'RIENG' AND t.NguoiTao = @u))";
        private (string, object?)[] PXem() => new (string, object?)[] { ("@qt", LaQuanTri ? 1 : 0), ("@pb", PhongBanToi()), ("@u", Nguoi) };
        private Dictionary<string, object?>? ThuMucXemDuoc(Guid? id) => id == null ? null :
            Doc($"SELECT t.Id, t.PhamVi, t.PhongBanId, t.NguoiTao FROM dbo.HT_TAILIEU_THUMUC t WHERE t.Id = @id AND t.IsDeleted = 0 AND {DK_XEM}", PXem().Append(("@id", (object?)id)).ToArray()).FirstOrDefault();

        public BaseResponse<object> Cay(KhoTaiLieuRequest r)
        {
            try
            {
                var rows = Doc($@"SELECT t.Id, t.ChaId, t.Ten, t.PhamVi, t.PhongBanId, pb.TenGoi AS TenPhongBan, t.NguoiTao,
                                    (SELECT COUNT(*) FROM dbo.HT_TAILIEU f WHERE f.ThuMucId = t.Id AND f.IsDeleted = 0 AND f.LaBanMoi = 1) AS SoTep
                                  FROM dbo.HT_TAILIEU_THUMUC t LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = t.PhongBanId
                                  WHERE t.IsDeleted = 0 AND {DK_XEM} ORDER BY CASE t.PhamVi WHEN 'CONGTY' THEN 0 WHEN 'PHONGBAN' THEN 1 ELSE 2 END, t.Ten", PXem());
                return Ok(new { ThuMuc = rows, QuanTri = LaQuanTri });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        // Tệp trong thư mục; có TuKhoa thì tìm trong mọi thư mục xem được
        public BaseResponse<object> Tep(KhoTaiLieuRequest r)
        {
            try
            {
                var tim = !string.IsNullOrWhiteSpace(r.TuKhoa);
                if (!tim && ThuMucXemDuoc(r.ThuMucId) == null) return Loi("Không có quyền xem thư mục này.");
                var rows = Doc($@"SELECT TOP 500 f.Id, f.ThuMucId, t.Ten AS TenThuMuc, f.TenFile, f.LoaiFile, f.KichThuoc, f.MoTa, f.PhienBan, f.NgayTao, f.NguoiTao,
                                    CAST(CASE WHEN f.NguoiTao = @u OR @qt = 1 THEN 1 ELSE 0 END AS bit) AS DuocXoa
                                  FROM dbo.HT_TAILIEU f JOIN dbo.HT_TAILIEU_THUMUC t ON t.Id = f.ThuMucId AND t.IsDeleted = 0
                                  WHERE f.IsDeleted = 0 AND f.LaBanMoi = 1 AND {DK_XEM}
                                    AND ({(tim ? "f.TenFile LIKE @k OR f.MoTa LIKE @k" : "f.ThuMucId = @tm")}) ORDER BY f.TenFile",
                    PXem().Concat(new (string, object?)[] { ("@tm", r.ThuMucId), ("@k", "%" + (r.TuKhoa ?? "").Trim() + "%") }).ToArray());
                return Ok(rows);
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> ThuMucLuu(KhoTaiLieuRequest r)
        {
            try
            {
                var ten = Cat(r.Ten, 200); if (ten == null) return Loi("Nhập tên thư mục.");
                if (r.Id != null && r.Id != Guid.Empty)
                {
                    var n = Ghi("UPDATE dbo.HT_TAILIEU_THUMUC SET Ten = @t WHERE Id = @id AND IsDeleted = 0 AND (@qt = 1 OR NguoiTao = @u)", ("@t", ten), ("@id", r.Id), ("@qt", LaQuanTri ? 1 : 0), ("@u", Nguoi));
                    return n == 0 ? Loi("Chỉ người tạo hoặc quản trị được đổi tên thư mục.") : Ok(new { r.Id });
                }
                string pv; Guid? pb = null;
                if (r.ChaId != null)
                {
                    var cha = ThuMucXemDuoc(r.ChaId); if (cha == null) return Loi("Không có quyền với thư mục cha.");
                    pv = cha["PhamVi"]!.ToString()!; pb = cha["PhongBanId"] as Guid?;
                }
                else
                {
                    pv = (r.PhamVi ?? "RIENG").ToUpperInvariant(); if (pv is not ("CONGTY" or "PHONGBAN" or "RIENG")) return Loi("Phạm vi không hợp lệ.");
                    if (pv == "CONGTY" && !LaQuanTri) return Loi("Chỉ quản trị (admin/ceo) tạo thư mục gốc toàn công ty.");
                    if (pv == "PHONGBAN") { pb = PhongBanToi(); if (pb == null) return Loi("Tài khoản chưa gắn phòng ban."); }
                }
                var id = Guid.NewGuid();
                Ghi("INSERT dbo.HT_TAILIEU_THUMUC (Id, ChaId, Ten, PhamVi, PhongBanId, NgayTao, NguoiTao, IsDeleted) VALUES (@id, @cha, @t, @pv, @pb, GETDATE(), @u, 0)",
                    ("@id", id), ("@cha", r.ChaId), ("@t", ten), ("@pv", pv), ("@pb", pb), ("@u", Nguoi));
                return Ok(new { Id = id });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> ThuMucXoa(KhoTaiLieuRequest r)
        {
            try
            {
                if (Doc("SELECT TOP 1 1 X FROM dbo.HT_TAILIEU_THUMUC WHERE ChaId = @id AND IsDeleted = 0 UNION ALL SELECT TOP 1 1 FROM dbo.HT_TAILIEU WHERE ThuMucId = @id AND IsDeleted = 0", ("@id", r.Id)).Any())
                    return Loi("Thư mục còn thư mục con hoặc tệp — xoá bên trong trước.");
                var n = Ghi("UPDATE dbo.HT_TAILIEU_THUMUC SET IsDeleted = 1 WHERE Id = @id AND IsDeleted = 0 AND (@qt = 1 OR NguoiTao = @u)", ("@id", r.Id), ("@qt", LaQuanTri ? 1 : 0), ("@u", Nguoi));
                return n == 0 ? Loi("Chỉ người tạo hoặc quản trị được xoá thư mục.") : Ok(new { r.Id });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> TaiLen(KhoTaiLieuRequest r)
        {
            try
            {
                if (ThuMucXemDuoc(r.ThuMucId) == null) return Loi("Không có quyền với thư mục này.");
                if (string.IsNullOrWhiteSpace(r.NoiDungBase64)) return Loi("Tệp rỗng.");
                var b64 = r.NoiDungBase64; var phay = b64.IndexOf(','); if (b64.StartsWith("data:", StringComparison.OrdinalIgnoreCase) && phay > 0) b64 = b64[(phay + 1)..];
                byte[] data; try { data = Convert.FromBase64String(b64); } catch { return Loi("Nội dung tệp không hợp lệ."); }
                if (data.Length == 0) return Loi("Tệp rỗng."); if (data.Length > TOI_DA) return Loi("Tệp vượt quá 30MB.");
                var ten = Path.GetFileName((r.TenFile ?? "").Trim()); if (ten == "") ten = "tai-lieu"; if (ten.Length > 500) ten = ten[^500..];
                // Trùng tên trong cùng thư mục → phiên bản mới, bản cũ giữ lại (LaBanMoi = 0)
                var cu = Doc("SELECT TOP 1 Id, PhienBan FROM dbo.HT_TAILIEU WHERE ThuMucId = @tm AND TenFile = @t AND IsDeleted = 0 AND LaBanMoi = 1", ("@tm", r.ThuMucId), ("@t", ten)).FirstOrDefault();
                var id = Guid.NewGuid(); var pb = cu == null ? 1 : Convert.ToInt32(cu["PhienBan"]) + 1;
                if (cu != null) Ghi("UPDATE dbo.HT_TAILIEU SET LaBanMoi = 0 WHERE Id = @id", ("@id", cu["Id"]));
                Ghi(@"INSERT dbo.HT_TAILIEU (Id, ThuMucId, TenFile, LoaiFile, KichThuoc, NoiDung, MoTa, PhienBan, BanCuId, LaBanMoi, NgayTao, NguoiTao, IsDeleted)
                      VALUES (@id, @tm, @t, @l, @kt, @nd, @mt, @pb, @cu, 1, GETDATE(), @u, 0)",
                    ("@id", id), ("@tm", r.ThuMucId), ("@t", ten), ("@l", Cat(r.LoaiFile, 200)), ("@kt", (long)data.Length), ("@nd", data), ("@mt", Cat(r.MoTa, 1000)), ("@pb", pb), ("@cu", cu?["Id"]), ("@u", Nguoi));
                return Ok(new { Id = id, PhienBan = pb });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> TaiVe(KhoTaiLieuRequest r)
        {
            try
            {
                var f = Doc($@"SELECT f.TenFile, f.LoaiFile, f.NoiDung FROM dbo.HT_TAILIEU f JOIN dbo.HT_TAILIEU_THUMUC t ON t.Id = f.ThuMucId
                               WHERE f.Id = @id AND f.IsDeleted = 0 AND {DK_XEM}", PXem().Append(("@id", (object?)r.Id)).ToArray()).FirstOrDefault();
                if (f == null) return Loi("Không tìm thấy tệp hoặc không có quyền.");
                return Ok(new { TenFile = f["TenFile"], LoaiFile = f["LoaiFile"] ?? "application/octet-stream", NoiDungBase64 = f["NoiDung"] is byte[] b ? Convert.ToBase64String(b) : "" });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> PhienBan(KhoTaiLieuRequest r)
        {
            try
            {
                var f = Doc($@"SELECT f.ThuMucId, f.TenFile FROM dbo.HT_TAILIEU f JOIN dbo.HT_TAILIEU_THUMUC t ON t.Id = f.ThuMucId WHERE f.Id = @id AND f.IsDeleted = 0 AND {DK_XEM}",
                    PXem().Append(("@id", (object?)r.Id)).ToArray()).FirstOrDefault();
                if (f == null) return Loi("Không tìm thấy tệp.");
                return Ok(Doc("SELECT Id, PhienBan, KichThuoc, NgayTao, NguoiTao, LaBanMoi FROM dbo.HT_TAILIEU WHERE ThuMucId = @tm AND TenFile = @t AND IsDeleted = 0 ORDER BY PhienBan DESC",
                    ("@tm", f["ThuMucId"]), ("@t", f["TenFile"])));
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> TepXoa(KhoTaiLieuRequest r)
        {
            try
            {
                // Xoá bản mới nhất = xoá cả các bản cũ cùng tên trong thư mục
                var f = Doc("SELECT ThuMucId, TenFile, NguoiTao FROM dbo.HT_TAILIEU WHERE Id = @id AND IsDeleted = 0", ("@id", r.Id)).FirstOrDefault();
                if (f == null) return Loi("Không tìm thấy tệp.");
                if (!LaQuanTri && !string.Equals(f["NguoiTao"]?.ToString(), Nguoi, StringComparison.OrdinalIgnoreCase)) return Loi("Chỉ người tải lên hoặc quản trị được xoá tệp.");
                Ghi("UPDATE dbo.HT_TAILIEU SET IsDeleted = 1, NgayXoa = GETDATE(), NguoiXoa = @u WHERE ThuMucId = @tm AND TenFile = @t AND IsDeleted = 0", ("@tm", f["ThuMucId"]), ("@t", f["TenFile"]), ("@u", Nguoi));
                return Ok(new { r.Id });
            }
            catch (Exception ex) { return Loi(ex); }
        }
    }
}
