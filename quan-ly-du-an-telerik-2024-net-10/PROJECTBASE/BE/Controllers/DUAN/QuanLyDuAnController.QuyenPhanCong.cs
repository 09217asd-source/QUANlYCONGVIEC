using ENCRYPT;
using Microsoft.Data.SqlClient;
using MODELS.DUAN.QUANLYDUAN.Requests;
using System.Data;

namespace BE.Controllers.DUAN;

// 06/12/2026 — Popup Quản lý dự án cũng ghi danh sách phân công nhân sự (GhiNhanSu) → áp cùng kiểm soát quyền phân công
// như màn Phân công dự án (sp_DUAN_PHANCONG 'kiemtra', DOCUMENTS/DuAn/phancong_quyen_lichsu_06-12.sql).
// Chỉ xét khi danh sách người THỰC SỰ đổi; kiểm soát TẮT / SP chưa có → như cũ. Không tạo quyền mới.
public partial class QuanLyDuAnController
{
    /// <summary>null = được lưu; chuỗi = lý do chặn.</summary>
    private string? KiemTraQuyenPhanCongDuAn(PostQuanLyDuAnRequest request)
    {
        if (request?.PhanCongNhanSu == null || request.Id == Guid.Empty) return null;
        try
        {
            var enc = HttpContext.RequestServices.GetRequiredService<IEncryptDecrypt>();
            var cfg = HttpContext.RequestServices.GetRequiredService<IConfiguration>();
            using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
            cn.Open();
            var cu = new HashSet<Guid>();
            using (var q = new SqlCommand("SELECT NhanSuId FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU WHERE DuAnId = @d AND ISNULL(IsDeleted, 0) = 0", cn))
            {
                q.Parameters.Add("@d", SqlDbType.UniqueIdentifier).Value = request.Id;
                using var rd = q.ExecuteReader(); while (rd.Read()) cu.Add(rd.GetGuid(0));
            }
            var moi = request.PhanCongNhanSu.Where(x => x != Guid.Empty).ToHashSet();
            if (moi.SetEquals(cu)) return null;   // không đổi người → không cần quyền phân công
            using var cmd = new SqlCommand("dbo.sp_DUAN_PHANCONG", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 30 };
            cmd.Parameters.AddWithValue("@iLenh", "kiemtra");
            cmd.Parameters.Add("@iJson", SqlDbType.NVarChar, -1).Value = System.Text.Json.JsonSerializer.Serialize(new { DuAnId = request.Id });
            cmd.Parameters.Add("@iNguoi", SqlDbType.NVarChar, 100).Value = (User?.Identity?.Name ?? "").Trim();
            cmd.Parameters.Add("@iIP", SqlDbType.VarChar, 64).Value = DBNull.Value;
            var kq = Convert.ToString(cmd.ExecuteScalar()) ?? "";
            if (kq.Length == 0) return null;
            using var d = System.Text.Json.JsonDocument.Parse(kq);
            if (d.RootElement.ValueKind == System.Text.Json.JsonValueKind.Object && d.RootElement.TryGetProperty("Duoc", out var v) && v.ValueKind == System.Text.Json.JsonValueKind.False)
                return "Bạn chưa được phân quyền phân công dự án này — thông tin khác của dự án vẫn sửa được nếu giữ nguyên danh sách nhân sự; liên hệ CEO hoặc người được giao quyền phân công.";
            return null;
        }
        catch (SqlException ex) when (ex.Number == 2812) { return null; }
        catch (Exception ex) { LogError($"{HttpContext.User.Identity?.Name} / Lỗi kiểm quyền phân công (Quản lý dự án)", ex); return null; }
    }
}
