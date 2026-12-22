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

namespace REPONSITORY.DANHMUC.DANHMUCCHUNG
{
    // ===== BỘ MÁY DANH MỤC CHUNG (12/12/2026) =====
    // Một khuôn màn cho mọi danh mục đơn giản, chạy theo cấu hình DM_CHUNG_CAUHINH (danh sách trắng bảng/cột)
    // qua dbo.sp_DM_Chung (dm | ds | chon | luu | xoa | phuchoi | ngung | ls) + nhật ký DM_CHUNG_LS.
    // SQL: DOCUMENTS/HeThong/danhmuc_chung_bomay_dot1_12-12.sql. Quyền kiểm ở BE DanhMucChungController theo controller của từng danh mục.
    public interface IDanhMucChungService
    {
        BaseResponse<object> Chay(string lenh, string? json);
    }

    [RegisterClassAsTransient]
    public class DanhMucChungService : IDanhMucChungService
    {
        private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config; private readonly IHttpContextAccessor _ctx;
        public DanhMucChungService(IEncryptDecrypt enc, IConfiguration config, IHttpContextAccessor ctx) { _enc = enc; _config = config; _ctx = ctx; }

        public BaseResponse<object> Chay(string lenh, string? json)
        {
            try
            {
                var nguoi = (_ctx.HttpContext?.User?.Identity?.Name ?? "").Trim();
                if (string.IsNullOrEmpty(nguoi)) throw new Exception("Chưa đăng nhập.");
                using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext"))); cn.Open();
                using var cmd = new SqlCommand("dbo.sp_DM_Chung", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = lenh == "nhap" ? 300 : 60 };   // đợt 10: nhập tối đa 500 dòng
                cmd.Parameters.AddWithValue("@Lenh", lenh);
                cmd.Parameters.Add("@Json", SqlDbType.NVarChar, -1).Value = string.IsNullOrWhiteSpace(json) ? "{}" : json;
                cmd.Parameters.AddWithValue("@Nguoi", nguoi.Length > 100 ? nguoi[..100] : nguoi);
                var sb = new StringBuilder();
                using (var rd = cmd.ExecuteReader()) while (rd.Read()) if (!rd.IsDBNull(0)) sb.Append(rd.GetString(0));
                var s = sb.ToString();
                if (string.IsNullOrWhiteSpace(s)) return new() { Data = lenh is "dm" or "ds" or "ls" or "chon" ? Array.Empty<object>() : null };
                using var doc = System.Text.Json.JsonDocument.Parse(s);
                return new() { Data = doc.RootElement.Clone() };
            }
            catch (Exception ex) { return new() { Error = true, Message = ex is SqlException q ? q.Errors.Cast<SqlError>().FirstOrDefault()?.Message ?? q.Message : ex.Message }; }
        }
    }
}
