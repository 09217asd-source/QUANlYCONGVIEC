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
using MODELS.BASE;
using MODELS.QUANLYNHANSU.THONGTINNHANSU.Requests;

namespace REPONSITORY.QUANLYNHANSU.THONGTINNHANSU
{
    // 12/12/2026 — ĐA ĐƠN VỊ CÁCH B, ĐỢT B2: một người làm ở nhiều đơn vị = nhiều quan hệ làm việc (HR_NHANSU_DONVI).
    //  SQL: DOCUMENTS/HeThong/dadonvi_B2_quanhe_lamviec_12-12.sql (sp_HR_NhanSu_DonVi). Thiết kế: DeXuat_DaDonVi_ChoThue_12-12.md mục 12.
    //  - Thủ tục chạy trên kết nối EF (có SESSION_CONTEXT người gọi) → RLS đúng phạm vi người dùng.
    //  - «tim»: tra người theo CCCD trên TOÀN CSDL (kết nối không lọc) — chỉ trả thông tin cơ bản để đối chiếu (họ tên, ngày sinh, đơn vị chính).
    //  - Nhắc (mảng «Nhac» SP trả về): ghi DUAN_THONGBAO_NHACVIEC qua kết nối không lọc (người nhận có thể ở đơn vị khác), chống trùng theo Khoa.
    public partial class ThongTinNhanSuService
    {
        private static readonly Dictionary<string, string> NSDV_HANHDONG = new(StringComparer.OrdinalIgnoreCase)
        {
            ["ds"] = "DS", ["denghi"] = "DENGHI", ["choduyet"] = "CHODUYET", ["duyet"] = "DUYET", ["tuchoi"] = "TUCHOI",
            ["huy"] = "HUY", ["dong"] = "DONG", ["molai"] = "MOLAI", ["ls"] = "LS", ["sua"] = "SUA", ["dvphu"] = "DVPHU"   /* B3c */
        };

        public BaseResponse<object> NsDonVi(string lenh, JsonElement thamSo, string? nguoi)
        {
            try
            {
                if (string.Equals(lenh, "tim", StringComparison.OrdinalIgnoreCase)) return new BaseResponse<object> { Data = TimNguoiTheoCccd(thamSo) };
                if (!NSDV_HANHDONG.TryGetValue(lenh ?? "", out var hd)) throw new Exception("Thao tác không hợp lệ.");
                var ts = new Dictionary<string, object?>();
                if (thamSo.ValueKind == JsonValueKind.Object)
                    foreach (var p in thamSo.EnumerateObject())
                        ts[p.Name] = p.Value.ValueKind switch { JsonValueKind.String => p.Value.GetString(), JsonValueKind.Null => null, _ => p.Value.GetRawText() };
                ts["HanhDong"] = hd;
                var json = GoiSpNsDonVi(JsonSerializer.Serialize(ts), nguoi);
                if (string.IsNullOrWhiteSpace(json)) return new BaseResponse<object> { Data = null };
                using var doc = JsonDocument.Parse(json);
                if (doc.RootElement.ValueKind == JsonValueKind.Object && doc.RootElement.TryGetProperty("Nhac", out var nhac) && nhac.ValueKind == JsonValueKind.Array)
                    GhiNhacKhongLoc(nhac, nguoi);
                if (hd == "DENGHI" && doc.RootElement.ValueKind == JsonValueKind.Object && doc.RootElement.TryGetProperty("Id", out var dnId)
                    && Guid.TryParse(dnId.GetString(), out var dnGuid))
                    ChupTenDeNghi(dnGuid);   // B2c (12/12): người gửi thường không thấy hồ sơ đơn vị khác → chụp tên qua kết nối không lọc
                return new BaseResponse<object> { Data = doc.RootElement.Clone() };
            }
            catch (Exception ex)
            {
                return new BaseResponse<object> { Error = true, Message = ex is SqlException s ? (s.Errors.Count > 0 ? s.Errors[0].Message : s.Message) : ex.Message };
            }
        }

        private string? GoiSpNsDonVi(string thamSo, string? nguoi)
        {
            var ctx = ((IUnitOfWork<QUANLYDUAN_2024Context>)_unitOfWork).Context;
            var cn = ctx.Database.GetDbConnection();
            var tuMo = cn.State != ConnectionState.Open;
            if (tuMo) ctx.Database.OpenConnection();   // bộ chặn DonViSessionInterceptor đặt SESSION_CONTEXT('UserId') khi mở
            try
            {
                using var cmd = cn.CreateCommand();
                cmd.CommandText = "dbo.sp_HR_NhanSu_DonVi";
                cmd.CommandType = CommandType.StoredProcedure;
                cmd.CommandTimeout = 120;
                var tx = ctx.Database.CurrentTransaction;
                if (tx != null) cmd.Transaction = tx.GetDbTransaction();
                var p1 = cmd.CreateParameter(); p1.ParameterName = "@ThamSo"; p1.DbType = DbType.String; p1.Size = -1; p1.Value = thamSo; cmd.Parameters.Add(p1);
                var p2 = cmd.CreateParameter(); p2.ParameterName = "@Nguoi"; p2.DbType = DbType.String; p2.Size = 100; p2.Value = (object?)nguoi ?? DBNull.Value; cmd.Parameters.Add(p2);
                string? kq = null;
                using (var rd = cmd.ExecuteReader())
                {
                    do { while (rd.Read()) if (rd.FieldCount > 0 && rd.GetName(0) == "Json" && !rd.IsDBNull(0)) kq = rd.GetString(0); } while (rd.NextResult());
                }
                return kq;
            }
            finally { if (tuMo) ctx.Database.CloseConnection(); }
        }

