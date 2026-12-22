/* =====================================================================
   ĐA ĐƠN VỊ TRÊN CÙNG HỆ THỐNG (multi-tenant một CSDL) — SmartBee
   ---------------------------------------------------------------------
   Ý tưởng: mỗi đơn vị (DM_DONVI) chỉ thấy dữ liệu của mình.
   - TAIKHOAN_DONVI: 1 tài khoản thuộc NHIỀU đơn vị, mỗi đơn vị 1 vai trò;
     IsDangChon = đơn vị đang làm việc; IsXemTatCa = xem mọi đơn vị (tổng công ty).
   - Bảng nghiệp vụ gốc có cột DonViId; bản ghi mới tự nhận đơn vị đang chọn.
   - Row-Level Security (RLS) của SQL Server lọc ở tầng CSDL => mọi SP, EF,
     báo cáo đều tự lọc, không phải sửa từng SP.
   - BE đặt SESSION_CONTEXT('UserId') mỗi lần mở kết nối. Không có UserId
     (job chạy nền, SSMS, đăng nhập) => thấy như cũ.
   Chạy lại nhiều lần được (idempotent).
   TẮT KHẨN CẤP:  ALTER SECURITY POLICY dbo.pol_DaDonVi WITH (STATE = OFF);
   ===================================================================== */
SET NOCOUNT ON;
SET XACT_ABORT ON;

/* 0. Gỡ chính sách cũ (phải gỡ trước khi sửa hàm SCHEMABINDING) */
IF EXISTS (SELECT 1 FROM sys.security_policies WHERE name = 'pol_DaDonVi')
    DROP SECURITY POLICY dbo.pol_DaDonVi;
GO

/* 1. Bảng tài khoản ↔ đơn vị */
IF OBJECT_ID('dbo.TAIKHOAN_DONVI') IS NULL
BEGIN
    CREATE TABLE dbo.TAIKHOAN_DONVI (
        Id          uniqueidentifier NOT NULL CONSTRAINT PK_TAIKHOAN_DONVI PRIMARY KEY CONSTRAINT DF_TKDV_Id DEFAULT NEWID(),
        TaiKhoanId  uniqueidentifier NOT NULL CONSTRAINT FK_TKDV_TAIKHOAN REFERENCES dbo.TAIKHOAN(Id),
        DonViId     uniqueidentifier NOT NULL CONSTRAINT FK_TKDV_DONVI REFERENCES dbo.DM_DONVI(Id),
        VaiTroId    uniqueidentifier NULL     CONSTRAINT FK_TKDV_VAITRO REFERENCES dbo.VAITRO(Id),
        IsMacDinh   bit NOT NULL CONSTRAINT DF_TKDV_MacDinh  DEFAULT 0,
        IsDangChon  bit NOT NULL CONSTRAINT DF_TKDV_DangChon DEFAULT 0,
        IsXemTatCa  bit NOT NULL CONSTRAINT DF_TKDV_XemTatCa DEFAULT 0,
        IsActived   bit NOT NULL CONSTRAINT DF_TKDV_Actived  DEFAULT 1,
        NgayTao     datetime NULL CONSTRAINT DF_TKDV_NgayTao DEFAULT GETDATE(),
        NguoiTao    varchar(100) NULL,
        NgaySua     datetime NULL,
        NguoiSua    varchar(100) NULL,
        CONSTRAINT UQ_TAIKHOAN_DONVI UNIQUE (TaiKhoanId, DonViId)
    );
    CREATE INDEX IX_TKDV_DangChon ON dbo.TAIKHOAN_DONVI (TaiKhoanId)
        INCLUDE (DonViId, IsXemTatCa, IsActived) WHERE IsDangChon = 1;
END
GO

/* 1b. Nạp từ đơn vị gốc của tài khoản (TAIKHOAN.DonViId) */
INSERT dbo.TAIKHOAN_DONVI (TaiKhoanId, DonViId, VaiTroId, IsMacDinh, IsDangChon, IsXemTatCa, NguoiTao)
SELECT t.Id, t.DonViId, t.VaiTroId, 1, 1,
       CASE WHEN t.UserName IN ('admin', 'hieutc') THEN 1 ELSE 0 END, 'da_don_vi.sql'
