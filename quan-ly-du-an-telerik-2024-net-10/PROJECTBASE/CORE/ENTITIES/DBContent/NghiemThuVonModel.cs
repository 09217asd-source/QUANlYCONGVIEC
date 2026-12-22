using Microsoft.EntityFrameworkCore;

namespace ENTITIES.DBContent;

// Cấu hình EF cho nghiệm thu KL (+chi tiết) và kế hoạch vốn (+giải ngân).
// Gọi từ OnModelCreatingPartial của cả 2 context.
internal static class NghiemThuVonModel
{
    public static void Configure(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<DUAN_QUANLYDUAN_NGHIEMTHU_KL>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_NGHIEMTHU_KL");
            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NgayNghiemThu).HasColumnType("datetime");
            entity.Property(e => e.SoBienBan).HasMaxLength(200);
            entity.Property(e => e.TenDot).HasMaxLength(500);
            entity.Property(e => e.NguoiTao).HasMaxLength(256).IsUnicode(false);
            entity.Property(e => e.NguoiSua).HasMaxLength(256).IsUnicode(false);
            entity.Property(e => e.NguoiXoa).HasMaxLength(256).IsUnicode(false);
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_NGHIEMTHU_KL_CHITIET>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_NGHIEMTHU_KL_CHITIET");
            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.DVT).HasMaxLength(50);
            entity.Property(e => e.NguoiTao).HasMaxLength(256).IsUnicode(false);
            entity.Property(e => e.NguoiSua).HasMaxLength(256).IsUnicode(false);
            entity.Property(e => e.NguoiXoa).HasMaxLength(256).IsUnicode(false);
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_KEHOACHVON>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_KEHOACHVON");
            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NguonVon).HasMaxLength(500);
            entity.Property(e => e.NguoiTao).HasMaxLength(256).IsUnicode(false);
            entity.Property(e => e.NguoiSua).HasMaxLength(256).IsUnicode(false);
            entity.Property(e => e.NguoiXoa).HasMaxLength(256).IsUnicode(false);
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_GIAINGAN>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_GIAINGAN");
            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NgayGiaiNgan).HasColumnType("datetime");
            entity.Property(e => e.NguonVon).HasMaxLength(500);
            entity.Property(e => e.ChungTu).HasMaxLength(500);
            entity.Property(e => e.NguoiTao).HasMaxLength(256).IsUnicode(false);
            entity.Property(e => e.NguoiSua).HasMaxLength(256).IsUnicode(false);
            entity.Property(e => e.NguoiXoa).HasMaxLength(256).IsUnicode(false);
        });
    }
}
