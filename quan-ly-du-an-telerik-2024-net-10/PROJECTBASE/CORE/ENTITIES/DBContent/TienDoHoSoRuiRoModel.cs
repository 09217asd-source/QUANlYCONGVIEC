using Microsoft.EntityFrameworkCore;

namespace ENTITIES.DBContent;

// Cấu hình EF cho Phase 4 (tiến độ + phụ thuộc) và Phase 5 (hồ sơ pháp lý + nhật ký + rủi ro).
// Gọi từ OnModelCreatingPartial của cả 2 context.
internal static class TienDoHoSoRuiRoModel
{
    public static void Configure(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<DUAN_QUANLYDUAN_TIENDO>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_TIENDO");
            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.IsNhom).HasDefaultValue(false);
            entity.Property(e => e.IsMoc).HasDefaultValue(false);
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.KeHoach_TuNgay).HasColumnType("datetime");
            entity.Property(e => e.KeHoach_DenNgay).HasColumnType("datetime");
            entity.Property(e => e.ThucTe_TuNgay).HasColumnType("datetime");
            entity.Property(e => e.ThucTe_DenNgay).HasColumnType("datetime");
            entity.Property(e => e.Baseline_TuNgay).HasColumnType("datetime");
            entity.Property(e => e.Baseline_DenNgay).HasColumnType("datetime");
            entity.Property(e => e.STT).HasMaxLength(50);
            entity.Property(e => e.MaWBS).HasMaxLength(100);
            entity.Property(e => e.NguoiTao).HasMaxLength(256).IsUnicode(false);
            entity.Property(e => e.NguoiSua).HasMaxLength(256).IsUnicode(false);
            entity.Property(e => e.NguoiXoa).HasMaxLength(256).IsUnicode(false);
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_TIENDO_PHUTHUOC>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_TIENDO_PHUTHUOC");
            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.LoaiPhuThuoc).HasDefaultValue(1);
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NguoiTao).HasMaxLength(256).IsUnicode(false);
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_HOSOPHAPLY>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_HOSOPHAPLY");
            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NgayBanHanh).HasColumnType("datetime");
            entity.Property(e => e.NgayHieuLuc).HasColumnType("datetime");
            entity.Property(e => e.NgayHetHan).HasColumnType("datetime");
            entity.Property(e => e.SoVanBan).HasMaxLength(200);
            entity.Property(e => e.NguoiTao).HasMaxLength(256).IsUnicode(false);
            entity.Property(e => e.NguoiSua).HasMaxLength(256).IsUnicode(false);
            entity.Property(e => e.NguoiXoa).HasMaxLength(256).IsUnicode(false);
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_NHATKY>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_NHATKY");
            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.Ngay).HasColumnType("datetime");
            entity.Property(e => e.ThoiTiet).HasMaxLength(200);
            entity.Property(e => e.NguoiGhi).HasMaxLength(256).IsUnicode(false);
            entity.Property(e => e.NguoiTao).HasMaxLength(256).IsUnicode(false);
            entity.Property(e => e.NguoiSua).HasMaxLength(256).IsUnicode(false);
            entity.Property(e => e.NguoiXoa).HasMaxLength(256).IsUnicode(false);
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_RUIRO>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_RUIRO");
            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NgayPhatHien).HasColumnType("datetime");
            entity.Property(e => e.HanXuLy).HasColumnType("datetime");
            entity.Property(e => e.NguoiTao).HasMaxLength(256).IsUnicode(false);
            entity.Property(e => e.NguoiSua).HasMaxLength(256).IsUnicode(false);
            entity.Property(e => e.NguoiXoa).HasMaxLength(256).IsUnicode(false);
        });
    }
}
