/* Phase 24 (30/11/2026) — ĐÍNH KÈM CHỨNG TỪ cho phân hệ Kế toán (giống phần mềm kế toán chuyên nghiệp: mỗi chứng từ đính kèm được tệp gốc).
   Một bảng dùng chung theo cặp RefType/RefId: BUTTOAN (KT_BUTTOAN), HOADON (KT_HOADON), TSCD (KT_TSCD), TAIKHOAN (KT_TAIKHOAN),
   SAOKE (KT_SAOKE_GIAODICH), NHOMDT (KT_NHOMDOANHTHU). Nội dung tệp lưu varbinary (FE ↔ BE khác host nên không lưu đường dẫn).
   Dùng bởi REPONSITORY/KETOAN/KeToanTienIchService.cs (api/ketoan-tienich/...). Chỉ THÊM mới, chạy nhiều lần được. Tạo y hệt PROD + DEV. */
IF OBJECT_ID('dbo.KT_DINHKEM','U') IS NULL
BEGIN
    CREATE TABLE dbo.KT_DINHKEM (
        Id        uniqueidentifier NOT NULL CONSTRAINT PK_KT_DINHKEM PRIMARY KEY DEFAULT NEWID(),
        RefType   varchar(30)      NOT NULL,
        RefId     uniqueidentifier NOT NULL,
        TenFile   nvarchar(500)    NOT NULL,
        LoaiFile  nvarchar(200)    NULL,
        KichThuoc bigint           NOT NULL DEFAULT 0,
        NoiDung   varbinary(max)   NOT NULL,
        GhiChu    nvarchar(1000)   NULL,
        NgayTao   datetime         NOT NULL DEFAULT GETDATE(),
        NguoiTao  varchar(256)     NULL,
        IsDeleted bit              NOT NULL DEFAULT 0,
        NgayXoa   datetime         NULL,
        NguoiXoa  varchar(256)     NULL
    );
    CREATE INDEX IX_KT_DINHKEM_Ref ON dbo.KT_DINHKEM (RefType, RefId) INCLUDE (TenFile, KichThuoc, NgayTao) WHERE IsDeleted = 0;
END
GO
