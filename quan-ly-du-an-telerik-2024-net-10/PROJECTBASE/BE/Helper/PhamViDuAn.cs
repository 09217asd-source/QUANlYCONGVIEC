using Microsoft.AspNetCore.Http;
using Microsoft.Data.SqlClient;

namespace BE.Helper
{
    // 10/12/2026 — PHẠM VI DỰ ÁN dùng chung (lưới chấm công sản lượng api/ChamCongNhanSuDuAn + Nhân lực dự án api/NhanSuDuAn): chủ dự án «Chỉ dự án được giao».
    // Người chỉ có màn nhờ «Nhóm · Quản lý chấm công dự án» (dbo.fn_CL_PhamViChiPhanCong = 1) chỉ đọc / ghi chấm công của dự án
    // được phân công (dbo.fn_CL_SL_Quyen: bit 1 xem, bit 2 sửa). Mọi người khác: KHÔNG đổi. DB chưa có hàm → bỏ qua (như cũ).
    // SQL: DOCUMENTS/ChamCong/BM12/phamvi_chiphancong_bm12_10-12.sql.
    public static class PhamViDuAn
    {
        public const int XEM = 1, SUA = 2;

        /// <summary>Trả lời lỗi nếu người hiện tại không được thao tác các dự án liên quan; null = được phép.</summary>
        public static string? Loi(HttpContext http, int bit, Guid? duAnId, Guid? chamCongId = null, IEnumerable<Guid>? congViecIds = null)
        {
            var enc = http.RequestServices.GetRequiredService<ENCRYPT.IEncryptDecrypt>();
            var cfg = http.RequestServices.GetRequiredService<IConfiguration>();
            using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
            cn.Open();
            using var cmd = new SqlCommand(@"
IF OBJECT_ID('dbo.fn_CL_PhamViChiPhanCong') IS NULL OR dbo.fn_CL_PhamViChiPhanCong(@u) = 0
    SELECT 1
ELSE
BEGIN
    DECLARE @ds TABLE (d UNIQUEIDENTIFIER);
    INSERT @ds SELECT @d WHERE @d IS NOT NULL AND @d <> '00000000-0000-0000-0000-000000000000';
    INSERT @ds SELECT c.DuAnId FROM dbo.CHAMCONGNHANSUCHINHLY c WHERE c.Id = @cc;
    INSERT @ds SELECT c.DuAnId FROM dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v JOIN dbo.CHAMCONGNHANSUCHINHLY c ON c.Id = v.ChamCongId
               WHERE v.Id IN (SELECT TRY_CONVERT(UNIQUEIDENTIFIER, value) FROM OPENJSON(@ids));
    IF NOT EXISTS (SELECT 1 FROM @ds WHERE d IS NOT NULL) SELECT 0
    ELSE SELECT CASE WHEN EXISTS (SELECT 1 FROM @ds x WHERE x.d IS NOT NULL
                                    AND ISNULL((SELECT q.Quyen FROM dbo.fn_CL_SL_Quyen(@u, x.d) q), 0) & @b = 0) THEN 0 ELSE 1 END
END", cn) { CommandTimeout = 30 };
            cmd.Parameters.AddWithValue("@u", (http.User?.Identity?.Name ?? "").Trim());
            cmd.Parameters.AddWithValue("@b", bit);
            cmd.Parameters.AddWithValue("@d", (object?)duAnId ?? DBNull.Value);
            cmd.Parameters.AddWithValue("@cc", (object?)chamCongId ?? DBNull.Value);
            cmd.Parameters.AddWithValue("@ids", System.Text.Json.JsonSerializer.Serialize(congViecIds ?? Array.Empty<Guid>()));
            var ok = Convert.ToInt32(cmd.ExecuteScalar() ?? 0) == 1;
            if (ok) return null;
            return bit == SUA
                ? "Bạn chỉ sửa được chấm công của dự án được phân công quản lý chấm công."
                : "Chọn dự án được phân công quản lý chấm công để xem chấm công.";
        }
        /// <summary>Dự án người hiện tại được xem khi bị giới hạn theo phân công; null = không giới hạn (như cũ).</summary>
        public static HashSet<string>? DuAnDuocXem(HttpContext http)
        {
            var enc = http.RequestServices.GetRequiredService<ENCRYPT.IEncryptDecrypt>();
            var cfg = http.RequestServices.GetRequiredService<IConfiguration>();
            using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
            cn.Open();
            using var cmd = new SqlCommand(@"
IF OBJECT_ID('dbo.fn_CL_PhamViChiPhanCong') IS NULL OR dbo.fn_CL_PhamViChiPhanCong(@u) = 0
    SELECT CAST(NULL AS VARCHAR(36)) AS Id, CAST(0 AS BIT) AS GioiHan
ELSE
    SELECT CAST(d.Id AS VARCHAR(36)) AS Id, CAST(1 AS BIT) AS GioiHan FROM dbo.DUAN_QUANLYDUAN d
    WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL((SELECT q.Quyen FROM dbo.fn_CL_SL_Quyen(@u, d.Id) q), 0) & 1 = 1
    UNION ALL SELECT NULL, CAST(1 AS BIT)", cn) { CommandTimeout = 30 };
            cmd.Parameters.AddWithValue("@u", (http.User?.Identity?.Name ?? "").Trim());
            HashSet<string>? kq = null;
            using var rd = cmd.ExecuteReader();
            while (rd.Read())
            {
                if (!rd.GetBoolean(1)) return null;
                kq ??= new HashSet<string>(StringComparer.OrdinalIgnoreCase);
                if (!rd.IsDBNull(0)) kq.Add(rd.GetString(0));
            }
            return kq;
        }
        /// <summary>Hồ sơ nhân sự (THONGTINNHANSU.Id) người hiện tại được thao tác ở «Dữ liệu chấm công lao động» khi bị giới hạn theo phân công:
        /// người lao động thuộc dự án được giao (NHANSUCHINHLY) với quyền bit; null = không giới hạn (như cũ).</summary>
        public static HashSet<Guid>? NhanSuDuocThaoTac(HttpContext http, int bit)
        {
            var enc = http.RequestServices.GetRequiredService<ENCRYPT.IEncryptDecrypt>();
            var cfg = http.RequestServices.GetRequiredService<IConfiguration>();
            using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
            cn.Open();
            using var cmd = new SqlCommand(@"
IF OBJECT_ID('dbo.fn_CL_PhamViChiPhanCong') IS NULL OR dbo.fn_CL_PhamViChiPhanCong(@u) = 0
    SELECT CAST(NULL AS UNIQUEIDENTIFIER) AS Id, CAST(0 AS BIT) AS GioiHan
ELSE
BEGIN
    DECLARE @da TABLE (d UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT @da SELECT DISTINCT n.DuAnId FROM dbo.NHANSUCHINHLY n WHERE ISNULL(n.IsDeleted, 0) = 0 AND n.DuAnId IS NOT NULL;
    DELETE x FROM @da x WHERE ISNULL((SELECT q.Quyen FROM dbo.fn_CL_SL_Quyen(@u, x.d) q), 0) & @b = 0;
    SELECT DISTINCT n.NhanSuId AS Id, CAST(1 AS BIT) AS GioiHan FROM dbo.NHANSUCHINHLY n JOIN @da x ON x.d = n.DuAnId
    WHERE ISNULL(n.IsDeleted, 0) = 0 AND n.NhanSuId IS NOT NULL
    UNION ALL SELECT NULL, CAST(1 AS BIT);
END", cn) { CommandTimeout = 60 };
            cmd.Parameters.AddWithValue("@u", (http.User?.Identity?.Name ?? "").Trim());
            cmd.Parameters.AddWithValue("@b", bit);
            HashSet<Guid>? kq = null;
            using var rd = cmd.ExecuteReader();
            while (rd.Read())
            {
                if (!rd.GetBoolean(1)) return null;
                kq ??= new HashSet<Guid>();
                if (!rd.IsDBNull(0)) kq.Add(rd.GetGuid(0));
            }
            return kq;
        }
    }
}
