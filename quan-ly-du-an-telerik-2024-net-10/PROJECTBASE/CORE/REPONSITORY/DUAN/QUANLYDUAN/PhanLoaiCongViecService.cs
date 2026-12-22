using AutoDependencyRegistration.Attributes;
using ENCRYPT;
using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using MODELS;
using System;
using System.Data;
using System.Linq;

namespace REPONSITORY.DUAN.QUANLYDUAN
{
    // 03/12/2026 — Phân loại DMCN (đơn giản / trung bình / phức tạp) cho đầu việc của quy trình dự án → mức phức tạp Tài chính dự án.
    // SQL: DOCUMENTS/DuAn/dmcn_phanloai_mucphuctap_03-12.sql (DEV + PROD). Quyền: BE QuanLyDuAnController CAPNHAT (như Lưu quy trình).
    public class PhanLoaiCongViecRequest
    {
        public Guid? DuAnId { get; set; }
        public string? Json { get; set; }
    }
    public interface IPhanLoaiCongViecService { BaseResponse<object> Luu(PhanLoaiCongViecRequest r); }

    [RegisterClassAsTransient]
    public class PhanLoaiCongViecService : IPhanLoaiCongViecService
    {
        private readonly IEncryptDecrypt _enc; private readonly IConfiguration _config; private readonly IHttpContextAccessor _ctx;
        public PhanLoaiCongViecService(IEncryptDecrypt enc, IConfiguration config, IHttpContextAccessor ctx) { _enc = enc; _config = config; _ctx = ctx; }
        public BaseResponse<object> Luu(PhanLoaiCongViecRequest r)
        {
            try
            {
                if (r.DuAnId == null) throw new Exception("Thiếu dự án.");
                using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(_enc.DecryptText(_config.GetConnectionString("DatabaseContext"))); cn.Open();
                using var cmd = new SqlCommand("dbo.sp_DUAN_CongViec_PhanLoai_Luu", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 120 };
                cmd.Parameters.AddWithValue("@iUserName", (_ctx.HttpContext?.User?.Identity?.Name ?? "").Trim());
                cmd.Parameters.AddWithValue("@iDuAnId", r.DuAnId);
                cmd.Parameters.AddWithValue("@iJson", string.IsNullOrWhiteSpace(r.Json) ? "[]" : r.Json);
                using var rd = cmd.ExecuteReader();
                object? kq = null;
                if (rd.Read()) kq = new { SoGui = rd.GetInt32(0), SoKhop = rd.GetInt32(1) };
                return new BaseResponse<object> { Data = kq };
            }
            catch (Exception ex) { return new BaseResponse<object> { Error = true, Message = ex is SqlException s ? s.Errors.Cast<SqlError>().FirstOrDefault()?.Message ?? s.Message : ex.Message }; }
        }
    }
}