        /// <summary>B3b: tính lương tháng cho người có quan hệ làm việc phụ với một đơn vị (sp_HR_LUONG_TinhDonViPhu).
        /// {"DonViId","Nam","Thang","ChiXem"} — chạy trên kết nối EF (SESSION_CONTEXT người gọi); thủ tục tự đặt / gỡ ngữ cảnh DonViTinh.
        /// Thủ tục trả 2 tập kết quả khi tính (tập của bộ tính lương + tập «KetQua»): đọc cột KetQua ở tập cuối.</summary>
        public BaseResponse<object> NsLuongDonViPhu(JsonElement thamSo, string? nguoi)
        {
            try
            {
                var ctx = ((IUnitOfWork<QUANLYDUAN_2024Context>)_unitOfWork).Context;
                var cn = ctx.Database.GetDbConnection();
                var tuMo = cn.State != ConnectionState.Open;
                if (tuMo) ctx.Database.OpenConnection();
                try
                {
                    using var cmd = cn.CreateCommand();
                    cmd.CommandText = "dbo.sp_HR_LUONG_TinhDonViPhu";
                    cmd.CommandType = CommandType.StoredProcedure;
                    cmd.CommandTimeout = 600;
                    var tx = ctx.Database.CurrentTransaction;
                    if (tx != null) cmd.Transaction = tx.GetDbTransaction();
                    var p1 = cmd.CreateParameter(); p1.ParameterName = "@ThamSo"; p1.DbType = DbType.String; p1.Size = -1; p1.Value = thamSo.ValueKind == JsonValueKind.Object ? thamSo.GetRawText() : "{}"; cmd.Parameters.Add(p1);
                    var p2 = cmd.CreateParameter(); p2.ParameterName = "@Nguoi"; p2.DbType = DbType.String; p2.Size = 256; p2.Value = (object?)nguoi ?? DBNull.Value; cmd.Parameters.Add(p2);
                    string? kq = null;
                    using (var rd = cmd.ExecuteReader())
                    {
                        do { while (rd.Read()) if (rd.FieldCount > 0 && rd.GetName(0) == "KetQua" && !rd.IsDBNull(0)) kq = rd.GetString(0); } while (rd.NextResult());
                    }
                    if (string.IsNullOrWhiteSpace(kq)) return new BaseResponse<object> { Data = null };
                    using var doc = JsonDocument.Parse(kq);
                    return new BaseResponse<object> { Data = doc.RootElement.Clone() };
                }
                finally { if (tuMo) ctx.Database.CloseConnection(); }
            }
            catch (Exception ex)
            {
                return new BaseResponse<object> { Error = true, Message = ex is SqlException s ? (s.Errors.Count > 0 ? s.Errors[0].Message : s.Message) : ex.Message };
            }
        }

        /// <summary>Tra người theo CCCD trên toàn CSDL — chỉ trả thông tin cơ bản để đối chiếu trước khi đề nghị gắn vào đơn vị.</summary>
        private object TimNguoiTheoCccd(JsonElement thamSo)
        {
            var cccd = thamSo.ValueKind == JsonValueKind.Object && thamSo.TryGetProperty("CCCD", out var c) ? NhanSuChuanHoa.CCCD(c.GetString()) : "";
            if (!NhanSuChuanHoa.CCCDHopLe(cccd) || LaCccdGia(cccd)) throw new Exception("Nhập đúng số CCCD 12 chữ số (hoặc CMND 9 chữ số) của người cần gắn.");
            using var cn = KetNoiKhongLoc() ?? throw new Exception("Không mở được kết nối CSDL.");
            using var cmd = cn.CreateCommand();
            cmd.CommandText = $@"SELECT TOP (1) n.Id, n.HoTen, CONVERT(char(10), n.NgaySinh, 23), LTRIM(d.TenGoi)
                FROM dbo.THONGTINNHANSU n LEFT JOIN dbo.DM_DONVI d ON d.Id = n.DonViId
                WHERE n.IsDeleted = 0 AND {SQL_CCCD_CHUAN} = @k AND SESSION_CONTEXT(N'UserId') IS NULL";
            cmd.Parameters.AddWithValue("@k", cccd);
            using var r = cmd.ExecuteReader();
            if (!r.Read()) return new { TimThay = false, CCCD = cccd };
            var id = r.GetGuid(0);
            var thay = _unitOfWork.GetRepository<ENTITIES.DBContent.THONGTINNHANSU>().GetAll(x => x.Id == id).Any();
            return new
            {
                TimThay = true, CCCD = cccd, NhanSuId = id,
                HoTen = r.IsDBNull(1) ? "" : r.GetString(1),
                NgaySinh = r.IsDBNull(2) ? null : r.GetString(2),
                DonViChinh = r.IsDBNull(3) ? "" : r.GetString(3),
                DaThay = thay
            };
        }

