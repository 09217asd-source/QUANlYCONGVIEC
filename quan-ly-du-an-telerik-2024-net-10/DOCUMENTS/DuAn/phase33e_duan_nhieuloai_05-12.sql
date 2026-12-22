/* phase33e — 05/12/2026: MỘT DỰ ÁN CÓ NHIỀU LOẠI DỰ ÁN (chủ dự án: «Mỗi dự án có nhiều Loại dự án khác nhau»,
   «Mỗi dự án có tính chất công việc và tài liệu mẫu khác nhau»).
   - Giữ DUAN_QUANLYDUAN.LoaiDuAnId = LOẠI CHÍNH (mọi màn, lọc, báo cáo cũ không đổi).
   - Bảng mới DUAN_QUANLYDUAN_LOAIDUAN = các loại BỔ SUNG của dự án (không thuộc EF — BE đọc/ghi bằng ADO, không cần deploy BE trước).
   - fn_DUAN_CacLoaiDuAn(@DuAnId) = loại chính + loại bổ sung (một nguồn) → hồ sơ mẫu theo loại (MAU_LOAIDA) và biểu mẫu nghiệp vụ
     «[Loại]» khớp MỌI loại của dự án.
   - sp_DUAN_LoaiDuAn_Doc / _Luu: đọc / ghi danh sách loại bổ sung (ghi = thay cả danh sách, bỏ loại trùng loại chính); nhật ký ai/khi trong cột.
   Trạng thái: ĐÃ CHẠY DEV + PROD 05/12 (PROD theo lệnh «Chạy PROD phase33d và phase33e»); md5 OBJECT_DEFINITION DEV = PROD: fn C493BFC1…, Doc 9D6A6C93…, Luu ABA1DCC3…; bảng khớp; PROD 124/200 dự án có loại chính, 0 loại bổ sung.
   Phục hồi: DROP PROCEDURE dbo.sp_DUAN_LoaiDuAn_Luu, dbo.sp_DUAN_LoaiDuAn_Doc; DROP FUNCTION dbo.fn_DUAN_CacLoaiDuAn; DROP TABLE dbo.DUAN_QUANLYDUAN_LOAIDUAN; */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
IF OBJECT_ID('dbo.DUAN_QUANLYDUAN_LOAIDUAN', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.DUAN_QUANLYDUAN_LOAIDUAN (
        DuAnId     uniqueidentifier NOT NULL,     -- DUAN_QUANLYDUAN.Id
        LoaiDuAnId uniqueidentifier NOT NULL,     -- DM_LOAIDUAN.Id (loại bổ sung, khác loại chính)
        NgayTao    datetime         NOT NULL CONSTRAINT DF_DUAN_QLDA_LOAIDUAN_NgayTao DEFAULT GETDATE(),
        NguoiTao   nvarchar(256)    NULL,
        CONSTRAINT PK_DUAN_QUANLYDUAN_LOAIDUAN PRIMARY KEY (DuAnId, LoaiDuAnId)
    );
    CREATE INDEX IX_DUAN_QLDA_LOAIDUAN_Loai ON dbo.DUAN_QUANLYDUAN_LOAIDUAN (LoaiDuAnId);
END
GO
CREATE OR ALTER FUNCTION dbo.fn_DUAN_CacLoaiDuAn (@DuAnId uniqueidentifier)
RETURNS TABLE
AS RETURN
    SELECT x.LoaiDuAnId, ld.TenGoi, ld.Ma, MAX(x.LaChinh) LaChinh
    FROM (SELECT d.LoaiDuAnId, 1 LaChinh FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DuAnId AND d.LoaiDuAnId IS NOT NULL
          UNION ALL
          SELECT l.LoaiDuAnId, 0 FROM dbo.DUAN_QUANLYDUAN_LOAIDUAN l WHERE l.DuAnId = @DuAnId) x
    JOIN dbo.DM_LOAIDUAN ld ON ld.Id = x.LoaiDuAnId AND ISNULL(ld.IsDeleted, 0) = 0
    GROUP BY x.LoaiDuAnId, ld.TenGoi, ld.Ma;
GO
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_LoaiDuAn_Doc @DuAnId uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;
    -- mọi loại trong danh mục + đánh dấu loại chính / loại bổ sung của dự án
    SELECT ld.Id, ld.Ma, ld.TenGoi,
           CASE WHEN d.LoaiDuAnId = ld.Id THEN 1 ELSE 0 END LaChinh,
           CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_LOAIDUAN l WHERE l.DuAnId = @DuAnId AND l.LoaiDuAnId = ld.Id) THEN 1 ELSE 0 END LaBoSung
    FROM dbo.DM_LOAIDUAN ld
    OUTER APPLY (SELECT TOP 1 LoaiDuAnId FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId) d
    WHERE ISNULL(ld.IsDeleted, 0) = 0
    ORDER BY ld.TenGoi;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_LoaiDuAn_Luu @DuAnId uniqueidentifier, @Ds nvarchar(max), @NguoiTao nvarchar(256) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId AND IsDeleted = 0) THROW 51331, N'Dự án không còn tồn tại.', 1;
    DECLARE @moi TABLE (LoaiDuAnId uniqueidentifier PRIMARY KEY);
    INSERT @moi SELECT DISTINCT ld.Id FROM STRING_SPLIT(ISNULL(@Ds, N''), ',') s
        JOIN dbo.DM_LOAIDUAN ld ON ld.Id = TRY_CAST(LTRIM(RTRIM(s.value)) AS uniqueidentifier) AND ISNULL(ld.IsDeleted, 0) = 0
        WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN d WHERE d.Id = @DuAnId AND d.LoaiDuAnId = ld.Id);   -- loại chính không lưu lại
    DELETE l FROM dbo.DUAN_QUANLYDUAN_LOAIDUAN l WHERE l.DuAnId = @DuAnId AND NOT EXISTS (SELECT 1 FROM @moi m WHERE m.LoaiDuAnId = l.LoaiDuAnId);
    INSERT dbo.DUAN_QUANLYDUAN_LOAIDUAN (DuAnId, LoaiDuAnId, NguoiTao)
        SELECT @DuAnId, m.LoaiDuAnId, @NguoiTao FROM @moi m WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_LOAIDUAN l WHERE l.DuAnId = @DuAnId AND l.LoaiDuAnId = m.LoaiDuAnId);
    SELECT LoaiDuAnId, TenGoi, LaChinh FROM dbo.fn_DUAN_CacLoaiDuAn(@DuAnId) ORDER BY LaChinh DESC, TenGoi;
END
GO
