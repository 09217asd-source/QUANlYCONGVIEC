using AutoDependencyRegistration.Attributes;
using ENCRYPT;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using MODELS;
using System;
using System.Collections.Generic;
using System.Linq;

namespace REPONSITORY.DUAN
{
    // ===== MỞ RỘNG CÔNG VIỆC + OKR (01/12/2026) — Base Wework, MISA AMIS, 1Office, ClickUp, Jira =====
    // Checklist (DUAN_CONGVIEC_CHECKLIST), người theo dõi (DUAN_CONGVIEC_THEODOI), nhãn dùng chung (HT_NHAN/_GAN), OKR (HT_OKR_MUCTIEU/_KETQUA). Phase28.
    public class CvMoRongRequest
    {
        public Guid? Id { get; set; }
        public Guid? CongViecId { get; set; }
        public string? NoiDung { get; set; }
        public bool? IsXong { get; set; }
        public List<Guid>? Ids { get; set; }
        public Guid? TaiKhoanId { get; set; }
        public string? RefType { get; set; }
        public Guid? RefId { get; set; }
        public Guid? NhanId { get; set; }
        public string? Ten { get; set; }
        public string? Mau { get; set; }
        // OKR
        public string? Ky { get; set; }
        public string? CapDo { get; set; }
        public Guid? ChaId { get; set; }
        public Guid? MucTieuId { get; set; }
        public string? TieuDe { get; set; }
        public string? MoTa { get; set; }
        public Guid? NguoiPhuTrachId { get; set; }
        public int? TrangThai { get; set; }
        public string? CachDo { get; set; }
        public decimal? GiaTriDau { get; set; }
        public decimal? GiaTriDich { get; set; }
        public decimal? GiaTriHienTai { get; set; }
        public string? DonVi { get; set; }
        public decimal? TrongSo { get; set; }
        // Trường tuỳ biến
        public Guid? TruongId { get; set; }
        public string? Kieu { get; set; }
        public string? LuaChon { get; set; }
        public bool? BatBuoc { get; set; }
        public int? ThuTu { get; set; }
        public string? GiaTri { get; set; }
        public bool? IsActived { get; set; }
        // Lịch công việc
        public DateTime? TuNgay { get; set; }
        public DateTime? DenNgay { get; set; }
        public bool? TatCa { get; set; }
    }

    public interface ICongViecMoRongService
    {
        BaseResponse<object> TongHop(CvMoRongRequest r);          // checklist + theo dõi + nhãn của 1 việc
        BaseResponse<object> TomTat(CvMoRongRequest r);
        BaseResponse<object> ConDem(CvMoRongRequest r);           // 10/12/2026 số việc con (ParentId) của nhiều việc — cảnh báo giờ ghi ở việc chính không tính điểm tích luỹ           // số checklist xong/tổng + nhãn cho nhiều việc (thẻ Kanban, lưới)
        BaseResponse<object> ChecklistLuu(CvMoRongRequest r);
        BaseResponse<object> ChecklistDanhDau(CvMoRongRequest r);
        BaseResponse<object> ChecklistXoa(CvMoRongRequest r);
        BaseResponse<object> TheoDoi(CvMoRongRequest r);          // thêm / bỏ người theo dõi (TaiKhoanId null = chính mình, bật/tắt)
        BaseResponse<object> ViecToiTheoDoi(CvMoRongRequest r);
        BaseResponse<object> NhanDs(CvMoRongRequest r);
        BaseResponse<object> NhanGan(CvMoRongRequest r);          // gắn / bỏ (bật/tắt) — Ten mới thì tạo nhãn
        BaseResponse<object> OkrDs(CvMoRongRequest r);
        BaseResponse<object> OkrMucTieuLuu(CvMoRongRequest r);
        BaseResponse<object> OkrKetQuaLuu(CvMoRongRequest r);
        BaseResponse<object> OkrXoa(CvMoRongRequest r);
        BaseResponse<object> TruongDs(CvMoRongRequest r);          // định nghĩa (+ giá trị nếu có RefId)
        BaseResponse<object> TruongDinhNghiaLuu(CvMoRongRequest r); // admin/ceo
        BaseResponse<object> TruongGiaTriLuu(CvMoRongRequest r);
        BaseResponse<object> Lich(CvMoRongRequest r);
    }

    [RegisterClassAsTransient]
    public class CongViecMoRongService : ICongViecMoRongService
    {
        private readonly IHttpContextAccessor _ctx; private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config;
        public CongViecMoRongService(IHttpContextAccessor ctx, IEncryptDecrypt enc, IConfiguration config) { _ctx = ctx; _enc = enc; _config = config; }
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
        private bool CoViec(Guid? id) => id != null && Doc("SELECT 1 X FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @id AND ISNULL(IsDeleted,0) = 0", ("@id", id)).Any();