FROM dbo.TAIKHOAN t
WHERE t.DonViId IS NOT NULL
  AND EXISTS (SELECT 1 FROM dbo.DM_DONVI d WHERE d.Id = t.DonViId)
  AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m WHERE m.TaiKhoanId = t.Id AND m.DonViId = t.DonViId);

/* Mỗi tài khoản đúng 1 đơn vị đang chọn */
UPDATE m SET IsDangChon = 1
FROM dbo.TAIKHOAN_DONVI m
WHERE m.IsMacDinh = 1
  AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI x WHERE x.TaiKhoanId = m.TaiKhoanId AND x.IsDangChon = 1);
GO

/* 2. Hàm: đơn vị đang làm việc của người gọi
      (các ràng buộc DEFAULT tham chiếu hàm này nên chỉ tạo khi chưa có) */
IF OBJECT_ID('dbo.fn_DonViHienHanh') IS NULL
    EXEC (N'CREATE FUNCTION dbo.fn_DonViHienHanh()
RETURNS uniqueidentifier
WITH SCHEMABINDING
AS
BEGIN
    RETURN (SELECT TOP (1) m.DonViId
            FROM dbo.TAIKHOAN_DONVI m
            WHERE m.TaiKhoanId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N''UserId''))
              AND m.IsDangChon = 1 AND m.IsActived = 1);
END');
GO

/* 3. Hàm lọc RLS cho bảng có DonViId */
CREATE OR ALTER FUNCTION dbo.fn_RLS_DonVi(@DonViId uniqueidentifier)
RETURNS TABLE
WITH SCHEMABINDING
AS
RETURN
    SELECT 1 AS ok
    WHERE SESSION_CONTEXT(N'UserId') IS NULL          -- job nền / SSMS / đăng nhập: như cũ
       OR @DonViId IS NULL                            -- dữ liệu dùng chung
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m
                  WHERE m.TaiKhoanId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId'))
                    AND m.IsDangChon = 1 AND m.IsActived = 1
                    AND (m.DonViId = @DonViId OR m.IsXemTatCa = 1));
GO

/* 3b. Hàm lọc RLS cho TAIKHOAN: thấy chính mình + tài khoản cùng đơn vị đang chọn */
CREATE OR ALTER FUNCTION dbo.fn_RLS_TaiKhoan(@Id uniqueidentifier)
RETURNS TABLE
WITH SCHEMABINDING
AS
RETURN
    SELECT 1 AS ok
    WHERE SESSION_CONTEXT(N'UserId') IS NULL
       OR @Id = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId'))
       OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI cur
                  WHERE cur.TaiKhoanId = TRY_CONVERT(uniqueidentifier, SESSION_CONTEXT(N'UserId'))
                    AND cur.IsDangChon = 1 AND cur.IsActived = 1
                    AND (cur.IsXemTatCa = 1
                         OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI o
                                    WHERE o.TaiKhoanId = @Id AND o.DonViId = cur.DonViId AND o.IsActived = 1)));
GO

/* 4. Thêm cột DonViId + mặc định + chỉ mục cho các bảng gốc */
DECLARE @bang TABLE (Ten sysname PRIMARY KEY, Thu int);
INSERT @bang VALUES
 ('DUAN_QUANLYDUAN',1),
 ('DUAN_QUANLYCONGVIEC',2), ('DUAN_QUANLYVANBAN',2), ('DUAN_CHIPHI_TUCHI',2),
 ('DUAN_HOSODUAN',2), ('DUAN_KEHOACH_CHIPHI',2), ('DANGKYLICHCONGTAC',2),
 ('TAICHINH_QUANLYTHU',2), ('TAICHINH_QUANLYCHI',2),
 ('DM_QUANLYDENGHITHANHTOAN',2), ('DM_QUANLYTAMUNG',2), ('DM_QUANLYTHANHTOANTAMUNG',2),
 ('QLBH_BANHANG',3), ('QLBH_PHIEUNHAP',3), ('DM_CHUDAUTU',3),
 ('NS_NGHIPHEP',3), ('NS_LAMVIECTAINHA',3);

