/* Phase 22b (30/11/2026) — SỬA LỖI CÓ SẴN: Cập nhật fix / Gửi lại test luôn báo "Bản ghi lỗi không ở trạng thái Sửa lỗi".
   Nguyên nhân: DUAN_QUANLYCONGVIEC_LOI.TrangThaiId là BIT (sp_QCV_Loi_TraLoiTest ghi 5 → lưu 1), nhưng SP kiểm quyền so TrangThaiId = 5.
   Sửa tối thiểu: đọc trạng thái từ TrangThaiXuLyId (cột các SP TraLoiTest/GuiLaiTest/PassTest đều ghi: 5 Sửa lỗi · 4 chờ test lại · 6 đạt),
   không có TrangThaiXuLyId thì giữ như cũ. Mọi điều kiện quyền khác giữ nguyên. Bản gốc: phase22b_sua_quyen_fix_loi_GOC_PROD.sql. */
CREATE OR ALTER PROCEDURE [dbo].[sp_QCV_KiemTraQuyenXuLyFixVaTest]
(
    @iUserName NVARCHAR(256),
    @iLoiId UNIQUEIDENTIFIER
)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @LoginUserName NVARCHAR(256) = LOWER(LTRIM(RTRIM(ISNULL(@iUserName, N''))));
    DECLARE @IsCEO BIT = CASE WHEN @LoginUserName = N'ceo' THEN 1 ELSE 0 END;

    DECLARE @TrangThaiId INT = NULL;
    DECLARE @NguoiSua NVARCHAR(256) = NULL;
    DECLARE @NgayFix DATETIME = NULL;
    DECLARE @SoGioFix FLOAT = NULL;

    DECLARE @CongViecId UNIQUEIDENTIFIER = NULL;
    DECLARE @ChiTietCongViecId UNIQUEIDENTIFIER = NULL;

    DECLARE @NguoiThucHienUserName NVARCHAR(256) = NULL;
    DECLARE @NguoiKiemTraUserName NVARCHAR(256) = NULL;

    DECLARE @IsManager BIT = 0;
    DECLARE @IsDelegateManager BIT = 0;
    DECLARE @IsNguoiSua BIT = 0;
    DECLARE @IsNguoiThucHien BIT = 0;

    DECLARE @CoDuLieuFix BIT = 0;
    DECLARE @CoQuyenFix BIT = 0;
    DECLARE @CoQuyenGuiLaiTest BIT = 0;

    ;WITH LOI_INFO AS
    (
        SELECT 
            L.Id,
            L.TrangThaiId, L.TrangThaiXuLyId,
            L.NguoiSua,
            L.NgayFix,
            L.SoGioFix,
            L.ChiTietCongViecId,
            CT.CongViecId,
            TKTH.UserName AS NguoiThucHienUserName,
            TKKT.UserName AS NguoiKiemTraUserName
        FROM DUAN_QUANLYCONGVIEC_LOI L
        INNER JOIN DUAN_QUANLYCONGVIEC_CHITIET CT ON CT.Id = L.ChiTietCongViecId
        INNER JOIN DUAN_QUANLYCONGVIEC C ON C.Id = CT.CongViecId
        LEFT JOIN TAIKHOAN TKTH ON TKTH.Id = C.NguoiThucHienId
        LEFT JOIN TAIKHOAN TKKT ON TKKT.Id = C.NguoiKiemTraId
        WHERE L.Id = @iLoiId
    )
    SELECT
        @TrangThaiId = CASE WHEN LI.TrangThaiXuLyId IS NOT NULL THEN LI.TrangThaiXuLyId ELSE LI.TrangThaiId END,  -- 30/11/2026: TrangThaiId là bit; trạng thái lỗi thật nằm ở TrangThaiXuLyId (5 = Sửa lỗi)
        @NguoiSua = LOWER(LTRIM(RTRIM(ISNULL(LI.NguoiSua, N'')))),
        @NgayFix = LI.NgayFix,
        @SoGioFix = ISNULL(LI.SoGioFix, 0),
        @CongViecId = LI.CongViecId,
        @ChiTietCongViecId = LI.ChiTietCongViecId,
        @NguoiThucHienUserName = LOWER(LTRIM(RTRIM(ISNULL(LI.NguoiThucHienUserName, N'')))),
        @NguoiKiemTraUserName = LOWER(LTRIM(RTRIM(ISNULL(LI.NguoiKiemTraUserName, N''))))
    FROM LOI_INFO LI;

    IF @CongViecId IS NULL
    BEGIN
        SELECT
            CAST(0 AS BIT) AS CoQuyenFix,
            CAST(0 AS BIT) AS CoQuyenGuiLaiTest,
            CAST(0 AS BIT) AS IsCEO,
            CAST(0 AS BIT) AS IsManager,
            CAST(0 AS BIT) AS IsDelegateManager,
            CAST(0 AS BIT) AS IsNguoiSua,
            CAST(0 AS BIT) AS IsNguoiThucHien,
            CAST(0 AS BIT) AS CoDuLieuFix,
            N'Không tìm thấy bản ghi lỗi.' AS Message;
        RETURN;
    END

    SET @IsNguoiSua =
        CASE
            WHEN @NguoiSua <> N'' AND @NguoiSua = @LoginUserName THEN 1
            ELSE 0
        END;

    SET @IsNguoiThucHien =
        CASE
            WHEN @NguoiThucHienUserName <> N'' AND @NguoiThucHienUserName = @LoginUserName THEN 1
            ELSE 0
        END;

    IF EXISTS
    (
        SELECT 1
        FROM DUAN_QUANLYCONGVIEC_LOI L
        INNER JOIN DUAN_QUANLYCONGVIEC_CHITIET CT ON CT.Id = L.ChiTietCongViecId
        INNER JOIN DUAN_QUANLYCONGVIEC C ON C.Id = CT.CongViecId
        INNER JOIN TAIKHOAN TK_LOGIN ON LOWER(TK_LOGIN.UserName) = @LoginUserName
        INNER JOIN TAIKHOAN TK_TH ON TK_TH.Id = C.NguoiThucHienId
        WHERE L.Id = @iLoiId
          AND TK_TH.NguoiQuanLyId = TK_LOGIN.Id
    )
    BEGIN
        SET @IsManager = 1;
    END

    IF EXISTS
    (
        SELECT 1
        FROM DUAN_QUANLYCONGVIEC_LOI L
        INNER JOIN DUAN_QUANLYCONGVIEC_CHITIET CT ON CT.Id = L.ChiTietCongViecId
        INNER JOIN DUAN_QUANLYCONGVIEC C ON C.Id = CT.CongViecId
        INNER JOIN TAIKHOAN TK_TH ON TK_TH.Id = C.NguoiThucHienId
        INNER JOIN TAIKHOAN_NGUOIQUANLY UQ ON UQ.TaiKhoanId = TK_TH.Id
        INNER JOIN TAIKHOAN TK_LOGIN ON TK_LOGIN.Id = UQ.NguoiQuanLyId
        WHERE L.Id = @iLoiId
          AND LOWER(TK_LOGIN.UserName) = @LoginUserName
    )
    BEGIN
        SET @IsDelegateManager = 1;
    END

    SET @CoDuLieuFix =
        CASE
            WHEN @NgayFix IS NOT NULL
              OR ISNULL(@SoGioFix, 0) > 0
              OR @NguoiSua <> N''
            THEN 1
            ELSE 0
        END;

    /* Chỉ xét quyền khi card lỗi đang ở cột 5 = Sửa lỗi */
    IF @TrangThaiId = 5
       AND (
            @IsCEO = 1
            OR @IsManager = 1
            OR @IsDelegateManager = 1
            OR @IsNguoiSua = 1
            OR @IsNguoiThucHien = 1
       )
    BEGIN
        SET @CoQuyenFix = 1;
    END

    /* Chỉ được gửi lại test khi đã có dữ liệu fix */
    IF @TrangThaiId = 5
       AND @CoDuLieuFix = 1
       AND (
            @IsCEO = 1
            OR @IsManager = 1
            OR @IsDelegateManager = 1
            OR @IsNguoiSua = 1
            OR @IsNguoiThucHien = 1
       )
    BEGIN
        SET @CoQuyenGuiLaiTest = 1;
    END

    SELECT
        @CoQuyenFix AS CoQuyenFix,
        @CoQuyenGuiLaiTest AS CoQuyenGuiLaiTest,
        @IsCEO AS IsCEO,
        @IsManager AS IsManager,
        @IsDelegateManager AS IsDelegateManager,
        @IsNguoiSua AS IsNguoiSua,
        @IsNguoiThucHien AS IsNguoiThucHien,
        @CoDuLieuFix AS CoDuLieuFix,
        CASE
            WHEN @TrangThaiId <> 5 THEN N'Bản ghi lỗi không ở trạng thái Sửa lỗi.'
            WHEN @CoQuyenFix = 0 THEN N'Bạn không có quyền thao tác.'
            WHEN @CoQuyenGuiLaiTest = 0 AND @CoDuLieuFix = 0 THEN N'Chưa có dữ liệu fix để gửi lại test.'
            ELSE N'Hợp lệ'
        END AS Message;
END
GO
