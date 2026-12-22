using ENCRYPT;
using Microsoft.Data.SqlClient;
using System.Data;

namespace BE.Controllers.DUAN;

// 04/12/2026 — THÊM MỚI DỰ ÁN XONG THÌ TỰ TẠO MÃ CHẤM CÔNG CHUNG (QR điểm danh) cho dự án: dbo.sp_CL_CHAMNHANH_TaoMaThieu
// (chỉ tạo cho dự án chưa có mã, chạy lại an toàn). Lỗi ở đây KHÔNG làm hỏng việc thêm dự án — mã vẫn tự phát sinh khi mở Chấm công nhanh.
// Xem / gửi / đổi mã: tab «Chấm công» trong chi tiết dự án. SQL: DOCUMENTS/ChamCong/ChamNhanh/chamnhanh_thoivu_04-12.sql
public partial class QuanLyDuAnController
{
    private void TaoMaChamCong(Guid? duAnId)
    {
        try
        {
            var enc = HttpContext.RequestServices.GetRequiredService<IEncryptDecrypt>();
            var cfg = HttpContext.RequestServices.GetRequiredService<IConfiguration>();
            using var cn = DATABASECONNECT.Infrastructure.KetNoiSql.Tao(enc.DecryptText(cfg.GetConnectionString("DatabaseContext")));
            cn.Open();
            using var cmd = new SqlCommand("dbo.sp_CL_CHAMNHANH_TaoMaThieu", cn) { CommandType = CommandType.StoredProcedure, CommandTimeout = 60 };
            cmd.Parameters.Add("@iDuAnId", SqlDbType.UniqueIdentifier).Value = (object?)duAnId ?? DBNull.Value;
            cmd.Parameters.Add("@iNguoi", SqlDbType.NVarChar, 100).Value = (object?)HttpContext.User.Identity?.Name ?? DBNull.Value;
            cmd.ExecuteNonQuery();
        }
        catch (Exception ex) { LogError($"{HttpContext.User.Identity?.Name} / Tạo mã chấm công dự án", ex); }
    }
}
