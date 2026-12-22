using Microsoft.EntityFrameworkCore;

namespace ENTITIES.DBContent;

// QLDA Phase 3 - DbSet dự toán + hạng mục/BOQ cho context DEV (partial, KHÔNG sửa scaffold gốc).
// Cấu hình model gọi trong OnModelCreatingPartial ở file QUANLYDUAN_2024_DEVContext.DauThau.cs.
public partial class QUANLYDUAN_2024_DEVContext
{
    public virtual DbSet<DUAN_QUANLYDUAN_DUTOAN> DUAN_QUANLYDUAN_DUTOANs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_DUTOAN_HANGMUC> DUAN_QUANLYDUAN_DUTOAN_HANGMUCs { get; set; }
}
