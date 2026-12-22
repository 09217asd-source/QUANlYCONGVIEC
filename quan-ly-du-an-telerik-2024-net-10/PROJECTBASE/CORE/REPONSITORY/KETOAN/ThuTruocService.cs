using AutoDependencyRegistration.Attributes;
using ENCRYPT;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using MODELS;
using System;
using System.Data;
using System.Linq;
using System.Text.Json;

namespace REPONSITORY.KETOAN
{
    // ===== Phase 16 (30/11/2026): THU TRƯỚC TRỌN GÓI / TẠM ỨNG HỢP ĐỒNG — CẤN TRỪ DẦN =====
    // Bảng KT_HOPDONG_THUTRUOC + 4 SP sp_KT_THUTRUOC_* (DOCUMENTS/TaiChinh/phase16_thutruoc_cantru.sql).
    // Không sinh bút toán: phiếu thu đã ghi Nợ 111/112 / Có 131, hóa đơn ghi Nợ 131 / Có 511 → tự bù trừ trên 131.
    public class ThuTruocRequest
    {
        public Guid? Id { get; set; }
        public Guid? HopDongId { get; set; }
        public Guid? PhieuThuId { get; set; }
        public Guid? DotThanhToanId { get; set; }
        public decimal? SoTien { get; set; }
        public DateTime? Ngay { get; set; }
        public string? GhiChu { get; set; }
    }

    public interface IThuTruocService
    {
        BaseResponse<object> DuLieu(Guid hopDongId);
        BaseResponse<object> GanPhieuThu(ThuTruocRequest r);
        BaseResponse<object> CanTru(ThuTruocRequest r);
        BaseResponse<object> Xoa(Guid id);
        BaseResponse<object> TaiKhoanNhan();
    }

    [RegisterClassAsTransient]
    public class ThuTruocService : IThuTruocService
    {
        private readonly IEncryptDecrypt _enc;
        private readonly IConfiguration _config;
        private readonly IHttpContextAccessor _ctx;
        public ThuTruocService(IEncryptDecrypt enc, IConfiguration config, IHttpContextAccessor ctx) { _enc = enc; _config = config; _ctx = ctx; }
        private string Nguoi => _ctx.HttpContext?.User?.Identity?.Name ?? "";

        private static object Db(object? v) => v == null ? DBNull.Value : v is string s ? (string.IsNullOrWhiteSpace(s) ? DBNull.Value : s.Trim()) : v;
        private object?[] Goi(string sp, params (string, object?)[] p)
        {
            using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext"))); cn.Open();
            using var cmd = new SqlCommand(sp, cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 120 };
            foreach (var (t, g) in p) cmd.Parameters.AddWithValue(t, Db(g));
            using var rd = cmd.ExecuteReader();
            if (!rd.Read()) return Array.Empty<object?>();
            var kq = new object?[rd.FieldCount];
            for (int i = 0; i < rd.FieldCount; i++) kq[i] = rd.IsDBNull(i) ? null : rd.GetValue(i);
            return kq;
        }
        private static BaseResponse<object> Loi(Exception ex) => new() { Error = true, Message = ex is SqlException s ? s.Errors.Cast<SqlError>().FirstOrDefault()?.Message ?? s.Message : ex.Message };
        private static Guid Can(Guid? g, string tb) => g.HasValue && g.Value != Guid.Empty ? g.Value : throw new Exception(tb);

        public BaseResponse<object> DuLieu(Guid hopDongId)
        {
            try
            {
                var kq = Goi("dbo.sp_KT_THUTRUOC_DuLieu", ("@HopDongId", Can(hopDongId, "Chọn hợp đồng.")));
                var s = kq.Length > 0 ? kq[0] as string : null;
                if (string.IsNullOrWhiteSpace(s)) throw new Exception("Không tìm thấy hợp đồng.");
                using var doc = JsonDocument.Parse(s);
                return new() { Data = doc.RootElement.Clone() };
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> GanPhieuThu(ThuTruocRequest r)
        {
            try
            {
                var kq = Goi("dbo.sp_KT_THUTRUOC_GanPhieuThu", ("@HopDongId", Can(r.HopDongId, "Chọn hợp đồng.")), ("@PhieuThuId", Can(r.PhieuThuId, "Chọn phiếu thu.")),
                             ("@SoTien", r.SoTien > 0 ? r.SoTien : null), ("@GhiChu", r.GhiChu), ("@Nguoi", Nguoi));
                return new() { Data = new { SoTien = kq.ElementAtOrDefault(0) } };
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> CanTru(ThuTruocRequest r)
        {
            try
            {
                var kq = Goi("dbo.sp_KT_THUTRUOC_CanTru", ("@HopDongId", Can(r.HopDongId, "Chọn hợp đồng.")),
                             ("@DotThanhToanId", r.DotThanhToanId.HasValue && r.DotThanhToanId != Guid.Empty ? r.DotThanhToanId : null),
                             ("@SoTien", r.SoTien > 0 ? r.SoTien : null), ("@Ngay", r.Ngay?.Date), ("@GhiChu", r.GhiChu), ("@Nguoi", Nguoi));
                return new() { Data = new { SoTien = kq.ElementAtOrDefault(0), SoDot = kq.ElementAtOrDefault(1), SoDuConLai = kq.ElementAtOrDefault(2) } };
            }
            catch (Exception ex) { return Loi(ex); }
        }

        // VietQR: tài khoản nhận tiền của công ty (danh mục Tài khoản chuyển) + mã ngân hàng để FE tra BIN NAPAS
        public BaseResponse<object> TaiKhoanNhan()
        {
            try
            {
                using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext"))); cn.Open();
                using var cmd = new SqlCommand(@"SELECT t.Id, t.SoTaiKhoan, t.ChuTaiKhoan, t.TenChiNhanh, n.Ma AS MaNganHang, n.TenVietTat, n.TenGoi AS TenNganHang
                    FROM dbo.DM_TAIKHOANCHUYEN t LEFT JOIN dbo.DM_NGANHANG n ON n.Id = t.NganHangId
                    WHERE ISNULL(t.IsDeleted,0) = 0 AND ISNULL(t.IsActived,1) = 1 AND NULLIF(LTRIM(t.SoTaiKhoan),'') IS NOT NULL
                    ORDER BY t.NgayTao", cn) { CommandTimeout = 60 };
                using var rd = cmd.ExecuteReader();
                var ds = new System.Collections.Generic.List<System.Collections.Generic.Dictionary<string, object?>>();
                while (rd.Read())
                {
                    var d = new System.Collections.Generic.Dictionary<string, object?>();
                    for (int i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i);
                    ds.Add(d);
                }
                return new() { Data = ds };
            }
            catch (Exception ex) { return Loi(ex); }
        }

        public BaseResponse<object> Xoa(Guid id)
        {
            try { Goi("dbo.sp_KT_THUTRUOC_Xoa", ("@Id", Can(id, "Chọn dòng cần xóa.")), ("@Nguoi", Nguoi)); return new() { Data = new { Ok = true } }; }
            catch (Exception ex) { return Loi(ex); }
        }
    }
}
