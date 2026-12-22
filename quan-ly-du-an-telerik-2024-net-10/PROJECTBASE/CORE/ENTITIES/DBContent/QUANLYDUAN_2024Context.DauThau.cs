using Microsoft.EntityFrameworkCore;

namespace ENTITIES.DBContent;

// QLDA 360 Phase 2 - đăng ký 4 bảng đấu thầu/hợp đồng cho context PROD qua partial.
// LƯU Ý: 4 bảng hiện CHƯA tồn tại trên PROD (mới tạo trên DEV). Tạo bảng PROD trước khi dùng thật.
public partial class QUANLYDUAN_2024Context
{
    public virtual DbSet<VW_DUAN_TAICHINH> VW_DUAN_TAICHINHs { get; set; }

    partial void OnModelCreatingPartial(ModelBuilder modelBuilder)
    {
        // SQL Server OUTPUT trực tiếp không tương thích với trigger W02.
        modelBuilder.Entity<DUAN_QUANLYCONGVIEC>().ToTable(t => t.UseSqlOutputClause(false));
        modelBuilder.Entity<DUAN_QUANLYCONGVIEC_DUYETHT>().ToTable(t => t.UseSqlOutputClause(false));
        modelBuilder.Entity<DUAN_QUANLYCONGVIEC_CHITIET>().ToTable(t => t.UseSqlOutputClause(false));
        DauThauHopDongModel.Configure(modelBuilder);
        DashboardTaiChinhModel.Configure(modelBuilder);
        DuToanBoqModel.Configure(modelBuilder);
        NghiemThuVonModel.Configure(modelBuilder);
        TienDoHoSoRuiRoModel.Configure(modelBuilder);
        DinhKemModel.Configure(modelBuilder);
        NhomDoanhThuModel.Configure(modelBuilder);
    }
}
