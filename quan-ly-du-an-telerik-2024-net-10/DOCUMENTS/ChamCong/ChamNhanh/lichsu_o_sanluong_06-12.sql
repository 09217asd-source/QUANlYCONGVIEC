/* =====================================================================================
   06/12/2026 — LỊCH SỬ + PHỤC HỒI THEO Ô ở lưới sản lượng /ChamCongNhanSuChinhLy (GĐ2 còn thiếu)
   - Bảng CL_CHAMCONG_O_LS: mỗi lần lưu một ô (giờ, khối lượng, OT, thưởng thêm, nội dung, định mức…) ghi 1 dòng
     cũ → mới + người + giờ + nguồn. Ghi từ BE (ChamCongNhanSuChinhLyService.InsertOrUpdate, sau Commit) → mọi đường lưu
     (sửa tại ô, dán cột Excel, Ctrl+Z, phục hồi) đều có lịch sử; không trigger (bảng EF).
   - sp_CL_CHAMCONG_O_LS_Ghi  @iJson = [{DongId, ChamCongId, Truong, Cu, Moi}], @iNguoi, @iNguon
   - sp_CL_CHAMCONG_O_LS_Ds   @iJson = ["<Id dòng công việc>", …]  → JSON lịch sử (mới nhất trước, tối đa 500)
   Phục hồi = đặt lại giá trị cũ trên lưới → lưu bằng đường lưu sẵn có (ghi thêm 1 dòng lịch sử «Phục hồi»).
   Idempotent / CREATE OR ALTER. Không đụng dữ liệu chấm công / lương.
   Đã chạy: DEV 06/12/2026 · PROD 06/12/2026 (chủ dự án yêu cầu; md5 2 SP khớp DEV)
   Gỡ: DROP PROCEDURE dbo.sp_CL_CHAMCONG_O_LS_Ds; DROP PROCEDURE dbo.sp_CL_CHAMCONG_O_LS_Ghi; DROP TABLE dbo.CL_CHAMCONG_O_LS;
   ===================================================================================== */
IF OBJECT_ID('dbo.CL_CHAMCONG_O_LS', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.CL_CHAMCONG_O_LS (
        Id          BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_CL_CHAMCONG_O_LS PRIMARY KEY,
        DongId      UNIQUEIDENTIFIER NOT NULL,          -- CHAMCONGNHANSUCHINHLY_CONGVIEC.Id
        ChamCongId  UNIQUEIDENTIFIER NULL,              -- CHAMCONGNHANSUCHINHLY.Id
        Truong      VARCHAR(30)      NOT NULL,
        Cu          NVARCHAR(1000)   NULL,
        Moi         NVARCHAR(1000)   NULL,
        Nguoi       NVARCHAR(100)    NULL,
        Nguon       NVARCHAR(30)     NULL,              -- LUOI (sửa / dán / Ctrl+Z / phục hồi)
        ThoiGian    DATETIME2(0)     NOT NULL CONSTRAINT DF_CL_CHAMCONG_O_LS_TG DEFAULT SYSDATETIME()
    );
    CREATE INDEX IX_CL_CHAMCONG_O_LS_Dong ON dbo.CL_CHAMCONG_O_LS (DongId, Id DESC);
    CREATE INDEX IX_CL_CHAMCONG_O_LS_CC ON dbo.CL_CHAMCONG_O_LS (ChamCongId);
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMCONG_O_LS_Ghi
    @iJson  NVARCHAR(MAX),
    @iNguoi NVARCHAR(100) = NULL,
    @iNguon NVARCHAR(30)  = N'LUOI'
AS
BEGIN
    SET NOCOUNT ON;
    IF ISJSON(@iJson) <> 1 RETURN;
    INSERT dbo.CL_CHAMCONG_O_LS (DongId, ChamCongId, Truong, Cu, Moi, Nguoi, Nguon)
    SELECT j.DongId, j.ChamCongId, LEFT(j.Truong, 30), LEFT(j.Cu, 1000), LEFT(j.Moi, 1000), LEFT(@iNguoi, 100), LEFT(ISNULL(@iNguon, N'LUOI'), 30)
    FROM OPENJSON(@iJson) WITH (DongId UNIQUEIDENTIFIER '$.DongId', ChamCongId UNIQUEIDENTIFIER '$.ChamCongId',
                                Truong VARCHAR(60) '$.Truong', Cu NVARCHAR(2000) '$.Cu', Moi NVARCHAR(2000) '$.Moi') j
    WHERE j.DongId IS NOT NULL AND j.Truong IS NOT NULL AND ISNULL(j.Cu, N'\0') <> ISNULL(j.Moi, N'\0');
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMCONG_O_LS_Ds
    @iJson NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;
    IF ISJSON(@iJson) <> 1 BEGIN SELECT N'[]'; RETURN; END
    DECLARE @ids TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT @ids SELECT DISTINCT TRY_CAST([value] AS UNIQUEIDENTIFIER) FROM OPENJSON(@iJson) WHERE TRY_CAST([value] AS UNIQUEIDENTIFIER) IS NOT NULL;
    SELECT ISNULL((
        SELECT TOP (500)
            l.Id, CAST(l.DongId AS VARCHAR(36)) AS DongId, l.Truong, l.Cu, l.Moi, l.Nguoi, l.Nguon,
            CONVERT(VARCHAR(19), l.ThoiGian, 120) AS ThoiGian,
            ISNULL(tk.HoTen, l.Nguoi) AS TenNguoi, c.TenGoi AS CongViec
        FROM dbo.CL_CHAMCONG_O_LS l
        JOIN @ids i ON i.Id = l.DongId
        LEFT JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.Id = l.DongId
        LEFT JOIN dbo.DM_CONGVIEC c ON c.Id = v.CongViecId
        OUTER APPLY (SELECT TOP (1) LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))) AS HoTen FROM dbo.TAIKHOAN t WHERE t.UserName = l.Nguoi) tk
        ORDER BY l.Id DESC
        FOR JSON PATH), N'[]');
END
GO
