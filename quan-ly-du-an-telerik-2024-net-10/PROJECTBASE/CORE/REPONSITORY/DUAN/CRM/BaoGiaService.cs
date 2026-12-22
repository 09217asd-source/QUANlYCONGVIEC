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

namespace REPONSITORY.DUAN.CRM
{
    // ===== Báo giá (phase 13, 30/11/2026) — KH_BAOGIA / _DONG / _DOT; chấp nhận → sp_KH_BAOGIA_ChapNhan (dự án + gói thầu + HĐ + đợt + việc khung) =====
    public class BgRequest { public Guid Id { get; set; } public Guid? CoHoiId { get; set; } public Guid? DuAnId { get; set; } public int TrangThai { get; set; } public Guid? KeHoachMauId { get; set; } public string? MaDuAn { get; set; } }

    public interface IBaoGiaService
    {
        BaseResponse<object> List(Guid? coHoiId, Guid? duAnId = null);
        BaseResponse<object> DonViList();
        BaseResponse<object> LuuIn(JsonElement p);
        BaseResponse<object> LuuDonVi(JsonElement p);
        BaseResponse<object> GoiYTuDuAn(Guid duAnId);
        BaseResponse<object> ChiTiet(Guid id);
        BaseResponse<object> Save(JsonElement p);
        BaseResponse<object> DoiTrangThai(Guid id, int trangThai);
        BaseResponse<object> ChapNhan(Guid id, Guid? keHoachMauId, string? maDuAn);
        BaseResponse<object> KeHoachMau();
    }

    [RegisterClassAsTransient]
    public class BaoGiaService : IBaoGiaService
    {
        private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config; private readonly IHttpContextAccessor _ctx;
        public BaoGiaService(IEncryptDecrypt enc, IConfiguration config, IHttpContextAccessor ctx) { _enc = enc; _config = config; _ctx = ctx; }
        private string Nguoi => _ctx.HttpContext?.User?.Identity?.Name ?? "";
        private static readonly string[] NHOM = { "LICENSE", "TUVAN", "TRIENKHAI", "BAOTRI", "KHAC" };

