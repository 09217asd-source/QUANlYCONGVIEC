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

namespace REPONSITORY.QUANLYNHANSU.HOPDONGPHULUC
{
    // ===== PHỤ LỤC HỢP ĐỒNG LAO ĐỘNG (màn riêng) — GAP 30/11/2026 =====
    // Phụ lục gắn NHANSU_QUANLYHOPDONG; có hiệu lực tự áp 1 lần: gia hạn → HD_DenNgay, điều chỉnh lương → LuongHopDong.
    // SQL: DOCUMENTS/NhanSu/GAP_HopDongPhuLuc_PROD_30-11.sql (DEV đã chạy; PROD CHỜ DUYỆT).
    public class HopDongPhuLucRequest
    {
        public Guid? Id { get; set; }
        public Guid? HopDongId { get; set; }
        public Guid? NhanSuId { get; set; }
        public string? SoPhuLuc { get; set; }
        public int? LoaiPhuLuc { get; set; }           // 1=Gia hạn, 2=Điều chỉnh lương, 3=Khác
        public DateTime? NgayKy { get; set; }
        public DateTime? NgayHieuLuc { get; set; }
        public DateTime? NgayKetThucMoi { get; set; }
        public double? LuongMoi { get; set; }
        public string? NoiDung { get; set; }
        public string? GhiChu { get; set; }
        public string? Keyword { get; set; }
        public int? PageIndex { get; set; }
        public int? PageSize { get; set; }
    }

    public interface IHopDongPhuLucService
    {
        BaseResponse<object> DanhSach(HopDongPhuLucRequest r);
        BaseResponse<object> HopDongCuaNhanSu(HopDongPhuLucRequest r);
        BaseResponse<object> ChiTiet(HopDongPhuLucRequest r);
        BaseResponse<object> Luu(HopDongPhuLucRequest r);
        BaseResponse<object> Xoa(HopDongPhuLucRequest r);
    }

    [RegisterClassAsTransient]
    public class HopDongPhuLucService : IHopDongPhuLucService
    {
        private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config; private readonly IHttpContextAccessor _ctx;
        public HopDongPhuLucService(IEncryptDecrypt enc, IConfiguration config, IHttpContextAccessor ctx) { _enc = enc; _config = config; _ctx = ctx; }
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
        private static BaseResponse<object> Ok(object? d) => new() { Data = d };
        private static BaseResponse<object> Loi(string m) => new() { Error = true, Message = m };
        private static BaseResponse<object> Loi(Exception ex) => new() { Error = true, Message = ex is SqlException s ? s.Errors.Cast<SqlError>().FirstOrDefault()?.Message ?? s.Message : ex.Message };

        public BaseResponse<object> DanhSach(HopDongPhuLucRequest r)
        {
            try
            {
                var rows = Goi("dbo.sp_HR_HopDongPhuLuc_GetListPaging",
                    ("@NhanSuId", r.NhanSuId), ("@HopDongId", r.HopDongId), ("@LoaiPhuLuc", r.LoaiPhuLuc),
                    ("@Keyword", r.Keyword), ("@PageIndex", r.PageIndex ?? 1), ("@PageSize", r.PageSize ?? 20));
                long tong = 0; var first = rows.FirstOrDefault();
                if (first != null && first.TryGetValue("TongSo", out var t) && t != null) long.TryParse(t.ToString(), out tong);
                return Ok(new { Rows = rows, Total = tong, PageIndex = r.PageIndex ?? 1, PageSize = r.PageSize ?? 20 });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> HopDongCuaNhanSu(HopDongPhuLucRequest r)
        {
            try
            {
                if (r.NhanSuId == null) return Ok(new List<object>());
                return Ok(Goi("dbo.sp_HR_HopDongPhuLuc_HopDongCuaNhanSu", ("@NhanSuId", r.NhanSuId)));
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> ChiTiet(HopDongPhuLucRequest r)
        {
            try
            {
                if (r.Id == null) return Loi("Thiếu mã phụ lục.");
                return Ok(Goi("dbo.sp_HR_HopDongPhuLuc_GetById", ("@Id", r.Id)).FirstOrDefault());
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> Luu(HopDongPhuLucRequest r)
        {
            try
            {
                if (r.HopDongId == null) return Loi("Chưa chọn hợp đồng.");
                if (r.LoaiPhuLuc == null || r.LoaiPhuLuc < 1 || r.LoaiPhuLuc > 3) return Loi("Loại phụ lục không hợp lệ.");
                var rows = Goi("dbo.sp_HR_HopDongPhuLuc_Save",
                    ("@Id", r.Id), ("@HopDongId", r.HopDongId), ("@SoPhuLuc", r.SoPhuLuc), ("@LoaiPhuLuc", r.LoaiPhuLuc),
                    ("@NgayKy", r.NgayKy), ("@NgayHieuLuc", r.NgayHieuLuc), ("@NgayKetThucMoi", r.NgayKetThucMoi),
                    ("@LuongMoi", r.LuongMoi), ("@NoiDung", r.NoiDung), ("@GhiChu", r.GhiChu), ("@NguoiThaoTac", Nguoi));
                var row = rows.FirstOrDefault();
                var ok = row != null && row.TryGetValue("Success", out var s) && s != null && s.ToString() == "1";
                var msg = row != null && row.TryGetValue("Message", out var m) ? m?.ToString() : null;
                if (!ok) return Loi(msg ?? "Lưu thất bại.");
                return Ok(new { Message = msg, Id = row!.TryGetValue("Id", out var id) ? id : null });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> Xoa(HopDongPhuLucRequest r)
        {
            try
            {
                if (r.Id == null) return Loi("Thiếu mã phụ lục.");
                Goi("dbo.sp_HR_HopDongPhuLuc_Delete", ("@Id", r.Id), ("@NguoiThaoTac", Nguoi));
                return Ok(new { Message = "Đã xóa phụ lục." });
            }
            catch (Exception ex) { return Loi(ex); }
        }
    }
}
