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

namespace REPONSITORY.HETHONG.TOCHUC
{
    // 03/12/2026 — theo mẫu Figma: (A) Khai báo tổ chức (phòng · loại HĐ · chức vụ · VTVL) · (B) Phiếu giao nhận hồ sơ quyết toán dự án.
    // SQL: DOCUMENTS/HeThong/tochuc_hosoquyettoan_03-12.sql (DEV + PROD). Quyền kiểm trong SP: ceo / Quản trị; HSQT thêm chủ trì + người được phân công dự án.
    public class ToChucRequest
    {
        public Guid? DonViId { get; set; }
        public Guid? DuAnId { get; set; }
        public int? TrangThai { get; set; }
        public string? Loai { get; set; }
        public string? Json { get; set; }
    }

    public interface IToChucService
    {
        BaseResponse<object> Doc(ToChucRequest r);
        BaseResponse<object> Luu(ToChucRequest r);
        BaseResponse<object> LichSu(ToChucRequest r);
        BaseResponse<object> HsqtDanhSach(ToChucRequest r);
        BaseResponse<object> HsqtDoc(ToChucRequest r);
        BaseResponse<object> HsqtLuu(ToChucRequest r);
        BaseResponse<object> HsqtNguon(ToChucRequest r);
        BaseResponse<object> SinhNhatToi();
        BaseResponse<object> NhacNgayTruoc();
        BaseResponse<object> ThieuGio(ToChucRequest r);
        BaseResponse<object> CauHinhChungDoc(ToChucRequest r);
        BaseResponse<object> CauHinhChungLuu(ToChucRequest r);
        BaseResponse<object> CauHinhChungDonVi(ToChucRequest r);   // 12/12/2026 đa đơn vị: đơn vị + khoá đặt riêng · XOA về chung
    }

    [RegisterClassAsTransient]
    public class ToChucService : IToChucService
    {
        private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config; private readonly IHttpContextAccessor _ctx;
        public ToChucService(IEncryptDecrypt enc, IConfiguration config, IHttpContextAccessor ctx) { _enc = enc; _config = config; _ctx = ctx; }
        private string Nguoi => (_ctx.HttpContext?.User?.Identity?.Name ?? "").Trim();

