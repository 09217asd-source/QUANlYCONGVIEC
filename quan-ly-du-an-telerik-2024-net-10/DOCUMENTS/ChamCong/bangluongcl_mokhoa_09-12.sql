/* ===============================================================================================
   MỞ KHOÁ (gỡ chốt) Bảng tiền công sản lượng dự án — 09/12/2026
   Chủ dự án: chốt = quyền DUYỆT → mở khoá cũng chỉ người có quyền DUYỆT (đối xứng) + GHI LỊCH SỬ.
   Mở khoá = xoá ảnh chụp chốt (BANGLUONGCHINHLY) của 1 dự án · nơi làm việc · tháng → tháng về
   trạng thái CHƯA chốt (sp_BANGLUONGCHINHLY_GetListPaging tính lại trực tiếp từ chấm công/sản lượng).
   Trước khi xoá, LƯU ảnh chụp các dòng bị gỡ vào CL_BANGLUONG_CHOT_LS (JSON) để audit + phục hồi.

   TRẠNG THÁI: ĐÃ chạy DEV 09/12 (bảng + SP tạo OK; test chốt giả→mở khoá gỡ hết + ghi log ảnh chụp, mở lại khi chưa chốt→chặn 54020). CHƯA chạy PROD.
   =============================================================================================== */

/* -------- 1. BẢNG LỊCH SỬ MỞ KHOÁ CHỐT -------- */
IF OBJECT_ID('dbo.CL_BANGLUONG_CHOT_LS', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.CL_BANGLUONG_CHOT_LS
    (
        Id           uniqueidentifier NOT NULL CONSTRAINT PK_CL_BANGLUONG_CHOT_LS PRIMARY KEY DEFAULT NEWID(),
        DuAnId       uniqueidentifier NULL,
        NoiLamViecId uniqueidentifier NULL,
        Thang        datetime NULL,
        HanhDong     nvarchar(20) NOT NULL,          -- MOKHOA
        SoDong       int NOT NULL DEFAULT 0,
        DuLieuJson   nvarchar(max) NULL,             -- ảnh chụp các dòng BANGLUONGCHINHLY bị gỡ (để phục hồi/audit)
        LyDo         nvarchar(500) NULL,
        Nguoi        nvarchar(256) NULL,
        Ngay         datetime NOT NULL CONSTRAINT DF_CL_BLCHOT_LS_Ngay DEFAULT GETDATE()
    );
    CREATE INDEX IX_CL_BLCHOT_LS_Ky ON dbo.CL_BANGLUONG_CHOT_LS (DuAnId, NoiLamViecId, Thang, Ngay);
END;
GO

/* -------- 2. MỞ KHOÁ: lưu ảnh chụp → xoá chốt tháng -------- */
CREATE OR ALTER PROCEDURE dbo.sp_CL_BangLuong_MoKhoa
    @iDuAnId uniqueidentifier,
    @iNoiLamViecId uniqueidentifier = NULL,
    @iThang date,
    @iLyDo nvarchar(500) = NULL,
    @iNguoi nvarchar(256) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @empty uniqueidentifier = '00000000-0000-0000-0000-000000000000';
    DECLARE @tuNgay date = DATEFROMPARTS(YEAR(@iThang), MONTH(@iThang), 1);
    DECLARE @denNgay date = DATEADD(MONTH, 1, @tuNgay);

    -- các dòng chốt của kỳ
    ;WITH C AS
    (
        SELECT * FROM dbo.BANGLUONGCHINHLY
        WHERE DuAnId = @iDuAnId
          AND ISNULL(NoiLamViecId, @empty) = ISNULL(@iNoiLamViecId, @empty)
          AND Thang >= @tuNgay AND Thang < @denNgay
    )
    SELECT * INTO #C FROM C;

    DECLARE @so int = (SELECT COUNT(*) FROM #C);
    IF @so = 0
    BEGIN
        THROW 54020, N'Tháng chưa chốt (không có dữ liệu để mở khoá).', 1;
    END

    -- ảnh chụp JSON để audit + phục hồi
    DECLARE @json nvarchar(max) = (SELECT * FROM #C FOR JSON AUTO);

    INSERT INTO dbo.CL_BANGLUONG_CHOT_LS (Id, DuAnId, NoiLamViecId, Thang, HanhDong, SoDong, DuLieuJson, LyDo, Nguoi, Ngay)
    VALUES (NEWID(), @iDuAnId, @iNoiLamViecId, @tuNgay, N'MOKHOA', @so, @json, @iLyDo, @iNguoi, GETDATE());

    -- gỡ chốt
    DELETE bl
    FROM dbo.BANGLUONGCHINHLY bl
    WHERE bl.DuAnId = @iDuAnId
      AND ISNULL(bl.NoiLamViecId, @empty) = ISNULL(@iNoiLamViecId, @empty)
      AND bl.Thang >= @tuNgay AND bl.Thang < @denNgay;

    DROP TABLE #C;
    SELECT @so AS SoDong;
END;
GO