DECLARE @t sysname, @sql nvarchar(max);
DECLARE c CURSOR LOCAL FAST_FORWARD FOR SELECT Ten FROM @bang WHERE OBJECT_ID('dbo.' + Ten) IS NOT NULL ORDER BY Thu, Ten;
OPEN c; FETCH NEXT FROM c INTO @t;
WHILE @@FETCH_STATUS = 0
BEGIN
    IF COL_LENGTH('dbo.' + @t, 'DonViId') IS NULL
    BEGIN
        SET @sql = N'ALTER TABLE dbo.' + QUOTENAME(@t) + N' ADD DonViId uniqueidentifier NULL CONSTRAINT '
                 + QUOTENAME('DF_' + @t + '_DonViId') + N' DEFAULT (dbo.fn_DonViHienHanh());';
        EXEC (@sql);
    END
    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.' + @t) AND name = 'IX_' + @t + '_DonViId')
    BEGIN
        SET @sql = N'CREATE INDEX ' + QUOTENAME('IX_' + @t + '_DonViId') + N' ON dbo.' + QUOTENAME(@t) + N'(DonViId);';
        EXEC (@sql);
    END
    FETCH NEXT FROM c INTO @t;
END
CLOSE c; DEALLOCATE c;
GO

/* 5. Gán đơn vị cho dữ liệu cũ (chỉ dòng còn NULL)
      Thứ tự: theo dự án -> theo người tạo/người dùng -> đơn vị nhiều tài khoản nhất */
DECLARE @macDinh uniqueidentifier =
    (SELECT TOP (1) DonViId FROM dbo.TAIKHOAN WHERE IsDeleted = 0 AND DonViId IS NOT NULL
     GROUP BY DonViId ORDER BY COUNT(*) DESC);

DECLARE @bang TABLE (Ten sysname PRIMARY KEY, Thu int);
INSERT @bang VALUES
 ('DUAN_QUANLYDUAN',1),
 ('DUAN_QUANLYCONGVIEC',2), ('DUAN_QUANLYVANBAN',2), ('DUAN_CHIPHI_TUCHI',2),
 ('DUAN_HOSODUAN',2), ('DUAN_KEHOACH_CHIPHI',2), ('DANGKYLICHCONGTAC',2),
 ('TAICHINH_QUANLYTHU',2), ('TAICHINH_QUANLYCHI',2),
 ('DM_QUANLYDENGHITHANHTOAN',2), ('DM_QUANLYTAMUNG',2), ('DM_QUANLYTHANHTOANTAMUNG',2),
 ('QLBH_BANHANG',3), ('QLBH_PHIEUNHAP',3), ('DM_CHUDAUTU',3),
 ('NS_NGHIPHEP',3), ('NS_LAMVIECTAINHA',3);

DECLARE @t sysname, @sql nvarchar(max);
DECLARE c CURSOR LOCAL FAST_FORWARD FOR SELECT Ten FROM @bang WHERE OBJECT_ID('dbo.' + Ten) IS NOT NULL ORDER BY Thu, Ten;
OPEN c; FETCH NEXT FROM c INTO @t;
WHILE @@FETCH_STATUS = 0
BEGIN
    IF @t <> 'DUAN_QUANLYDUAN' AND COL_LENGTH('dbo.' + @t, 'DuAnId') IS NOT NULL
    BEGIN
        SET @sql = N'UPDATE x SET DonViId = d.DonViId FROM dbo.' + QUOTENAME(@t) + N' x
                     JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.DuAnId
                     WHERE x.DonViId IS NULL AND d.DonViId IS NOT NULL;';
        EXEC (@sql);
    END
    IF COL_LENGTH('dbo.' + @t, 'UserId') IS NOT NULL
    BEGIN
        SET @sql = N'UPDATE x SET DonViId = tk.DonViId FROM dbo.' + QUOTENAME(@t) + N' x
                     JOIN dbo.TAIKHOAN tk ON tk.Id = x.UserId
                     WHERE x.DonViId IS NULL AND tk.DonViId IS NOT NULL;';
        EXEC (@sql);
    END
    IF COL_LENGTH('dbo.' + @t, 'NguoiTao') IS NOT NULL
    BEGIN
        SET @sql = N'UPDATE x SET DonViId = tk.DonViId FROM dbo.' + QUOTENAME(@t) + N' x
                     JOIN dbo.TAIKHOAN tk ON tk.UserName = x.NguoiTao
                     WHERE x.DonViId IS NULL AND tk.DonViId IS NOT NULL;';
        EXEC (@sql);
    END
    SET @sql = N'UPDATE dbo.' + QUOTENAME(@t) + N' SET DonViId = @m WHERE DonViId IS NULL;';
    EXEC sp_executesql @sql, N'@m uniqueidentifier', @m = @macDinh;
    FETCH NEXT FROM c INTO @t;
