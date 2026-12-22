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

namespace REPONSITORY.QUANLYNHANSU.QUYETDINHNHANSU
{
    // ===== QUYẾT ĐỊNH NHÂN SỰ (bổ nhiệm / điều chuyển / nghỉ việc) — GAP 30/11/2026 =====
    // Khi QĐ có ngày hiệu lực <= hôm nay: tự áp hiệu lực 1 lần (DaApDung) — đổi chức vụ/phòng ban/đơn vị (bổ nhiệm·điều chuyển)
    // hoặc IsActived=0 (nghỉ việc), đồng thời ghi NHANSU_QUATRINH_LICHSU. Nghỉ việc lưu kèm nội dung bàn giao.
    // SQL: DOCUMENTS/NhanSu/GAP_QuyetDinhNhanSu_PROD_30-11.sql (DEV đã chạy; PROD CHỜ DUYỆT).
    public class QuyetDinhNhanSuRequest
    {
        public Guid? Id { get; set; }
        public Guid? NhanSuId { get; set; }
        public int? LoaiQD { get; set; }            // 1=Bổ nhiệm, 2=Điều chuyển, 3=Nghỉ việc
        public string? SoQuyetDinh { get; set; }
        public DateTime? NgayQuyetDinh { get; set; }
        public DateTime? NgayHieuLuc { get; set; }
        public Guid? ChucVuMoiId { get; set; }
        public Guid? PhongBanMoiId { get; set; }
        public Guid? DonViMoiId { get; set; }
        public string? LyDo { get; set; }
        public string? BanGiao { get; set; }
        public string? NguoiKy { get; set; }
        public string? GhiChu { get; set; }
        public string? Keyword { get; set; }
        public int? PageIndex { get; set; }
        public int? PageSize { get; set; }
        // Đính kèm
        public Guid? QuyetDinhId { get; set; }
        public Guid? FileId { get; set; }
        public string? TenFile { get; set; }
        public string? LoaiFile { get; set; }
        public string? NoiDungBase64 { get; set; }
    }

    public interface IQuyetDinhNhanSuService
    {
        BaseResponse<object> DanhSach(QuyetDinhNhanSuRequest r);
        BaseResponse<object> ChiTiet(QuyetDinhNhanSuRequest r);
        BaseResponse<object> Luu(QuyetDinhNhanSuRequest r);
        BaseResponse<object> Xoa(QuyetDinhNhanSuRequest r);
        BaseResponse<object> DinhKemDanhSach(QuyetDinhNhanSuRequest r);
        BaseResponse<object> DinhKemLuu(QuyetDinhNhanSuRequest r);
        BaseResponse<object> DinhKemTai(QuyetDinhNhanSuRequest r);
        BaseResponse<object> DinhKemXoa(QuyetDinhNhanSuRequest r);
        BaseResponse<object> DinhKemDaXoa(QuyetDinhNhanSuRequest r);
        BaseResponse<object> DinhKemPhucHoi(QuyetDinhNhanSuRequest r);
    }

    [RegisterClassAsTransient]
    public class QuyetDinhNhanSuService : IQuyetDinhNhanSuService
    {
        private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config; private readonly IHttpContextAccessor _ctx;
        public QuyetDinhNhanSuService(IEncryptDecrypt enc, IConfiguration config, IHttpContextAccessor ctx) { _enc = enc; _config = config; _ctx = ctx; }
        private string Nguoi => (_ctx.HttpContext?.User?.Identity?.Name ?? "system").Trim();

