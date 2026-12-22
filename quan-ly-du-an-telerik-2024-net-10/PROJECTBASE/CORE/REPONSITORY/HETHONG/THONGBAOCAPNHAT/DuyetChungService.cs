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
    // ===== LUỒNG DUYỆT CHUNG (12/12/2026) =====
    // Chi phí tự chi dự án · Đăng ký lịch công tác · Quản lý chứng từ · Phiếu nhập kho — chưa có luồng duyệt riêng.
    // Một bảng HT_DUYET_PHIEU (không sửa bảng EF), mọi quyền kiểm trong SP dbo.sp_HT_DuyetChung (lỗi 52300–52309):
    // chỉ người duyệt được giao hoặc ceo được duyệt / trả lại; người gửi gửi lại sau khi bị trả lại.
    // SQL: DOCUMENTS/HeThong/duyet_chung_4chucnang_12-12.sql.
    public class DuyetChungRequest
    {
        public string? Loai { get; set; }
        public Guid? Id { get; set; }
        public Guid? RefId { get; set; }
        public string? YKien { get; set; }
        public System.Text.Json.JsonElement? Ds { get; set; }
    }

    public interface IDuyetChungService
    {
        BaseResponse<object> DanhSach(DuyetChungRequest r);
        BaseResponse<object> Xem(DuyetChungRequest r);
        BaseResponse<object> TrangThai(DuyetChungRequest r);
        BaseResponse<object> XuLy(string lenh, DuyetChungRequest r);
    }

    [RegisterClassAsTransient]
    public class DuyetChungService : IDuyetChungService
    {
        private static readonly HashSet<string> _loai = new(StringComparer.OrdinalIgnoreCase) { "TUCHI", "LCT", "CHUNGTU", "PHIEUNHAP" };
        private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config; private readonly IHttpContextAccessor _ctx;
        public DuyetChungService(IEncryptDecrypt enc, IConfiguration config, IHttpContextAccessor ctx) { _enc = enc; _config = config; _ctx = ctx; }
        private string Nguoi { get { var n = (_ctx.HttpContext?.User?.Identity?.Name ?? "").Trim(); return string.IsNullOrEmpty(n) ? throw new Exception("Chưa đăng nhập.") : n; } }

        private SqlConnection Mo() { var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext"))); cn.Open(); return cn; }
        private static object Db(object? v) => v == null ? DBNull.Value : v is string s ? (string.IsNullOrWhiteSpace(s) ? DBNull.Value : s.Trim()) : v;
        private List<List<Dictionary<string, object?>>> Goi(params (string, object?)[] p)
        {
            using var cn = Mo(); using var cmd = new SqlCommand("dbo.sp_HT_DuyetChung", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 90 };
            cmd.Parameters.AddWithValue("@iNguoi", Nguoi);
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
        private static BaseResponse<object> Loi(Exception ex) => new() { Error = true, Message = ex is SqlException s ? s.Errors.Cast<SqlError>().FirstOrDefault()?.Message ?? s.Message : ex.Message };
        private static BaseResponse<object> Ok(object? d) => new() { Data = d };
        private static List<Dictionary<string, object?>> Bo(List<List<Dictionary<string, object?>>> kq, int i) => kq.ElementAtOrDefault(i) ?? new();
        private static string? Loai(string? l) => string.IsNullOrWhiteSpace(l) ? null : _loai.Contains(l.Trim()) ? l.Trim().ToUpperInvariant() : throw new Exception("Loại phiếu không hợp lệ.");

        public BaseResponse<object> DanhSach(DuyetChungRequest r)
        {
            try { return Ok(Bo(Goi(("@iLenh", "ds"), ("@iLoai", Loai(r?.Loai))), 0)); }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> Xem(DuyetChungRequest r)
        {
            try
            {
                r ??= new();
                if (r.Id == null && (r.RefId == null || string.IsNullOrWhiteSpace(r.Loai))) throw new Exception("Thiếu phiếu.");
                var kq = Goi(("@iLenh", "xem"), ("@iId", r.Id), ("@iLoai", Loai(r.Loai)), ("@iRefId", r.RefId));
                return Ok(new { Phieu = Bo(kq, 0).FirstOrDefault(), LichSu = Bo(kq, 1) });
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> TrangThai(DuyetChungRequest r)
        {
            try
            {
                var l = Loai(r?.Loai) ?? throw new Exception("Thiếu loại phiếu.");
                var json = r?.Ds is { ValueKind: System.Text.Json.JsonValueKind.Array } e ? e.GetRawText() : null;
                return Ok(Bo(Goi(("@iLenh", "trangthai"), ("@iLoai", l), ("@iJson", json)), 0));
            }
            catch (Exception ex) { return Loi(ex); }
        }
        public BaseResponse<object> XuLy(string lenh, DuyetChungRequest r)
        {
            try
            {
                if (lenh is not ("duyet" or "tralai" or "guilai")) throw new Exception("Lệnh không hợp lệ.");
                if (r?.Id == null) throw new Exception("Thiếu phiếu.");
                if ((r.YKien ?? "").Length > 1000) throw new Exception("Ý kiến tối đa 1000 ký tự.");
                return Ok(Bo(Goi(("@iLenh", lenh), ("@iId", r.Id), ("@iYKien", r.YKien)), 0).FirstOrDefault());
            }
            catch (Exception ex) { return Loi(ex); }
        }
    }
}
