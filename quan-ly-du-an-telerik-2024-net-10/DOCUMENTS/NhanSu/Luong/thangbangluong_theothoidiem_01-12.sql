/* 01/12/2026 — THANG BẢNG LƯƠNG ÁP DỤNG CHUNG THEO THỜI GIAN (sheet THANG BẢNG LƯƠNG TỪ 1.1.26).
   HR_DM_THANGBANG_LUONG_PHIENBAN: mỗi vị trí việc làm (VTVL) × áp dụng từ ngày: Hệ số bậc 1, mức tăng mỗi bậc, số bậc
     → hệ số bậc n = Bậc 1 × (1 + mức tăng)^(n−1); mức lương = hệ số × mức lương cơ sở có hiệu lực tại ngày đó.
   Thang thay đổi → thêm phiên bản mới từ ngày áp dụng (sp_HR_ThangBangLuong_CapNhat, sửa ngay trên sheet «Thang bảng lương» của Sổ lương),
   phiên bản trước tự khép; xem / tính ngày nào thì lấy đúng phiên bản của ngày đó. Khởi tạo: phiên bản hiện hành từ 01/01/2026.
   Giống nhau PROD + DEV. */
IF OBJECT_ID('dbo.HR_DM_THANGBANG_LUONG_PHIENBAN', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.HR_DM_THANGBANG_LUONG_PHIENBAN
    (
        Id            UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_HR_DM_THANGBANG_LUONG_PHIENBAN PRIMARY KEY DEFAULT NEWID(),
        VTVLId        UNIQUEIDENTIFIER NOT NULL,
        TuNgay        DATE NOT NULL,
        DenNgay       DATE NULL,
        Bac1          DECIMAL(18,4) NOT NULL,
        MucTangMoiBac DECIMAL(18,4) NOT NULL,
        SoBacLuong    INT NOT NULL,
        GhiChu        NVARCHAR(500) NULL,
        NguoiTao      NVARCHAR(256) NULL,
        NgayTao       DATETIME NOT NULL DEFAULT GETDATE(),
        IsDeleted     BIT NOT NULL DEFAULT 0
    );
    CREATE INDEX IX_HR_DM_THANGBANG_LUONG_PHIENBAN ON dbo.HR_DM_THANGBANG_LUONG_PHIENBAN (VTVLId, TuNgay) WHERE IsDeleted = 0;
    INSERT dbo.HR_DM_THANGBANG_LUONG_PHIENBAN (VTVLId, TuNgay, Bac1, MucTangMoiBac, SoBacLuong, GhiChu, NguoiTao)
    SELECT Id, '2026-01-01', ISNULL(Bac1, 1), ISNULL(MucTangMoiBac, 0), ISNULL(NULLIF(SoBacLuong, 0), 9), N'Thang bảng lương áp dụng từ 01/01/2026', N'khoitao'
    FROM dbo.HR_DM_THANGBANG_LUONG_VTVL WHERE ISNULL(IsDeleted, 0) = 0;
END
GO
-- [01/12] «% tăng từ bậc 3» (tuỳ chọn) của phiên bản thang + hàm hệ số dùng chung (không làm tròn)
IF COL_LENGTH('dbo.HR_DM_THANGBANG_LUONG_PHIENBAN', 'MucTangTuBac3') IS NULL ALTER TABLE dbo.HR_DM_THANGBANG_LUONG_PHIENBAN ADD MucTangTuBac3 DECIMAL(18,4) NULL;
GO
CREATE OR ALTER FUNCTION dbo.fn_HR_HeSoThang (@Bac1 DECIMAL(18,4), @Tang DECIMAL(18,4), @Tang3 DECIMAL(18,4), @Bac INT) RETURNS FLOAT
AS
BEGIN
    DECLARE @b INT = CASE WHEN ISNULL(@Bac, 1) < 1 THEN 1 ELSE @Bac END;
    RETURN CASE WHEN @Tang3 IS NULL OR @b <= 2 THEN CAST(@Bac1 AS FLOAT) * POWER(1 + CAST(@Tang AS FLOAT), @b - 1)
                ELSE CAST(@Bac1 AS FLOAT) * (1 + CAST(@Tang AS FLOAT)) * POWER(1 + CAST(@Tang3 AS FLOAT), @b - 2) END;
END
GO
CREATE OR ALTER PROCEDURE [dbo].[sp_HR_ThangBangLuong_GetDetail]
(
    @iNgayApDung DATE = NULL
)
AS
BEGIN
    SET NOCOUNT ON;

    IF @iNgayApDung IS NULL
    BEGIN
        SET @iNgayApDung = CONVERT(DATE, GETDATE());
    END;

    DECLARE
        @MucLuongCoSoId UNIQUEIDENTIFIER = NULL,
        @TuNgay DATE = NULL,
        @DenNgay DATE = NULL,
        @MucLuongCoSo DECIMAL(18,2) = 0,
        @CanCuPhapLy NVARCHAR(255) = NULL,
        @GhiChu NVARCHAR(1000) = NULL;

    /*
     * Lấy mức lương cơ sở có hiệu lực tại ngày được chọn.
     *
     * @iNgayApDung: ngày tra cứu.
     * @TuNgay, @DenNgay: khoảng hiệu lực của bản ghi tìm thấy.
     */
    SELECT TOP (1)
        @MucLuongCoSoId = MLCS.Id,
        @TuNgay = CONVERT(DATE, MLCS.TuNgay),
        @DenNgay = CONVERT(DATE, MLCS.DenNgay),
        @MucLuongCoSo = ISNULL(MLCS.MucLuongCoSo, 0),
        @CanCuPhapLy = MLCS.CanCuPhapLy,
        @GhiChu = MLCS.GhiChu
    FROM dbo.HR_DM_MUCLUONG_COSO MLCS
    WHERE ISNULL(MLCS.IsDeleted, 0) = 0
      AND ISNULL(MLCS.IsActived, 1) = 1
      AND CONVERT(DATE, MLCS.TuNgay) <= @iNgayApDung
      AND
      (
          MLCS.DenNgay IS NULL
          OR CONVERT(DATE, MLCS.DenNgay) >= @iNgayApDung
      )
    ORDER BY
        CONVERT(DATE, MLCS.TuNgay) DESC,
        MLCS.NgayTao DESC;

    ;WITH N AS
    (
        SELECT 1 AS ThuTuBac

        UNION ALL

        SELECT ThuTuBac + 1
        FROM N
        WHERE ThuTuBac < 9
    ),
    CHUCVU AS
    (
        SELECT
            CV.ThangBangLuongVTVLId,
            CAST(COUNT(1) AS INT) AS SoLuongChucVu,
            ISNULL
            (
                STUFF
                (
                    (
                        SELECT N', ' + CV2.TenChucVu
                        FROM dbo.DM_CHUCVU CV2
                        WHERE CV2.ThangBangLuongVTVLId =
                              CV.ThangBangLuongVTVLId
                          AND ISNULL(CV2.IsDeleted, 0) = 0
                        ORDER BY
                            CV2.CapDo,
                            CV2.TenChucVu
                        FOR XML PATH(''), TYPE
                    ).value('.', 'NVARCHAR(MAX)'),
                    1,
                    2,
                    N''
                ),
                N''
            ) AS DanhSachChucVu
        FROM dbo.DM_CHUCVU CV
        WHERE ISNULL(CV.IsDeleted, 0) = 0
          AND CV.ThangBangLuongVTVLId IS NOT NULL
        GROUP BY CV.ThangBangLuongVTVLId
    ),
    DATA_SRC AS
    (
        SELECT
            CAST
            (
                DENSE_RANK() OVER
                (
                    ORDER BY
                        ISNULL(V.ThuTu, 0),
                        V.TenVTVL
                )
                AS INT
            ) AS STT,

            V.Id AS VTVLId,
            V.MaVTVL,
            V.TenVTVL,

            CAST
            (
                COALESCE(PB.Bac1, V.Bac1, 1.00)
                AS DECIMAL(18,4)
            ) AS Bac1,

            CAST
            (
                COALESCE(PB.MucTangMoiBac, V.MucTangMoiBac, 0)
                AS DECIMAL(18,4)
            ) AS MucTangMoiBac,

            CAST
            (
                COALESCE(NULLIF(PB.SoBacLuong, 0), NULLIF(V.SoBacLuong, 0), 9)
                AS INT
            ) AS SoBacLuong,

            ISNULL(CV.SoLuongChucVu, 0)
                AS SoLuongChucVu,

            ISNULL(CV.DanhSachChucVu, N'')
                AS DanhSachChucVu,

            N.ThuTuBac,

            -- [01/12] khớp file «THANG BẢNG LƯƠNG TỪ 1.1.26»: hệ số = Bậc 1 × (1+tăng)^(n−1); thang có «% tăng từ bậc 3» (Tập sự / LĐPT: 3% rồi 5%)
            --          → bậc n ≥ 3 = Bậc 1 × (1+tăng) × (1+tăng từ bậc 3)^(n−2). Hiển thị 4 chữ số; MỨC LƯƠNG tính từ hệ số CHƯA làm tròn (như file).
            dbo.fn_HR_HeSoThang(COALESCE(PB.Bac1, V.Bac1, 1.00), COALESCE(PB.MucTangMoiBac, V.MucTangMoiBac, 0), PB.MucTangTuBac3, N.ThuTuBac) AS HeSoChuan,
            CAST(ROUND(dbo.fn_HR_HeSoThang(COALESCE(PB.Bac1, V.Bac1, 1.00), COALESCE(PB.MucTangMoiBac, V.MucTangMoiBac, 0), PB.MucTangTuBac3, N.ThuTuBac), 4) AS DECIMAL(18,4)) AS HeSoLuong,
            PB.MucTangTuBac3
        FROM dbo.HR_DM_THANGBANG_LUONG_VTVL V
        -- [01/12] phiên bản thang có hiệu lực tại @iNgayApDung (HR_DM_THANGBANG_LUONG_PHIENBAN); chưa có thì dùng giá trị hiện hành của VTVL
        OUTER APPLY (SELECT TOP 1 P.Bac1, P.MucTangMoiBac, P.SoBacLuong, P.TuNgay AS PB_TuNgay, P.MucTangTuBac3 FROM dbo.HR_DM_THANGBANG_LUONG_PHIENBAN P
                     WHERE P.VTVLId = V.Id AND P.IsDeleted = 0 AND P.TuNgay <= @iNgayApDung ORDER BY P.TuNgay DESC) PB
        LEFT JOIN CHUCVU CV
            ON CV.ThangBangLuongVTVLId = V.Id
        INNER JOIN N
            ON N.ThuTuBac <=
               CAST
               (
                   COALESCE(NULLIF(PB.SoBacLuong, 0), NULLIF(V.SoBacLuong, 0), 9)
                   AS INT
               )
        WHERE ISNULL(V.IsDeleted, 0) = 0
          AND ISNULL(V.IsActived, 1) = 1
    )
    SELECT
        /*
         * Ngày do người dùng chọn.
         */
        @iNgayApDung AS NgayApDung,

        /*
         * Thông tin mức lương cơ sở có hiệu lực tại NgayApDung.
         */
        @MucLuongCoSoId AS MucLuongCoSoId,
        @TuNgay AS TuNgay,
        @DenNgay AS DenNgay,
        @MucLuongCoSo AS MucLuongCoSo,
        @CanCuPhapLy AS CanCuPhapLy,
        @GhiChu AS GhiChu,

        STT,
        VTVLId,
        MaVTVL,
        TenVTVL,

        Bac1,
        MucTangMoiBac,
        SoBacLuong,

        SoLuongChucVu,
        DanhSachChucVu,

        CAST(NULL AS UNIQUEIDENTIFIER) AS BacId,

        N'Bậc ' +
        CAST(ThuTuBac AS NVARCHAR(10))
            AS TenBac,

        CAST(ThuTuBac AS INT)
            AS ThuTuBac,

        HeSoLuong,
        MucTangTuBac3,

        CAST
        (
            ROUND
            (
                @MucLuongCoSo * HeSoChuan,
                0
            )
            AS DECIMAL(18,2)
        ) AS MucLuong
    FROM DATA_SRC
    ORDER BY
        STT,
        ThuTuBac
    OPTION (MAXRECURSION 100);
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_ThangBangLuong_CapNhat
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @V UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@ThamSo, '$.VTVLId') AS UNIQUEIDENTIFIER), @Tu DATE = TRY_CAST(JSON_VALUE(@ThamSo, '$.TuNgay') AS DATE),
            @B1 DECIMAL(18,4) = TRY_CAST(JSON_VALUE(@ThamSo, '$.Bac1') AS DECIMAL(18,4)), @R DECIMAL(18,4) = TRY_CAST(JSON_VALUE(@ThamSo, '$.MucTangMoiBac') AS DECIMAL(18,4)),
            @N INT = TRY_CAST(JSON_VALUE(@ThamSo, '$.SoBacLuong') AS INT), @GC NVARCHAR(500) = JSON_VALUE(@ThamSo, '$.GhiChu');
    IF @V IS NULL OR @Tu IS NULL OR ISNULL(@B1, 0) <= 0 OR @R IS NULL OR @R < 0 OR ISNULL(@N, 0) NOT BETWEEN 1 AND 20
        THROW 50001, N'Nhập vị trí, ngày áp dụng, hệ số bậc 1 (> 0), mức tăng mỗi bậc (≥ 0) và số bậc (1–20).', 1;
    BEGIN TRAN;
    IF EXISTS (SELECT 1 FROM dbo.HR_DM_THANGBANG_LUONG_PHIENBAN WHERE VTVLId = @V AND TuNgay = @Tu AND IsDeleted = 0)
        UPDATE dbo.HR_DM_THANGBANG_LUONG_PHIENBAN SET Bac1 = @B1, MucTangMoiBac = @R, SoBacLuong = @N, GhiChu = ISNULL(@GC, GhiChu), NguoiTao = @Nguoi, NgayTao = GETDATE()
        WHERE VTVLId = @V AND TuNgay = @Tu AND IsDeleted = 0;
    ELSE
        INSERT dbo.HR_DM_THANGBANG_LUONG_PHIENBAN (VTVLId, TuNgay, DenNgay, Bac1, MucTangMoiBac, SoBacLuong, GhiChu, NguoiTao)
        VALUES (@V, @Tu, (SELECT MIN(DATEADD(DAY, -1, x.TuNgay)) FROM dbo.HR_DM_THANGBANG_LUONG_PHIENBAN x WHERE x.VTVLId = @V AND x.IsDeleted = 0 AND x.TuNgay > @Tu), @B1, @R, @N, @GC, @Nguoi);
    -- khép phiên bản liền trước
    UPDATE p SET p.DenNgay = DATEADD(DAY, -1, @Tu)
    FROM dbo.HR_DM_THANGBANG_LUONG_PHIENBAN p
    WHERE p.Id = (SELECT TOP 1 x.Id FROM dbo.HR_DM_THANGBANG_LUONG_PHIENBAN x WHERE x.VTVLId = @V AND x.IsDeleted = 0 AND x.TuNgay < @Tu ORDER BY x.TuNgay DESC);
    -- giá trị hiện hành của VTVL = phiên bản đang hiệu lực hôm nay (các màn khác đọc trực tiếp VTVL)
    UPDATE v SET v.Bac1 = p.Bac1, v.MucTangMoiBac = p.MucTangMoiBac, v.SoBacLuong = p.SoBacLuong, v.NgaySua = GETDATE(), v.NguoiSua = @Nguoi
    FROM dbo.HR_DM_THANGBANG_LUONG_VTVL v
    CROSS APPLY (SELECT TOP 1 * FROM dbo.HR_DM_THANGBANG_LUONG_PHIENBAN x WHERE x.VTVLId = v.Id AND x.IsDeleted = 0 AND x.TuNgay <= CAST(GETDATE() AS DATE) ORDER BY x.TuNgay DESC) p
    WHERE v.Id = @V;
    COMMIT;
    SELECT (SELECT (SELECT VTVLId, TuNgay = CONVERT(VARCHAR(10), TuNgay, 23), DenNgay = CONVERT(VARCHAR(10), DenNgay, 23), Bac1, MucTangMoiBac, SoBacLuong, GhiChu, NguoiTao
                    FROM dbo.HR_DM_THANGBANG_LUONG_PHIENBAN WHERE IsDeleted = 0 ORDER BY VTVLId, TuNgay FOR JSON PATH) AS Dong
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_HR_ThangBangLuong_PhienBan
    @ThamSo NVARCHAR(MAX), @Nguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT (SELECT (SELECT p.VTVLId, v.TenVTVL, TuNgay = CONVERT(VARCHAR(10), p.TuNgay, 23), DenNgay = CONVERT(VARCHAR(10), p.DenNgay, 23), p.Bac1, p.MucTangMoiBac, p.SoBacLuong, p.GhiChu, p.NguoiTao
                    FROM dbo.HR_DM_THANGBANG_LUONG_PHIENBAN p JOIN dbo.HR_DM_THANGBANG_LUONG_VTVL v ON v.Id = p.VTVLId
                    WHERE p.IsDeleted = 0 ORDER BY v.ThuTu, p.TuNgay FOR JSON PATH) AS Dong
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
GO