        private static object Db(object? v) => v == null ? DBNull.Value : v is string s ? (string.IsNullOrWhiteSpace(s) ? DBNull.Value : s.Trim()) : v;
        private SqlConnection Mo() { var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext"))); cn.Open(); return cn; }
        private static List<Dictionary<string, object?>> DocRd(SqlDataReader rd)
        {
            var bo = new List<Dictionary<string, object?>>();
            while (rd.Read()) { var d = new Dictionary<string, object?>(StringComparer.Ordinal); for (int i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i); bo.Add(d); }
            return bo;
        }
        private List<Dictionary<string, object?>> Doc(SqlConnection cn, SqlTransaction? tx, string sql, params (string, object?)[] p)
        {
            using var cmd = new SqlCommand(sql, cn, tx) { CommandTimeout = 120 };
            foreach (var (t, g) in p) cmd.Parameters.AddWithValue(t, Db(g));
            using var rd = cmd.ExecuteReader(); return DocRd(rd);
        }
        private int Ghi(SqlConnection cn, SqlTransaction tx, string sql, params (string, object?)[] p)
        {
            using var cmd = new SqlCommand(sql, cn, tx) { CommandTimeout = 120 };
            foreach (var (t, g) in p) cmd.Parameters.AddWithValue(t, Db(g));
            return cmd.ExecuteNonQuery();
        }
        private static BaseResponse<object> Ok(object d) => new() { Data = d };
        private static BaseResponse<object> Loi(Exception ex) => new() { Error = true, Message = ex is SqlException s ? s.Errors.Cast<SqlError>().FirstOrDefault()?.Message ?? s.Message : ex.Message };
        private static void Can(bool dk, string tb) { if (!dk) throw new Exception(tb); }
        private static string? S(JsonElement e, string k) => e.ValueKind == JsonValueKind.Object && e.TryGetProperty(k, out var v) && v.ValueKind != JsonValueKind.Null ? (v.ValueKind == JsonValueKind.String ? v.GetString() : v.ToString()) : null;
        private static decimal N(JsonElement e, string k) => decimal.TryParse((S(e, k) ?? "").Replace(",", ""), NumberStyles.Any, CultureInfo.InvariantCulture, out var d) ? d : 0;

        public BaseResponse<object> List(Guid? coHoiId, Guid? duAnId = null)
        {
            try
            {
                using var cn = Mo();
                return Ok(Doc(cn, null, @"SELECT b.Id, b.SoBaoGia, b.CoHoiId, b.ChuDauTuId, c.TenToChuc KhachHang, b.TieuDe, CONVERT(varchar(10),b.NgayBaoGia,120) NgayBaoGia,
                        CONVERT(varchar(10),b.HieuLucDen,120) HieuLucDen, b.LoaiTinhPhi, b.TongCong, b.TrangThai, b.DuAnId, b.HopDongId, b.NgayChapNhan, d.MaDuAn
                    FROM dbo.KH_BAOGIA b LEFT JOIN dbo.DM_CHUDAUTU c ON c.Id=b.ChuDauTuId LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id=b.DuAnId
                    WHERE b.IsDeleted=0 AND (@co IS NULL OR b.CoHoiId=@co) AND (@da IS NULL OR b.DuAnId=@da) ORDER BY b.NgayBaoGia DESC, b.SoBaoGia DESC", ("@co", coHoiId), ("@da", duAnId)));
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> ChiTiet(Guid id)
        {
            try
            {
                using var cn = Mo();
                var h = Doc(cn, null, @"SELECT b.*, c.TenToChuc KhachHang, c.MaSoThue, c.DiaChi, c.NguoiLienHe, c.Email EmailKhach, c.SoLienHe DienThoaiKhach,
                        d.MaDuAn, d.TenDuAn, hd.SoHopDong, hd.TenHopDong, CONVERT(varchar(10), hd.NgayKy, 120) NgayKyHopDong
                    FROM dbo.KH_BAOGIA b LEFT JOIN dbo.DM_CHUDAUTU c ON c.Id=b.ChuDauTuId
                    LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id=b.DuAnId LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG hd ON hd.Id=b.HopDongId
                    WHERE b.Id=@id AND b.IsDeleted=0", ("@id", id)).FirstOrDefault();
                Can(h != null, "Không tìm thấy báo giá.");
                return Ok(new
                {
                    BaoGia = h,
                    Dong = Doc(cn, null, "SELECT Dong, NhomDoanhThu, NoiDung, DonViTinh, SoLuong, DonGia, ThanhTien FROM dbo.KH_BAOGIA_DONG WHERE BaoGiaId=@id ORDER BY Dong", ("@id", id)),
                    Dot = Doc(cn, null, "SELECT SoDot, TenDot, MocDieuKien, TyLePhanTram, SoNgaySauKy FROM dbo.KH_BAOGIA_DOT WHERE BaoGiaId=@id ORDER BY SoDot", ("@id", id))
                });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        // Lưu báo giá (thêm/sửa). Dòng & đợt thay toàn bộ. Chỉ sửa khi Nháp / Đã gửi.
        public BaseResponse<object> Save(JsonElement p)
        {
            try
            {
                var tieuDe = (S(p, "TieuDe") ?? "").Trim(); Can(tieuDe != "", "Nhập tiêu đề báo giá.");
                Can(Guid.TryParse(S(p, "ChuDauTuId"), out var cdt), "Chọn khách hàng.");
                Guid.TryParse(S(p, "Id"), out var id); Guid.TryParse(S(p, "CoHoiId"), out var co); Guid.TryParse(S(p, "DuAnId"), out var duAn);
                var ts = N(p, "ThueSuat"); Can(ts >= 0 && ts <= 100, "Thuế suất không hợp lệ.");
                int? loai = int.TryParse(S(p, "LoaiTinhPhi"), out var l) && l >= 1 && l <= 4 ? l : null;
                List<string> nhomHopLe;
                using (var cn0 = Mo()) nhomHopLe = Doc(cn0, null, "SELECT Ma FROM dbo.KT_NHOMDOANHTHU WHERE IsActived=1").Select(x => x["Ma"]!.ToString()!).ToList();
                if (nhomHopLe.Count == 0) nhomHopLe = NHOM.ToList();
                var dong = new List<(int, string?, string, string?, decimal, decimal, decimal)>();
                if (p.TryGetProperty("Dong", out var ds) && ds.ValueKind == JsonValueKind.Array)
                    foreach (var d in ds.EnumerateArray())
                    {
                        var nd = (S(d, "NoiDung") ?? "").Trim(); var sl = N(d, "SoLuong"); var dg = Math.Round(N(d, "DonGia"), 0);
                        if (nd == "" && sl == 0 && dg == 0) continue;
                        Can(nd != "", "Dòng hạng mục thiếu nội dung."); Can(sl >= 0 && dg >= 0, "Số lượng / đơn giá không được âm.");
                        var nhom = (S(d, "NhomDoanhThu") ?? "KHAC").Trim().ToUpperInvariant(); if (!nhomHopLe.Contains(nhom)) nhom = nhomHopLe.Contains("KHAC") ? "KHAC" : nhomHopLe[0];
                        dong.Add((dong.Count + 1, nhom, nd, S(d, "DonViTinh"), sl, dg, Math.Round(sl * dg, 0)));
                    }
                Can(dong.Count > 0, "Báo giá cần ít nhất 1 hạng mục.");
                var dot = new List<(int, string, string?, decimal, int?)>();
                if (p.TryGetProperty("Dot", out var dts) && dts.ValueKind == JsonValueKind.Array)
                    foreach (var d in dts.EnumerateArray())
                    {
                        var ten = (S(d, "TenDot") ?? "").Trim(); var tl = N(d, "TyLePhanTram");
                        if (ten == "" && tl == 0) continue;
                        Can(ten != "" && tl > 0 && tl <= 100, "Đợt thanh toán cần tên và tỷ lệ 0–100%.");
                        dot.Add((dot.Count + 1, ten, S(d, "MocDieuKien"), tl, int.TryParse(S(d, "SoNgaySauKy"), out var sn) ? sn : null));
                    }
                Can(dot.Count == 0 || dot.Sum(x => x.Item4) == 100, "Tổng tỷ lệ các đợt thanh toán phải bằng 100% (hiện " + dot.Sum(x => x.Item4).ToString("0.##") + "%).");
                var truoc = dong.Sum(x => x.Item7); var thue = Math.Round(truoc * ts / 100, 0);
                using var cn = Mo(); using var tx = cn.BeginTransaction();
                if (id != Guid.Empty)
                {
                    var tt = Doc(cn, tx, "SELECT TrangThai FROM dbo.KH_BAOGIA WHERE Id=@id AND IsDeleted=0", ("@id", id)).FirstOrDefault();
                    Can(tt != null, "Không tìm thấy báo giá."); Can(Convert.ToInt32(tt!["TrangThai"]) <= 2, "Báo giá đã chấp nhận / từ chối — không sửa được, hãy tạo bản mới.");
                    Ghi(cn, tx, @"UPDATE dbo.KH_BAOGIA SET TieuDe=@td, ChuDauTuId=@cdt, CoHoiId=@co, NgayBaoGia=ISNULL(@ngay,NgayBaoGia), HieuLucDen=@hl, LoaiTinhPhi=@loai, ThueSuat=@ts, DuAnId=CASE WHEN HopDongId IS NULL THEN ISNULL(@da, DuAnId) ELSE DuAnId END,
                                  TongTruocThue=@truoc, TienThue=@thue, TongCong=@tong, DieuKhoan=@dk, NgaySua=GETDATE(), NguoiSua=@u WHERE Id=@id",
                        ("@td", tieuDe), ("@cdt", cdt), ("@co", co == Guid.Empty ? null : co), ("@ngay", S(p, "NgayBaoGia")), ("@hl", S(p, "HieuLucDen")), ("@loai", loai), ("@ts", ts),
                        ("@truoc", truoc), ("@thue", thue), ("@tong", truoc + thue), ("@dk", S(p, "DieuKhoan")), ("@u", Nguoi), ("@id", id), ("@da", duAn == Guid.Empty ? null : duAn));
                    Ghi(cn, tx, "DELETE FROM dbo.KH_BAOGIA_DONG WHERE BaoGiaId=@id; DELETE FROM dbo.KH_BAOGIA_DOT WHERE BaoGiaId=@id;", ("@id", id));
                }
                else
                {
                    id = Guid.NewGuid();
                    Ghi(cn, tx, @"DECLARE @n INT = (SELECT COUNT(*) FROM dbo.KH_BAOGIA WITH (UPDLOCK, HOLDLOCK) WHERE SoBaoGia LIKE 'BG-'+CAST(YEAR(GETDATE()) AS varchar)+'-%')+1;
                        INSERT INTO dbo.KH_BAOGIA(Id,SoBaoGia,CoHoiId,ChuDauTuId,TieuDe,NgayBaoGia,HieuLucDen,LoaiTinhPhi,ThueSuat,TongTruocThue,TienThue,TongCong,DieuKhoan,TrangThai,NgayTao,NguoiTao,IsDeleted,DuAnId,DonViId,MauIn)
                        VALUES(@id,'BG-'+CAST(YEAR(GETDATE()) AS varchar)+'-'+RIGHT('00'+CAST(@n AS varchar),3),@co,@cdt,@td,ISNULL(@ngay,CAST(GETDATE() AS DATE)),
                               ISNULL(@hl,DATEADD(MONTH,6,CAST(GETDATE() AS DATE))),@loai,@ts,@truoc,@thue,@tong,@dk,1,GETDATE(),@u,0,@da,@dv,@mau)",
                        ("@id", id), ("@co", co == Guid.Empty ? null : co), ("@cdt", cdt), ("@td", tieuDe), ("@ngay", S(p, "NgayBaoGia")), ("@hl", S(p, "HieuLucDen")), ("@loai", loai), ("@ts", ts),
                        ("@truoc", truoc), ("@thue", thue), ("@tong", truoc + thue), ("@dk", S(p, "DieuKhoan")), ("@u", Nguoi),
                        ("@da", duAn == Guid.Empty ? null : duAn), ("@dv", Guid.TryParse(S(p, "DonViId"), out var dv) ? dv : null), ("@mau", S(p, "MauIn")));
                }
                foreach (var d in dong)
                    Ghi(cn, tx, "INSERT INTO dbo.KH_BAOGIA_DONG(BaoGiaId,Dong,NhomDoanhThu,NoiDung,DonViTinh,SoLuong,DonGia,ThanhTien) VALUES(@id,@d,@nh,@nd,@dv,@sl,@dg,@tt)",
                        ("@id", id), ("@d", d.Item1), ("@nh", d.Item2), ("@nd", d.Item3), ("@dv", d.Item4), ("@sl", d.Item5), ("@dg", d.Item6), ("@tt", d.Item7));
                foreach (var d in dot)
                    Ghi(cn, tx, "INSERT INTO dbo.KH_BAOGIA_DOT(BaoGiaId,SoDot,TenDot,MocDieuKien,TyLePhanTram,SoNgaySauKy) VALUES(@id,@s,@t,@m,@tl,@n)",
                        ("@id", id), ("@s", d.Item1), ("@t", d.Item2), ("@m", d.Item3), ("@tl", d.Item4), ("@n", d.Item5));
                // cơ hội: cập nhật giá trị dự kiến theo báo giá mới nhất, chuyển sang "Lập dự toán, báo giá" nếu còn ở giai đoạn trước
                if (co != Guid.Empty)
                    Ghi(cn, tx, @"UPDATE dbo.KH_COHOI SET GiaTriDuKien=@tong, NgaySua=GETDATE(), NguoiSua=@u WHERE Id=@co AND IsDeleted=0 AND NgayDong IS NULL;",
                        ("@tong", truoc + thue), ("@u", Nguoi), ("@co", co));
                tx.Commit();
                // Phase 19: báo giá mới chọn "Dự án mới (tạo tự động)" → tạo dự án + công việc từ hạng mục (giờ công → GioCongDuKien);
                // dự án do báo giá tự tạo → đồng bộ tên/khách/giá trị/công việc mỗi lần lưu. Lỗi bước này không làm mất báo giá đã lưu.
                object? kqDuAn = null;
                try
                {
                    var me = Doc(cn, null, "SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName=@u AND ISNULL(IsDeleted,0)=0", ("@u", Nguoi)).FirstOrDefault();
                    using var cmd = new SqlCommand("dbo.sp_KH_BAOGIA_TaoDuAn", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 120 };
                    cmd.Parameters.AddWithValue("@iBaoGiaId", id); cmd.Parameters.AddWithValue("@iUserNameId", Db(me?["Id"]));
                    cmd.Parameters.AddWithValue("@iMaDuAn", Db(S(p, "MaDuAn"))); cmd.Parameters.AddWithValue("@iTaoDuAn", string.Equals(S(p, "TaoDuAn"), "true", StringComparison.OrdinalIgnoreCase));
                    using var rd = cmd.ExecuteReader(); kqDuAn = DocRd(rd).FirstOrDefault();
                }
                catch (Exception ex2) { kqDuAn = new { Ok = false, ThongBao = "Đã lưu báo giá nhưng chưa tạo được dự án: " + (ex2 is SqlException se ? se.Errors.Cast<SqlError>().FirstOrDefault()?.Message ?? se.Message : ex2.Message) }; }
                return Ok(new { Id = id, TongCong = truoc + thue, DuAn = kqDuAn });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        // 1 Nháp · 2 Đã gửi · 4 Từ chối · 5 Hết hạn (3 Chấp nhận chỉ qua ChapNhan); xóa = -1 (chỉ Nháp)
        public BaseResponse<object> DoiTrangThai(Guid id, int trangThai)
        {
            try
            {
                Can(trangThai is 1 or 2 or 4 or 5 or -1, "Trạng thái không hợp lệ.");
                using var cn = Mo(); using var tx = cn.BeginTransaction();
                var tt = Doc(cn, tx, "SELECT TrangThai FROM dbo.KH_BAOGIA WHERE Id=@id AND IsDeleted=0", ("@id", id)).FirstOrDefault();
                Can(tt != null, "Không tìm thấy báo giá."); var cu = Convert.ToInt32(tt!["TrangThai"]);
                Can(cu != 3, "Báo giá đã chấp nhận — không đổi trạng thái.");
                if (trangThai == -1) { Can(cu == 1, "Chỉ xóa được báo giá Nháp."); Ghi(cn, tx, "UPDATE dbo.KH_BAOGIA SET IsDeleted=1, NgaySua=GETDATE(), NguoiSua=@u WHERE Id=@id", ("@u", Nguoi), ("@id", id)); }
                else Ghi(cn, tx, "UPDATE dbo.KH_BAOGIA SET TrangThai=@tt, NgaySua=GETDATE(), NguoiSua=@u WHERE Id=@id", ("@tt", trangThai), ("@u", Nguoi), ("@id", id));
                tx.Commit();
                return Ok(new { Id = id, TrangThai = trangThai });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> ChapNhan(Guid id, Guid? keHoachMauId, string? maDuAn)
        {
            try
            {
                using var cn = Mo();
                var me = Doc(cn, null, "SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName=@u AND ISNULL(IsDeleted,0)=0", ("@u", Nguoi)).FirstOrDefault();
                Can(me != null, "Không xác định được tài khoản.");
                using var cmd = new SqlCommand("dbo.sp_KH_BAOGIA_ChapNhan", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 120 };
                cmd.Parameters.AddWithValue("@iBaoGiaId", id); cmd.Parameters.AddWithValue("@iUserNameId", me!["Id"]!);
                cmd.Parameters.AddWithValue("@iKeHoachMauId", Db(keHoachMauId)); cmd.Parameters.AddWithValue("@iMaDuAn", Db(maDuAn));
                using var rd = cmd.ExecuteReader(); var kq = DocRd(rd).FirstOrDefault();
                Can(kq != null, "Không nhận được kết quả.");
                Can(Convert.ToBoolean(kq!["Ok"]), kq["ThongBao"]?.ToString() ?? "Không chấp nhận được báo giá.");
                return Ok(kq);
            }
            catch (Exception ex) { return Loi(ex); }
        }

        // ===== Phase 18: mẫu báo giá tự động =====
        // Bên báo giá = đơn vị (DM_DONVI). Đơn vị mặc định: IsDefault, rồi đơn vị có nhiều thông tin nhất.
        public BaseResponse<object> DonViList()
        {
            try
            {
                using var cn = Mo();
                return Ok(Doc(cn, null, @"SELECT Id, TenGoi, DiaChi, MaSoThue, DienThoai, Email, Website, NguoiLienHe, NguoiDaiDien, ChucVuDaiDien, DiaDanh, KyHieuBaoGia, LogoUrl, IsDefault
                    FROM dbo.DM_DONVI WHERE ISNULL(IsDeleted,0)=0 AND ISNULL(IsActived,1)=1
                    ORDER BY IsDefault DESC, (CASE WHEN DiaChi IS NULL THEN 0 ELSE 1 END + CASE WHEN MaSoThue IS NULL THEN 0 ELSE 1 END + CASE WHEN DienThoai IS NULL THEN 0 ELSE 1 END + CASE WHEN NguoiDaiDien IS NULL THEN 0 ELSE 1 END) DESC, TenGoi"));
            }
            catch (Exception ex) { return Loi(ex); }
        }
        // Nhớ mẫu in / đơn vị / tùy chọn của báo giá (chỉ là cách trình bày — lưu được cả khi báo giá đã khóa).
        public BaseResponse<object> LuuIn(JsonElement p)
        {
            try
            {
                Can(Guid.TryParse(S(p, "Id"), out var id), "Thiếu báo giá.");
                var mau = S(p, "MauIn"); Can(mau == null || mau.Length <= 20, "Mẫu in không hợp lệ.");
                var tc = S(p, "TuyChonIn"); Can(tc == null || tc.Length <= 2000, "Tùy chọn in quá dài.");
                using var cn = Mo(); using var tx = cn.BeginTransaction();
                var n = Ghi(cn, tx, "UPDATE dbo.KH_BAOGIA SET MauIn=@m, DonViId=@dv, TuyChonIn=@tc WHERE Id=@id AND IsDeleted=0",
                    ("@m", mau), ("@dv", Guid.TryParse(S(p, "DonViId"), out var dv) ? dv : null), ("@tc", tc), ("@id", id));
                Can(n == 1, "Không tìm thấy báo giá."); tx.Commit();
                return Ok(new { Id = id });
            }
            catch (Exception ex) { return Loi(ex); }
        }
        // Cập nhật thông tin bên báo giá in trên mẫu (không đổi tên đơn vị).
        public BaseResponse<object> LuuDonVi(JsonElement p)
        {
            try
            {
                Can(Guid.TryParse(S(p, "Id"), out var id), "Chọn đơn vị báo giá.");
                string? T(string k, int max) { var v = S(p, k)?.Trim(); if (string.IsNullOrEmpty(v)) return null; Can(v.Length <= max, k + " quá dài."); return v; }
                var logo = T("LogoUrl", 500); Can(logo == null || logo.StartsWith("/") || logo.StartsWith("https://"), "Logo phải là đường dẫn trong hệ thống (/...) hoặc https://.");
                using var cn = Mo(); using var tx = cn.BeginTransaction();
                var n = Ghi(cn, tx, @"UPDATE dbo.DM_DONVI SET DiaChi=@dc, MaSoThue=@mst, DienThoai=@dt, Email=@em, Website=@web, NguoiDaiDien=@nd, ChucVuDaiDien=@cv, DiaDanh=@ddn, KyHieuBaoGia=@kh, LogoUrl=@logo,
                        NgaySua=GETDATE(), NguoiSua=@u WHERE Id=@id AND ISNULL(IsDeleted,0)=0",
                    ("@dc", T("DiaChi", 500)), ("@mst", T("MaSoThue", 50)), ("@dt", T("DienThoai", 50)), ("@em", T("Email", 200)), ("@web", T("Website", 200)),
                    ("@nd", T("NguoiDaiDien", 200)), ("@cv", T("ChucVuDaiDien", 100)), ("@ddn", T("DiaDanh", 100)), ("@kh", T("KyHieuBaoGia", 30)), ("@logo", logo), ("@u", Nguoi), ("@id", id));
                Can(n == 1, "Không tìm thấy đơn vị."); tx.Commit();
                return Ok(new { Id = id });
            }
            catch (Exception ex) { return Loi(ex); }
        }
        // Tạo báo giá từ dự án: khách = chủ đầu tư dự án, tiêu đề = tên dự án; gợi ý hạng mục/đợt từ hợp đồng gần nhất hoặc báo giá trước của dự án.
        public BaseResponse<object> GoiYTuDuAn(Guid duAnId)
        {
            try
            {
                using var cn = Mo();
                var da = Doc(cn, null, @"SELECT d.Id, d.MaDuAn, d.TenDuAn, d.ChuDauTuId, ISNULL(c.TenToChuc, d.ChuDauTu) TenChuDauTu, d.GiaTriHD
                    FROM dbo.DUAN_QUANLYDUAN d LEFT JOIN dbo.DM_CHUDAUTU c ON c.Id=d.ChuDauTuId WHERE d.Id=@id AND ISNULL(d.IsDeleted,0)=0", ("@id", duAnId)).FirstOrDefault();
                Can(da != null, "Không tìm thấy dự án.");
                var hd = Doc(cn, null, @"SELECT TOP 1 Id, SoHopDong, TenHopDong, GiaTriHopDong, LoaiTinhPhi, CONVERT(varchar(10), NgayKy, 120) NgayKy
                    FROM dbo.DUAN_QUANLYDUAN_HOPDONG WHERE DuAnId=@id AND ISNULL(IsDeleted,0)=0 ORDER BY ISNULL(NgayKy, NgayTao) DESC", ("@id", duAnId)).FirstOrDefault();
                var dot = hd == null ? new List<Dictionary<string, object?>>() : Doc(cn, null, @"SELECT TenDot, MocDieuKien, TyLePhanTram FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN
                    WHERE HopDongId=@hd AND ISNULL(IsDeleted,0)=0 AND TyLePhanTram > 0 ORDER BY SoDot", ("@hd", hd["Id"]));
                var bgTruoc = Doc(cn, null, "SELECT TOP 1 Id, SoBaoGia FROM dbo.KH_BAOGIA WHERE DuAnId=@id AND IsDeleted=0 ORDER BY NgayBaoGia DESC, SoBaoGia DESC", ("@id", duAnId)).FirstOrDefault();
                return Ok(new { DuAn = da, HopDong = hd, Dot = dot, BaoGiaTruoc = bgTruoc });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> KeHoachMau()
        {
            try
            {
                using var cn = Mo();
                return Ok(Doc(cn, null, @"SELECT k.Id, k.TenGoi, (SELECT COUNT(*) FROM dbo.DM_KEHOACHMAU_CHITIET c WHERE c.KeHoachMauId=k.Id AND c.IsDeleted=0) SoGiaiDoan
                    FROM dbo.DM_KEHOACHMAU k WHERE k.IsDeleted=0 AND k.IsActived=1 ORDER BY k.Sort, k.TenGoi"));
            }
            catch (Exception ex) { return Loi(ex); }
        }
    }
}
