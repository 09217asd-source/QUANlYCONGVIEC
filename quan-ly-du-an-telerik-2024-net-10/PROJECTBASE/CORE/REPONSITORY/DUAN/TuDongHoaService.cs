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
    // ===== TỰ ĐỘNG HOÁ CÔNG VIỆC THEO LUẬT THỜI GIAN (01/12/2026) — ClickUp/Jira Automation, AMIS =====
    // HT_TUDONG_QUYTAC + HT_TUDONG_NHATKY (phase31). Job (CongViecLapLaiScheduler) gọi Chay() mỗi giờ.
    // Mỗi việc chỉ được báo 1 lần / luật (khoá chính nhật ký). Quản lý luật: admin/ceo.
    public class TuDongRequest
    {
        public Guid? Id { get; set; }
        public string? Ten { get; set; }
        public string? SuKien { get; set; }
        public int? SoNgay { get; set; }
        public Guid? DuAnId { get; set; }
        public bool? GuiThucHien { get; set; }
        public bool? GuiKiemTra { get; set; }
        public bool? GuiTheoDoi { get; set; }
        public Guid? GuiTaiKhoanId { get; set; }
        public bool? IsActived { get; set; }
        public bool? Xoa { get; set; }
        public bool? BaoTonDong { get; set; }   // tạo luật mới: true = báo cả việc đang tồn đọng; mặc định chỉ báo việc mới rơi vào điều kiện
    }

    public interface ITuDongHoaService
    {
        BaseResponse<object> DanhSach(TuDongRequest r);
        BaseResponse<object> Luu(TuDongRequest r);
        BaseResponse<object> NhatKy(TuDongRequest r);
        BaseResponse<object> ChayNgay(TuDongRequest r);
        int Chay();
    }

    [RegisterClassAsTransient]
    public class TuDongHoaService : ITuDongHoaService
    {
        private static readonly Dictionary<string, string> SU_KIEN = new() { ["SAPHAN"] = "sắp đến hạn", ["QUAHAN"] = "đã quá hạn", ["KHONGCAPNHAT"] = "lâu không cập nhật" };
        private readonly IHttpContextAccessor _ctx; private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config;
        public TuDongHoaService(IHttpContextAccessor ctx, IEncryptDecrypt enc, IConfiguration config) { _ctx = ctx; _enc = enc; _config = config; }
        private string Nguoi => (_ctx.HttpContext?.User?.Identity?.Name ?? "system").Trim();
        private bool LaQuanTri => global::REPONSITORY.HETHONG.TAIKHOAN.QuyenPhanCong.LaQuanTriHoacCeo(_ctx.HttpContext);   // 12/12/2026: trước Nguoi is "admin" or "ceo" — nay + người có «Toàn quyền như admin»
        private static BaseResponse<object> Ok(object? d) => new() { Data = d };
        private static BaseResponse<object> Loi(string m) => new() { Error = true, Message = m };
        private static BaseResponse<object> Loi(Exception ex) => new() { Error = true, Message = ex is SqlException s ? s.Errors.Cast<SqlError>().FirstOrDefault()?.Message ?? s.Message : ex.Message };
        private SqlConnection Mo() { var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext"))); cn.Open(); return cn; }
        private static List<Dictionary<string, object?>> Doc(SqlConnection cn, SqlTransaction? tx, string sql, params (string, object?)[] p)
        {
            using var cmd = new SqlCommand(sql, cn, tx) { CommandTimeout = 120 };
            foreach (var (t, g) in p) cmd.Parameters.AddWithValue(t, g ?? DBNull.Value);
            using var rd = cmd.ExecuteReader(); var l = new List<Dictionary<string, object?>>();
            while (rd.Read()) { var d = new Dictionary<string, object?>(StringComparer.OrdinalIgnoreCase); for (int i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i); l.Add(d); }
            return l;
        }
        private List<Dictionary<string, object?>> Doc(string sql, params (string, object?)[] p) { using var cn = Mo(); return Doc(cn, null, sql, p); }
        private static int Ghi(SqlConnection cn, SqlTransaction? tx, string sql, params (string, object?)[] p)
        {
            using var cmd = new SqlCommand(sql, cn, tx) { CommandTimeout = 120 };
            foreach (var (t, g) in p) cmd.Parameters.AddWithValue(t, g ?? DBNull.Value);
            return cmd.ExecuteNonQuery();
        }

        public BaseResponse<object> DanhSach(TuDongRequest r)
        {
            try
            {
                return Ok(new
                {
                    QuyTac = Doc(@"SELECT q.Id, q.Ten, q.SuKien, q.SoNgay, q.DuAnId, da.MaDuAn, da.TenDuAn, q.GuiThucHien, q.GuiKiemTra, q.GuiTheoDoi, q.GuiTaiKhoanId,
                                      LTRIM(ISNULL(t.HoLot,'') + ' ' + ISNULL(t.Ten,'')) AS TenTaiKhoan, q.IsActived, q.LanChayCuoi,
                                      (SELECT COUNT(*) FROM dbo.HT_TUDONG_NHATKY n WHERE n.QuyTacId = q.Id) AS SoLanBao
                                   FROM dbo.HT_TUDONG_QUYTAC q LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = q.DuAnId LEFT JOIN dbo.TAIKHOAN t ON t.Id = q.GuiTaiKhoanId
                                   WHERE q.IsDeleted = 0 ORDER BY q.NgayTao"),
                    QuanTri = LaQuanTri
                });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> Luu(TuDongRequest r)
        {
            try
            {
                if (!LaQuanTri) return Loi("Chỉ quản trị (admin/ceo) được cấu hình tự động hoá.");
                using var cn = Mo();
                if (r.Id != null && r.Xoa == true)
                {
                    Ghi(cn, null, "UPDATE dbo.HT_TUDONG_QUYTAC SET IsDeleted = 1 WHERE Id = @id", ("@id", r.Id));
                    return Ok(new { r.Id });
                }
                var ten = r.Ten?.Trim(); if (string.IsNullOrEmpty(ten)) return Loi("Nhập tên luật.");
                var sk = (r.SuKien ?? "").ToUpperInvariant(); if (!SU_KIEN.ContainsKey(sk)) return Loi("Sự kiện không hợp lệ.");
                var n = r.SoNgay ?? 1; if (n < 0 || n > 365) return Loi("Số ngày từ 0 đến 365.");
                if (r.GuiThucHien != true && r.GuiKiemTra != true && r.GuiTheoDoi != true && r.GuiTaiKhoanId == null) return Loi("Chọn ít nhất một người nhận.");
                var p = new (string, object?)[] { ("@ten", ten.Length > 200 ? ten[..200] : ten), ("@sk", sk), ("@n", n), ("@da", r.DuAnId), ("@th", r.GuiThucHien == true), ("@kt", r.GuiKiemTra == true),
                    ("@td", r.GuiTheoDoi == true), ("@tk", r.GuiTaiKhoanId), ("@act", r.IsActived ?? true), ("@u", Nguoi) };
                if (r.Id == null)
                {
                    var id = Guid.NewGuid();
                    Ghi(cn, null, @"INSERT dbo.HT_TUDONG_QUYTAC (Id, Ten, SuKien, SoNgay, DuAnId, GuiThucHien, GuiKiemTra, GuiTheoDoi, GuiTaiKhoanId, IsActived, NgayTao, NguoiTao, IsDeleted)
                                    VALUES (@id, @ten, @sk, @n, @da, @th, @kt, @td, @tk, @act, GETDATE(), @u, 0)", p.Append(("@id", (object?)id)).ToArray());
                    // Mặc định không «xả» thông báo cho việc tồn đọng cũ: ghi sẵn chúng vào nhật ký (SoNguoi = 0) → chỉ việc MỚI rơi vào điều kiện mới được báo
                    var tonDong = 0;
                    if (r.BaoTonDong != true)
                        tonDong = Ghi(cn, null, $@"INSERT dbo.HT_TUDONG_NHATKY (QuyTacId, CongViecId, SoNguoi, NgayChay)
                                       SELECT @id, c.Id, 0, GETDATE() FROM dbo.DUAN_QUANLYCONGVIEC c
                                       WHERE ISNULL(c.IsDeleted,0) = 0 AND c.ParentId IS NULL AND ISNULL(c.TrangThaiId,0) <> 6 AND {DieuKien(sk)} AND (@da IS NULL OR c.DuAnId = @da)",
                            ("@id", id), ("@n", n), ("@da", r.DuAnId));
                    return Ok(new { Id = id, BoQuaTonDong = tonDong });
                }
                Ghi(cn, null, @"UPDATE dbo.HT_TUDONG_QUYTAC SET Ten = @ten, SuKien = @sk, SoNgay = @n, DuAnId = @da, GuiThucHien = @th, GuiKiemTra = @kt, GuiTheoDoi = @td, GuiTaiKhoanId = @tk, IsActived = @act
                                WHERE Id = @id AND IsDeleted = 0", p.Append(("@id", (object?)r.Id)).ToArray());
                return Ok(new { r.Id });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> NhatKy(TuDongRequest r)
        {
            try
            {
                return Ok(Doc(@"SELECT TOP 300 n.NgayChay, q.Ten AS TenLuat, c.TenCongViec, da.MaDuAn, n.SoNguoi
                                FROM dbo.HT_TUDONG_NHATKY n JOIN dbo.HT_TUDONG_QUYTAC q ON q.Id = n.QuyTacId
                                LEFT JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = n.CongViecId LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = c.DuAnId
                                WHERE (@id IS NULL OR n.QuyTacId = @id) ORDER BY n.NgayChay DESC", ("@id", r.Id)));
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> ChayNgay(TuDongRequest r)
        {
            try { if (!LaQuanTri) return Loi("Chỉ quản trị chạy ngay được."); return Ok(new { SoThongBao = Chay() }); }
            catch (Exception ex) { return Loi(ex); }
        }

        private static string DieuKien(string sk) => sk switch
        {
            "SAPHAN" => "c.DuKienDenNgay >= CAST(GETDATE() AS date) AND c.DuKienDenNgay <= DATEADD(day, @n, CAST(GETDATE() AS date))",
            "QUAHAN" => "c.DuKienDenNgay < DATEADD(day, -@n, CAST(GETDATE() AS date))",
            _ => "ISNULL(c.NgaySua, c.NgayTao) < DATEADD(day, -@n, GETDATE())"
        };

        // Chạy mọi luật đang bật; trả số việc đã báo
        public int Chay()
        {
            int tong = 0;
            using var cn = Mo();
            var luat = Doc(cn, null, "SELECT Id, Ten, SuKien, SoNgay, DuAnId, GuiThucHien, GuiKiemTra, GuiTheoDoi, GuiTaiKhoanId FROM dbo.HT_TUDONG_QUYTAC WHERE IsDeleted = 0 AND IsActived = 1");
            foreach (var q in luat)
            {
                var sk = q["SuKien"]!.ToString()!; var n = Convert.ToInt32(q["SoNgay"]);
                var dk = DieuKien(sk);
                var viec = Doc(cn, null, $@"SELECT TOP 300 c.Id, c.TenCongViec, c.DuKienDenNgay, c.NguoiThucHienId, c.NguoiKiemTraId, da.MaDuAn
                    FROM dbo.DUAN_QUANLYCONGVIEC c LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = c.DuAnId
                    WHERE ISNULL(c.IsDeleted,0) = 0 AND c.ParentId IS NULL AND ISNULL(c.TrangThaiId,0) <> 6 AND {dk}
                      AND (@da IS NULL OR c.DuAnId = @da)
                      AND NOT EXISTS (SELECT 1 FROM dbo.HT_TUDONG_NHATKY k WHERE k.QuyTacId = @q AND k.CongViecId = c.Id)",
                    ("@n", n), ("@da", q["DuAnId"]), ("@q", q["Id"]));
                foreach (var c in viec)
                {
                    var nhan = new HashSet<Guid>();
                    if ((bool)q["GuiThucHien"]! && c["NguoiThucHienId"] is Guid a) nhan.Add(a);
                    if ((bool)q["GuiKiemTra"]! && c["NguoiKiemTraId"] is Guid b) nhan.Add(b);
                    if (q["GuiTaiKhoanId"] is Guid g) nhan.Add(g);
                    if ((bool)q["GuiTheoDoi"]!) foreach (var x in Doc(cn, null, "SELECT TaiKhoanId FROM dbo.DUAN_CONGVIEC_THEODOI WHERE CongViecId = @c", ("@c", c["Id"]))) nhan.Add((Guid)x["TaiKhoanId"]!);
                    using var tx = cn.BeginTransaction();
                    try
                    {
                        // Ghi nhật ký trước: trùng khoá (máy khác vừa báo) → bỏ qua, không gửi lặp
                        if (Ghi(cn, tx, "INSERT dbo.HT_TUDONG_NHATKY (QuyTacId, CongViecId, SoNguoi, NgayChay) SELECT @q, @c, @sn, GETDATE() WHERE NOT EXISTS (SELECT 1 FROM dbo.HT_TUDONG_NHATKY WHERE QuyTacId = @q AND CongViecId = @c)",
                            ("@q", q["Id"]), ("@c", c["Id"]), ("@sn", nhan.Count)) == 0) { tx.Rollback(); continue; }
                        if (nhan.Count > 0)
                        {
                            var tb = Guid.NewGuid();
                            var han = c["DuKienDenNgay"] is DateTime h ? " (hạn " + h.ToString("dd/MM/yyyy") + ")" : "";
                            Ghi(cn, tx, "INSERT dbo.HETHONG_THONGBAO (Id, TieuDe, NoiDung, Type, NgayTao, NguoiTao, IsActived, IsDeleted) VALUES (@id, @td, @nd, 1, GETDATE(), 'tudong', 1, 0)",
                                ("@id", tb), ("@td", ("Công việc " + SU_KIEN[sk] + ": " + c["TenCongViec"]).Length > 400 ? ("Công việc " + SU_KIEN[sk] + ": " + c["TenCongViec"])[..400] : "Công việc " + SU_KIEN[sk] + ": " + c["TenCongViec"]),
                                ("@nd", "Luật «" + q["Ten"] + "»" + (c["MaDuAn"] != null ? " · dự án " + c["MaDuAn"] : "") + han));
                            foreach (var tk in nhan)
                                Ghi(cn, tx, "INSERT dbo.THONGBAO_NGUOIDUNG (Id, TaiKhoanId, ThongBaoId, Is_Read, Delivered_At) VALUES (NEWID(), @tk, @tb, 0, GETDATE())", ("@tk", tk), ("@tb", tb));
                            Ghi(cn, tx, "UPDATE dbo.HT_TUDONG_NHATKY SET ThongBaoId = @tb WHERE QuyTacId = @q AND CongViecId = @c", ("@tb", tb), ("@q", q["Id"]), ("@c", c["Id"]));
                        }
                        tx.Commit(); tong++;
                    }
                    catch { tx.Rollback(); throw; }
                }
                Ghi(cn, null, "UPDATE dbo.HT_TUDONG_QUYTAC SET LanChayCuoi = GETDATE() WHERE Id = @q", ("@q", q["Id"]));
            }
            return tong;
        }
    }
}
