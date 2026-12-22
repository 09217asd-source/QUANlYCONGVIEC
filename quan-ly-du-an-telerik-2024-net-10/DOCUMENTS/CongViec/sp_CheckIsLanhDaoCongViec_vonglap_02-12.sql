-- 02/12/2026: chặn vòng lặp quan hệ quản lý khi tìm cấp dưới (lỗi MAXRECURSION). Chạy DEV + PROD (giống hệt).

CREATE OR ALTER PROCEDURE [dbo].[sp_CheckIsLanhDaoCongViec]
(
    @iUserName NVARCHAR(256) = NULL,
    @iCongViecId UNIQUEIDENTIFIER = NULL
)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @LoginUserName NVARCHAR(256) = LTRIM(RTRIM(ISNULL(@iUserName, N'')));
    DECLARE @CurrentUserId UNIQUEIDENTIFIER = NULL;
    DECLARE @NguoiThucHienId UNIQUEIDENTIFIER = NULL;
    DECLARE @IsCEO BIT = 0;
    DECLARE @IsXacNhan BIT = 0;

    -- 1. CEO luôn có quyền xác nhận
    SET @IsCEO = CASE WHEN LOWER(@LoginUserName) = N'ceo' THEN 1 ELSE 0 END;

    IF (@IsCEO = 1)
    BEGIN
        SELECT CAST(1 AS BIT) AS isXacNhan;
        RETURN;
    END

    -- 2. Lấy user hiện tại
    SELECT TOP 1
        @CurrentUserId = TK.Id
    FROM dbo.TAIKHOAN TK
    WHERE TK.UserName = @LoginUserName
      AND ISNULL(TK.IsDeleted, 0) = 0;

    -- 3. Lấy người thực hiện của công việc
    SELECT TOP 1
        @NguoiThucHienId = C.NguoiThucHienId
    FROM dbo.DUAN_QUANLYCONGVIEC C
    WHERE C.Id = @iCongViecId
      AND ISNULL(C.IsDeleted, 0) = 0;

    IF (@CurrentUserId IS NULL OR @NguoiThucHienId IS NULL)
    BEGIN
        SELECT CAST(0 AS BIT) AS isXacNhan;
        RETURN;
    END

    /* 02/12/2026: CHẶN VÒNG LẶP quản lý (A quản lý B, B quản lý A…) — trước đây đệ quy vô hạn → lỗi «maximum recursion 100».
       Mỗi nhánh nhớ đường đi (DuongDi); gặp lại người đã đi qua thì dừng; tối đa 50 cấp. */
    ;WITH MANAGED_USERS AS
    (
        -- Nhân sự quản lý trực tiếp
        SELECT TK.Id, CAST('/' + CAST(TK.Id AS VARCHAR(36)) + '/' AS VARCHAR(MAX)) AS DuongDi, 0 AS Cap
        FROM dbo.TAIKHOAN TK
        WHERE TK.NguoiQuanLyId = @CurrentUserId
          AND ISNULL(TK.IsDeleted, 0) = 0

        UNION

        -- Nhân sự được ủy quyền quản lý
        SELECT UQ.TaiKhoanId, CAST('/' + CAST(UQ.TaiKhoanId AS VARCHAR(36)) + '/' AS VARCHAR(MAX)), 0
        FROM dbo.TAIKHOAN_NGUOIQUANLY UQ
        WHERE UQ.NguoiQuanLyId = @CurrentUserId
          AND ISNULL(UQ.IsDeleted, 0) = 0

        UNION ALL

        -- Đệ quy xuống cấp dưới tiếp theo
        SELECT TK2.Id, MU.DuongDi + CAST(TK2.Id AS VARCHAR(36)) + '/', MU.Cap + 1
        FROM dbo.TAIKHOAN TK2
        INNER JOIN MANAGED_USERS MU
            ON TK2.NguoiQuanLyId = MU.Id
        WHERE ISNULL(TK2.IsDeleted, 0) = 0
          AND MU.Cap < 50
          AND CHARINDEX('/' + CAST(TK2.Id AS VARCHAR(36)) + '/', MU.DuongDi) = 0
    )
    SELECT
        @IsXacNhan =
            CASE
                WHEN EXISTS
                (
                    SELECT 1
                    FROM
                    (
                        SELECT DISTINCT Id
                        FROM MANAGED_USERS
                    ) X
                    WHERE X.Id = @NguoiThucHienId
                )
                THEN 1
                ELSE 0
            END
    OPTION (MAXRECURSION 100);

    SELECT CAST(@IsXacNhan AS BIT) AS isXacNhan;
END
