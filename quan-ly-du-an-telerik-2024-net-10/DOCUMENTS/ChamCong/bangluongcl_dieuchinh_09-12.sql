/* ===============================================================================================
   ĐIỀU CHỈNH TAY «Thành tiền» trên Bảng tiền công sản lượng dự án (BangLuongChinhLy) — 09/12/2026
   Chủ dự án: cho phép người có quyền SỬA điều chỉnh tổng ThanhTien từng người/kỳ, GIỮ bản gốc +
   lịch sử + phục hồi (nguyên tắc «linh hoạt nhưng kiểm soát»). Tháng ĐÃ CHỐT (có BANGLUONGCHINHLY)
   thì CHẶN điều chỉnh (phải mở khoá trước). Khoá theo (DuAnId, NoiLamViecId null-safe, Nam, Thang).
   Điều chỉnh được áp vào sp_BANGLUONGCHINHLY_GetListPaging (tệp riêng) khi tháng CHƯA chốt.

   TRẠNG THÁI: ĐÃ chạy DEV + PROD 09/12 (bảng + _LS + 4 SP tạo OK cả hai; test DEV lưu→đè / phục hồi→trả lại / chốt→chặn 54010 đều đạt; PROD smoke đọc OK).
   SP đè ThanhTien (sp_BANGLUONGCHINHLY_GetListPaging khối 6c): xem sp_BANGLUONGCHINHLY_GetListPaging_DIEUCHINH_09-12.sql (cùng thư mục).
   =============================================================================================== */