        #region ADO
        private SqlConnection Mo() { var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext"))); cn.Open(); return cn; }
        private static object Db(object? v) => v == null ? DBNull.Value : v is string s ? (string.IsNullOrWhiteSpace(s) ? DBNull.Value : s.Trim()) : v;
        private static List<Dictionary<string, object?>> DocRd(SqlDataReader rd)
        {
            var ds = new List<Dictionary<string, object?>>();
            while (rd.Read()) { var d = new Dictionary<string, object?>(StringComparer.Ordinal); for (int i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i); ds.Add(d); }
            return ds;
        }
        private List<Dictionary<string, object?>> Goi(string sp, params (string, object?)[] p)
        {
            using var cn = Mo(); using var cmd = new SqlCommand(sp, cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 120 };
            foreach (var (t, g) in p) cmd.Parameters.AddWithValue(t, Db(g));
            using var rd = cmd.ExecuteReader();
            return DocRd(rd);
        }
        private static BaseResponse<object> Ok(object? d) => new() { Data = d };
        private static BaseResponse<object> Loi(string m) => new() { Error = true, Message = m };
        private static BaseResponse<object> Loi(Exception ex) => new() { Error = true, Message = ex is SqlException s ? s.Errors.Cast<SqlError>().FirstOrDefault()?.Message ?? s.Message : ex.Message };
        #endregion

        public BaseResponse<object> DanhSach(QuyetDinhNhanSuRequest r)
        {
            try
            {
                var rows = Goi("dbo.sp_HR_QuyetDinhNhanSu_GetListPaging",
                    ("@NhanSuId", r.NhanSuId), ("@LoaiQD", r.LoaiQD), ("@Keyword", r.Keyword),
                    ("@PageIndex", r.PageIndex ?? 1), ("@PageSize", r.PageSize ?? 20));
                long tong = 0;
                var first = rows.FirstOrDefault();
                if (first != null && first.TryGetValue("TongSo", out var t) && t != null) long.TryParse(t.ToString(), out tong);
                // 06/12/2026: số tệp đính kèm (còn hiệu lực) mỗi quyết định → cột 📎 ở danh sách; lỗi đếm không chặn danh sách
                try
                {
                    var ids = rows.Select(x => x.TryGetValue("Id", out var v) ? v?.ToString() : null).Where(x => !string.IsNullOrEmpty(x)).Distinct().ToList();
                    if (ids.Count > 0)
                    {
                        var dem = Sql(@"SELECT CAST(d.QuyetDinhId AS VARCHAR(36)) AS Id, COUNT(*) AS N FROM dbo.HR_QUYETDINH_NHANSU_DINHKEM d
                                        WHERE ISNULL(d.IsDeleted, 0) = 0 AND d.QuyetDinhId IN (SELECT TRY_CONVERT(UNIQUEIDENTIFIER, [value]) FROM OPENJSON(@ids))
                                        GROUP BY d.QuyetDinhId", ("@ids", System.Text.Json.JsonSerializer.Serialize(ids)))
                            .ToDictionary(x => x["Id"]!.ToString()!, x => Convert.ToInt32(x["N"] ?? 0), StringComparer.OrdinalIgnoreCase);
                        foreach (var x in rows) x["SoTep"] = x.TryGetValue("Id", out var v) && v != null && dem.TryGetValue(v.ToString()!, out var n) ? n : 0;
                    }
                }
                catch { }
                return Ok(new { Rows = rows, Total = tong, PageIndex = r.PageIndex ?? 1, PageSize = r.PageSize ?? 20 });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> ChiTiet(QuyetDinhNhanSuRequest r)
        {
            try
            {
                if (r.Id == null) return Loi("Thiếu mã quyết định.");
                var rows = Goi("dbo.sp_HR_QuyetDinhNhanSu_GetById", ("@Id", r.Id));
                return Ok(rows.FirstOrDefault());
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> Luu(QuyetDinhNhanSuRequest r)
        {
            try
            {
                if (r.NhanSuId == null) return Loi("Chưa chọn nhân sự.");
                if (r.LoaiQD == null || r.LoaiQD < 1 || r.LoaiQD > 3) return Loi("Loại quyết định không hợp lệ.");
                if (r.NgayQuyetDinh == null) return Loi("Chưa nhập ngày quyết định.");
                var rows = Goi("dbo.sp_HR_QuyetDinhNhanSu_Save",
                    ("@Id", r.Id), ("@NhanSuId", r.NhanSuId), ("@LoaiQD", r.LoaiQD),
                    ("@SoQuyetDinh", r.SoQuyetDinh), ("@NgayQuyetDinh", r.NgayQuyetDinh), ("@NgayHieuLuc", r.NgayHieuLuc),
                    ("@ChucVuMoiId", r.ChucVuMoiId), ("@PhongBanMoiId", r.PhongBanMoiId), ("@DonViMoiId", r.DonViMoiId),
                    ("@LyDo", r.LyDo), ("@BanGiao", r.BanGiao), ("@NguoiKy", r.NguoiKy), ("@GhiChu", r.GhiChu),
                    ("@NguoiThaoTac", Nguoi));
                var row = rows.FirstOrDefault();
                var ok = row != null && row.TryGetValue("Success", out var s) && s != null && s.ToString() == "1";
                var msg = row != null && row.TryGetValue("Message", out var m) ? m?.ToString() : null;
                if (!ok) return Loi(msg ?? "Lưu quyết định thất bại.");
                return Ok(new { Message = msg, Id = row!.TryGetValue("Id", out var id) ? id : null });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> Xoa(QuyetDinhNhanSuRequest r)
        {
            try
            {
                if (r.Id == null) return Loi("Thiếu mã quyết định.");
                Goi("dbo.sp_HR_QuyetDinhNhanSu_Delete", ("@Id", r.Id), ("@NguoiThaoTac", Nguoi));
                return Ok(new { Message = "Đã xóa quyết định." });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        // ---- Đính kèm (lưu nội dung file trong DB) ----
        public BaseResponse<object> DinhKemDanhSach(QuyetDinhNhanSuRequest r)
        {
            try
            {
                if (r.QuyetDinhId == null) return Ok(new List<object>());
                var rows = Goi("dbo.sp_HR_QuyetDinhNhanSu_DinhKem_List", ("@QuyetDinhId", r.QuyetDinhId));
                return Ok(rows);
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> DinhKemLuu(QuyetDinhNhanSuRequest r)
        {
            try
            {
                if (r.QuyetDinhId == null) return Loi("Thiếu mã quyết định.");
                if (string.IsNullOrWhiteSpace(r.NoiDungBase64)) return Loi("Nội dung tệp rỗng.");
                byte[] data;
                try { data = Convert.FromBase64String(r.NoiDungBase64); }
                catch { return Loi("Nội dung tệp không hợp lệ."); }
                if (data.Length == 0) return Loi("Tệp rỗng.");
                if (data.Length > 15 * 1024 * 1024) return Loi("Tệp vượt quá 15MB.");
                var rows = Goi("dbo.sp_HR_QuyetDinhNhanSu_DinhKem_Save",
                    ("@QuyetDinhId", r.QuyetDinhId), ("@TenFile", string.IsNullOrWhiteSpace(r.TenFile) ? "tep-dinh-kem" : r.TenFile),
                    ("@LoaiFile", r.LoaiFile), ("@KichThuoc", (long)data.Length), ("@NoiDung", data), ("@NguoiThaoTac", Nguoi));
                var row = rows.FirstOrDefault();
                return Ok(new { Id = row != null && row.TryGetValue("Id", out var id) ? id : null, Message = "Đã lưu tệp đính kèm." });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> DinhKemTai(QuyetDinhNhanSuRequest r)
        {
            try
            {
                if (r.FileId == null) return Loi("Thiếu mã tệp.");
                var row = Goi("dbo.sp_HR_QuyetDinhNhanSu_DinhKem_Get", ("@Id", r.FileId)).FirstOrDefault();
                if (row == null) return Loi("Không tìm thấy tệp.");
                var noiDung = row.TryGetValue("NoiDung", out var nd) && nd is byte[] b ? Convert.ToBase64String(b) : "";
                return Ok(new
                {
                    TenFile = row.TryGetValue("TenFile", out var tf) ? tf?.ToString() : "tep",
                    LoaiFile = row.TryGetValue("LoaiFile", out var lf) ? lf?.ToString() : "application/octet-stream",
                    NoiDungBase64 = noiDung
                });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> DinhKemXoa(QuyetDinhNhanSuRequest r)
        {
            try
            {
                if (r.FileId == null) return Loi("Thiếu mã tệp.");
                Goi("dbo.sp_HR_QuyetDinhNhanSu_DinhKem_Delete", ("@Id", r.FileId), ("@NguoiThaoTac", Nguoi));
                return Ok(new { Message = "Đã xóa tệp." });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        // [06/12/2026] Tệp đính kèm ĐÃ XOÁ (xoá mềm IsDeleted = 1) của quyết định + PHỤC HỒI. SQL trực tiếp, không thêm SP / cột
        // Người / ngày xoá: cột NguoiXoa, NgayXoa (DOCUMENTS/NhanSu/quyetdinh_dinhkem_nguoixoa_06-12.sql — DEV + PROD 06/12; tệp xoá trước đó để trống).
        private List<Dictionary<string, object?>> Sql(string sql, params (string, object?)[] p)
        {
            using var cn = Mo(); using var cmd = new SqlCommand(sql, cn) { CommandTimeout = 120 };
            foreach (var (t, g) in p) cmd.Parameters.AddWithValue(t, Db(g));
            using var rd = cmd.ExecuteReader();
            return DocRd(rd);
        }
        public BaseResponse<object> DinhKemDaXoa(QuyetDinhNhanSuRequest r)
        {
            try
            {
                if (r.QuyetDinhId == null) return Loi("Thiếu mã quyết định.");
                return Ok(Sql(@"SELECT TOP 200 Id, QuyetDinhId, TenFile, LoaiFile, KichThuoc, NgayTao, NguoiTao, NgayXoa, NguoiXoa FROM dbo.HR_QUYETDINH_NHANSU_DINHKEM
                                WHERE QuyetDinhId = @q AND IsDeleted = 1 ORDER BY ISNULL(NgayXoa, NgayTao) DESC", ("@q", r.QuyetDinhId)));
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> DinhKemPhucHoi(QuyetDinhNhanSuRequest r)
        {
            try
            {
                if (r.FileId == null) return Loi("Thiếu mã tệp.");
                var kq = Sql("UPDATE dbo.HR_QUYETDINH_NHANSU_DINHKEM SET IsDeleted = 0, NgayXoa = NULL, NguoiXoa = NULL WHERE Id = @id AND IsDeleted = 1; SELECT @@ROWCOUNT AS N;", ("@id", r.FileId));
                var n = kq.FirstOrDefault()?["N"];
                return Convert.ToInt32(n ?? 0) == 0 ? Loi("Không tìm thấy tệp đã xoá.") : Ok(new { Message = "Đã phục hồi tệp." });
            }
            catch (Exception ex) { return Loi(ex); }
        }
    }
}
