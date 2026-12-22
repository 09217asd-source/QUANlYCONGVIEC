using AutoDependencyRegistration.Attributes;
using ENCRYPT;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using MODELS;
using System;
using System.Collections.Generic;
using System.Data;
using System.Linq;

namespace REPONSITORY.DUAN.QUANLYCONGVIEC
{
    // ===== Phase 19 (30/11/2026): TỰ SINH CÔNG VIỆC GHI GIỜ CÔNG KHI NHẬP LIỆU =====
    // Bộ lọc BE (BE/Helper/GioCongTuDongFilter) gọi GhiNhan sau mỗi thao tác THÊM MỚI thành công ở các route trong
    // HT_GIOCONG_TUDONG_LOAI → sp_GIOCONG_TUDONG_GhiNhan gom vào việc "Nhập liệu: <loại> — ngày" của người thao tác.
    // Danh mục định mức + cấu hình (bật/tắt, dự án mặc định) sửa ở màn QLCV › Định mức giờ nhập liệu.
    public class GioCongLoaiRow
    {
        public Guid? Id { get; set; }
        public string? Ma { get; set; }
        public string? Ten { get; set; }
        public string? Route { get; set; }
        public int DinhMucPhut { get; set; }
        public bool IsActived { get; set; } = true;
        public int ThuTu { get; set; } = 100;
        public string? MoTa { get; set; }
    }
    public class GioCongCauHinhRow { public bool BatTat { get; set; } = true; public string? MaDuAnMacDinh { get; set; } }

    public interface IGioCongTuDongService
    {
        bool CoApDung(string? route);
        void GhiNhan(string userName, string route, Guid? refId, Guid? duAnId, string? moTa);
        BaseResponse<object> LoaiList();
        BaseResponse<object> LoaiLuu(GioCongLoaiRow r);
        BaseResponse<object> LoaiXoa(Guid id);
        BaseResponse<object> CauHinh();
        BaseResponse<object> CauHinhLuu(GioCongCauHinhRow r);
    }

    [RegisterClassAsTransient]
    public class GioCongTuDongService : IGioCongTuDongService
    {
        private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config; private readonly IHttpContextAccessor _ctx;
        public GioCongTuDongService(IEncryptDecrypt enc, IConfiguration config, IHttpContextAccessor ctx) { _enc = enc; _config = config; _ctx = ctx; }
        private string Nguoi => _ctx.HttpContext?.User?.Identity?.Name ?? "";

        // Danh sách route áp dụng — nhớ 2 phút để mỗi POST không phải hỏi CSDL; sửa danh mục thì xóa nhớ.
        private static HashSet<string>? _route; private static DateTime _hetHan = DateTime.MinValue; private static readonly object _khoa = new();
        private static void XoaNho() { lock (_khoa) { _route = null; _hetHan = DateTime.MinValue; } }