/* -------- 1. BẢNG CL_BANGLUONG_DIEUCHINH (một dòng hiệu lực / DuAn+NoiLamViec+NhanSu+Nam+Thang+ChiTieu) -------- */
IF OBJECT_ID('dbo.CL_BANGLUONG_DIEUCHINH', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.CL_BANGLUONG_DIEUCHINH
    (
        Id            uniqueidentifier NOT NULL CONSTRAINT PK_CL_BANGLUONG_DIEUCHINH PRIMARY KEY DEFAULT NEWID(),
        DuAnId        uniqueidentifier NOT NULL,
        NoiLamViecId  uniqueidentifier NULL,
        NhanSuId      uniqueidentifier NOT NULL,
        Nam           int NOT NULL,
        Thang         int NOT NULL,
        TenChiTieu    nvarchar(50) NOT NULL CONSTRAINT DF_CL_BLDC_ChiTieu DEFAULT N'ThanhTien',
        GiaTriGoc     decimal(18,2) NULL,
        GiaTriMoi     decimal(18,2) NULL,
        LyDo          nvarchar(500) NULL,
        NguoiSua      nvarchar(256) NULL,
        NgaySua       datetime NOT NULL CONSTRAINT DF_CL_BLDC_NgaySua DEFAULT GETDATE(),
        IsDeleted     bit NOT NULL CONSTRAINT DF_CL_BLDC_IsDeleted DEFAULT 0,
        NguoiPhucHoi  nvarchar(256) NULL,
        NgayPhucHoi   datetime NULL,
        SoLan         int NOT NULL CONSTRAINT DF_CL_BLDC_SoLan DEFAULT 1
    );
    CREATE INDEX IX_CL_BLDC_Ky ON dbo.CL_BANGLUONG_DIEUCHINH (DuAnId, NoiLamViecId, Nam, Thang, TenChiTieu, IsDeleted) INCLUDE (NhanSuId, GiaTriMoi);
END;

IF OBJECT_ID('dbo.CL_BANGLUONG_DIEUCHINH_LS', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.CL_BANGLUONG_DIEUCHINH_LS
    (
        Id          uniqueidentifier NOT NULL CONSTRAINT PK_CL_BANGLUONG_DIEUCHINH_LS PRIMARY KEY DEFAULT NEWID(),
        DieuChinhId uniqueidentifier NOT NULL,
        HanhDong    nvarchar(20) NOT NULL,          -- LUU / PHUCHOI
        GiaTriGoc   decimal(18,2) NULL,
        GiaTriMoi   decimal(18,2) NULL,
        LyDo        nvarchar(500) NULL,
        Nguoi       nvarchar(256) NULL,
        Ngay        datetime NOT NULL CONSTRAINT DF_CL_BLDC_LS_Ngay DEFAULT GETDATE()
    );
    CREATE INDEX IX_CL_BLDC_LS_DC ON dbo.CL_BANGLUONG_DIEUCHINH_LS (DieuChinhId, Ngay);
END;
GO

/* -------- 2. LƯU điều chỉnh (upsert + giữ bản gốc + ghi lịch sử) -------- */
CREATE OR ALTER PROCEDURE dbo.sp_CL_BangLuong_DieuChinh_Luu
    @iDuAnId uniqueidentifier,
    @iNoiLamViecId uniqueidentifier = NULL,
    @iNhanSuId uniqueidentifier,
    @iNam int,
    @iThang int,
    @iTenChiTieu nvarchar(50) = N'ThanhTien',
    @iGiaTriGoc decimal(18,2) = NULL,
    @iGiaTriMoi decimal(18,2) = NULL,
    @iLyDo nvarchar(500) = NULL,
    @iNguoi nvarchar(256) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @empty uniqueidentifier = '00000000-0000-0000-0000-000000000000';

    -- Chặn khi tháng đã chốt (giống điều kiện @iIsDieuChinh của sp_BANGLUONGCHINHLY_GetListPaging)
    IF EXISTS (SELECT 1 FROM dbo.BANGLUONGCHINHLY
               WHERE DuAnId = @iDuAnId
                 AND ISNULL(NoiLamViecId, @empty) = ISNULL(@iNoiLamViecId, @empty)
                 AND FORMAT(Thang, 'MM/yyyy') = FORMAT(DATEFROMPARTS(@iNam, @iThang, 1), 'MM/yyyy'))
        THROW 54010, N'Tháng đã chốt — mở khoá trước khi điều chỉnh tiền công.', 1;

    DECLARE @g uniqueidentifier, @goc decimal(18,2);
    SELECT TOP 1 @g = Id, @goc = GiaTriGoc
    FROM dbo.CL_BANGLUONG_DIEUCHINH
    WHERE DuAnId = @iDuAnId
      AND ISNULL(NoiLamViecId, @empty) = ISNULL(@iNoiLamViecId, @empty)
      AND NhanSuId = @iNhanSuId AND Nam = @iNam AND Thang = @iThang AND TenChiTieu = @iTenChiTieu
      AND ISNULL(IsDeleted, 0) = 0;

    IF @g IS NULL
    BEGIN
        SET @g = NEWID();
        INSERT INTO dbo.CL_BANGLUONG_DIEUCHINH
            (Id, DuAnId, NoiLamViecId, NhanSuId, Nam, Thang, TenChiTieu, GiaTriGoc, GiaTriMoi, LyDo, NguoiSua, NgaySua, IsDeleted, SoLan)
        VALUES
            (@g, @iDuAnId, @iNoiLamViecId, @iNhanSuId, @iNam, @iThang, @iTenChiTieu, @iGiaTriGoc, @iGiaTriMoi, @iLyDo, @iNguoi, GETDATE(), 0, 1);
    END
    ELSE
    BEGIN
        UPDATE dbo.CL_BANGLUONG_DIEUCHINH
           SET GiaTriMoi = @iGiaTriMoi,
               GiaTriGoc = ISNULL(GiaTriGoc, @iGiaTriGoc),   -- giữ bản gốc lần đầu
               LyDo = @iLyDo, NguoiSua = @iNguoi, NgaySua = GETDATE(), SoLan = SoLan + 1
         WHERE Id = @g;
    END

    INSERT INTO dbo.CL_BANGLUONG_DIEUCHINH_LS (Id, DieuChinhId, HanhDong, GiaTriGoc, GiaTriMoi, LyDo, Nguoi, Ngay)
    VALUES (NEWID(), @g, N'LUU', ISNULL(@goc, @iGiaTriGoc), @iGiaTriMoi, @iLyDo, @iNguoi, GETDATE());

    SELECT @g AS Id;
END;
GO

/* -------- 3. PHỤC HỒI (xoá mềm dòng điều chỉnh → về giá trị gốc tính lại) -------- */
CREATE OR ALTER PROCEDURE dbo.sp_CL_BangLuong_DieuChinh_PhucHoi
    @iDuAnId uniqueidentifier,
    @iNoiLamViecId uniqueidentifier = NULL,
    @iNhanSuId uniqueidentifier,
    @iNam int,
    @iThang int,
    @iTenChiTieu nvarchar(50) = N'ThanhTien',
    @iNguoi nvarchar(256) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @empty uniqueidentifier = '00000000-0000-0000-0000-000000000000';

    IF EXISTS (SELECT 1 FROM dbo.BANGLUONGCHINHLY
               WHERE DuAnId = @iDuAnId
                 AND ISNULL(NoiLamViecId, @empty) = ISNULL(@iNoiLamViecId, @empty)
                 AND FORMAT(Thang, 'MM/yyyy') = FORMAT(DATEFROMPARTS(@iNam, @iThang, 1), 'MM/yyyy'))
        THROW 54010, N'Tháng đã chốt — mở khoá trước khi phục hồi.', 1;

    DECLARE @ids TABLE (Id uniqueidentifier, GiaTriGoc decimal(18,2), GiaTriMoi decimal(18,2), LyDo nvarchar(500));

    UPDATE dbo.CL_BANGLUONG_DIEUCHINH
       SET IsDeleted = 1, NguoiPhucHoi = @iNguoi, NgayPhucHoi = GETDATE()
    OUTPUT inserted.Id, inserted.GiaTriGoc, inserted.GiaTriMoi, inserted.LyDo INTO @ids
     WHERE DuAnId = @iDuAnId
       AND ISNULL(NoiLamViecId, @empty) = ISNULL(@iNoiLamViecId, @empty)
       AND NhanSuId = @iNhanSuId AND Nam = @iNam AND Thang = @iThang AND TenChiTieu = @iTenChiTieu
       AND ISNULL(IsDeleted, 0) = 0;

    INSERT INTO dbo.CL_BANGLUONG_DIEUCHINH_LS (Id, DieuChinhId, HanhDong, GiaTriGoc, GiaTriMoi, LyDo, Nguoi, Ngay)
    SELECT NEWID(), Id, N'PHUCHOI', GiaTriGoc, GiaTriMoi, LyDo, @iNguoi, GETDATE() FROM @ids;

    SELECT COUNT(*) AS SoDong FROM @ids;
END;
GO

/* -------- 4. DANH SÁCH điều chỉnh đang hiệu lực của kỳ -------- */
CREATE OR ALTER PROCEDURE dbo.sp_CL_BangLuong_DieuChinh_DS
    @iDuAnId uniqueidentifier,
    @iNoiLamViecId uniqueidentifier = NULL,
    @iNam int,
    @iThang int,
    @iTenChiTieu nvarchar(50) = N'ThanhTien'
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @empty uniqueidentifier = '00000000-0000-0000-0000-000000000000';
    SELECT dc.NhanSuId, dc.GiaTriGoc, dc.GiaTriMoi, dc.LyDo, dc.NguoiSua, dc.NgaySua, dc.SoLan
    FROM dbo.CL_BANGLUONG_DIEUCHINH dc
    WHERE dc.DuAnId = @iDuAnId
      AND ISNULL(dc.NoiLamViecId, @empty) = ISNULL(@iNoiLamViecId, @empty)
      AND dc.Nam = @iNam AND dc.Thang = @iThang AND dc.TenChiTieu = @iTenChiTieu
      AND ISNULL(dc.IsDeleted, 0) = 0;
END;
GO

/* -------- 5. LỊCH SỬ điều chỉnh của một người/kỳ -------- */
CREATE OR ALTER PROCEDURE dbo.sp_CL_BangLuong_DieuChinh_LichSu
    @iDuAnId uniqueidentifier,
    @iNoiLamViecId uniqueidentifier = NULL,
    @iNhanSuId uniqueidentifier,
    @iNam int,
    @iThang int,
    @iTenChiTieu nvarchar(50) = N'ThanhTien'
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @empty uniqueidentifier = '00000000-0000-0000-0000-000000000000';
    SELECT ls.HanhDong, ls.GiaTriGoc, ls.GiaTriMoi, ls.LyDo, ls.Nguoi, ls.Ngay
    FROM dbo.CL_BANGLUONG_DIEUCHINH_LS ls
    INNER JOIN dbo.CL_BANGLUONG_DIEUCHINH dc ON dc.Id = ls.DieuChinhId
    WHERE dc.DuAnId = @iDuAnId
      AND ISNULL(dc.NoiLamViecId, @empty) = ISNULL(@iNoiLamViecId, @empty)
      AND dc.NhanSuId = @iNhanSuId AND dc.Nam = @iNam AND dc.Thang = @iThang AND dc.TenChiTieu = @iTenChiTieu
    ORDER BY ls.Ngay DESC;
END;
GO
