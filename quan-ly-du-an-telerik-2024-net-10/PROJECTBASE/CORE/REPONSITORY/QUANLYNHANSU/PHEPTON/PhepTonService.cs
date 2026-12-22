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

namespace REPONSITORY.QUANLYNHANSU.PHEPTON
{
    // ===== PHÉP TỒN LUỸ KẾ (số dư phép mang sang năm) — GAP 30/11/2026 =====
    // Tồn đầu kỳ + mức năm - đã nghỉ (duyệt) - đang xử lý = còn lại luỹ kế. Đơn vị: giờ (1 ngày = 8 giờ).
    // SQL: DOCUMENTS/NhanSu/GAP_PhepTonLuyKe_PROD_30-11.sql (DEV đã chạy; PROD CHỜ DUYỆT).
    public class PhepTonRequest
    {
        public int? Nam { get; set; }
        public Guid? LoaiPhepId { get; set; }
        public Guid? DonViId { get; set; }
        public Guid? PhongBanId { get; set; }
        public string? Keyword { get; set; }
        public int? PageIndex { get; set; }
        public int? PageSize { get; set; }
        public Guid? UserId { get; set; }
        public double? SoDauKy { get; set; }
        public string? GhiChu { get; set; }
        public int? NamNguon { get; set; }
        public int? NamDich { get; set; }
    }

    public interface IPhepTonService
    {
        BaseResponse<object> DanhSach(PhepTonRequest r);
        BaseResponse<object> LoaiPhep(PhepTonRequest r);
        BaseResponse<object> Luu(PhepTonRequest r);
        BaseResponse<object> KetChuyen(PhepTonRequest r);
    }

    [RegisterClassAsTransient]
    public class PhepTonService : IPhepTonService
    {
        private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config; private readonly IHttpContextAccessor _ctx;
        public PhepTonService(IEncryptDecrypt enc, IConfiguration config, IHttpContextAccessor ctx) { _enc = enc; _config = config; _ctx = ctx; }
        private string Nguoi => (_ctx.HttpContext?.User?.Identity?.Name ?? "system").Trim();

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
        private List<Dictionary<string, object?>> DocSql(string sql)
        {
            using var cn = Mo(); using var cmd = new SqlCommand(sql, cn) { CommandTimeout = 60 };
            using var rd = cmd.ExecuteReader(); return DocRd(rd);
        }
        private static BaseResponse<object> Ok(object? d) => new() { Data = d };
        private static BaseResponse<object> Loi(string m) => new() { Error = true, Message = m };
        private static BaseResponse<object> Loi(Exception ex) => new() { Error = true, Message = ex is SqlException s ? s.Errors.Cast<SqlError>().FirstOrDefault()?.Message ?? s.Message : ex.Message };

        public BaseResponse<object> DanhSach(PhepTonRequest r)
        {
            try
            {
                var rows = Goi("dbo.sp_HR_PhepTon_DanhSach",
                    ("@Nam", r.Nam ?? DateTime.Today.Year), ("@LoaiPhepId", r.LoaiPhepId),
                    ("@DonViId", r.DonViId), ("@PhongBanId", r.PhongBanId), ("@Keyword", r.Keyword),
                    ("@PageIndex", r.PageIndex ?? 1), ("@PageSize", r.PageSize ?? 20));
                long tong = 0;
                var first = rows.FirstOrDefault();
                if (first != null && first.TryGetValue("TongSo", out var t) && t != null) long.TryParse(t.ToString(), out tong);
                return Ok(new { Rows = rows, Total = tong, PageIndex = r.PageIndex ?? 1, PageSize = r.PageSize ?? 20 });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> LoaiPhep(PhepTonRequest r)
        {
            try
            {
                var rows = DocSql("SELECT Id, TenGoi, ThoiGianNghiToiDa1Nam FROM dbo.DM_LOAIPHEP WHERE IsDeleted=0 AND IsActived=1 ORDER BY TenGoi");
                return Ok(rows);
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> Luu(PhepTonRequest r)
        {
            try
            {
                if (r.UserId == null) return Loi("Chưa chọn nhân sự.");
                if (r.LoaiPhepId == null) return Loi("Chưa chọn loại phép.");
                if (r.Nam == null) return Loi("Chưa chọn năm.");
                var rows = Goi("dbo.sp_HR_PhepTon_Save",
                    ("@UserId", r.UserId), ("@Nam", r.Nam), ("@LoaiPhepId", r.LoaiPhepId),
                    ("@SoDauKy", r.SoDauKy ?? 0), ("@GhiChu", r.GhiChu), ("@NguoiThaoTac", Nguoi));
                var row = rows.FirstOrDefault();
                var ok = row != null && row.TryGetValue("Success", out var s) && s != null && s.ToString() == "1";
                var msg = row != null && row.TryGetValue("Message", out var m) ? m?.ToString() : null;
                return ok ? Ok(new { Message = msg }) : Loi(msg ?? "Lưu thất bại.");
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> KetChuyen(PhepTonRequest r)
        {
            try
            {
                if (r.NamNguon == null || r.NamDich == null) return Loi("Thiếu năm nguồn hoặc năm đích.");
                if (r.NamNguon == r.NamDich) return Loi("Năm nguồn và năm đích phải khác nhau.");
                var rows = Goi("dbo.sp_HR_PhepTon_KetChuyen",
                    ("@NamNguon", r.NamNguon), ("@NamDich", r.NamDich), ("@LoaiPhepId", r.LoaiPhepId), ("@NguoiThaoTac", Nguoi));
                var row = rows.FirstOrDefault();
                var ok = row != null && row.TryGetValue("Success", out var s) && s != null && s.ToString() == "1";
                var msg = row != null && row.TryGetValue("Message", out var m) ? m?.ToString() : null;
                return ok ? Ok(new { Message = msg }) : Loi(msg ?? "Kết chuyển thất bại.");
            }
            catch (Exception ex) { return Loi(ex); }
        }
    }
}
