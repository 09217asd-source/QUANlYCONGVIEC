using AutoDependencyRegistration.Attributes;
using ENCRYPT;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using MODELS;
using System;
using System.Data;
using System.Linq;
using System.Text;

namespace REPONSITORY.DANHMUC.TINHTHANH
{
    // ===== ĐỊA GIỚI HÀNH CHÍNH + TRẠNG THÁI TÀI SẢN (11/12/2026) =====
    // Màn «03. Danh mục dùng chung»: Tỉnh/Thành · Quận/Huyện · Phường/Xã (SYS_*) và Trạng thái tài sản (SYS_TRANGTHAITAISAN)
    // qua dbo.sp_DM_DiaGioi (ds | luu | xoa | phuchoi | ls) + nhật ký DM_DIAGIOI_LS. SQL: DOCUMENTS/HeThong/danhmuc_diagioi_trangthaits_11-12.sql.
    // Quyền kiểm ở BE controller (TinhThanhController.DiaGioi.cs) theo controller của từng cấp.
    public interface IDiaGioiService
    {
        BaseResponse<object> Chay(string lenh, string? json);
    }

    [RegisterClassAsTransient]
    public class DiaGioiService : IDiaGioiService
    {
        private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config; private readonly IHttpContextAccessor _ctx;
        public DiaGioiService(IEncryptDecrypt enc, IConfiguration config, IHttpContextAccessor ctx) { _enc = enc; _config = config; _ctx = ctx; }

        public BaseResponse<object> Chay(string lenh, string? json)
        {
            try
            {
                var nguoi = (_ctx.HttpContext?.User?.Identity?.Name ?? "").Trim();
                if (string.IsNullOrEmpty(nguoi)) throw new Exception("Chưa đăng nhập.");
                using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext"))); cn.Open();
                using var cmd = new SqlCommand("dbo.sp_DM_DiaGioi", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 60 };
                cmd.Parameters.AddWithValue("@Lenh", lenh);
                cmd.Parameters.Add("@Json", SqlDbType.NVarChar, -1).Value = string.IsNullOrWhiteSpace(json) ? "{}" : json;
                cmd.Parameters.AddWithValue("@Nguoi", nguoi.Length > 100 ? nguoi[..100] : nguoi);
                var sb = new StringBuilder();
                using (var rd = cmd.ExecuteReader()) while (rd.Read()) if (!rd.IsDBNull(0)) sb.Append(rd.GetString(0));
                var s = sb.ToString();
                if (string.IsNullOrWhiteSpace(s)) return new() { Data = lenh == "ds" || lenh == "ls" ? Array.Empty<object>() : null };
                using var doc = System.Text.Json.JsonDocument.Parse(s);
                return new() { Data = doc.RootElement.Clone() };
            }
            catch (Exception ex) { return new() { Error = true, Message = ex is SqlException q ? q.Errors.Cast<SqlError>().FirstOrDefault()?.Message ?? q.Message : ex.Message }; }
        }
    }
}
