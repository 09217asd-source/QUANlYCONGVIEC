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
    // ===== XIN CẤP QUYỀN (07/12/2026) =====
    // Người dùng xin quyền một / nhiều chức năng → gửi tới tài khoản admin (chuông + tức thời như Thông báo nhanh);
    // admin Duyệt (= cấp thêm riêng qua sp_HT_QuyenRieng_Luu, có lô + Phục hồi) / Từ chối. Quyền kiểm trong SP (lỗi 52200–52209).
    // SQL: DOCUMENTS/HeThong/xin_quyen_07-12.sql.
    public class XinQuyenRequest
    {
        /// <summary>Gửi: [{c:"xxxcontroller", m:33}] · Xử lý: [{id:"…", duyet:true, m:1}]</summary>
        public System.Text.Json.JsonElement? Ds { get; set; }
        public string? LyDo { get; set; }
        public string? NguoiDuyet { get; set; }
        public string? Loai { get; set; }
        public Guid? Id { get; set; }
    }

    public interface IXinQuyenService
    {
        BaseResponse<object> ChucNang();
        BaseResponse<Dictionary<string, object?>> Gui(XinQuyenRequest r);
        BaseResponse<object> DanhSach(XinQuyenRequest r);
        BaseResponse<Dictionary<string, object?>> XuLy(XinQuyenRequest r);
        BaseResponse<object> Huy(XinQuyenRequest r);
        string NguoiDangNhap { get; }
    }

    [RegisterClassAsTransient]
    public class XinQuyenService : IXinQuyenService
    {
        private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config; private readonly IHttpContextAccessor _ctx;
        public XinQuyenService(IEncryptDecrypt enc, IConfiguration config, IHttpContextAccessor ctx) { _enc = enc; _config = config; _ctx = ctx; }
        public string NguoiDangNhap => (_ctx.HttpContext?.User?.Identity?.Name ?? "").Trim();
        private string Nguoi => string.IsNullOrEmpty(NguoiDangNhap) ? throw new Exception("Chưa đăng nhập.") : NguoiDangNhap;

        private SqlConnection Mo() { var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext"))); cn.Open(); return cn; }
        private static object Db(object? v) => v == null ? DBNull.Value : v is string s ? (string.IsNullOrWhiteSpace(s) ? DBNull.Value : s.Trim()) : v;
        private List<List<Dictionary<string, object?>>> Goi(string sp, params (string, object?)[] p)
        {
            using var cn = Mo(); using var cmd = new SqlCommand(sp, cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 90 };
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
        private static BaseResponse<T> Loi<T>(Exception ex) => new() { Error = true, Message = ex is SqlException s ? s.Errors.Cast<SqlError>().FirstOrDefault()?.Message ?? s.Message : ex.Message };
        private static BaseResponse<object> Ok(object? d) => new() { Data = d };
        private static List<Dictionary<string, object?>> Bo(List<List<Dictionary<string, object?>>> kq, int i) => kq.ElementAtOrDefault(i) ?? new();
        private static string? Json(System.Text.Json.JsonElement? e) => e == null || e.Value.ValueKind != System.Text.Json.JsonValueKind.Array ? null : e.Value.GetRawText();

        public BaseResponse<object> ChucNang()
        {
            try { var kq = Goi("dbo.sp_HT_XinQuyen_ChucNang", ("@iNguoi", Nguoi)); return Ok(new { NguoiDuyet = Bo(kq, 0), ChucNang = Bo(kq, 1) }); }
            catch (Exception ex) { return Loi<object>(ex); }
        }
        public BaseResponse<Dictionary<string, object?>> Gui(XinQuyenRequest r)
        {
            try
            {
                r ??= new();
                if ((r.LyDo ?? "").Length > 500) throw new Exception("Lý do tối đa 500 ký tự.");
                var kq = Goi("dbo.sp_HT_XinQuyen_Gui", ("@iNguoi", Nguoi), ("@iJson", Json(r.Ds) ?? "[]"), ("@iLyDo", r.LyDo), ("@iNguoiDuyet", r.NguoiDuyet));
                return new() { Data = Bo(kq, 0).FirstOrDefault() ?? new() };
            }
            catch (Exception ex) { return Loi<Dictionary<string, object?>>(ex); }
        }
        public BaseResponse<object> DanhSach(XinQuyenRequest r)
        {
            try { return Ok(Bo(Goi("dbo.sp_HT_XinQuyen_DanhSach", ("@iNguoi", Nguoi), ("@iLoai", string.Equals(r?.Loai, "CHO", StringComparison.OrdinalIgnoreCase) ? "CHO" : "CUATOI")), 0)); }
            catch (Exception ex) { return Loi<object>(ex); }
        }
        public BaseResponse<Dictionary<string, object?>> XuLy(XinQuyenRequest r)
        {
            try
            {
                r ??= new();
                var kq = Goi("dbo.sp_HT_XinQuyen_XuLy", ("@iNguoi", Nguoi), ("@iJson", Json(r.Ds) ?? "[]"), ("@iGhiChu", r.LyDo));
                var d = Bo(kq, 0).FirstOrDefault() ?? new();
                d["TaiKhoan"] = Bo(kq, 1);
                // người được cấp: xoá bộ nhớ quyền BE (như sửa quyền riêng ở /VaiTro — khoá "quyen:<TaiKhoanId>")
                foreach (var x in Bo(kq, 1)) if (Guid.TryParse(x.GetValueOrDefault("TaiKhoanId")?.ToString(), out var g)) System.Runtime.Caching.MemoryCache.Default.Remove("quyen:" + g);
                return new() { Data = d };
            }
            catch (Exception ex) { return Loi<Dictionary<string, object?>>(ex); }
        }
        public BaseResponse<object> Huy(XinQuyenRequest r)
        {
            try { if (r?.Id == null) throw new Exception("Thiếu yêu cầu."); Goi("dbo.sp_HT_XinQuyen_Huy", ("@iNguoi", Nguoi), ("@iId", r.Id)); return Ok(new { Ok = true }); }
            catch (Exception ex) { return Loi<object>(ex); }
        }
    }
}
