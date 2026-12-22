/* =====================================================================
   SmartBee QLDA - Phase 7: ĐÍNH KÈM DÙNG CHUNG (polymorphic RefId/RefType)
   Một bảng duy nhất phục vụ đính kèm cho MỌI phân hệ QLDA mới
   (dự toán/BOQ, nghiệm thu, vốn/giải ngân, tiến độ, hồ sơ/nhật ký/rủi ro)
   thay vì mỗi thực thể một bảng *_DINHKEM.
   - RefId  = Id bản ghi cha (dự toán, công tác, hồ sơ...).
   - RefType= tên phân hệ (DUTOAN/HANGMUC/NGHIEMTHU/CHITIET_NT/KEHOACHVON/
              GIAINGAN/TIENDO/HOSOPHAPLY/NHATKY/RUIRO...).
   Chạy DEV trước. PROD: CHỈ chạy sau khi được duyệt. Idempotent IF NOT EXISTS.
   Đã chạy: DEV 10/12/2026 (rà 10/12: trước đó bảng CHƯA có ở cả DEV lẫn PROD dù code sb-dinhkem.js / api/DinhKem đã dùng) + PROD 10/12/2026 (chủ dự án «Chạy PROD», cấu trúc khớp DEV). Phục hồi: DROP TABLE dbo.DUAN_QUANLYDUAN_DINHKEM (bảng mới).
   ===================================================================== */
IF OBJECT_ID('dbo.DUAN_QUANLYDUAN_DINHKEM','U') IS NULL
CREATE TABLE dbo.DUAN_QUANLYDUAN_DINHKEM(
    Id             uniqueidentifier NOT NULL DEFAULT NEWID() PRIMARY KEY,
    RefId          uniqueidentifier NOT NULL,            -- Id bản ghi cha
    RefType        nvarchar(50)     NOT NULL,            -- tên phân hệ
    TenFile        nvarchar(500)    NOT NULL,
    TenMoRong      nvarchar(50)     NULL,
    DoLon          float            NULL,
    Url            nvarchar(1000)   NOT NULL,
    TenTapTinFull  nvarchar(1000)   NULL,
    GhiChu         nvarchar(max)    NULL,
    NgayTao        datetime         NOT NULL DEFAULT GETDATE(),
    NguoiTao       varchar(256)     NULL,
    IsDeleted      bit              NOT NULL DEFAULT 0
);
GO
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE name='IX_DUAN_DINHKEM_Ref')
CREATE INDEX IX_DUAN_DINHKEM_Ref ON dbo.DUAN_QUANLYDUAN_DINHKEM(RefType, RefId) WHERE IsDeleted=0;
GO
