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
    // ===== ĐÁNH GIÁ / GÓP Ý CHỨC NĂNG (12/12/2026) =====
    // Người dùng chấm sao + Khen / Góp ý / Báo lỗi / Đề xuất cho màn đang mở (kèm ảnh chụp) → gửi về admin (chuông + tức thời như «Xin cấp quyền»).
    // Người quản lý (admin + ai được cấp Xem «Đánh giá & góp ý chức năng») xem danh sách / thống kê; quyền Sửa đổi trạng thái + trả lời.
    // Quyền + chống spam kiểm trong SP (lỗi 52300–52319). SQL: DOCUMENTS/HeThong/danhgia_chucnang_12-12.sql.
    public class DanhGiaChucNangRequest
    {
        public Guid? Id { get; set; }
        public string? Url { get; set; }
        public string? TenMan { get; set; }
        public int? Sao { get; set; }
        public string? Loai { get; set; }          // Gửi: KHEN/GOPY/LOI/DEXUAT · Danh sách: CUATOI/QUANLY
        public string? NoiDung { get; set; }
        public string? ThietBi { get; set; }
        /// <summary>Gửi: [{ten, kieu, b64}] · Xử lý: ["id", …]</summary>
        public System.Text.Json.JsonElement? Ds { get; set; }
        public int? TrangThai { get; set; }
        public string? LoaiDG { get; set; }
        public int? SaoToiDa { get; set; }
        public string? ControllerName { get; set; }
        public DateTime? TuNgay { get; set; }
        public DateTime? DenNgay { get; set; }
        public string? Tim { get; set; }
    }

    public interface IDanhGiaChucNangService
    {
        BaseResponse<object> Mo(DanhGiaChucNangRequest r);
        BaseResponse<Dictionary<string, object?>> Gui(DanhGiaChucNangRequest r);
        BaseResponse<object> DanhSach(DanhGiaChucNangRequest r);
        BaseResponse<object> ThongKe(DanhGiaChucNangRequest r);
        BaseResponse<object> ChiTiet(DanhGiaChucNangRequest r);
        BaseResponse<object> Anh(DanhGiaChucNangRequest r);
        BaseResponse<Dictionary<string, object?>> XuLy(DanhGiaChucNangRequest r);
        string NguoiDangNhap { get; }
    }

    [RegisterClassAsTransient]
    public class DanhGiaChucNangService : IDanhGiaChucNangService
    {
        private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config; private readonly IHttpContextAccessor _ctx;
        public DanhGiaChucNangService(IEncryptDecrypt enc, IConfiguration config, IHttpContextAccessor ctx) { _enc = enc; _config = config; _ctx = ctx; }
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
        private static string? Cat(string? s, int n) => string.IsNullOrWhiteSpace(s) ? null : (s.Trim().Length > n ? s.Trim()[..n] : s.Trim());

        BaseResponse<object> IDanhGiaChucNangService.Mo(DanhGiaChucNangRequest r)
        {
            try { return Ok(Bo(Goi("dbo.sp_HT_DanhGia_Mo", ("@iNguoi", Nguoi), ("@iUrl", Cat(r?.Url, 500))), 0).FirstOrDefault()); }
            catch (Exception ex) { return Loi<object>(ex); }
        }
        public BaseResponse<Dictionary<string, object?>> Gui(DanhGiaChucNangRequest r)
        {
            try
            {
                r ??= new();
                if ((r.NoiDung ?? "").Length > 2000) throw new Exception("Nội dung tối đa 2.000 ký tự.");
                // ảnh: chỉ nhận mảng {ten, kieu, b64}; kiểm base64 hợp lệ + ≤ 2 MB ở đây (SP kiểm lại số ảnh / kiểu / dung lượng)
                string? anh = null;
                if (r.Ds is { ValueKind: System.Text.Json.JsonValueKind.Array } ds && ds.GetArrayLength() > 0)
                {
                    if (ds.GetArrayLength() > 10) throw new Exception("Quá nhiều ảnh.");
                    var ls = new List<object>();
                    foreach (var a in ds.EnumerateArray())
                    {
                        var b64 = a.TryGetProperty("b64", out var b) ? b.GetString() ?? "" : "";
                        var i = b64.IndexOf("base64,", StringComparison.Ordinal); if (i >= 0) b64 = b64[(i + 7)..];
                        byte[] bytes; try { bytes = Convert.FromBase64String(b64); } catch { throw new Exception("Ảnh đính kèm không hợp lệ."); }
                        if (bytes.Length == 0 || bytes.Length > 2 * 1024 * 1024) throw new Exception("Mỗi ảnh tối đa 2 MB.");
                        ls.Add(new { ten = Cat(a.TryGetProperty("ten", out var t) ? t.GetString() : null, 200) ?? "Anh.jpg", kieu = (a.TryGetProperty("kieu", out var k) ? k.GetString() : "")?.ToLowerInvariant(), b64 });
                    }
                    anh = System.Text.Json.JsonSerializer.Serialize(ls);
                }
                var kq = Goi("dbo.sp_HT_DanhGia_Gui", ("@iNguoi", Nguoi), ("@iUrl", Cat(r.Url, 500) ?? "/"), ("@iTenMan", Cat(r.TenMan, 300)), ("@iSao", r.Sao),
                    ("@iLoai", r.Loai), ("@iNoiDung", r.NoiDung), ("@iThietBi", Cat(r.ThietBi, 300)), ("@iAnh", anh));
                return new() { Data = Bo(kq, 0).FirstOrDefault() ?? new() };
            }
            catch (Exception ex) { return Loi<Dictionary<string, object?>>(ex); }
        }
        public BaseResponse<object> DanhSach(DanhGiaChucNangRequest r)
        {
            try
            {
                r ??= new();
                return Ok(Bo(Goi("dbo.sp_HT_DanhGia_DanhSach", ("@iNguoi", Nguoi), ("@iLoai", string.Equals(r.Loai, "QUANLY", StringComparison.OrdinalIgnoreCase) ? "QUANLY" : "CUATOI"),
                    ("@iTrangThai", r.TrangThai), ("@iLoaiDG", r.LoaiDG), ("@iSaoToiDa", r.SaoToiDa), ("@iControllerName", Cat(r.ControllerName, 256)),
                    ("@iTuNgay", r.TuNgay?.Date), ("@iDenNgay", r.DenNgay?.Date), ("@iTim", Cat(r.Tim, 200))), 0));
            }
            catch (Exception ex) { return Loi<object>(ex); }
        }
        public BaseResponse<object> ThongKe(DanhGiaChucNangRequest r)
        {
            try { var kq = Goi("dbo.sp_HT_DanhGia_ThongKe", ("@iNguoi", Nguoi), ("@iTuNgay", r?.TuNgay?.Date), ("@iDenNgay", r?.DenNgay?.Date)); return Ok(new { Man = Bo(kq, 0), Tong = Bo(kq, 1).FirstOrDefault() }); }
            catch (Exception ex) { return Loi<object>(ex); }
        }
        public BaseResponse<object> ChiTiet(DanhGiaChucNangRequest r)
        {
            try
            {
                if (r?.Id == null) throw new Exception("Thiếu góp ý.");
                var kq = Goi("dbo.sp_HT_DanhGia_ChiTiet", ("@iNguoi", Nguoi), ("@iId", r.Id));
                return Ok(new { DanhGia = Bo(kq, 0).FirstOrDefault(), Anh = Bo(kq, 1), LichSu = Bo(kq, 2) });
            }
            catch (Exception ex) { return Loi<object>(ex); }
        }
        public BaseResponse<object> Anh(DanhGiaChucNangRequest r)
        {
            try
            {
                if (r?.Id == null) throw new Exception("Thiếu ảnh.");
                var d = Bo(Goi("dbo.sp_HT_DanhGia_Anh", ("@iNguoi", Nguoi), ("@iId", r.Id)), 0).FirstOrDefault() ?? throw new Exception("Không tìm thấy ảnh.");
                return Ok(new { Ten = d.GetValueOrDefault("Ten"), KieuTep = d.GetValueOrDefault("KieuTep"), B64 = Convert.ToBase64String((byte[])d["DuLieu"]!) });
            }
            catch (Exception ex) { return Loi<object>(ex); }
        }
        public BaseResponse<Dictionary<string, object?>> XuLy(DanhGiaChucNangRequest r)
        {
            try
            {
                r ??= new();
                if ((r.NoiDung ?? "").Length > 2000) throw new Exception("Trả lời tối đa 2.000 ký tự.");
                var ids = r.Ds is { ValueKind: System.Text.Json.JsonValueKind.Array } ds ? ds.GetRawText() : (r.Id != null ? "[\"" + r.Id + "\"]" : "[]");
                var kq = Goi("dbo.sp_HT_DanhGia_XuLy", ("@iNguoi", Nguoi), ("@iJson", ids), ("@iTrangThai", r.TrangThai), ("@iTraLoi", r.NoiDung));
                return new() { Data = Bo(kq, 0).FirstOrDefault() ?? new() };
            }
            catch (Exception ex) { return Loi<Dictionary<string, object?>>(ex); }
        }
    }
}