        /// <summary>B2c: điền tên / mã / ngày sinh / đơn vị chính chụp lúc gửi cho đề nghị (dòng thiếu). Lấy từ hồ sơ trong CSDL, không nhận từ trình duyệt. Lỗi → bỏ qua.</summary>
        private void ChupTenDeNghi(Guid deNghiId)
        {
            try
            {
                using var cn = KetNoiKhongLoc();
                if (cn == null) return;
                using var cmd = cn.CreateCommand();
                cmd.CommandText = @"
                    IF COL_LENGTH('dbo.HR_NHANSU_DONVI_DENGHI', 'HoTenChup') IS NOT NULL
                        EXEC sys.sp_executesql N'UPDATE g SET HoTenChup = n.HoTen, MaNhanSuChup = n.MaNhanSu, NgaySinhChup = CAST(n.NgaySinh AS date), DonViChinhChup = LTRIM(dc.TenGoi)
                            FROM dbo.HR_NHANSU_DONVI_DENGHI g JOIN dbo.THONGTINNHANSU n ON n.Id = g.NhanSuId LEFT JOIN dbo.DM_DONVI dc ON dc.Id = n.DonViId
                            WHERE g.Id = @id AND g.HoTenChup IS NULL AND SESSION_CONTEXT(N''UserId'') IS NULL', N'@id uniqueidentifier', @id = @id;";
                cmd.Parameters.AddWithValue("@id", deNghiId);
                cmd.ExecuteNonQuery();
            }
            catch { /* thiếu tên chụp chỉ làm danh sách kém rõ, không hỏng thao tác */ }
        }

        /// <summary>Ghi nhắc vào kênh chung qua kết nối không lọc. Den = tên đăng nhập, hoặc «@CEO» = mọi tài khoản dbo.fn_HT_LaCeo = 1. Lỗi → bỏ qua.</summary>
        private void GhiNhacKhongLoc(JsonElement nhac, string? nguoi)
        {
            try
            {
                using var cn = KetNoiKhongLoc();
                if (cn == null) return;
                foreach (var n in nhac.EnumerateArray())
                {
                    string S(string k) => n.TryGetProperty(k, out var v) && v.ValueKind == JsonValueKind.String ? v.GetString() ?? "" : "";
                    var den = S("Den"); if (string.IsNullOrWhiteSpace(den)) continue;
                    using var cmd = cn.CreateCommand();
                    cmd.CommandText = @"
                        INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
                        SELECT NEWID(), '00000000-0000-0000-0000-000000000000', t.Id, N'NHAC', @td,
                               (SELECT @nd AS Nd, @khoa AS Khoa FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @url, @md, 0, 0, GETDATE(), @nguoi, GETDATE()
                        FROM dbo.TAIKHOAN t
                        WHERE t.IsDeleted = 0 AND t.IsActived = 1
                          AND ((@den = N'@CEO' AND dbo.fn_HT_LaCeo(t.UserName) = 1) OR (@den <> N'@CEO' AND LOWER(t.UserName) = LOWER(@den)))
                          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC x
                                          WHERE x.UserId = t.Id AND x.LoaiNhac = N'NHAC' AND ISJSON(x.NoiDung) = 1 AND JSON_VALUE(x.NoiDung, '$.Khoa') = @khoa)
                          AND SESSION_CONTEXT(N'UserId') IS NULL";
                    cmd.Parameters.AddWithValue("@den", den);
                    cmd.Parameters.AddWithValue("@td", S("TieuDe"));
                    cmd.Parameters.AddWithValue("@nd", S("NoiDung"));
                    cmd.Parameters.AddWithValue("@khoa", S("Khoa"));
                    cmd.Parameters.AddWithValue("@url", S("Url"));
                    cmd.Parameters.AddWithValue("@md", string.Equals(S("MucDo"), "CAO", StringComparison.OrdinalIgnoreCase) ? "warn" : "info");
                    cmd.Parameters.AddWithValue("@nguoi", (object?)nguoi ?? DBNull.Value);
                    cmd.ExecuteNonQuery();
                }
            }
            catch { /* nhắc lỗi không làm hỏng thao tác chính */ }
        }
    }
}
