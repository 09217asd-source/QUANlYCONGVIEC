using Microsoft.EntityFrameworkCore;

namespace ENTITIES.DBContent;

// Cấu hình EF cho dự toán + hạng mục/BOQ (gọi từ OnModelCreatingPartial của cả 2 context).
internal static class DuToanBoqModel
{
    public static void Configure(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<DUAN_QUANLYDUAN_DUTOAN>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_DUTOAN");
            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NgayLap).HasColumnType("datetime");
            entity.Property(e => e.SoHieu).HasMaxLength(100);
            entity.Property(e => e.NguoiTao).HasMaxLength(256).IsUnicode(false);
            entity.Property(e => e.NguoiSua).HasMaxLength(256).IsUnicode(false);
            entity.Property(e => e.NguoiXoa).HasMaxLength(256).IsUnicode(false);
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_DUTOAN_HANGMUC>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_DUTOAN_HANGMUC");
            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.IsNhom).HasDefaultValue(false);
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.STT).HasMaxLength(50);
            entity.Property(e => e.MaHieu).HasMaxLength(100);
            entity.Property(e => e.DVT).HasMaxLength(50);
            entity.Property(e => e.NguoiTao).HasMaxLength(256).IsUnicode(false);
            entity.Property(e => e.NguoiSua).HasMaxLength(256).IsUnicode(false);
            entity.Property(e => e.NguoiXoa).HasMaxLength(256).IsUnicode(false);
        });
    }
}