END
CLOSE c; DEALLOCATE c;
GO

/* 6. Trigger: tài khoản mới / đổi đơn vị gốc / đổi vai trò -> đồng bộ TAIKHOAN_DONVI */
CREATE OR ALTER TRIGGER dbo.trg_TAIKHOAN_DongBoDonVi ON dbo.TAIKHOAN
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM inserted) RETURN;

    IF UPDATE(DonViId)
    BEGIN
        INSERT dbo.TAIKHOAN_DONVI (TaiKhoanId, DonViId, VaiTroId, IsMacDinh, IsDangChon, NguoiTao)
        SELECT i.Id, i.DonViId, i.VaiTroId, 1,
               CASE WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI x WHERE x.TaiKhoanId = i.Id AND x.IsDangChon = 1) THEN 0 ELSE 1 END,
               'trigger'
        FROM inserted i
        WHERE i.DonViId IS NOT NULL
          AND EXISTS (SELECT 1 FROM dbo.DM_DONVI d WHERE d.Id = i.DonViId)
          AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m WHERE m.TaiKhoanId = i.Id AND m.DonViId = i.DonViId);

        UPDATE m SET IsMacDinh = CASE WHEN m.DonViId = i.DonViId THEN 1 ELSE 0 END
        FROM dbo.TAIKHOAN_DONVI m JOIN inserted i ON i.Id = m.TaiKhoanId
        WHERE i.DonViId IS NOT NULL
          AND m.IsMacDinh <> CASE WHEN m.DonViId = i.DonViId THEN 1 ELSE 0 END;
    END

    IF UPDATE(VaiTroId)
        UPDATE m SET VaiTroId = i.VaiTroId
        FROM dbo.TAIKHOAN_DONVI m JOIN inserted i ON i.Id = m.TaiKhoanId
        WHERE m.IsDangChon = 1 AND i.VaiTroId IS NOT NULL
          AND (m.VaiTroId IS NULL OR m.VaiTroId <> i.VaiTroId);
END
GO

/* 7. SP: danh sách đơn vị của tài khoản */
CREATE OR ALTER PROCEDURE dbo.sp_TAIKHOAN_DONVI_GetList
    @TaiKhoanId uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;
    SELECT m.Id, m.TaiKhoanId, m.DonViId, d.TenGoi AS TenDonVi,
           m.VaiTroId, v.TenGoi AS TenVaiTro,
           m.IsMacDinh, m.IsDangChon, m.IsXemTatCa, m.IsActived
    FROM dbo.TAIKHOAN_DONVI m
    JOIN dbo.DM_DONVI d ON d.Id = m.DonViId AND d.IsDeleted = 0
    LEFT JOIN dbo.VAITRO v ON v.Id = m.VaiTroId
    WHERE m.TaiKhoanId = @TaiKhoanId AND m.IsActived = 1
    ORDER BY m.IsMacDinh DESC, d.TenGoi;
END
GO

/* 8. SP: chuyển đơn vị đang làm việc (vai trò theo đơn vị đó) */
CREATE OR ALTER PROCEDURE dbo.sp_TAIKHOAN_DONVI_ChuyenDonVi
    @TaiKhoanId uniqueidentifier,
    @DonViId    uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m JOIN dbo.DM_DONVI d ON d.Id = m.DonViId AND d.IsDeleted = 0
                   WHERE m.TaiKhoanId = @TaiKhoanId AND m.DonViId = @DonViId AND m.IsActived = 1)
    BEGIN
        RAISERROR (N'Tài khoản không thuộc đơn vị này', 16, 1);
        RETURN;
    END
    BEGIN TRAN;
        UPDATE dbo.TAIKHOAN_DONVI
        SET IsDangChon = CASE WHEN DonViId = @DonViId THEN 1 ELSE 0 END
        WHERE TaiKhoanId = @TaiKhoanId
          AND IsDangChon <> CASE WHEN DonViId = @DonViId THEN 1 ELSE 0 END;

        UPDATE t SET VaiTroId = m.VaiTroId
        FROM dbo.TAIKHOAN t
        JOIN dbo.TAIKHOAN_DONVI m ON m.TaiKhoanId = t.Id AND m.DonViId = @DonViId
        WHERE t.Id = @TaiKhoanId AND m.VaiTroId IS NOT NULL
          AND (t.VaiTroId IS NULL OR t.VaiTroId <> m.VaiTroId);
    COMMIT;
    EXEC dbo.sp_TAIKHOAN_DONVI_GetList @TaiKhoanId = @TaiKhoanId;
