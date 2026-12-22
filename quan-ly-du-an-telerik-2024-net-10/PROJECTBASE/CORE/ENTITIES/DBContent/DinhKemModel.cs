using Microsoft.EntityFrameworkCore;

namespace ENTITIES.DBContent;

// Cấu hình EF cho đính kèm dùng chung (polymorphic RefId/RefType).
// Gọi từ OnModelCreatingPartial của cả 2 context.
internal static class DinhKemModel
{
    public static void Configure(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<DUAN_QUANLYDUAN_DINHKEM>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_DINHKEM");
            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.RefType).HasMaxLength(50);
            entity.Property(e => e.TenFile).HasMaxLength(500);
            entity.Property(e => e.TenMoRong).HasMaxLength(50);
            entity.Property(e => e.Url).HasMaxLength(1000);
            entity.Property(e => e.TenTapTinFull).HasMaxLength(1000);
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NguoiTao).HasMaxLength(256).IsUnicode(false);
        });
    }
}
