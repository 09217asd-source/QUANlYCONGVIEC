/* =====================================================================
   09/12/2026 — SẮP XẾP / DI DỜI CHỨC NĂNG VÀO NHÓM QUYỀN
   Chủ dự án: «cập nhật di dời các quyền vào các nhóm quyền, làm cho thao tác dễ dàng, dễ hiểu».
   Nhóm quyền = PHANQUYEN_NHOMQUYEN (2 cấp qua ParentId). Chức năng = SYS_MENU (NhomQuyenId trỏ vào nhóm).
   Di dời = đổi SYS_MENU.NhomQuyenId → đổi cách cây phân quyền + menu trái gom nhóm. CÓ lịch sử + phục hồi theo lô. CHỈ admin ghi.
   Màn: tab «Sắp xếp chức năng vào nhóm» (/VaiTro, sb-sapxep-nhom.js).
   Đã chạy: DEV 09/12 ✓ + PROD 10/12/2026 ✓ (chủ dự án «Chạy PROD») — md5 4 SP khớp (Doc D586FFD6, Luu FF0A1DB5, PhucHoi FA6E877F, LuuNhom A0F9C0AE), bảng LS khớp. Phục hồi PROD: DROP 4 SP + bảng (trước đó PROD chưa có).
   ===================================================================== */

-- 1) Bảng lịch sử di dời (lô) + tạo/sửa nhóm
IF OBJECT_ID('dbo.HT_SYSMENU_NHOM_LS') IS NULL
CREATE TABLE dbo.HT_SYSMENU_NHOM_LS (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HT_SYSMENU_NHOM_LS PRIMARY KEY DEFAULT NEWID(),
    Lo UNIQUEIDENTIFIER NOT NULL,
    Loai VARCHAR(20) NOT NULL DEFAULT 'DIDOI',          -- DIDOI (chuyển chức năng) | NHOM (tạo/sửa nhóm)
    ControllerName VARCHAR(200) NULL,
    NhomCu UNIQUEIDENTIFIER NULL,
    NhomMoi UNIQUEIDENTIFIER NULL,
    MoTa NVARCHAR(400) NULL,
    Nguoi VARCHAR(256) NULL,
    LyDo NVARCHAR(500) NULL,
    Luc DATETIME NOT NULL DEFAULT GETDATE(),
    DaPhucHoi BIT NOT NULL DEFAULT 0,
    NguoiPhucHoi VARCHAR(256) NULL, LucPhucHoi DATETIME NULL
);
GO

-- 2) Đọc: nhóm quyền + chức năng
CREATE OR ALTER PROCEDURE dbo.sp_HT_SapXepNhom_Doc
AS
BEGIN
    SET NOCOUNT ON;
    -- R0: nhóm quyền (2 cấp) + số chức năng đang thuộc
    SELECT CAST(nq.Id AS VARCHAR(36)) Id, LTRIM(RTRIM(nq.TenGoi)) TenGoi,
           CAST(nq.ParentId AS VARCHAR(36)) ParentId, ISNULL(nq.Sort, 9999) Sort,
           ISNULL(nq.IsActived, 1) IsActived,
           (SELECT COUNT(*) FROM dbo.SYS_MENU m WHERE m.NhomQuyenId = nq.Id AND ISNULL(m.IsActived, 1) = 1) SoChucNang
    FROM dbo.PHANQUYEN_NHOMQUYEN nq
    ORDER BY ISNULL(nq.Sort, 9999), nq.TenGoi;
    -- R1: chức năng (SYS_MENU) + nhóm đang thuộc + 6 cờ thao tác có hỗ trợ
    SELECT LTRIM(RTRIM(m.ControllerName)) ControllerName, m.TenGoi,
           CAST(m.NhomQuyenId AS VARCHAR(36)) NhomQuyenId, ISNULL(m.Sort, 9999) Sort,
           ISNULL(m.CoXem, 1) CoXem, ISNULL(m.CoThem, 0) CoThem, ISNULL(m.CoCapNhat, 0) CoCapNhat,
           ISNULL(m.CoXoa, 0) CoXoa, ISNULL(m.CoDuyet, 0) CoDuyet, ISNULL(m.CoThongKe, 0) CoThongKe,
           ISNULL(m.IsShowMenu, 1) IsShowMenu
    FROM dbo.SYS_MENU m
    WHERE ISNULL(m.IsActived, 1) = 1
    ORDER BY ISNULL(m.Sort, 9999), m.TenGoi;
END
GO

