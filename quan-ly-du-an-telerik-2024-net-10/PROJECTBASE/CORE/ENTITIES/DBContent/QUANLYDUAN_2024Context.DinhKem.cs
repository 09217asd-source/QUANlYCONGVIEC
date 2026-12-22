using Microsoft.EntityFrameworkCore;

namespace ENTITIES.DBContent;

// QLDA Phase 7 - DbSet đính kèm dùng chung cho context PROD (partial).
// Configure gọi trong OnModelCreatingPartial ở file QUANLYDUAN_2024Context.DauThau.cs.
public partial class QUANLYDUAN_2024Context
{
    public virtual DbSet<DUAN_QUANLYDUAN_DINHKEM> DUAN_QUANLYDUAN_DINHKEMs { get; set; }
}
