using Microsoft.EntityFrameworkCore;

namespace ENTITIES.DBContent;

// QLDA 360 Phase 2 - đăng ký 4 bảng đấu thầu/hợp đồng cho context DEV qua partial
// (KHÔNG sửa file scaffold gốc). Hook OnModelCreatingPartial được OnModelCreating gọi sẵn.
public partial class QUANLYDUAN_2024_DEVContext
{
    public virtual DbSet<DUAN_QUANLYDUAN_GOITHAU> DUAN_QUANLYDUAN_GOITHAUs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_HOPDONG> DUAN_QUANLYDUAN_HOPDONGs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_PHULUCHD> DUAN_QUANLYDUAN_PHULUCHDs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_DOTTHANHTOAN> DUAN_QUANLYDUAN_DOTTHANHTOANs { get; set; }

    public virtual DbSet<VW_DUAN_TAICHINH> VW_DUAN_TAICHINHs { get; set; }

}