        private SqlConnection Mo() { var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext"))); cn.Open(); return cn; }
        private static object Db(object? v) => v == null ? DBNull.Value : v is string s ? (string.IsNullOrWhiteSpace(s) ? DBNull.Value : s.Trim()) : v;
        private List<List<Dictionary<string, object?>>> Goi(string ten, CommandType kieu, params (string, object?)[] p)
        {
            using var cn = Mo(); using var cmd = new SqlCommand(ten, cn) { CommandType = kieu, CommandTimeout = 300 };
            foreach (var (t, g) in p) cmd.Parameters.AddWithValue(t, Db(g));
            using var rd = cmd.ExecuteReader(); var all = new List<List<Dictionary<string, object?>>>();
            do
            {
                var ds = new List<Dictionary<string, object?>>();
                while (rd.Read()) { var d = new Dictionary<string, object?>(StringComparer.Ordinal); for (int i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i); ds.Add(d); }
                all.Add(ds);
            } while (rd.NextResult());
            return all;
        }
        private static List<Dictionary<string, object?>> T(List<List<Dictionary<string, object?>>> a, int i) => i < a.Count ? a[i] : new();
        private static BaseResponse<object> Ok(object? d) => new() { Data = d };
        private static BaseResponse<object> Loi(Exception ex) => new() { Error = true, Message = ex is SqlException s ? s.Errors.Cast<SqlError>().FirstOrDefault()?.Message ?? s.Message : ex.Message };

        public BaseResponse<object> Doc(ToChucRequest r)
        {
            try
            {
                var a = Goi("dbo.sp_HT_ToChuc_Doc", CommandType.StoredProcedure, ("@iUserName", Nguoi), ("@iDonViId", r.DonViId));
                return Ok(new { DonVi = T(a, 0).FirstOrDefault(), CacDonVi = T(a, 1), Phong = T(a, 2), LoaiHD = T(a, 3), ChucVu = T(a, 4), VTVL = T(a, 5) });
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> Luu(ToChucRequest r)
        {
            try { return Ok(T(Goi("dbo.sp_HT_ToChuc_Luu", CommandType.StoredProcedure, ("@iUserName", Nguoi), ("@iJson", r.Json ?? "{}")), 0).FirstOrDefault()); }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> LichSu(ToChucRequest r)
        {
            try
            {
                return Ok(T(Goi(@"SELECT TOP 200 Loai, HanhDong, GiaTriCu, GiaTriMoi, NguoiSua, NgaySua FROM dbo.HT_TOCHUC_LS
                                  WHERE (@l IS NULL OR Loai = @l) ORDER BY NgaySua DESC", CommandType.Text, ("@l", r.Loai)), 0));
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> HsqtDanhSach(ToChucRequest r)
        {
            try { var a = Goi("dbo.sp_DUAN_HSQT_DanhSach", CommandType.StoredProcedure, ("@iUserName", Nguoi), ("@iTrangThai", r.TrangThai)); return Ok(new { Phieu = T(a, 0), DuAn = T(a, 1) }); }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> HsqtDoc(ToChucRequest r)
        {
            try
            {
                if (r.DuAnId == null) throw new Exception("Chọn dự án.");
                var a = Goi("dbo.sp_DUAN_HSQT_Doc", CommandType.StoredProcedure, ("@iUserName", Nguoi), ("@iDuAnId", r.DuAnId));
                return Ok(new { Phieu = T(a, 0).FirstOrDefault(), DaNop = T(a, 1), ConThieu = T(a, 2), BoSung = T(a, 3), Mau = T(a, 4) });
            }
            catch (Exception ex) { return Loi(ex); }
        }
        // 03/12/2026: ngày sinh của chính người đăng nhập (TAIKHOAN.NgaySinh, không có thì lấy hồ sơ nhân sự) — cho cửa sổ chúc mừng / nhắc sinh nhật
        public BaseResponse<object> SinhNhatToi()
        {
            try
            {
                return Ok(T(Goi(@"SELECT TOP 1 LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) HoTen, COALESCE(t.NgaySinh, ns.NgaySinh) NgaySinh
                                  FROM dbo.TAIKHOAN t OUTER APPLY (SELECT TOP 1 n.NgaySinh FROM dbo.fn_DUAN_TaiKhoanNhanSu() m JOIN dbo.THONGTINNHANSU n ON n.Id = m.NhanSuId WHERE m.TaiKhoanId = t.Id) ns
                                  WHERE t.UserName = @u AND ISNULL(t.IsDeleted, 0) = 0", CommandType.Text, ("@u", Nguoi)), 0).FirstOrDefault());
            }
            catch (Exception ex) { return Loi(ex); }
        }
        // 03/12/2026: nhắc khi đăng nhập — ngày làm việc trước thiếu công việc / chấm công (sp_NHAC_NgayTruoc tự ghi lời nhắc NHACNGAY, tối đa 1/ngày)
        public BaseResponse<object> NhacNgayTruoc()
        {
            try
            {
                var kq = T(Goi("dbo.sp_NHAC_NgayTruoc", CommandType.StoredProcedure, ("@iUserName", Nguoi)), 0).FirstOrDefault();
                var hh = NhacChiaSeHetHan();   // 06/12: cùng lượt nhắc mỗi ngày — chia sẻ tệp sắp hết hạn
                if (hh > 0) { kq ??= new Dictionary<string, object?>(StringComparer.Ordinal); kq["DaNhac"] = true; kq["ChiaSeSapHetHan"] = hh; }
                var tg = NhacThieuGio();   // 06/12: cùng lượt — thiếu giờ công ngày trước / tuần trước / cuối tháng / kế hoạch ngày tới
                if (tg > 0) { kq ??= new Dictionary<string, object?>(StringComparer.Ordinal); kq["DaNhac"] = true; kq["ThieuGio"] = tg; }
                return Ok(kq);
            }
            catch (Exception ex) { return Loi(ex); }
        }
        // 06/12/2026 — cảnh báo thiếu giờ công tiêu chuẩn (công thức = sp_ThongKe_SoGioCongNhanVien): dbo.sp_CV_ThieuGioCong
        // SQL: DOCUMENTS/CongViec/canhbao_thieu_giocong_06-12.sql. Loai CUATOI = của tôi · QUANLY = người tôi quản lý (phạm vi kiểm trong SP, ceo xem tất cả).
        // Không dùng quyền mới: chỉ trả dữ liệu của chính mình / người mình quản lý. Kiểu NHAC chỉ gọi nội bộ khi đăng nhập.
        public BaseResponse<object> ThieuGio(ToChucRequest r)
        {
            try
            {
                var loai = (r.Loai ?? "CUATOI").Trim().ToUpperInvariant();
                if (loai != "CUATOI" && loai != "QUANLY") throw new Exception("Kiểu không hợp lệ.");
                var ts = System.Text.Json.Nodes.JsonNode.Parse(string.IsNullOrWhiteSpace(r.Json) ? "{}" : r.Json) as System.Text.Json.Nodes.JsonObject ?? new System.Text.Json.Nodes.JsonObject();
                ts["Kieu"] = loai;
                var d = T(Goi("dbo.sp_CV_ThieuGioCong", CommandType.StoredProcedure, ("@ThamSo", ts.ToJsonString()), ("@iUserName", Nguoi)), 0).FirstOrDefault();
                var json = d == null ? null : d.Values.FirstOrDefault()?.ToString();
                return Ok(string.IsNullOrWhiteSpace(json) ? null : System.Text.Json.Nodes.JsonNode.Parse(json));
            }
            catch (Exception ex) { return Loi(ex); }
        }
        // Lỗi ở đây không làm hỏng nhắc ngày trước (SP chưa có trên CSDL → bỏ qua).
        private int NhacThieuGio()
        {
            try
            {
                if (string.IsNullOrWhiteSpace(Nguoi)) return 0;
                var d = T(Goi("IF OBJECT_ID('dbo.sp_CV_ThieuGioCong', 'P') IS NOT NULL EXEC dbo.sp_CV_ThieuGioCong @ThamSo = N'{\"Kieu\":\"NHAC\"}', @iUserName = @u", CommandType.Text, ("@u", Nguoi)), 0).FirstOrDefault();
                var json = d == null ? null : d.Values.FirstOrDefault()?.ToString();
                if (string.IsNullOrWhiteSpace(json)) return 0;
                return (int?)System.Text.Json.Nodes.JsonNode.Parse(json)?["SoNhac"] ?? 0;
            }
            catch (Exception) { return 0; }
        }
        // 06/12/2026 — hồ sơ dùng chung: người chia sẻ có tệp mà chia sẻ (người dùng / phòng ban) hết hạn trong ≤ 3 ngày → một thông báo chuông / người / ngày
        // (DUAN_THONGBAO_NHACVIEC NHAC · info · MOTLAN, Khoa CHIASEHH|user|ngày chống trùng), link mở «Đang chia sẻ» lọc sắp hết hạn để gia hạn. Máy chủ chưa có cột HetHan (phase33d) → bỏ qua.
        // Lỗi ở đây không làm hỏng nhắc ngày trước.
        private int NhacChiaSeHetHan()
        {
            try
            {
                if (string.IsNullOrWhiteSpace(Nguoi)) return 0;
                var co = T(Goi("SELECT CASE WHEN OBJECT_ID('dbo.HT_HOSO_LIENKET', 'U') IS NOT NULL AND COL_LENGTH('dbo.HT_HOSO_LIENKET', 'HetHan') IS NOT NULL AND OBJECT_ID('dbo.vw_HT_HOSO_TEP', 'V') IS NOT NULL THEN 1 ELSE 0 END Co", CommandType.Text), 0).FirstOrDefault();
                if (co == null || Convert.ToInt32(co["Co"]) != 1) return 0;
                var r = T(Goi(@"SET NOCOUNT ON;
                    DECLARE @toi uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0), @nay date = CAST(GETDATE() AS date);
                    DECLARE @khoa nvarchar(300) = N'CHIASEHH|' + @u + N'|' + CONVERT(char(8), GETDATE(), 112);
                    IF @toi IS NULL OR EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC WHERE UserId = @toi AND NgayTao >= @nay AND ISJSON(NoiDung) = 1 AND JSON_VALUE(NoiDung, '$.Khoa') = @khoa)
                        BEGIN SELECT 0 N; RETURN; END
                    DECLARE @t TABLE (Ten nvarchar(1100), H date, SoNguoi int);
                    INSERT @t SELECT TOP 50 MAX(ISNULL(v.TenFile, N'Tệp') + CASE WHEN ISNULL(v.MoRong, N'') = N'' OR RIGHT(v.TenFile, LEN(v.MoRong)) = v.MoRong THEN N'' ELSE v.MoRong END), MIN(l.HetHan), COUNT(*)
                        FROM dbo.HT_HOSO_LIENKET l OUTER APPLY (SELECT TOP 1 x.TenFile, x.MoRong FROM dbo.vw_HT_HOSO_TEP x WHERE x.Nguon = l.Nguon AND x.TepId = l.TepId) v
                        WHERE l.IsDeleted = 0 AND l.DoiTuongLoai IN ('NGUOIDUNG', 'PHONGBAN') AND l.NguoiTao = @u AND l.HetHan >= @nay AND l.HetHan <= DATEADD(day, 3, @nay)
                        GROUP BY l.Nguon, l.TepId ORDER BY MIN(l.HetHan);
                    DECLARE @n int = (SELECT COUNT(*) FROM @t); IF @n = 0 BEGIN SELECT 0 N; RETURN; END
                    DECLARE @ds nvarchar(max) = (SELECT STRING_AGG(CAST(Ten + N' (đến hết ' + CONVERT(varchar(10), H, 103) + N')' AS nvarchar(max)), N', ') FROM (SELECT TOP 5 Ten, H FROM @t ORDER BY H, Ten) a);
                    DECLARE @nd0 nvarchar(max) = N'Tệp: ' + @ds + CASE WHEN @n > 5 THEN N' và ' + CAST(@n - 5 AS nvarchar(10)) + N' tệp khác' ELSE N'' END
                                               + N'. Hết hạn thì người / phòng ban được chia sẻ không còn xem được. Mở Hồ sơ dùng chung › «Đang chia sẻ» để gia hạn hoặc để hết hạn.';
                    DECLARE @nd nvarchar(max) = (SELECT Nd = LEFT(@nd0, 1000), Kieu = 'MOTLAN', Khoa = @khoa FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
                    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
                    VALUES (NEWID(), '00000000-0000-0000-0000-000000000000', @toi, N'NHAC', LEFT(CAST(@n AS nvarchar(10)) + N' tệp bạn đã chia sẻ sắp hết hạn (≤ 3 ngày)', 300), @nd,
                            N'/HoSoDuAn/HoSoChung?tab=tep&pv=dachia&sh=1', 'info', 0, 0, GETDATE(), @u, GETDATE());
                    SELECT @n N;", CommandType.Text, ("@u", Nguoi)), 0).FirstOrDefault();
                return r == null ? 0 : Convert.ToInt32(r["N"]);
            }
            catch (Exception) { return 0; }
        }
        // 03/12/2026: Cấu hình chung (HT_CAUHINH_CHUNG) — Loai = khoá cấu hình, Json = giá trị
        public BaseResponse<object> CauHinhChungDoc(ToChucRequest r)
        {
            try { var a = Goi("dbo.sp_HT_CauHinhChung_Doc", CommandType.StoredProcedure, ("@iKhoa", r.Loai ?? "NHAC_NGAYTRUOC"), ("@iDonViId", r.DonViId)); /* 12/12: DonViId → giá trị riêng đơn vị */ return Ok(new { CauHinh = T(a, 0).FirstOrDefault(), TaiKhoan = T(a, 1) }); }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> CauHinhChungLuu(ToChucRequest r)
        {
            try { return Ok(T(Goi("dbo.sp_HT_CauHinhChung_Luu", CommandType.StoredProcedure, ("@iUserName", Nguoi), ("@iKhoa", r.Loai ?? "NHAC_NGAYTRUOC"), ("@iGiaTri", r.Json ?? "{}"), ("@iDonViId", r.DonViId)), 0).FirstOrDefault()); }
            catch (Exception ex) { return Loi(ex); }
        }
        // 12/12/2026 đa đơn vị — Cấu hình chung theo đơn vị: Json {HanhDong: DONVI|XOA, DonViId, Khoa} (SQL dadonvi_cauhinh_donvi_12-12.sql)
        public BaseResponse<object> CauHinhChungDonVi(ToChucRequest r)
        {
            try
            {
                var j = System.Text.Json.Nodes.JsonNode.Parse(string.IsNullOrWhiteSpace(r.Json) ? "{}" : r.Json) as System.Text.Json.Nodes.JsonObject ?? new System.Text.Json.Nodes.JsonObject();
                if (r.DonViId != null) j["DonViId"] = r.DonViId.ToString();
                if (!string.IsNullOrWhiteSpace(r.Loai)) j["Khoa"] = r.Loai;
                var d = T(Goi("dbo.sp_HT_CauHinhChung_DonVi", CommandType.StoredProcedure, ("@iUserName", Nguoi), ("@iJson", j.ToJsonString())), 0).FirstOrDefault();
                System.Text.Json.Nodes.JsonNode? P(string k) => d != null && d.TryGetValue(k, out var v) && v is string s ? System.Text.Json.Nodes.JsonNode.Parse(s) : null;
                return Ok(new { DonVi = P("DonVi"), Khoa = P("Khoa"), Rieng = P("Rieng") });
            }
            catch (Exception ex) { return Loi(ex); }
        }
        // Liên thông hồ sơ dùng chung: văn bản / hồ sơ / pháp lý / hợp đồng / phụ lục / nghiệm thu đã có của dự án
        public BaseResponse<object> HsqtNguon(ToChucRequest r)
        {
            try
            {
                if (r.DuAnId == null) throw new Exception("Chọn dự án.");
                return Ok(T(Goi("dbo.sp_DUAN_HSQT_NguonVanBan", CommandType.StoredProcedure, ("@iUserName", Nguoi), ("@iDuAnId", r.DuAnId)), 0));
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> HsqtLuu(ToChucRequest r)
        {
            try
            {
                if (r.DuAnId == null) throw new Exception("Chọn dự án.");
                return Ok(T(Goi("dbo.sp_DUAN_HSQT_Luu", CommandType.StoredProcedure, ("@iUserName", Nguoi), ("@iDuAnId", r.DuAnId), ("@iJson", r.Json ?? "{}")), 0).FirstOrDefault());
            }
            catch (Exception ex) { return Loi(ex); }
        }
    }
}
