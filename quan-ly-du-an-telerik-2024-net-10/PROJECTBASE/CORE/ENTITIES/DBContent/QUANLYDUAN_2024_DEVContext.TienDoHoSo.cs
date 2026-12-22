using Microsoft.EntityFrameworkCore;

namespace ENTITIES.DBContent;

// QLDA Phase 4+5 - DbSet tiến độ/phụ thuộc + hồ sơ pháp lý/nhật ký/rủi ro cho context DEV (partial).
// Configure gọi trong OnModelCreatingPartial ở file QUANLYDUAN_2024_DEVContext.DauThau.cs.
public partial class QUANLYDUAN_2024_DEVContext
{
    public virtual DbSet<DUAN_QUANLYDUAN_TIENDO> DUAN_QUANLYDUAN_TIENDOs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_TIENDO_PHUTHUOC> DUAN_QUANLYDUAN_TIENDO_PHUTHUOCs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_HOSOPHAPLY> DUAN_QUANLYDUAN_HOSOPHAPLYs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_NHATKY> DUAN_QUANLYDUAN_NHATKYs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_RUIRO> DUAN_QUANLYDUAN_RUIROs { get; set; }
}