-- 3) Di dời chức năng sang nhóm (JSON [{c, nhom}]); nhom rỗng = (ngoài nhóm)
CREATE OR ALTER PROCEDURE dbo.sp_HT_SapXepNhom_Luu
    @iNguoi VARCHAR(256), @iJson NVARCHAR(MAX), @iLyDo NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @nguoi VARCHAR(256) = LOWER(LTRIM(RTRIM(ISNULL(@iNguoi, '')))), @lo UNIQUEIDENTIFIER = NEWID();
    IF @nguoi <> 'admin' THROW 52180, N'Chỉ tài khoản admin được sắp xếp chức năng vào nhóm quyền.', 1;
    IF ISJSON(@iJson) = 0 THROW 52181, N'Dữ liệu không hợp lệ.', 1;

    DECLARE @src TABLE (c VARCHAR(200), nhom UNIQUEIDENTIFIER NULL);
    INSERT @src (c, nhom)
        SELECT LOWER(LTRIM(RTRIM(j.c))), TRY_CONVERT(UNIQUEIDENTIFIER, NULLIF(LTRIM(RTRIM(j.nhom)), ''))
        FROM OPENJSON(@iJson) WITH (c VARCHAR(200) '$.c', nhom VARCHAR(50) '$.nhom') j
        WHERE j.c IS NOT NULL;

    -- nhóm đích phải tồn tại (nếu không rỗng)
    IF EXISTS (SELECT 1 FROM @src s WHERE s.nhom IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.PHANQUYEN_NHOMQUYEN nq WHERE nq.Id = s.nhom))
        THROW 52182, N'Nhóm quyền đích không tồn tại.', 1;

    DECLARE @chg TABLE (c VARCHAR(200), cu UNIQUEIDENTIFIER NULL, moi UNIQUEIDENTIFIER NULL);
    UPDATE m SET m.NhomQuyenId = s.nhom
    OUTPUT LOWER(LTRIM(RTRIM(inserted.ControllerName))), deleted.NhomQuyenId, inserted.NhomQuyenId INTO @chg(c, cu, moi)
    FROM dbo.SYS_MENU m JOIN @src s ON LOWER(LTRIM(RTRIM(m.ControllerName))) = s.c
    WHERE (m.NhomQuyenId IS NULL AND s.nhom IS NOT NULL)
       OR (m.NhomQuyenId IS NOT NULL AND s.nhom IS NULL)
       OR (m.NhomQuyenId <> s.nhom);

    INSERT dbo.HT_SYSMENU_NHOM_LS (Lo, Loai, ControllerName, NhomCu, NhomMoi, Nguoi, LyDo)
        SELECT @lo, 'DIDOI', c, cu, moi, @nguoi, NULLIF(LTRIM(RTRIM(@iLyDo)), '') FROM @chg;

    SELECT CAST(@lo AS VARCHAR(36)) Lo, (SELECT COUNT(*) FROM @chg) SoDoi;
END
GO

-- 4) Phục hồi lô di dời
CREATE OR ALTER PROCEDURE dbo.sp_HT_SapXepNhom_PhucHoi
    @iNguoi VARCHAR(256), @iLo UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @nguoi VARCHAR(256) = LOWER(LTRIM(RTRIM(ISNULL(@iNguoi, ''))));
    IF @nguoi <> 'admin' THROW 52183, N'Chỉ tài khoản admin được phục hồi.', 1;

    DECLARE @n INT = 0;
    UPDATE m SET m.NhomQuyenId = l.NhomCu
    FROM dbo.SYS_MENU m JOIN dbo.HT_SYSMENU_NHOM_LS l
         ON LOWER(LTRIM(RTRIM(m.ControllerName))) = l.ControllerName
    WHERE l.Lo = @iLo AND l.Loai = 'DIDOI' AND ISNULL(l.DaPhucHoi, 0) = 0;
    SET @n = @@ROWCOUNT;
    UPDATE dbo.HT_SYSMENU_NHOM_LS SET DaPhucHoi = 1, NguoiPhucHoi = @nguoi, LucPhucHoi = GETDATE()
    WHERE Lo = @iLo AND Loai = 'DIDOI' AND ISNULL(DaPhucHoi, 0) = 0;
    SELECT @n DaPhucHoi;
END
GO

-- 5) Tạo / sửa tên / đổi nhóm cha / sort nhóm quyền (không xoá)
CREATE OR ALTER PROCEDURE dbo.sp_HT_SapXepNhom_LuuNhom
    @iNguoi VARCHAR(256), @iId UNIQUEIDENTIFIER = NULL, @iTenGoi NVARCHAR(250),
    @iParentId UNIQUEIDENTIFIER = NULL, @iSort INT = NULL, @iIcon VARCHAR(250) = NULL, @iIsActived BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @nguoi VARCHAR(256) = LOWER(LTRIM(RTRIM(ISNULL(@iNguoi, ''))));
    IF @nguoi <> 'admin' THROW 52184, N'Chỉ tài khoản admin được sửa nhóm quyền.', 1;
    SET @iTenGoi = NULLIF(LTRIM(RTRIM(@iTenGoi)), '');
    IF @iTenGoi IS NULL THROW 52185, N'Nhập tên nhóm quyền.', 1;
    IF @iParentId IS NOT NULL AND @iParentId = @iId THROW 52186, N'Nhóm không thể là cha của chính nó.', 1;

    IF @iId IS NULL
    BEGIN
        SET @iId = NEWID();
        INSERT dbo.PHANQUYEN_NHOMQUYEN (Id, TenGoi, Sort, Icon, IsActived, ParentId)
            VALUES (@iId, @iTenGoi, ISNULL(@iSort, 9999), @iIcon, ISNULL(@iIsActived, 1), @iParentId);
        INSERT dbo.HT_SYSMENU_NHOM_LS (Lo, Loai, NhomMoi, MoTa, Nguoi)
            VALUES (NEWID(), 'NHOM', @iId, N'Tạo nhóm: ' + @iTenGoi, @nguoi);
    END
    ELSE
    BEGIN
        UPDATE dbo.PHANQUYEN_NHOMQUYEN
           SET TenGoi = @iTenGoi, ParentId = @iParentId,
               Sort = ISNULL(@iSort, Sort), Icon = ISNULL(@iIcon, Icon), IsActived = ISNULL(@iIsActived, IsActived)
         WHERE Id = @iId;
        INSERT dbo.HT_SYSMENU_NHOM_LS (Lo, Loai, NhomMoi, MoTa, Nguoi)
            VALUES (NEWID(), 'NHOM', @iId, N'Sửa nhóm: ' + @iTenGoi, @nguoi);
    END
    SELECT CAST(@iId AS VARCHAR(36)) Id, @iTenGoi TenGoi, CAST(@iParentId AS VARCHAR(36)) ParentId;
END
GO
