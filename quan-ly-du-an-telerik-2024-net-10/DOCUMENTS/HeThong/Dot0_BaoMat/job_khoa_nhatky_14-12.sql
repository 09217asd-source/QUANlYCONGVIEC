-- =============================================
-- Đợt 0 (14/12/2026) — Job nền: một máy chạy một lúc (sp_getapplock trong C# REPONSITORY.HETHONG.KhoaJob) + NHẬT KÝ từng lần chạy.
-- Bảng HT_JOB_NHATKY (chỉ thêm, không đụng bảng EF) + sp_HT_Job_Ghi (ghi bắt đầu / kết thúc, tự dọn > 60 ngày mỗi ngày một lần)
-- + sp_HT_Job_TongHop (lần chạy cuối / lỗi 24 giờ mỗi job — cho trang «Sức khoẻ hệ thống» Đợt 1).
-- Thiếu bảng / thủ tục (BE deploy trước SQL) → C# bỏ qua ghi nhật ký, job vẫn chạy.
-- CREATE OR ALTER, idempotent. ĐÃ CHẠY: DEV 14/12 ✓ · PROD 14/12 ✓ (md5 khớp)
-- =============================================
IF OBJECT_ID('dbo.HT_JOB_NHATKY') IS NULL
BEGIN
    CREATE TABLE dbo.HT_JOB_NHATKY (
        Id        BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_HT_JOB_NHATKY PRIMARY KEY,
        Ten       VARCHAR(100)   NOT NULL,
        May       NVARCHAR(100)  NULL,
        BatDau    DATETIME2(0)   NOT NULL CONSTRAINT DF_HT_JOB_NHATKY_BatDau DEFAULT SYSDATETIME(),
        KetThuc   DATETIME2(0)   NULL,
        KetQua    VARCHAR(10)    NOT NULL CONSTRAINT DF_HT_JOB_NHATKY_KetQua DEFAULT 'DANGCHAY',   -- DANGCHAY / XONG / LOI
        ThongDiep NVARCHAR(2000) NULL
    );
    CREATE INDEX IX_HT_JOB_NHATKY_Ten ON dbo.HT_JOB_NHATKY (Ten, BatDau DESC);
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_HT_Job_Ghi
    @iLenh      VARCHAR(10),          -- BATDAU / XONG / LOI
    @iId        BIGINT = NULL,
    @iTen       VARCHAR(100) = NULL,
    @iMay       NVARCHAR(100) = NULL,
    @iThongDiep NVARCHAR(2000) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @iLenh = 'BATDAU'
    BEGIN
        -- dọn nhật ký cũ hơn 60 ngày, mỗi ngày tối đa một lần (lần ghi đầu tiên trong ngày)
        IF NOT EXISTS (SELECT 1 FROM dbo.HT_JOB_NHATKY WHERE BatDau >= CAST(GETDATE() AS DATE))
            DELETE TOP (50000) FROM dbo.HT_JOB_NHATKY WHERE BatDau < DATEADD(DAY, -60, GETDATE());
        -- lần trước cùng job còn «DANGCHAY» quá 6 giờ (máy chủ tắt giữa chừng) → đánh dấu bỏ dở
        UPDATE dbo.HT_JOB_NHATKY SET KetQua = 'LOI', KetThuc = SYSDATETIME(), ThongDiep = N'Bỏ dở (máy chủ dừng giữa chừng)'
        WHERE Ten = @iTen AND KetQua = 'DANGCHAY' AND BatDau < DATEADD(HOUR, -6, SYSDATETIME());
        INSERT dbo.HT_JOB_NHATKY (Ten, May) VALUES (@iTen, @iMay);
        SELECT CAST(SCOPE_IDENTITY() AS BIGINT) AS Id;
        RETURN;
    END
    UPDATE dbo.HT_JOB_NHATKY
       SET KetThuc = SYSDATETIME(), KetQua = CASE WHEN @iLenh = 'LOI' THEN 'LOI' ELSE 'XONG' END,
           ThongDiep = LEFT(@iThongDiep, 2000)
     WHERE Id = @iId;
    SELECT @iId AS Id;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_HT_Job_TongHop
AS
BEGIN
    SET NOCOUNT ON;
    SELECT j.Ten,
           LanCuoi     = MAX(j.BatDau),
           MayCuoi     = (SELECT TOP 1 May FROM dbo.HT_JOB_NHATKY x WHERE x.Ten = j.Ten ORDER BY x.BatDau DESC),
           KetQuaCuoi  = (SELECT TOP 1 KetQua FROM dbo.HT_JOB_NHATKY x WHERE x.Ten = j.Ten ORDER BY x.BatDau DESC),
           LoiCuoi     = (SELECT TOP 1 ThongDiep FROM dbo.HT_JOB_NHATKY x WHERE x.Ten = j.Ten AND x.KetQua = 'LOI' ORDER BY x.BatDau DESC),
           SoLan24h    = SUM(CASE WHEN j.BatDau >= DATEADD(HOUR, -24, SYSDATETIME()) THEN 1 ELSE 0 END),
           SoLoi24h    = SUM(CASE WHEN j.BatDau >= DATEADD(HOUR, -24, SYSDATETIME()) AND j.KetQua = 'LOI' THEN 1 ELSE 0 END),
           GiayTB24h   = AVG(CASE WHEN j.BatDau >= DATEADD(HOUR, -24, SYSDATETIME()) AND j.KetThuc IS NOT NULL THEN DATEDIFF(SECOND, j.BatDau, j.KetThuc) END)
    FROM dbo.HT_JOB_NHATKY j
    GROUP BY j.Ten
    ORDER BY j.Ten;
END
GO