        // 10/12/2026: người gọi có được sửa phần mở rộng của việc này không — cùng tập sp_QCV_DatUuTien (quản trị · người tạo · thực hiện · được chuyển xử lý ·
        // chủ trì dự án · quản lý của người thực hiện) + người kiểm tra. Trước đây checklist / nhãn / trường tuỳ biến / OKR kết quả ghi được trên việc bất kỳ.
        private bool DuocSuaViec(Guid? congViecId)
        {
            if (congViecId == null || congViecId == Guid.Empty) return false;
            if (LaQuanTri) return true;
            var sql = REPONSITORY.DUAN.QUANLYCONGVIEC.QcvViTriDuyetService.SqlDuocSuaViec.Replace("OR CV.AssignTo = ME.Id", "OR CV.AssignTo = ME.Id OR CV.NguoiKiemTraId = ME.Id");
            try { return Convert.ToInt32(Doc(sql, ("@u", Nguoi), ("@cv", congViecId)).FirstOrDefault()?.Values.FirstOrDefault() ?? 0) == 1; }
            catch { return false; }
        }
        private Guid? ViecCuaMuc(Guid? checklistId) => checklistId == null ? null
            : Doc("SELECT CongViecId FROM dbo.DUAN_CONGVIEC_CHECKLIST WHERE Id = @id AND IsDeleted = 0", ("@id", checklistId)).FirstOrDefault()?["CongViecId"] as Guid?;
        // 10/12/2026: kết quả then chốt OKR — quản trị · người tạo / phụ trách mục tiêu cha · người tạo / phụ trách chính kết quả đó
        private bool DuocSuaOkr(Guid? mucTieuId, Guid? ketQuaId)
        {
            if (LaQuanTri) return true;
            var d = Doc(@"SELECT TOP 1 1 X FROM dbo.HT_OKR_MUCTIEU m
                          LEFT JOIN dbo.HT_OKR_KETQUA k ON k.Id = @kq AND k.MucTieuId = m.Id AND k.IsDeleted = 0
                          JOIN dbo.TAIKHOAN me ON me.UserName = @u AND ISNULL(me.IsDeleted, 0) = 0
                          WHERE m.IsDeleted = 0 AND m.Id = COALESCE(@mt, (SELECT MucTieuId FROM dbo.HT_OKR_KETQUA WHERE Id = @kq AND IsDeleted = 0))
                            AND (m.NguoiTao = @u OR m.NguoiPhuTrachId = me.Id OR k.NguoiTao = @u OR k.NguoiPhuTrachId = me.Id)", ("@mt", mucTieuId), ("@kq", ketQuaId), ("@u", Nguoi));
            return d.Any();
        }

        // ---------------- Công việc: checklist + theo dõi + nhãn ----------------
        public BaseResponse<object> TongHop(CvMoRongRequest r)
        {
            try
            {
                if (r.CongViecId == null) return Loi("Thiếu công việc.");
                var toi = Toi();
                var cl = Doc("SELECT Id, NoiDung, ThuTu, IsXong, NguoiXong, NgayXong FROM dbo.DUAN_CONGVIEC_CHECKLIST WHERE CongViecId = @id AND IsDeleted = 0 ORDER BY ThuTu, NgayTao", ("@id", r.CongViecId));
                var td = Doc(@"SELECT t.Id, t.UserName, LTRIM(ISNULL(t.HoLot,'') + ' ' + ISNULL(t.Ten,'')) AS HoTen FROM dbo.DUAN_CONGVIEC_THEODOI d JOIN dbo.TAIKHOAN t ON t.Id = d.TaiKhoanId
                               WHERE d.CongViecId = @id ORDER BY t.Ten", ("@id", r.CongViecId));
                var nh = Doc(@"SELECT n.Id, n.Ten, n.Mau FROM dbo.HT_NHAN_GAN g JOIN dbo.HT_NHAN n ON n.Id = g.NhanId AND n.IsDeleted = 0
                               WHERE g.RefType = 'CONGVIEC' AND g.RefId = @id ORDER BY n.Ten", ("@id", r.CongViecId));
                return Ok(new { Checklist = cl, TheoDoi = td, Nhan = nh, ToiTheoDoi = toi != null && td.Any(x => x["Id"] as Guid? == toi) });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> TomTat(CvMoRongRequest r)
        {
            try
            {
                var ids = (r.Ids ?? new()).Distinct().Take(1000).ToList(); if (ids.Count == 0) return Ok(new Dictionary<string, object>());
                var kq = new Dictionary<string, Dictionary<string, object?>>();
                foreach (var lo in ids.Chunk(400))
                {
                    var ps = lo.Select((g, i) => ("@i" + i, (object?)g)).ToArray(); var inl = string.Join(",", lo.Select((_, i) => "@i" + i));
                    foreach (var x in Doc($"SELECT CongViecId, COUNT(*) Tong, SUM(CASE WHEN IsXong = 1 THEN 1 ELSE 0 END) Xong FROM dbo.DUAN_CONGVIEC_CHECKLIST WHERE IsDeleted = 0 AND CongViecId IN ({inl}) GROUP BY CongViecId", ps))
                    { var k = x["CongViecId"]!.ToString()!.ToLowerInvariant(); kq[k] = new() { ["Tong"] = x["Tong"], ["Xong"] = x["Xong"], ["Nhan"] = new List<object>() }; }
                    foreach (var x in Doc($@"SELECT g.RefId, n.Ten, n.Mau FROM dbo.HT_NHAN_GAN g JOIN dbo.HT_NHAN n ON n.Id = g.NhanId AND n.IsDeleted = 0 WHERE g.RefType = 'CONGVIEC' AND g.RefId IN ({inl})", ps))
                    {
                        var k = x["RefId"]!.ToString()!.ToLowerInvariant();
                        if (!kq.TryGetValue(k, out var v)) kq[k] = v = new() { ["Tong"] = 0, ["Xong"] = 0, ["Nhan"] = new List<object>() };
                        ((List<object>)v["Nhan"]!).Add(new { Ten = x["Ten"], Mau = x["Mau"] });
                    }
                }
                return Ok(kq);
            }
            catch (Exception ex) { return Loi(ex); }
        }

        // 10/12/2026 — đặc tả «Điểm tích luỹ»: việc chính đã có việc con thì giờ / điểm tính ở việc con (thang điểm laOnly).
        // FE chỉ dùng để CẢNH BÁO khi ghi giờ ở việc chính (không chặn lưu — nguyên tắc «nhập việc không ràng buộc»). Trả { id: số việc con } chỉ cho việc có con.
        public BaseResponse<object> ConDem(CvMoRongRequest r)
        {
            try
            {
                var ids = (r.Ids ?? new()).Where(g => g != Guid.Empty).Distinct().Take(1000).ToList();
                if (r.CongViecId != null && r.CongViecId != Guid.Empty && !ids.Contains(r.CongViecId.Value)) ids.Add(r.CongViecId.Value);
                var kq = new Dictionary<string, object?>();
                foreach (var lo in ids.Chunk(400))
                {
                    var ps = lo.Select((g, i) => ("@i" + i, (object?)g)).ToArray(); var inl = string.Join(",", lo.Select((_, i) => "@i" + i));
                    foreach (var x in Doc($"SELECT ParentId, COUNT(*) SoCon FROM dbo.DUAN_QUANLYCONGVIEC WHERE ISNULL(IsDeleted,0) = 0 AND ParentId IN ({inl}) GROUP BY ParentId", ps))
                        kq[x["ParentId"]!.ToString()!.ToLowerInvariant()] = x["SoCon"];
                }
                return Ok(kq);
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> ChecklistLuu(CvMoRongRequest r)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(r.NoiDung)) return Loi("Nhập nội dung mục.");
                if (r.Id == null || r.Id == Guid.Empty)
                {
                    if (!CoViec(r.CongViecId)) return Loi("Không tìm thấy công việc.");
                    if (!DuocSuaViec(r.CongViecId)) return Loi("Bạn không có quyền sửa công việc này (chỉ người giao việc, người thực hiện, người kiểm tra, người được chuyển xử lý, quản lý hoặc chủ trì dự án).");
                    var id = Guid.NewGuid();
                    Ghi(@"INSERT dbo.DUAN_CONGVIEC_CHECKLIST (Id, CongViecId, NoiDung, ThuTu, IsXong, NgayTao, NguoiTao, IsDeleted)
                          VALUES (@id, @cv, @nd, (SELECT ISNULL(MAX(ThuTu),0) + 1 FROM dbo.DUAN_CONGVIEC_CHECKLIST WHERE CongViecId = @cv), 0, GETDATE(), @u, 0)",
                        ("@id", id), ("@cv", r.CongViecId), ("@nd", Cat(r.NoiDung, 500)), ("@u", Nguoi));
                    return Ok(new { Id = id });
                }
                if (!DuocSuaViec(ViecCuaMuc(r.Id))) return Loi("Bạn không có quyền sửa công việc này (chỉ người giao việc, người thực hiện, người kiểm tra, người được chuyển xử lý, quản lý hoặc chủ trì dự án).");
                Ghi("UPDATE dbo.DUAN_CONGVIEC_CHECKLIST SET NoiDung = @nd WHERE Id = @id AND IsDeleted = 0", ("@id", r.Id), ("@nd", Cat(r.NoiDung, 500)));
                return Ok(new { r.Id });
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> ChecklistDanhDau(CvMoRongRequest r)
        {
            try
            {
                if (!DuocSuaViec(ViecCuaMuc(r.Id))) return Loi("Bạn không có quyền sửa công việc này (chỉ người giao việc, người thực hiện, người kiểm tra, người được chuyển xử lý, quản lý hoặc chủ trì dự án).");
                var n = Ghi(@"UPDATE dbo.DUAN_CONGVIEC_CHECKLIST SET IsXong = @x, NguoiXong = CASE WHEN @x = 1 THEN @u END, NgayXong = CASE WHEN @x = 1 THEN GETDATE() END
                              WHERE Id = @id AND IsDeleted = 0", ("@id", r.Id), ("@x", r.IsXong == true ? 1 : 0), ("@u", Nguoi));
                return n == 0 ? Loi("Không tìm thấy mục.") : Ok(new { r.Id });
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> ChecklistXoa(CvMoRongRequest r)
        {
            try
            {
                if (!DuocSuaViec(ViecCuaMuc(r.Id))) return Loi("Bạn không có quyền sửa công việc này (chỉ người giao việc, người thực hiện, người kiểm tra, người được chuyển xử lý, quản lý hoặc chủ trì dự án).");
                var n = Ghi("UPDATE dbo.DUAN_CONGVIEC_CHECKLIST SET IsDeleted = 1 WHERE Id = @id AND IsDeleted = 0", ("@id", r.Id)); return n == 0 ? Loi("Không tìm thấy mục.") : Ok(new { r.Id });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> TheoDoi(CvMoRongRequest r)
        {
            try
            {
                if (!CoViec(r.CongViecId)) return Loi("Không tìm thấy công việc.");
                var toi = Toi(); var tk = r.TaiKhoanId ?? toi; if (tk == null) return Loi("Không xác định được tài khoản.");
                // 10/12/2026: tự theo dõi / bỏ theo dõi thì ai cũng được; thêm / bỏ NGƯỜI KHÁC theo dõi cần quyền sửa việc
                if (tk != toi && !DuocSuaViec(r.CongViecId)) return Loi("Bạn chỉ thêm / bỏ người theo dõi khác khi có quyền sửa công việc này.");
                var co = Doc("SELECT 1 X FROM dbo.DUAN_CONGVIEC_THEODOI WHERE CongViecId = @cv AND TaiKhoanId = @tk", ("@cv", r.CongViecId), ("@tk", tk)).Any();
                if (co) Ghi("DELETE dbo.DUAN_CONGVIEC_THEODOI WHERE CongViecId = @cv AND TaiKhoanId = @tk", ("@cv", r.CongViecId), ("@tk", tk));
                else Ghi("INSERT dbo.DUAN_CONGVIEC_THEODOI (CongViecId, TaiKhoanId, NgayTao, NguoiTao) VALUES (@cv, @tk, GETDATE(), @u)", ("@cv", r.CongViecId), ("@tk", tk), ("@u", Nguoi));
                return Ok(new { DangTheoDoi = !co });
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> ViecToiTheoDoi(CvMoRongRequest r)
        {
            try
            {
                return Ok(Doc(@"SELECT TOP 300 c.Id, c.TenCongViec, c.TrangThaiId, c.DuKienDenNgay, c.TienDo, da.MaDuAn, da.TenDuAn
                                FROM dbo.DUAN_CONGVIEC_THEODOI d JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = d.CongViecId AND ISNULL(c.IsDeleted,0) = 0
                                LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = c.DuAnId WHERE d.TaiKhoanId = @tk ORDER BY CASE WHEN c.TrangThaiId = 6 THEN 1 ELSE 0 END, c.DuKienDenNgay", ("@tk", Toi())));
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> NhanDs(CvMoRongRequest r)
        {
            try
            {
                return Ok(Doc(@"SELECT n.Id, n.Ten, n.Mau, (SELECT COUNT(*) FROM dbo.HT_NHAN_GAN g WHERE g.NhanId = n.Id) AS SoLan FROM dbo.HT_NHAN n WHERE n.IsDeleted = 0
                                AND (@k = '%%' OR n.Ten LIKE @k) ORDER BY SoLan DESC, n.Ten", ("@k", "%" + (r.Ten ?? "").Trim() + "%")));
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> NhanGan(CvMoRongRequest r)
        {
            try
            {
                var rt = (r.RefType ?? "CONGVIEC").Trim().ToUpperInvariant(); if (rt.Length > 30 || r.RefId == null) return Loi("Thiếu bản ghi.");
                // 10/12/2026: nhãn trên công việc dùng tính tiến độ OKR → chỉ người có quyền sửa việc gắn / gỡ
                if (rt == "CONGVIEC" && !DuocSuaViec(r.RefId)) return Loi("Bạn không có quyền sửa công việc này (chỉ người giao việc, người thực hiện, người kiểm tra, người được chuyển xử lý, quản lý hoặc chủ trì dự án).");
                var nhan = r.NhanId;
                if (nhan == null)
                {
                    var ten = Cat(r.Ten, 60); if (ten == null) return Loi("Nhập tên nhãn.");
                    nhan = Doc("SELECT Id FROM dbo.HT_NHAN WHERE Ten = @t AND IsDeleted = 0", ("@t", ten)).FirstOrDefault()?["Id"] as Guid?;
                    if (nhan == null)
                    {
                        nhan = Guid.NewGuid();
                        var mau = new[] { "#3166B3", "#1e8e3e", "#e65100", "#7b1fa2", "#c5221f", "#00838f", "#5d4037", "#ad1457" }[Math.Abs(ten.GetHashCode()) % 8];
                        Ghi("INSERT dbo.HT_NHAN (Id, Ten, Mau, NgayTao, NguoiTao, IsDeleted) VALUES (@id, @t, @m, GETDATE(), @u, 0)", ("@id", nhan), ("@t", ten), ("@m", Cat(r.Mau, 10) ?? mau), ("@u", Nguoi));
                    }
                }
                var co = Doc("SELECT 1 X FROM dbo.HT_NHAN_GAN WHERE NhanId = @n AND RefType = @t AND RefId = @r", ("@n", nhan), ("@t", rt), ("@r", r.RefId)).Any();
                if (co && r.NhanId != null) Ghi("DELETE dbo.HT_NHAN_GAN WHERE NhanId = @n AND RefType = @t AND RefId = @r", ("@n", nhan), ("@t", rt), ("@r", r.RefId));
                else if (!co) Ghi("INSERT dbo.HT_NHAN_GAN (NhanId, RefType, RefId, NgayTao, NguoiTao) VALUES (@n, @t, @r, GETDATE(), @u)", ("@n", nhan), ("@t", rt), ("@r", r.RefId), ("@u", Nguoi));
                return Ok(new { NhanId = nhan, DaGan = !(co && r.NhanId != null) });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        // ---------------- OKR ----------------
        // Tiến độ kết quả: SO = (hiện tại − đầu)/(đích − đầu); CONGVIEC = việc gắn nhãn đã hoàn thành (TrangThaiId 6) / tổng việc gắn nhãn.
        // Tiến độ mục tiêu = bình quân gia quyền theo TrongSo các kết quả (giới hạn 0–100%).
        public BaseResponse<object> OkrDs(CvMoRongRequest r)
        {
            try
            {
                var ky = (r.Ky ?? DateTime.Today.Year.ToString()).Trim();
                var mt = Doc(@"SELECT m.Id, m.Ky, m.CapDo, m.ChaId, m.TieuDe, m.MoTa, m.NguoiPhuTrachId, LTRIM(ISNULL(t.HoLot,'') + ' ' + ISNULL(t.Ten,'')) AS NguoiPhuTrach, m.TrangThai
                               FROM dbo.HT_OKR_MUCTIEU m LEFT JOIN dbo.TAIKHOAN t ON t.Id = m.NguoiPhuTrachId WHERE m.IsDeleted = 0 AND m.Ky = @k
                               ORDER BY CASE m.CapDo WHEN 'CONGTY' THEN 0 WHEN 'PHONGBAN' THEN 1 ELSE 2 END, m.NgayTao", ("@k", ky));
                var kr = Doc(@"SELECT k.Id, k.MucTieuId, k.TieuDe, k.CachDo, k.GiaTriDau, k.GiaTriDich, k.GiaTriHienTai, k.DonVi, k.NhanId, n.Ten AS TenNhan, k.TrongSo,
                                  k.NguoiPhuTrachId, LTRIM(ISNULL(t.HoLot,'') + ' ' + ISNULL(t.Ten,'')) AS NguoiPhuTrach, k.NgayCapNhat,
                                  (SELECT COUNT(*) FROM dbo.HT_NHAN_GAN g JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = g.RefId AND ISNULL(c.IsDeleted,0) = 0 WHERE g.NhanId = k.NhanId AND g.RefType = 'CONGVIEC') AS SoViec,
                                  (SELECT COUNT(*) FROM dbo.HT_NHAN_GAN g JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = g.RefId AND ISNULL(c.IsDeleted,0) = 0 AND c.TrangThaiId = 6 WHERE g.NhanId = k.NhanId AND g.RefType = 'CONGVIEC') AS SoViecXong
                               FROM dbo.HT_OKR_KETQUA k JOIN dbo.HT_OKR_MUCTIEU m ON m.Id = k.MucTieuId AND m.IsDeleted = 0 AND m.Ky = @k
                               LEFT JOIN dbo.HT_NHAN n ON n.Id = k.NhanId LEFT JOIN dbo.TAIKHOAN t ON t.Id = k.NguoiPhuTrachId
                               WHERE k.IsDeleted = 0 ORDER BY k.NgayTao", ("@k", ky));
                foreach (var k in kr)
                {
                    decimal tl;
                    if (k["CachDo"]?.ToString() == "CONGVIEC") { var tong = Convert.ToDecimal(k["SoViec"]); tl = tong == 0 ? 0 : Convert.ToDecimal(k["SoViecXong"]) / tong; }
                    else { var dau = Convert.ToDecimal(k["GiaTriDau"]); var dich = Convert.ToDecimal(k["GiaTriDich"]); tl = dich == dau ? 0 : (Convert.ToDecimal(k["GiaTriHienTai"]) - dau) / (dich - dau); }
                    k["TienDo"] = Math.Round(Math.Clamp(tl, 0, 1) * 100, 1);
                }
                foreach (var m in mt)
                {
                    var ds = kr.Where(k => k["MucTieuId"] as Guid? == m["Id"] as Guid?).ToList();
                    var ts = ds.Sum(k => Convert.ToDecimal(k["TrongSo"]));
                    m["TienDo"] = ts == 0 ? 0m : Math.Round(ds.Sum(k => Convert.ToDecimal(k["TienDo"]) * Convert.ToDecimal(k["TrongSo"])) / ts, 1);
                    m["KetQua"] = ds;
                }
                return Ok(new { Ky = ky, MucTieu = mt });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> OkrMucTieuLuu(CvMoRongRequest r)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(r.TieuDe)) return Loi("Nhập mục tiêu.");
                var cap = (r.CapDo ?? "CANHAN").ToUpperInvariant(); if (cap is not ("CONGTY" or "PHONGBAN" or "CANHAN")) return Loi("Cấp không hợp lệ.");
                if (cap == "CONGTY" && !LaQuanTri) return Loi("Chỉ ban giám đốc (admin/ceo) đặt mục tiêu cấp công ty.");
                var ky = Cat(r.Ky, 10) ?? DateTime.Today.Year.ToString();
                if (r.ChaId != null && r.ChaId == r.Id) return Loi("Mục tiêu không thể là cha của chính nó.");
                if (r.Id == null || r.Id == Guid.Empty)
                {
                    var id = Guid.NewGuid();
                    Ghi(@"INSERT dbo.HT_OKR_MUCTIEU (Id, Ky, CapDo, ChaId, TieuDe, MoTa, NguoiPhuTrachId, TrangThai, NgayTao, NguoiTao, IsDeleted)
                          VALUES (@id, @ky, @cap, @cha, @td, @mt, @pt, 1, GETDATE(), @u, 0)",
                        ("@id", id), ("@ky", ky), ("@cap", cap), ("@cha", r.ChaId), ("@td", Cat(r.TieuDe, 500)), ("@mt", Cat(r.MoTa, 2000)), ("@pt", r.NguoiPhuTrachId ?? Toi()), ("@u", Nguoi));
                    return Ok(new { Id = id });
                }
                var n = Ghi(@"UPDATE dbo.HT_OKR_MUCTIEU SET Ky = @ky, CapDo = @cap, ChaId = @cha, TieuDe = @td, MoTa = @mt, NguoiPhuTrachId = @pt, TrangThai = ISNULL(@tt, TrangThai),
                              NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @id AND IsDeleted = 0 AND (@qt = 1 OR NguoiTao = @u OR NguoiPhuTrachId = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u))",
                    ("@id", r.Id), ("@ky", ky), ("@cap", cap), ("@cha", r.ChaId), ("@td", Cat(r.TieuDe, 500)), ("@mt", Cat(r.MoTa, 2000)), ("@pt", r.NguoiPhuTrachId), ("@tt", r.TrangThai), ("@u", Nguoi), ("@qt", LaQuanTri ? 1 : 0));
                return n == 0 ? Loi("Chỉ người tạo, người phụ trách hoặc ban giám đốc được sửa mục tiêu này.") : Ok(new { r.Id });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> OkrKetQuaLuu(CvMoRongRequest r)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(r.TieuDe)) return Loi("Nhập kết quả then chốt.");
                var cach = (r.CachDo ?? "SO").ToUpperInvariant() == "CONGVIEC" ? "CONGVIEC" : "SO";
                if (cach == "CONGVIEC" && r.NhanId == null) return Loi("Chọn nhãn công việc để tính tiến độ.");
                if (cach == "SO" && r.GiaTriDich == r.GiaTriDau) return Loi("Giá trị đích phải khác giá trị ban đầu.");
                var p = new (string, object?)[] { ("@td", Cat(r.TieuDe, 500)), ("@c", cach), ("@dau", r.GiaTriDau ?? 0), ("@dich", r.GiaTriDich ?? 100), ("@ht", r.GiaTriHienTai ?? r.GiaTriDau ?? 0),
                    ("@dv", Cat(r.DonVi, 30)), ("@nh", r.NhanId), ("@ts", r.TrongSo is > 0 ? r.TrongSo : 1), ("@pt", r.NguoiPhuTrachId), ("@u", Nguoi) };
                if (r.Id == null || r.Id == Guid.Empty)
                {
                    if (r.MucTieuId == null) return Loi("Thiếu mục tiêu.");
                    if (!DuocSuaOkr(r.MucTieuId, null)) return Loi("Chỉ người tạo / người phụ trách mục tiêu hoặc ban giám đốc được thêm kết quả then chốt.");
                    var id = Guid.NewGuid();
                    Ghi(@"INSERT dbo.HT_OKR_KETQUA (Id, MucTieuId, TieuDe, CachDo, GiaTriDau, GiaTriDich, GiaTriHienTai, DonVi, NhanId, TrongSo, NguoiPhuTrachId, NgayCapNhat, NgayTao, NguoiTao, IsDeleted)
                          VALUES (@id, @mt, @td, @c, @dau, @dich, @ht, @dv, @nh, @ts, @pt, GETDATE(), GETDATE(), @u, 0)", p.Concat(new (string, object?)[] { ("@id", id), ("@mt", r.MucTieuId) }).ToArray());
                    return Ok(new { Id = id });
                }
                if (!DuocSuaOkr(null, r.Id)) return Loi("Chỉ người tạo / người phụ trách mục tiêu hoặc kết quả này, hoặc ban giám đốc được sửa kết quả then chốt.");
                Ghi(@"UPDATE dbo.HT_OKR_KETQUA SET TieuDe = @td, CachDo = @c, GiaTriDau = @dau, GiaTriDich = @dich, GiaTriHienTai = @ht, DonVi = @dv, NhanId = @nh, TrongSo = @ts,
                      NguoiPhuTrachId = @pt, NgayCapNhat = GETDATE() WHERE Id = @id AND IsDeleted = 0", p.Append(("@id", (object?)r.Id)).ToArray());
                return Ok(new { r.Id });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> OkrXoa(CvMoRongRequest r)
        {
            try
            {
                if (r.MucTieuId != null)
                {
                    if (Doc("SELECT 1 X FROM dbo.HT_OKR_MUCTIEU WHERE ChaId = @id AND IsDeleted = 0", ("@id", r.MucTieuId)).Any()) return Loi("Mục tiêu đang có mục tiêu con — xoá hoặc chuyển mục tiêu con trước.");
                    var n = Ghi("UPDATE dbo.HT_OKR_MUCTIEU SET IsDeleted = 1, NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @id AND IsDeleted = 0 AND (@qt = 1 OR NguoiTao = @u)", ("@id", r.MucTieuId), ("@u", Nguoi), ("@qt", LaQuanTri ? 1 : 0));
                    return n == 0 ? Loi("Chỉ người tạo hoặc ban giám đốc được xoá mục tiêu.") : Ok(new { r.MucTieuId });
                }
                if (!DuocSuaOkr(null, r.Id)) return Loi("Chỉ người tạo / người phụ trách mục tiêu hoặc kết quả này, hoặc ban giám đốc được xoá kết quả then chốt.");
                var m = Ghi("UPDATE dbo.HT_OKR_KETQUA SET IsDeleted = 1 WHERE Id = @id AND IsDeleted = 0", ("@id", r.Id));
                return m == 0 ? Loi("Không tìm thấy kết quả.") : Ok(new { r.Id });
            }
            catch (Exception ex) { return Loi(ex); }
        }
            // ---------------- Trường tuỳ biến (HT_TRUONG_TUYBIEN / _GIATRI, phase30) ----------------
        private static readonly HashSet<string> KIEU = new() { "TEXT", "SO", "NGAY", "CHON", "CO" };
        public BaseResponse<object> TruongDs(CvMoRongRequest r)
        {
            try
            {
                var rt = (r.RefType ?? "CONGVIEC").Trim().ToUpperInvariant();
                return Ok(new
                {
                    Truong = Doc(@"SELECT t.Id, t.RefType, t.Ten, t.Kieu, t.LuaChon, t.BatBuoc, t.ThuTu, t.IsActived, v.GiaTri
                                   FROM dbo.HT_TRUONG_TUYBIEN t LEFT JOIN dbo.HT_TRUONG_GIATRI v ON v.TruongId = t.Id AND v.RefId = @r
                                   WHERE t.IsDeleted = 0 AND t.RefType = @t AND (@tat = 1 OR t.IsActived = 1) ORDER BY t.ThuTu, t.Ten",
                        ("@t", rt), ("@r", r.RefId), ("@tat", r.RefId == null ? 1 : 0)),
                    QuanTri = LaQuanTri
                });
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> TruongDinhNghiaLuu(CvMoRongRequest r)
        {
            try
            {
                if (!LaQuanTri) return Loi("Chỉ quản trị (admin/ceo) được định nghĩa trường tuỳ biến.");
                var ten = Cat(r.Ten, 100); if (ten == null) return Loi("Nhập tên trường.");
                var kieu = (r.Kieu ?? "TEXT").ToUpperInvariant(); if (!KIEU.Contains(kieu)) return Loi("Kiểu không hợp lệ.");
                var lc = kieu == "CHON" ? Cat(string.Join(";", (r.LuaChon ?? "").Split(';').Select(x => x.Trim()).Where(x => x != "").Distinct()), 1000) : null;
                if (kieu == "CHON" && lc == null) return Loi("Nhập các lựa chọn, cách nhau bởi dấu ;");
                var rt = (r.RefType ?? "CONGVIEC").Trim().ToUpperInvariant();
                if (r.TruongId == null)
                {
                    var id = Guid.NewGuid();
                    Ghi("INSERT dbo.HT_TRUONG_TUYBIEN (Id, RefType, Ten, Kieu, LuaChon, BatBuoc, ThuTu, IsActived, NgayTao, NguoiTao, IsDeleted) VALUES (@id, @rt, @t, @k, @lc, @bb, @tt, 1, GETDATE(), @u, 0)",
                        ("@id", id), ("@rt", rt), ("@t", ten), ("@k", kieu), ("@lc", lc), ("@bb", r.BatBuoc == true ? 1 : 0), ("@tt", r.ThuTu ?? 100), ("@u", Nguoi));
                    return Ok(new { Id = id });
                }
                Ghi("UPDATE dbo.HT_TRUONG_TUYBIEN SET Ten = @t, Kieu = @k, LuaChon = @lc, BatBuoc = @bb, ThuTu = @tt, IsActived = ISNULL(@act, IsActived), IsDeleted = CASE WHEN @xoa = 1 THEN 1 ELSE 0 END WHERE Id = @id",
                    ("@id", r.TruongId), ("@t", ten), ("@k", kieu), ("@lc", lc), ("@bb", r.BatBuoc == true ? 1 : 0), ("@tt", r.ThuTu ?? 100), ("@act", r.IsActived), ("@xoa", r.TrangThai == -1 ? 1 : 0));
                return Ok(new { Id = r.TruongId });
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> TruongGiaTriLuu(CvMoRongRequest r)
        {
            try
            {
                if (r.TruongId == null || r.RefId == null) return Loi("Thiếu trường hoặc bản ghi.");
                var t = Doc("SELECT Kieu, LuaChon, BatBuoc, Ten, RefType FROM dbo.HT_TRUONG_TUYBIEN WHERE Id = @id AND IsDeleted = 0", ("@id", r.TruongId)).FirstOrDefault();
                if (t == null) return Loi("Không tìm thấy trường.");
                // 10/12/2026: giá trị trường tuỳ biến trên công việc — chỉ người có quyền sửa việc
                if (string.Equals(t["RefType"]?.ToString(), "CONGVIEC", StringComparison.OrdinalIgnoreCase) && !DuocSuaViec(r.RefId)) return Loi("Bạn không có quyền sửa công việc này (chỉ người giao việc, người thực hiện, người kiểm tra, người được chuyển xử lý, quản lý hoặc chủ trì dự án).");
                var v = Cat(r.GiaTri, 1000); var kieu = t["Kieu"]!.ToString();
                if (v == null && (bool)t["BatBuoc"]!) return Loi("Trường «" + t["Ten"] + "» bắt buộc.");
                if (v != null)
                {
                    if (kieu == "SO" && !decimal.TryParse(v.Replace(",", "."), System.Globalization.NumberStyles.Any, System.Globalization.CultureInfo.InvariantCulture, out _)) return Loi("«" + t["Ten"] + "» phải là số.");
                    if (kieu == "NGAY" && !DateTime.TryParse(v, System.Globalization.CultureInfo.InvariantCulture, System.Globalization.DateTimeStyles.None, out _)) return Loi("«" + t["Ten"] + "» phải là ngày.");
                    if (kieu == "CHON" && !(t["LuaChon"]?.ToString() ?? "").Split(';').Contains(v)) return Loi("Giá trị không có trong danh sách lựa chọn.");
                    if (kieu == "CO" && v is not ("1" or "0")) return Loi("Giá trị có/không không hợp lệ.");
                }
                Ghi(@"MERGE dbo.HT_TRUONG_GIATRI AS d USING (SELECT @t AS TruongId, @r AS RefId) s ON d.TruongId = s.TruongId AND d.RefId = s.RefId
                      WHEN MATCHED AND @v IS NULL THEN DELETE
                      WHEN MATCHED THEN UPDATE SET GiaTri = @v, NgaySua = GETDATE(), NguoiSua = @u
                      WHEN NOT MATCHED AND @v IS NOT NULL THEN INSERT (TruongId, RefId, GiaTri, NgaySua, NguoiSua) VALUES (@t, @r, @v, GETDATE(), @u);",
                    ("@t", r.TruongId), ("@r", r.RefId), ("@v", v), ("@u", Nguoi));
                return Ok(new { r.TruongId });
            }
            catch (Exception ex) { return Loi(ex); }
        }
    
        // ---------------- Lịch công việc (ClickUp/Jira Calendar view) ----------------
        // Việc chính có khoảng dự kiến giao với [TuNgay, DenNgay]. Mặc định: việc của tôi (thực hiện / kiểm tra / giao / theo dõi); TatCa chỉ admin/ceo.
        public BaseResponse<object> Lich(CvMoRongRequest r)
        {
            try
            {
                var tu = (r.TuNgay ?? DateTime.Today.AddDays(-35)).Date; var den = (r.DenNgay ?? DateTime.Today.AddDays(42)).Date;
                if ((den - tu).TotalDays > 120) den = tu.AddDays(120);
                var tatCa = r.TatCa == true && LaQuanTri;
                return Ok(Doc($@"SELECT TOP 1500 c.Id, c.TenCongViec, c.DuKienTuNgay, c.DuKienDenNgay, c.TrangThaiId, c.TienDo, da.MaDuAn, da.TenDuAn,
                                    LTRIM(ISNULL(t.HoLot,'') + ' ' + ISNULL(t.Ten,'')) AS NguoiThucHien
                                 FROM dbo.DUAN_QUANLYCONGVIEC c LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = c.DuAnId LEFT JOIN dbo.TAIKHOAN t ON t.Id = c.NguoiThucHienId
                                 WHERE ISNULL(c.IsDeleted,0) = 0 AND c.ParentId IS NULL
                                   AND ISNULL(c.DuKienTuNgay, c.DuKienDenNgay) <= @den AND ISNULL(c.DuKienDenNgay, c.DuKienTuNgay) >= @tu
                                   AND ({(tatCa ? "1 = 1" : "c.NguoiThucHienId = @toi OR c.NguoiKiemTraId = @toi OR c.AssignTo = @toi OR EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_THEODOI d WHERE d.CongViecId = c.Id AND d.TaiKhoanId = @toi)")})
                                 ORDER BY c.DuKienDenNgay", ("@tu", tu), ("@den", den), ("@toi", Toi())));
            }
            catch (Exception ex) { return Loi(ex); }
        }
    }
}
