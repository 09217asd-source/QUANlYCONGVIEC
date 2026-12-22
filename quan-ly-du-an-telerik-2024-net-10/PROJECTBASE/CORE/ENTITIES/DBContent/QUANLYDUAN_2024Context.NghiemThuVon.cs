using Microsoft.EntityFrameworkCore;

namespace ENTITIES.DBContent;

// QLDA Phase 3 - DbSet nghiệm thu KL (+chi tiết) + kế hoạch vốn (+giải ngân) cho context PROD (partial).
// Cấu hình model gọi trong OnModelCreatingPartial ở file QUANLYDUAN_2024Context.DauThau.cs.
public partial class QUANLYDUAN_2024Context
{
    public virtual DbSet<DUAN_QUANLYDUAN_NGHIEMTHU_KL> DUAN_QUANLYDUAN_NGHIEMTHU_KLs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_NGHIEMTHU_KL_CHITIET> DUAN_QUANLYDUAN_NGHIEMTHU_KL_CHITIETs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_KEHOACHVON> DUAN_QUANLYDUAN_KEHOACHVONs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_GIAINGAN> DUAN_QUANLYDUAN_GIAINGANs { get; set; }
}
