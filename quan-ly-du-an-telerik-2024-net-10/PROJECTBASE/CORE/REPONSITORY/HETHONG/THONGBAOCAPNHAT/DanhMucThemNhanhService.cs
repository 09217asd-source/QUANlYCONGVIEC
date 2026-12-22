using AutoDependencyRegistration.Attributes;
using ENCRYPT;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using MODELS;
using MODELS.COMMON;
using System;
using System.Collections.Generic;
using System.Data;
using System.Linq;

namespace REPONSITORY.HETHONG.THONGBAOCAPNHAT
{
    // ===== «＋ THÊM» DANH MỤC TRONG Ô CHỌN (07/12/2026) =====
    // Chỉ thêm giá trị mới (trùng tên → trả bản có sẵn) qua dbo.sp_DM_ThemNhanh + nhật ký DM_THEMNHANH_LS.
    // Quyền kiểm ở controller (MODELS.COMMON.DanhMucThemNhanh — Thêm/Sửa ở một màn nghiệp vụ dùng danh mục). SQL: DOCUMENTS/HeThong/danhmuc_themnhanh_07-12.sql.
    public interface IDanhMucThemNhanhService
    {
        BaseResponse<object> Them(DanhMucThemNhanhRequest r);
    }

    [RegisterClassAsTransient]
    public class DanhMucThemNhanhService : IDanhMucThemNhanhService
    {
        private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config; private readonly IHttpContextAccessor _ctx;
        public DanhMucThemNhanhService(IEncryptDecrypt enc, IConfiguration config, IHttpContextAccessor ctx) { _enc = enc; _config = config; _ctx = ctx; }

        public BaseResponse<object> Them(DanhMucThemNhanhRequest r)
        {
            try
            {
                var nguoi = (_ctx.HttpContext?.User?.Identity?.Name ?? "").Trim();
                if (string.IsNullOrEmpty(nguoi)) throw new Exception("Chưa đăng nhập.");
                if (string.IsNullOrWhiteSpace(r?.Loai) || string.IsNullOrWhiteSpace(r.Ten)) throw new Exception("Chưa nhập tên.");
                if (r.Ten.Length > 250) throw new Exception("Tên quá dài.");
                using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext"))); cn.Open();
                using var cmd = new SqlCommand("dbo.sp_DM_ThemNhanh", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 30 };
                cmd.Parameters.AddWithValue("@Loai", r.Loai.Trim().ToLowerInvariant());
                cmd.Parameters.AddWithValue("@Ten", r.Ten);
                cmd.Parameters.AddWithValue("@Nguoi", nguoi);
                cmd.Parameters.AddWithValue("@ThamSo", string.IsNullOrWhiteSpace(r.ThamSo) || r.ThamSo.Length > 4000 ? DBNull.Value : r.ThamSo);
                cmd.Parameters.AddWithValue("@Nguon", string.IsNullOrWhiteSpace(r.Nguon) ? DBNull.Value : r.Nguon.Length > 300 ? r.Nguon[..300] : r.Nguon);
                using var rd = cmd.ExecuteReader();
                if (!rd.Read()) throw new Exception("Không thêm được.");
                var d = new Dictionary<string, object?>(StringComparer.Ordinal);
                for (int i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i);
                return new() { Data = d };
            }
            catch (Exception ex) { return new() { Error = true, Message = ex is SqlException s ? s.Errors.Cast<SqlError>().FirstOrDefault()?.Message ?? s.Message : ex.Message }; }
        }
    }
}
