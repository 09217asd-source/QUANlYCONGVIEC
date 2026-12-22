using Microsoft.EntityFrameworkCore;

namespace ENTITIES.DBContent;

// Cấu hình EF dùng chung cho 4 bảng đấu thầu/hợp đồng (gọi từ OnModelCreatingPartial của cả 2 context).
internal static class DauThauHopDongModel
{
    public static void Configure(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<DUAN_QUANLYDUAN_GOITHAU>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_GOITHAU");
            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NgayMoiThau).HasColumnType("datetime");
            entity.Property(e => e.NgayDongThau).HasColumnType("datetime");
            entity.Property(e => e.NgayChonThau).HasColumnType("datetime");
            entity.Property(e => e.NgayKyHD).HasColumnType("datetime");
            entity.Property(e => e.NguoiTao).HasMaxLength(256).IsUnicode(false);
            entity.Property(e => e.NguoiSua).HasMaxLength(256).IsUnicode(false);
            entity.Property(e => e.NguoiXoa).HasMaxLength(256).IsUnicode(false);
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_HOPDONG>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_HOPDONG");
            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NgayKy).HasColumnType("datetime");
            entity.Property(e => e.HieuLuc_TuNgay).HasColumnType("datetime");
            entity.Property(e => e.HieuLuc_DenNgay).HasColumnType("datetime");
            entity.Property(e => e.DonGiaGio).HasColumnType("decimal(18, 2)");   // phase8: đơn giá giờ (T&M)
            entity.Property(e => e.BaoHanh_TuNgay).HasColumnType("datetime");
            entity.Property(e => e.BaoHanh_DenNgay).HasColumnType("datetime");
            entity.Property(e => e.NguoiTao).HasMaxLength(256).IsUnicode(false);
            entity.Property(e => e.NguoiSua).HasMaxLength(256).IsUnicode(false);
            entity.Property(e => e.NguoiXoa).HasMaxLength(256).IsUnicode(false);
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_PHULUCHD>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_PHULUCHD");
            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NgayKy).HasColumnType("datetime");
            entity.Property(e => e.NguoiTao).HasMaxLength(256).IsUnicode(false);
            entity.Property(e => e.NguoiSua).HasMaxLength(256).IsUnicode(false);
            entity.Property(e => e.NguoiXoa).HasMaxLength(256).IsUnicode(false);
        });

        modelBuilder.Entity<DUAN_QUANLYDUAN_DOTTHANHTOAN>(entity =>
        {
            entity.ToTable("DUAN_QUANLYDUAN_DOTTHANHTOAN");
            entity.Property(e => e.Id).ValueGeneratedNever();
            entity.Property(e => e.IsActived).HasDefaultValue(true);
            entity.Property(e => e.DaThanhToan).HasDefaultValue(false);
            entity.Property(e => e.NgayTao).HasColumnType("datetime");
            entity.Property(e => e.NgaySua).HasColumnType("datetime");
            entity.Property(e => e.NgayXoa).HasColumnType("datetime");
            entity.Property(e => e.NgayDuKien).HasColumnType("datetime");
            entity.Property(e => e.NgayThucTe).HasColumnType("datetime");
            entity.Property(e => e.NguoiTao).HasMaxLength(256).IsUnicode(false);
            entity.Property(e => e.NguoiSua).HasMaxLength(256).IsUnicode(false);
            entity.Property(e => e.NguoiXoa).HasMaxLength(256).IsUnicode(false);
        });
    }
}
