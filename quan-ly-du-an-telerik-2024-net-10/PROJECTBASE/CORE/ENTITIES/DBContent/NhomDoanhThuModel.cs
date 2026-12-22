using Microsoft.EntityFrameworkCore;

namespace ENTITIES.DBContent;

// Cấu hình EF cho danh mục nhóm doanh thu (phase 15) — gọi từ OnModelCreatingPartial.
internal static class NhomDoanhThuModel
{
    public static void Configure(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<KT_NHOMDOANHTHU>(entity =>
        {
            entity.ToTable("KT_NHOMDOANHTHU");
            entity.HasKey(e => e.Id);
            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.Ma).HasMaxLength(20).IsUnicode(false);
            entity.Property(e => e.Ten).HasMaxLength(200);
            entity.Property(e => e.TaiKhoanTT200).HasMaxLength(20).IsUnicode(false);
            entity.Property(e => e.TaiKhoanTT133).HasMaxLength(20).IsUnicode(false);
            entity.Property(e => e.ThueSuatMacDinh).HasColumnType("decimal(5, 2)");
            entity.Property(e => e.MoTa).HasMaxLength(500);
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NguoiTao).HasMaxLength(256).IsUnicode(false);
            entity.Property(e => e.NguoiSua).HasMaxLength(256).IsUnicode(false);
        });
    }
}
