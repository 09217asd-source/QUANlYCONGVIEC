using Microsoft.EntityFrameworkCore;

namespace ENTITIES.DBContent;

// QLDA Phase 3 - DbSet dự toán + hạng mục/BOQ cho context PROD (partial).
// LƯU Ý: 2 bảng hiện CHƯA tồn tại trên PROD (mới tạo trên DEV). Tạo bảng PROD trước khi dùng thật.
// Cấu hình model gọi trong OnModelCreatingPartial ở file QUANLYDUAN_2024Context.DauThau.cs.
public partial class QUANLYDUAN_2024Context
{
    public virtual DbSet<DUAN_QUANLYDUAN_DUTOAN> DUAN_QUANLYDUAN_DUTOANs { get; set; }

    public virtual DbSet<DUAN_QUANLYDUAN_DUTOAN_HANGMUC> DUAN_QUANLYDUAN_DUTOAN_HANGMUCs { get; set; }
}