END
GO

/* 9. SP: quản trị gán đơn vị khai thác cho tài khoản
      @Json = [{"DonViId":"...","VaiTroId":"...","IsXemTatCa":false}, ...]
      - Đơn vị gốc (TAIKHOAN.DonViId) luôn được giữ.
      - Người gọi có IsXemTatCa: gán mọi đơn vị, cấp được quyền xem tất cả.
      - Người gọi thường: chỉ thêm/sửa/gỡ trong các đơn vị mình đang thuộc,
        không đổi được cờ xem tất cả; đơn vị ngoài phạm vi giữ nguyên.
      - Tài khoản đích phải nhìn thấy được (RLS trên TAIKHOAN). */
CREATE OR ALTER PROCEDURE dbo.sp_TAIKHOAN_DONVI_Save
    @TaiKhoanId uniqueidentifier,
    @Json       nvarchar(max),
    @NguoiGoiId uniqueidentifier,
    @NguoiSua   varchar(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @goc uniqueidentifier, @vtGoc uniqueidentifier;
    SELECT @goc = DonViId, @vtGoc = VaiTroId FROM dbo.TAIKHOAN WHERE Id = @TaiKhoanId;
    IF @@ROWCOUNT = 0
    BEGIN
        RAISERROR (N'Không tìm thấy tài khoản trong đơn vị đang làm việc', 16, 1);
        RETURN;
    END

    DECLARE @tatCa bit = ISNULL((SELECT TOP (1) IsXemTatCa FROM dbo.TAIKHOAN_DONVI
                                 WHERE TaiKhoanId = @NguoiGoiId AND IsDangChon = 1 AND IsActived = 1), 0);

    -- Phạm vi người gọi được thao tác
    DECLARE @pv TABLE (DonViId uniqueidentifier PRIMARY KEY);
    IF @tatCa = 1
        INSERT @pv SELECT Id FROM dbo.DM_DONVI WHERE IsDeleted = 0;
    ELSE
        INSERT @pv SELECT DISTINCT DonViId FROM dbo.TAIKHOAN_DONVI WHERE TaiKhoanId = @NguoiGoiId AND IsActived = 1;

    DECLARE @ds TABLE (DonViId uniqueidentifier PRIMARY KEY, VaiTroId uniqueidentifier NULL, IsXemTatCa bit NOT NULL);
    INSERT @ds (DonViId, VaiTroId, IsXemTatCa)
    SELECT j.DonViId, MAX(CAST(j.VaiTroId AS varchar(36))), MAX(CAST(ISNULL(j.IsXemTatCa, 0) AS int))
    FROM OPENJSON(@Json) WITH (DonViId uniqueidentifier, VaiTroId uniqueidentifier, IsXemTatCa bit) j
    JOIN @pv p ON p.DonViId = j.DonViId
    WHERE j.DonViId IS NOT NULL
    GROUP BY j.DonViId;

    IF @goc IS NOT NULL AND EXISTS (SELECT 1 FROM @pv WHERE DonViId = @goc)
       AND NOT EXISTS (SELECT 1 FROM @ds WHERE DonViId = @goc)
        INSERT @ds VALUES (@goc, @vtGoc, 0);

    BEGIN TRAN;
        UPDATE m SET VaiTroId   = s.VaiTroId,
                     IsXemTatCa = CASE WHEN @tatCa = 1 THEN s.IsXemTatCa ELSE m.IsXemTatCa END,
                     IsActived  = 1, NgaySua = GETDATE(), NguoiSua = @NguoiSua
        FROM dbo.TAIKHOAN_DONVI m JOIN @ds s ON s.DonViId = m.DonViId
        WHERE m.TaiKhoanId = @TaiKhoanId;

        INSERT dbo.TAIKHOAN_DONVI (TaiKhoanId, DonViId, VaiTroId, IsXemTatCa, IsMacDinh, NguoiTao)
        SELECT @TaiKhoanId, s.DonViId, s.VaiTroId,
               CASE WHEN @tatCa = 1 THEN s.IsXemTatCa ELSE 0 END,
               CASE WHEN s.DonViId = @goc THEN 1 ELSE 0 END, @NguoiSua
        FROM @ds s
        WHERE NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI m WHERE m.TaiKhoanId = @TaiKhoanId AND m.DonViId = s.DonViId);

        UPDATE m SET IsActived = 0, IsDangChon = 0, NgaySua = GETDATE(), NguoiSua = @NguoiSua
        FROM dbo.TAIKHOAN_DONVI m
        JOIN @pv p ON p.DonViId = m.DonViId
        WHERE m.TaiKhoanId = @TaiKhoanId AND m.IsActived = 1
          AND (@goc IS NULL OR m.DonViId <> @goc)
          AND NOT EXISTS (SELECT 1 FROM @ds s WHERE s.DonViId = m.DonViId);

        IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN_DONVI WHERE TaiKhoanId = @TaiKhoanId AND IsDangChon = 1 AND IsActived = 1)
            UPDATE dbo.TAIKHOAN_DONVI SET IsDangChon = 1
            WHERE Id = (SELECT TOP (1) Id FROM dbo.TAIKHOAN_DONVI
                        WHERE TaiKhoanId = @TaiKhoanId AND IsActived = 1
                        ORDER BY CASE WHEN DonViId = @goc THEN 0 ELSE 1 END);
    COMMIT;
    EXEC dbo.sp_TAIKHOAN_DONVI_GetList @TaiKhoanId = @TaiKhoanId;
