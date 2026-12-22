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

namespace REPONSITORY.HETHONG.THONGBAOCAPNHAT
{
    // ===== THÔNG BÁO CẬP NHẬT · CHỨC NĂNG MỚI ĐƯỢC PHÂN QUYỀN (06/12/2026) =====
    // «Có phiên bản mới» (ghi chú phiên bản viết trong HETHONG_HUONGDAN nhóm «Bản cập nhật») + màn mới được cấp quyền xem
    // so với ảnh chụp menu lần trước + link hướng dẫn. Chỉ đọc/ghi trạng thái của CHÍNH người đăng nhập (Identity.Name).
    // SQL: DOCUMENTS/HeThong/thongbao_capnhat_chucnangmoi_06-12.sql (DEV 06/12; PROD chờ chủ dự án duyệt).
    public class ThongBaoCapNhatRequest
    {
        public string? PhienBan { get; set; }
        public string? Loai { get; set; }   // PHIENBAN | CHUCNANG | TATCA
    }

    public interface IThongBaoCapNhatService
    {
        BaseResponse<object> Lay(ThongBaoCapNhatRequest r);
        BaseResponse<object> DaXem(ThongBaoCapNhatRequest r);
    }

    [RegisterClassAsTransient]
    public class ThongBaoCapNhatService : IThongBaoCapNhatService
    {
        private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config; private readonly IHttpContextAccessor _ctx;
        public ThongBaoCapNhatService(IEncryptDecrypt enc, IConfiguration config, IHttpContextAccessor ctx) { _enc = enc; _config = config; _ctx = ctx; }
        private string Nguoi => (_ctx.HttpContext?.User?.Identity?.Name ?? "").Trim();

        private SqlConnection Mo() { var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext"))); cn.Open(); return cn; }
        private static object Db(object? v) => v == null ? DBNull.Value : v is string s ? (string.IsNullOrWhiteSpace(s) ? DBNull.Value : s.Trim()) : v;
        private static List<Dictionary<string, object?>> DocRd(SqlDataReader rd)
        {
            var ds = new List<Dictionary<string, object?>>();
            while (rd.Read()) { var d = new Dictionary<string, object?>(StringComparer.Ordinal); for (int i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i); ds.Add(d); }
            return ds;
        }
        private List<List<Dictionary<string, object?>>> Goi(string sp, params (string, object?)[] p)
        {
            using var cn = Mo(); using var cmd = new SqlCommand(sp, cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 60 };
            foreach (var (t, g) in p) cmd.Parameters.AddWithValue(t, Db(g));
            using var rd = cmd.ExecuteReader(); var all = new List<List<Dictionary<string, object?>>>();
            do { all.Add(DocRd(rd)); } while (rd.NextResult());
            return all;
        }
        private static BaseResponse<object> Ok(object? d) => new() { Data = d };
        private static BaseResponse<object> Loi(Exception ex) => new() { Error = true, Message = ex is SqlException s ? s.Errors.Cast<SqlError>().FirstOrDefault()?.Message ?? s.Message : ex.Message };
        private static string? PhienBan(string? v)
        {
            v = (v ?? "").Trim();
            return v.Length is > 0 and <= 40 && System.Text.RegularExpressions.Regex.IsMatch(v, @"^v\d{4}\.\d{2}\.\d{2}(-b\d{1,3})?$") ? v : null;
        }

        public BaseResponse<object> Lay(ThongBaoCapNhatRequest r)
        {
            try
            {
                if (string.IsNullOrEmpty(Nguoi)) throw new Exception("Chưa đăng nhập.");
                var kq = Goi("dbo.sp_HT_ThongBaoCapNhat_Lay", ("@UserName", Nguoi), ("@PhienBan", PhienBan(r?.PhienBan)));
                var e = new List<Dictionary<string, object?>>();
                return Ok(new
                {
                    TongQuan = kq.ElementAtOrDefault(0)?.FirstOrDefault(),
                    GhiChu = kq.ElementAtOrDefault(1) ?? e,
                    ChucNangMoi = kq.ElementAtOrDefault(2) ?? e,
                    GanDay = kq.ElementAtOrDefault(3) ?? e,
                    LichSu = kq.ElementAtOrDefault(4) ?? e
                });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> DaXem(ThongBaoCapNhatRequest r)
        {
            try
            {
                if (string.IsNullOrEmpty(Nguoi)) throw new Exception("Chưa đăng nhập.");
                var loai = (r?.Loai ?? "TATCA").Trim().ToUpperInvariant();
                if (loai != "PHIENBAN" && loai != "CHUCNANG") loai = "TATCA";
                Goi("dbo.sp_HT_ThongBaoCapNhat_DaXem", ("@UserName", Nguoi), ("@PhienBan", PhienBan(r?.PhienBan)), ("@Loai", loai));
                return Ok(new { Ok = true });
            }
            catch (Exception ex) { return Loi(ex); }
        }
    }
}