        private SqlConnection Mo() { var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext"))); cn.Open(); return cn; }
        private static object Db(object? v) => v == null ? DBNull.Value : v is string s ? (string.IsNullOrWhiteSpace(s) ? DBNull.Value : s.Trim()) : v;
        private List<Dictionary<string, object?>> Doc(string sql, CommandType kieu, params (string, object?)[] p)
        {
            using var cn = Mo(); using var cmd = new SqlCommand(sql, cn) { CommandType = kieu, CommandTimeout = 30 };
            foreach (var (t, g) in p) cmd.Parameters.AddWithValue(t, Db(g));
            using var rd = cmd.ExecuteReader(); var ds = new List<Dictionary<string, object?>>();
            while (rd.Read()) { var d = new Dictionary<string, object?>(StringComparer.Ordinal); for (int i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i); ds.Add(d); }
            return ds;
        }
        private int Ghi(string sql, params (string, object?)[] p)
        {
            using var cn = Mo(); using var cmd = new SqlCommand(sql, cn) { CommandTimeout = 30 };
            foreach (var (t, g) in p) cmd.Parameters.AddWithValue(t, Db(g));
            return cmd.ExecuteNonQuery();
        }
        private static BaseResponse<object> Loi(Exception ex) => new() { Error = true, Message = ex is SqlException s ? s.Errors.Cast<SqlError>().FirstOrDefault()?.Message ?? s.Message : ex.Message };
        private static void Can(bool dk, string tb) { if (!dk) throw new Exception(tb); }
        public static string ChuanRoute(string? r) => (r ?? "").Trim().Trim('/').ToLowerInvariant();

        public bool CoApDung(string? route)
        {
            var r = ChuanRoute(route); if (r.Length == 0) return false;
            var ds = _route;
            if (ds == null || DateTime.UtcNow > _hetHan)
            {
                try
                {
                    var moi = Doc(@"SELECT l.Route FROM dbo.HT_GIOCONG_TUDONG_LOAI l CROSS JOIN dbo.HT_GIOCONG_TUDONG_CAUHINH c WHERE l.BatTat = 1 AND c.BatTat = 1", CommandType.Text)
                        .Select(x => ChuanRoute(x["Route"]?.ToString())).Where(x => x.Length > 0).ToHashSet();
                    lock (_khoa) { _route = moi; _hetHan = DateTime.UtcNow.AddMinutes(2); }
                    ds = moi;
                }
                catch { lock (_khoa) { _route = new HashSet<string>(); _hetHan = DateTime.UtcNow.AddMinutes(2); } return false; }   // chưa có bảng → tắt, không ảnh hưởng chức năng
            }
            return ds.Contains(r);
        }

        public void GhiNhan(string userName, string route, Guid? refId, Guid? duAnId, string? moTa)
        {
            if (string.IsNullOrWhiteSpace(userName)) return;
            Doc("dbo.sp_GIOCONG_TUDONG_GhiNhan", CommandType.StoredProcedure, ("@iUserName", userName), ("@iRoute", ChuanRoute(route)),
                ("@iRefId", refId == Guid.Empty ? null : refId), ("@iDuAnId", duAnId == Guid.Empty ? null : duAnId), ("@iMoTa", moTa?.Length > 500 ? moTa[..500] : moTa));
        }

        public BaseResponse<object> LoaiList()
        {
            try { return new() { Data = Doc("dbo.sp_GIOCONG_TUDONG_LoaiList", CommandType.StoredProcedure) }; }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> LoaiLuu(GioCongLoaiRow r)
        {
            try
            {
                var ten = (r.Ten ?? "").Trim(); Can(ten.Length > 0 && ten.Length <= 200, "Nhập tên thao tác (tối đa 200 ký tự).");
                var route = ChuanRoute(r.Route); Can(route.StartsWith("api/") && route.Length <= 200 && !route.Contains(' '), "Đường dẫn API phải dạng api/<controller>/<hành động>, ví dụ api/quanlythu/insert.");
                Can(!route.Contains("quanlycongviec") && !route.Contains("congviec/insert"), "Không áp dụng cho thao tác thêm công việc (đã ghi giờ trực tiếp trên công việc).");
                Can(r.DinhMucPhut >= 1 && r.DinhMucPhut <= 480, "Định mức từ 1 đến 480 phút.");
                var ma = string.IsNullOrWhiteSpace(r.Ma) ? new string(route.Replace("api/", "").ToUpperInvariant().Where(char.IsLetterOrDigit).Take(40).ToArray()) : r.Ma.Trim().ToUpperInvariant();
                Can(ma.Length > 0 && ma.Length <= 50, "Mã không hợp lệ.");
                if (r.Id.HasValue && r.Id != Guid.Empty)
                    Can(Ghi(@"UPDATE dbo.HT_GIOCONG_TUDONG_LOAI SET Ma=@ma, Ten=@ten, Route=@route, DinhMucPhut=@phut, BatTat=@bat, ThuTu=@tt, MoTa=@mt, NgaySua=GETDATE(), NguoiSua=@u WHERE Id=@id",
                        ("@ma", ma), ("@ten", ten), ("@route", route), ("@phut", r.DinhMucPhut), ("@bat", r.IsActived), ("@tt", r.ThuTu), ("@mt", r.MoTa), ("@u", Nguoi), ("@id", r.Id)) == 1, "Không tìm thấy thao tác.");
                else
                    Ghi(@"INSERT INTO dbo.HT_GIOCONG_TUDONG_LOAI (Id, Ma, Ten, Route, DinhMucPhut, BatTat, ThuTu, MoTa, NgaySua, NguoiSua) VALUES (NEWID(), @ma, @ten, @route, @phut, @bat, @tt, @mt, GETDATE(), @u)",
                        ("@ma", ma), ("@ten", ten), ("@route", route), ("@phut", r.DinhMucPhut), ("@bat", r.IsActived), ("@tt", r.ThuTu), ("@mt", r.MoTa), ("@u", Nguoi));
                XoaNho();
                return new() { Data = new { Ma = ma } };
            }
            catch (SqlException ex) when (ex.Number is 2627 or 2601) { return new() { Error = true, Message = "Mã hoặc đường dẫn API đã có trong danh mục." }; }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> LoaiXoa(Guid id)
        {
            try
            {
                // Đã có nhật ký thì chỉ tắt (giữ lịch sử giờ công); chưa dùng thì xóa hẳn.
                var dung = Doc("SELECT TOP 1 1 x FROM dbo.HT_GIOCONG_TUDONG_NHATKY n JOIN dbo.HT_GIOCONG_TUDONG_LOAI l ON l.Ma = n.Loai WHERE l.Id = @id", CommandType.Text, ("@id", id)).Count > 0;
                Ghi(dung ? "UPDATE dbo.HT_GIOCONG_TUDONG_LOAI SET BatTat = 0, NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @id" : "DELETE FROM dbo.HT_GIOCONG_TUDONG_LOAI WHERE Id = @id", ("@u", Nguoi), ("@id", id));
                XoaNho();
                return new() { Data = new { DaTat = dung } };
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> CauHinh()
        {
            try
            {
                var r = Doc(@"SELECT TOP 1 c.BatTat, d.MaDuAn MaDuAnMacDinh, d.TenDuAn TenDuAnMacDinh FROM dbo.HT_GIOCONG_TUDONG_CAUHINH c LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = c.DuAnMacDinhId", CommandType.Text).FirstOrDefault();
                return new() { Data = r ?? new Dictionary<string, object?> { ["BatTat"] = false } };
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> CauHinhLuu(GioCongCauHinhRow r)
        {
            try
            {
                Guid? da = null;
                if (!string.IsNullOrWhiteSpace(r.MaDuAnMacDinh))
                {
                    var d = Doc("SELECT TOP 1 Id FROM dbo.DUAN_QUANLYDUAN WHERE MaDuAn = @ma AND ISNULL(IsDeleted,0) = 0", CommandType.Text, ("@ma", r.MaDuAnMacDinh.Trim())).FirstOrDefault();
                    Can(d != null, "Không tìm thấy dự án có mã " + r.MaDuAnMacDinh.Trim() + ".");
                    da = (Guid)d!["Id"]!;
                }
                Ghi(@"MERGE dbo.HT_GIOCONG_TUDONG_CAUHINH AS t USING (SELECT 1 Id) s ON t.Id = s.Id
                      WHEN MATCHED THEN UPDATE SET BatTat = @bat, DuAnMacDinhId = @da, NgaySua = GETDATE(), NguoiSua = @u
                      WHEN NOT MATCHED THEN INSERT (Id, BatTat, DuAnMacDinhId, NgaySua, NguoiSua) VALUES (1, @bat, @da, GETDATE(), @u);",
                    ("@bat", r.BatTat), ("@da", da), ("@u", Nguoi));
                XoaNho();
                return CauHinh();
            }
            catch (Exception ex) { return Loi(ex); }
        }
    }
}
