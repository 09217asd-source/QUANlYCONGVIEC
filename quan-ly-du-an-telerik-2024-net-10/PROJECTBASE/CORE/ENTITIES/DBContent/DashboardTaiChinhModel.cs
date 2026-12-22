using Microsoft.EntityFrameworkCore;

namespace ENTITIES.DBContent;

// Cấu hình EF cho VIEW tổng hợp tài chính dự án (keyless) - gọi từ OnModelCreatingPartial của cả 2 context.
internal static class DashboardTaiChinhModel
{
    public static void Configure(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<VW_DUAN_TAICHINH>(entity =>
        {
            entity.HasNoKey().ToView("vw_DUAN_TAICHINH");
            entity.Property(e => e.MaDuAn).HasMaxLength(500);
            entity.Property(e => e.TenDuAn).HasMaxLength(500);
        });
    }
}
