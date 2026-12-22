using System;
using System.Collections.Generic;
using System.Data;
using System.Text.Json;
using DATABASECONNECT.Infrastructure;
using ENTITIES.DBContent;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Storage;
using MODELS;

namespace REPONSITORY.HETHONG.TAIKHOAN
{
    // 12/12/2026 — ĐA ĐƠN VỊ ĐỢT 4d: CEO / Ban giám đốc của đơn vị.
    //  SQL: DOCUMENTS/HeThong/dadonvi_dot4d_ceo_donvi_12-12.sql (HT_DONVI_LANHDAO + sp_HT_DonVi_LanhDao; dbo.fn_HT_LaCeoDonVi).
    //  - Chạy trên kết nối EF (bộ chặn đặt SESSION_CONTEXT người gọi) → thủ tục tự kiểm «ceo tập đoàn ở chế độ xem tất cả» khi gán / bỏ.
    //  - «chon»: đơn vị + tài khoản đang thuộc đơn vị (để chọn người) — đọc qua RLS nên ceo xem tất cả thấy đủ.
    public partial class TAIKHOANService
    {
        private static readonly Dictionary<string, string> LDDV_HANHDONG = new(StringComparer.OrdinalIgnoreCase)
        { ["ds"] = "DS", ["gan"] = "GAN", ["bo"] = "BO", ["ls"] = "LS" };

        public BaseResponse<object> LanhDaoDonVi(string lenh, JsonElement thamSo, string? nguoi)
        {
            try
            {
                if (string.Equals(lenh, "chon", StringComparison.OrdinalIgnoreCase))
                    return new BaseResponse<object> { Data = ChayJson(@"
                        SELECT (SELECT d.Id, LTRIM(d.TenGoi) AS TenGoi,
                                       (SELECT t.Id, t.UserName, LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))) AS HoTen
                                        FROM dbo.TAIKHOAN_DONVI m JOIN dbo.TAIKHOAN t ON t.Id = m.TaiKhoanId
                                        WHERE m.DonViId = d.Id AND m.IsActived = 1 AND t.IsDeleted = 0 AND t.IsActived = 1
                                        ORDER BY t.Ten, t.HoLot FOR JSON PATH) AS TaiKhoan
                                FROM dbo.DM_DONVI d WHERE ISNULL(d.IsDeleted, 0) = 0 ORDER BY d.TenGoi FOR JSON PATH) AS Json", null, null) };
                if (!LDDV_HANHDONG.TryGetValue(lenh ?? "", out var hd)) throw new Exception("Thao tác không hợp lệ.");
                var ts = new Dictionary<string, object?>();
                if (thamSo.ValueKind == JsonValueKind.Object)
                    foreach (var p in thamSo.EnumerateObject())
                        ts[p.Name] = p.Value.ValueKind switch { JsonValueKind.String => p.Value.GetString(), JsonValueKind.Null => null, _ => p.Value.GetRawText() };
                ts["HanhDong"] = hd;
                return new BaseResponse<object> { Data = ChayJson("dbo.sp_HT_DonVi_LanhDao", JsonSerializer.Serialize(ts), nguoi) };
            }
            catch (Exception ex)
            {
                return new BaseResponse<object> { Error = true, Message = ex is SqlException s ? (s.Errors.Count > 0 ? s.Errors[0].Message : s.Message) : ex.Message };
            }
        }

        /// <summary>Chạy thủ tục (khi có @ThamSo) hoặc câu lệnh, đọc cột «Json» cuối → JsonElement (null khi rỗng).</summary>
        private object? ChayJson(string lenh, string? thamSo, string? nguoi)
        {
            var ctx = ((IUnitOfWork<QUANLYDUAN_2024Context>)_unitOfWork).Context;
            var cn = ctx.Database.GetDbConnection();
            var tuMo = cn.State != ConnectionState.Open;
            if (tuMo) ctx.Database.OpenConnection();
            try
            {
                using var cmd = cn.CreateCommand();
                cmd.CommandText = lenh;
                cmd.CommandTimeout = 120;
                var tx = ctx.Database.CurrentTransaction;
                if (tx != null) cmd.Transaction = tx.GetDbTransaction();
                if (thamSo != null)
                {
                    cmd.CommandType = CommandType.StoredProcedure;
                    var p1 = cmd.CreateParameter(); p1.ParameterName = "@ThamSo"; p1.DbType = DbType.String; p1.Size = -1; p1.Value = thamSo; cmd.Parameters.Add(p1);
                    var p2 = cmd.CreateParameter(); p2.ParameterName = "@Nguoi"; p2.DbType = DbType.String; p2.Size = 256; p2.Value = (object?)nguoi ?? DBNull.Value; cmd.Parameters.Add(p2);
                }
                string? kq = null;   // SELECT (… FOR JSON) AS Json → một dòng nvarchar(max)
                using (var rd = cmd.ExecuteReader())
                {
                    do { while (rd.Read()) if (rd.FieldCount > 0 && rd.GetName(0) == "Json" && !rd.IsDBNull(0)) kq = rd.GetString(0); } while (rd.NextResult());
                }
                if (string.IsNullOrWhiteSpace(kq)) return null;
                using var doc = JsonDocument.Parse(kq);
                return doc.RootElement.Clone();
            }
            finally { if (tuMo) ctx.Database.CloseConnection(); }
        }
    }
}
