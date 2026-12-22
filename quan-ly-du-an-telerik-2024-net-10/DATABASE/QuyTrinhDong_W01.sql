-- Chạy sau lược đồ QTD_PhienBan và QTD_Viec. Phân quyền qua màn Phân quyền, không cấp mặc định.
SET XACT_ABORT ON;
SET NOCOUNT ON;
BEGIN TRANSACTION;
IF OBJECT_ID(N'dbo.QTD_PhienBan',N'U') IS NULL THROW 52101, N'Chưa có bảng phiên bản.', 1;
IF OBJECT_ID(N'dbo.QTD_NhatKyPhienBan',N'U') IS NULL
BEGIN
    CREATE TABLE dbo.QTD_NhatKyPhienBan
    (
        Id bigint IDENTITY(1,1) NOT NULL PRIMARY KEY,
        PhienBanId uniqueidentifier NOT NULL REFERENCES dbo.QTD_PhienBan(Id),
        NguoiId uniqueidentifier NOT NULL,
        Lenh varchar(20) NOT NULL,
        ThoiDiem datetime2 NOT NULL DEFAULT SYSDATETIME(),
        ChiTiet nvarchar(2000) NOT NULL
    );
    CREATE INDEX IX_QTD_NhatKyPhienBan_Ban ON dbo.QTD_NhatKyPhienBan(PhienBanId,Id);
END;
IF NOT EXISTS(SELECT 1 FROM dbo.SYS_MENU WITH(UPDLOCK,HOLDLOCK) WHERE ControllerName='quytrinhdongcontroller')
BEGIN
    DECLARE @Nhom uniqueidentifier = (SELECT TOP (1) NhomQuyenId FROM dbo.SYS_MENU
      WHERE ControllerName IN ('phanquyencontroller','vaitrocontroller','quanlycongvieccontroller')
      AND NhomQuyenId IS NOT NULL
      ORDER BY CASE ControllerName WHEN 'phanquyencontroller' THEN 0 WHEN 'vaitrocontroller' THEN 1 ELSE 2 END, ControllerName);
    IF @Nhom IS NULL THROW 52102, N'Không xác định được nhóm quyền của menu Quy trình động.',1;
    INSERT dbo.SYS_MENU(ControllerName,Controller,Action,TenGoi,NhomQuyenId,Sort,
            CoXem,CoThem,CoCapNhat,CoXoa,CoDuyet,CoThongKe,IsActived,IsShowMenu)
    VALUES('quytrinhdongcontroller','quytrinhdong','index',N'Quản lý quy trình động',@Nhom,95,1,1,1,0,1,0,1,1);
END;
COMMIT;
