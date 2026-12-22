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

namespace REPONSITORY.HETHONG.BOCUC
{
    // 07/12/2026 — MẪU BỐ CỤC GIAO DIỆN THEO VỊ TRÍ VIỆC LÀM. SQL: DOCUMENTS/HeThong/mau_bocuc_vitri_07-12.sql (sp_HT_BoCuc).
    // Mẫu chỉ quyết định XẾP RA SAO (màn đầu, thứ tự khối Bàn làm việc, lối tắt ghim, khổ ưu tiên); QUYỀN vẫn quyết định THẤY GÌ.
    // Người đăng nhập luôn lấy từ danh tính (làm thay → người được làm thay), không nhận từ client. SP kiểm thêm quyền «Vị trí việc làm».
    public class BoCucRequest
    {
        public string? ThaoTac { get; set; }
        public string? Json { get; set; }
    }

    public interface IBoCucService
    {
        BaseResponse<object> Goi(BoCucRequest r, HashSet<string> hop);
    }

    [RegisterClassAsTransient]
    public class BoCucService : IBoCucService
    {
        private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config; private readonly IHttpContextAccessor _ctx;
        public BoCucService(IEncryptDecrypt enc, IConfiguration config, IHttpContextAccessor ctx) { _enc = enc; _config = config; _ctx = ctx; }
        private string Nguoi => (_ctx.HttpContext?.User?.Identity?.Name ?? "").Trim();

        public BaseResponse<object> Goi(BoCucRequest r, HashSet<string> hop)
        {
            try
            {
                var tt = (r?.ThaoTac ?? "CUATOI").Trim().ToUpperInvariant();
                if (!hop.Contains(tt)) throw new Exception("Thao tác không hợp lệ.");
                if (string.IsNullOrEmpty(Nguoi)) throw new Exception("Phiên đăng nhập đã hết hạn.");
                using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext"))); cn.Open();
                using var cmd = new SqlCommand("dbo.sp_HT_BoCuc", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 120 };
                cmd.Parameters.AddWithValue("@iUserName", Nguoi);
                cmd.Parameters.AddWithValue("@iThaoTac", tt);
                cmd.Parameters.AddWithValue("@iJson", string.IsNullOrWhiteSpace(r?.Json) ? "{}" : r!.Json);
                using var rd = cmd.ExecuteReader(); var all = new List<List<Dictionary<string, object?>>>();
                do
                {
                    var ds = new List<Dictionary<string, object?>>();
                    while (rd.Read()) { var d = new Dictionary<string, object?>(StringComparer.Ordinal); for (int i = 0; i < rd.FieldCount; i++) d[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i); ds.Add(d); }
                    all.Add(ds);
                } while (rd.NextResult());
                return new BaseResponse<object> { Data = new { B = all } };
            }
            catch (Exception ex)
            {
                return new BaseResponse<object> { Error = true, Message = ex is SqlException s ? s.Errors.Cast<SqlError>().FirstOrDefault()?.Message ?? s.Message : ex.Message };
            }
        }
    }
}