END
GO

/* 10. Bật chính sách RLS */
DECLARE @sql nvarchar(max) = N'', @t sysname;
DECLARE @bang TABLE (Ten sysname PRIMARY KEY, ChanGhi bit);
INSERT @bang VALUES
 ('DUAN_QUANLYDUAN',1), ('DUAN_QUANLYCONGVIEC',1), ('DUAN_QUANLYVANBAN',1), ('DUAN_CHIPHI_TUCHI',1),
 ('DUAN_HOSODUAN',1), ('DUAN_KEHOACH_CHIPHI',1), ('DANGKYLICHCONGTAC',1),
 ('TAICHINH_QUANLYTHU',1), ('TAICHINH_QUANLYCHI',1),
 ('DM_QUANLYDENGHITHANHTOAN',1), ('DM_QUANLYTAMUNG',1), ('DM_QUANLYTHANHTOANTAMUNG',1),
 ('QLBH_BANHANG',1), ('QLBH_PHIEUNHAP',1),
 -- DM_CHUDAUTU KHÔNG lọc (30/11/2026): khách hàng dùng chung mọi đơn vị/phân hệ (phase21). Cột DonViId vẫn có = đơn vị tạo, chỉ để thống kê.
 ('NS_NGHIPHEP',1), ('NS_LAMVIECTAINHA',1),
 -- bảng đã có DonViId từ trước: chỉ lọc khi đọc, không chặn ghi (form tự chọn đơn vị)
 ('THONGTINNHANSU',0), ('DM_PHONGBAN',0);

SELECT @sql = @sql
    + N', ADD FILTER PREDICATE dbo.fn_RLS_DonVi(DonViId) ON dbo.' + QUOTENAME(Ten)
    + CASE WHEN ChanGhi = 1 THEN N', ADD BLOCK PREDICATE dbo.fn_RLS_DonVi(DonViId) ON dbo.' + QUOTENAME(Ten) + N' AFTER INSERT' ELSE N'' END
FROM @bang
WHERE OBJECT_ID('dbo.' + Ten) IS NOT NULL AND COL_LENGTH('dbo.' + Ten, 'DonViId') IS NOT NULL;

SET @sql = N'CREATE SECURITY POLICY dbo.pol_DaDonVi '
         + N'ADD FILTER PREDICATE dbo.fn_RLS_TaiKhoan(Id) ON dbo.TAIKHOAN'
         + @sql + N' WITH (STATE = ON);';
EXEC (@sql);
GO

PRINT N'Đa đơn vị: đã cài xong.';
