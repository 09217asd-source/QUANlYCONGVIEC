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

namespace REPONSITORY.HETHONG.THEODOISUDUNG
{
    // ===== THEO DÕI SỬ DỤNG (05/12/2026) =====
    // Ghi mỗi lượt mở màn/chức năng (fire-and-forget) + thống kê nhiều nhất / ít nhất / theo người / theo ngày.
    // SQL: DOCUMENTS/HeThong/theodoi_sudung_05-12.sql (DEV đã chạy; PROD CHỜ DUYỆT).
    public class TheoDoiSuDungRequest
    {
        public string? Url { get; set; }
        public string? TieuDe { get; set; }
        public DateTime? TuNgay { get; set; }
        public DateTime? DenNgay { get; set; }
        public string? UserName { get; set; }
        public int? Top { get; set; }
        public string? Lenh { get; set; }     // 14/12/2026 cài đặt vùng: doc | luu | xoa
        public string? DuLieu { get; set; }   // JSON {Loai:'TK', MuiGio, NgonNgu}
    }

    public interface ITheoDoiSuDungService
    {
        BaseResponse<object> Ghi(TheoDoiSuDungRequest r);
        BaseResponse<object> ThongKe(TheoDoiSuDungRequest r);
        BaseResponse<object> GoiY(TheoDoiSuDungRequest r);
        BaseResponse<object> CaiDatVung(TheoDoiSuDungRequest r);   // 14/12/2026 nhiều nước N2 (sp_HT_CaiDatVung)
    }

    [RegisterClassAsTransient]
    public class TheoDoiSuDungService : ITheoDoiSuDungService
    {
        private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config; private readonly IHttpContextAccessor _ctx;
        public TheoDoiSuDungService(IEncryptDecrypt enc, IConfiguration config, IHttpContextAccessor ctx) { _enc = enc; _config = config; _ctx = ctx; }
        private string Nguoi => (_ctx.HttpContext?.User?.Identity?.Name ?? "").Trim();
        private string? Ip => _ctx.HttpContext?.Connection?.RemoteIpAddress?.ToString();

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

        public BaseResponse<object> Ghi(TheoDoiSuDungRequest r)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(r.Url)) return Ok(new { Ghi = false });
                Goi("dbo.sp_HT_SuDung_Ghi", ("@UserName", Nguoi), ("@Url", r.Url), ("@TieuDe", r.TieuDe), ("@IpAddress", Ip));
                return Ok(new { Ghi = true });
            }
            catch (Exception ex) { return Loi(ex); }
        }

        // 07/12/2026 — trang chủ «Hôm nay» tự học: chức năng CHÍNH MÌNH dùng nhiều + gần đây (trangchu_homnay_tuhoc_07-12.sql). Không nhận UserName từ ngoài.
        public BaseResponse<object> GoiY(TheoDoiSuDungRequest r)
        {
            try
            {
                if (string.IsNullOrWhiteSpace(Nguoi)) return Ok(new List<Dictionary<string, object?>>());
                var kq = Goi("dbo.sp_HT_SuDung_GoiY", ("@UserName", Nguoi), ("@Ngay", 30), ("@Top", Math.Clamp(r.Top ?? 16, 1, 50)));
                return Ok(kq.ElementAtOrDefault(0) ?? new List<Dictionary<string, object?>>());
            }
            catch (Exception ex) { return Loi(ex); }
        }

        // 14/12/2026 Nhiều nước N2 — múi giờ / ngôn ngữ của CHÍNH MÌNH (người = token); đặt cho đơn vị: SP chỉ cho quản trị.
        // SQL: DOCUMENTS/HeThong/NhieuNuoc/ht_vung_N0_14-12.sql. Trả [0] = cài đặt hiệu lực của tôi.
        public BaseResponse<object> CaiDatVung(TheoDoiSuDungRequest r)
        {
            try
            {
                var lenh = (r.Lenh ?? "doc").Trim().ToLowerInvariant();
                if (lenh != "doc" && lenh != "luu" && lenh != "xoa") throw new Exception("Lệnh không hợp lệ.");
                if (string.IsNullOrWhiteSpace(Nguoi)) throw new Exception("Chưa đăng nhập.");
                var kq = Goi("dbo.sp_HT_CaiDatVung", ("@iUserName", Nguoi), ("@iLenh", lenh), ("@iDuLieu", r.DuLieu));
                return Ok(kq.ElementAtOrDefault(0)?.FirstOrDefault());
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> ThongKe(TheoDoiSuDungRequest r)
        {
            try
            {
                var kq = Goi("dbo.sp_HT_SuDung_ThongKe",
                    ("@TuNgay", r.TuNgay), ("@DenNgay", r.DenNgay), ("@UserName", r.UserName), ("@Top", r.Top ?? 50));
                return Ok(new
                {
                    TongQuan = kq.ElementAtOrDefault(0)?.FirstOrDefault(),
                    ChucNang = kq.ElementAtOrDefault(1) ?? new List<Dictionary<string, object?>>(),
                    NguoiDung = kq.ElementAtOrDefault(2) ?? new List<Dictionary<string, object?>>(),
                    TheoNgay = kq.ElementAtOrDefault(3) ?? new List<Dictionary<string, object?>>()
                });
            }
            catch (Exception ex) { return Loi(ex); }
        }
    }
}
