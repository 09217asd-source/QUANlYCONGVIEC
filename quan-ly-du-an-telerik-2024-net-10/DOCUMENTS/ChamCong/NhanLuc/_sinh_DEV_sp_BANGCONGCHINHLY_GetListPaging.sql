/* 09/12/2026 (claude:phien-chamcong) — sp_BANGCONGCHINHLY_GetListPaging: THÊM lọc từ–đến bất kỳ (@iTuNgay/@iDenNgay).
   - Giữ tương thích cũ: nếu @iTuNgay/@iDenNgay NULL thì lọc theo tháng @iThang như trước.
   - Liệt kê MỌI ngày trong khoảng (OPTION MAXRECURSION 0), đồng bộ Thành tiền theo từng THÁNG có chấm công trong khoảng.
   - IsDieuChinh tính PER-NGÀY theo tháng của ngày đó đã chốt (có BANGLUONGCHINHLY) hay chưa → khoá ngày đã chốt chi.
   Gốc: bangcong_sp_goc_DEV.sql (DEV=PROD md5 12c7a94861edb942e16dcdd7547fe097). ĐÃ CHẠY DEV + PROD 09/12/2026 (chủ dự án duyệt «chạy PROD»; md5 DEV=PROD). */
CREATE OR ALTER PROCEDURE [dbo].[sp_BANGCONGCHINHLY_GetListPaging]
    @iDuAnId UNIQUEIDENTIFIER,
    @iNhanSuId UNIQUEIDENTIFIER,
    @iNoiLamViecId UNIQUEIDENTIFIER,
    @iThang DATETIME = NULL,
    @iTuNgay DATE = NULL,
    @iDenNgay DATE = NULL,
    @iPageIndex INT = 0,
    @iRowsPerPage INT = 20,
    @oTotalRow BIGINT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    -- 09/12: khoảng từ–đến bất kỳ; nếu không truyền @iTuNgay/@iDenNgay thì lấy theo tháng @iThang (tương thích cũ)
    DECLARE @TuNgay DATE =
        COALESCE(@iTuNgay, DATEFROMPARTS(YEAR(@iThang), MONTH(@iThang), 1));

    DECLARE @DenNgay DATE =
        COALESCE(@iDenNgay, CAST(EOMONTH(@iThang) AS DATE));

    -- 05/12 + 09/12: thành tiền theo mức công hiện hành («Nhân sự chỉnh lý», sổ SHSL); tháng đã chốt giữ nguyên.
    -- Đồng bộ cho TỪNG THÁNG thực sự có chấm công trong khoảng (không quét tháng rỗng) → hợp mọi khoảng kể cả «Toàn bộ».
    DECLARE @ThangDb TABLE (m DATE PRIMARY KEY);
    INSERT INTO @ThangDb (m)
    SELECT DISTINCT DATEFROMPARTS(YEAR(cc.NgayChamCong), MONTH(cc.NgayChamCong), 1)
    FROM CHAMCONGNHANSUCHINHLY cc
    WHERE cc.IsDeleted <> 1
        AND cc.DuAnId = @iDuAnId
        AND cc.NoiLamViecId = @iNoiLamViecId
        AND cc.NhanSuId = @iNhanSuId
        AND cc.NgayChamCong >= @TuNgay
        AND cc.NgayChamCong < DATEADD(DAY, 1, @DenNgay);

    DECLARE @m DATE;
    WHILE EXISTS (SELECT 1 FROM @ThangDb)
    BEGIN
        SELECT TOP 1 @m = m FROM @ThangDb ORDER BY m;
        EXEC dbo.sp_CL_DongBoThanhTien_NeuCan @DuAnId = @iDuAnId, @Thang = @m;
        DELETE FROM @ThangDb WHERE m = @m;
    END

    ;WITH DanhSachNgay AS
    (
        SELECT @TuNgay AS NgayChamCong

        UNION ALL

        SELECT DATEADD(DAY, 1, NgayChamCong)
        FROM DanhSachNgay
        WHERE NgayChamCong < @DenNgay
    ),

    -- 1. TỔNG GIỜ CÔNG, KHỐI LƯỢNG VÀ THÀNH TIỀN THEO NGÀY
    TongChamCong AS
    (
        SELECT
            CAST(cc.NgayChamCong AS DATE) AS NgayChamCong,

            SUM(
                CASE
                    WHEN ISNULL(cv.LoaiChamCongId, 1) = 1
                    THEN ISNULL(cccv.TGian, 0)
                         + ISNULL(cccv.OT_TGian, 0)
                    ELSE 0
                END
            ) AS TGian,

            SUM(
                CASE
                    WHEN cv.LoaiChamCongId = 2
                    THEN ISNULL(cccv.KLuong, 0)
                         + ISNULL(cccv.OT_KLuong, 0)
                    ELSE 0
                END
            ) AS KLuong,

            SUM(ISNULL(cccv.ThanhTien, 0)) AS ThanhTien

        FROM CHAMCONGNHANSUCHINHLY_CONGVIEC cccv

        INNER JOIN CHAMCONGNHANSUCHINHLY cc
            ON cc.Id = cccv.ChamCongId
            AND cc.IsDeleted <> 1

        LEFT JOIN DM_CONGVIEC cv
            ON cv.Id = cccv.CongViecId
            AND cv.IsDeleted <> 1

        WHERE cccv.IsDeleted <> 1
            AND cc.DuAnId = @iDuAnId
            AND cc.NoiLamViecId = @iNoiLamViecId
            AND cc.NhanSuId = @iNhanSuId
            AND cc.NgayChamCong >= @TuNgay
            AND cc.NgayChamCong < DATEADD(DAY, 1, @DenNgay)

        GROUP BY
            CAST(cc.NgayChamCong AS DATE)
    ),

    -- 2. TỔNG HỢP THEO TỪNG CÔNG VIỆC TRONG NGÀY
    TongGioCongTheoCongViec AS
    (
        SELECT
            CAST(cc.NgayChamCong AS DATE) AS NgayChamCong,

            cccv.CongViecId,
            cv.TenGoi AS CongViec,

            ISNULL(cv.LoaiChamCongId, 1) AS LoaiChamCongId,

            -- GIỜ CÔNG THƯỜNG
            SUM(ISNULL(cccv.TGian, 0)) AS TGian,

            -- GIỜ OT
            SUM(ISNULL(cccv.OT_TGian, 0)) AS OT_TGian,

            -- KHỐI LƯỢNG THƯỜNG
            SUM(ISNULL(cccv.KLuong, 0)) AS KLuong,

            -- KHỐI LƯỢNG OT
            SUM(ISNULL(cccv.OT_KLuong, 0)) AS OT_KLuong

        FROM CHAMCONGNHANSUCHINHLY_CONGVIEC cccv

        INNER JOIN CHAMCONGNHANSUCHINHLY cc
            ON cc.Id = cccv.ChamCongId
            AND cc.IsDeleted <> 1

        LEFT JOIN DM_CONGVIEC cv
            ON cv.Id = cccv.CongViecId
            AND cv.IsDeleted <> 1

        WHERE cccv.IsDeleted <> 1
            AND cc.DuAnId = @iDuAnId
            AND cc.NoiLamViecId = @iNoiLamViecId
            AND cc.NhanSuId = @iNhanSuId
            AND cc.NgayChamCong >= @TuNgay
            AND cc.NgayChamCong < DATEADD(DAY, 1, @DenNgay)

        GROUP BY
            CAST(cc.NgayChamCong AS DATE),
            cccv.CongViecId,
            cv.TenGoi,
            cv.LoaiChamCongId
    ),

    -- 3. GHÉP GHI CHÚ THEO NGÀY
    GhiChuChamCong AS
    (
        SELECT
            NgayChamCong,

            STRING_AGG
            (
                CAST
                (
                    CASE
                        -- CÔNG VIỆC TÍNH THEO GIỜ
                        WHEN LoaiChamCongId = 1
                        THEN CONCAT
                        (
                            N'- ',
                            ISNULL(CongViec, N''),
                            N' | Giờ công: ',
                            FORMAT
                            (
                                ROUND(TGian + OT_TGian, 2),
                                '0.##',
                                'vi-VN'
                            ),
                            N'h'
                        )

                        -- CÔNG VIỆC TÍNH THEO KHỐI LƯỢNG
                        WHEN LoaiChamCongId = 2
                        THEN CONCAT
                        (
                            N'- ',
                            ISNULL(CongViec, N''),
                            N' | Khối lượng: ',
                            FORMAT
                            (
                                ROUND(KLuong + OT_KLuong, 2),
                                '0.##',
                                'vi-VN'
                            )
                        )

                    END
                    AS NVARCHAR(MAX)
                ),
                CHAR(13) + CHAR(10)
            ) AS GhiChu

        FROM TongGioCongTheoCongViec

        WHERE
            (
                LoaiChamCongId = 1
                AND TGian + OT_TGian <> 0
            )
            OR
            (
                LoaiChamCongId = 2
                AND KLuong + OT_KLuong <> 0
            )

        GROUP BY
            NgayChamCong
    )

    -- 4. KẾT QUẢ BẢNG CÔNG
    SELECT
        @iDuAnId AS DuAnId,
        @iNoiLamViecId AS NoiLamViecId,
        @iNhanSuId AS NhanSuId,

        ds.NgayChamCong,

        NULLIF(ISNULL(tc.TGian, 0), 0) AS TGian,

        NULLIF(ISNULL(tc.KLuong, 0), 0) AS KLuong,

        gc.GhiChu,

        CAST
        (
            NULLIF(ISNULL(tc.ThanhTien, 0), 0)
            AS FLOAT
        ) AS ThanhTien

    INTO #TEMP

    FROM DanhSachNgay ds

    LEFT JOIN TongChamCong tc
        ON tc.NgayChamCong = ds.NgayChamCong

    LEFT JOIN GhiChuChamCong gc
        ON gc.NgayChamCong = ds.NgayChamCong

    OPTION (MAXRECURSION 0);   -- 09/12: bỏ giới hạn để liệt kê mọi ngày của khoảng bất kỳ

    -- 5. TỔNG SỐ DÒNG
    SET @oTotalRow =
    (
        SELECT COUNT(*)
        FROM #TEMP
    );

    -- 6. PHÂN TRANG — IsDieuChinh tính PER-NGÀY: tháng của ngày đó đã chốt (có BANGLUONGCHINHLY) → 0 (khoá, không cho sửa), chưa chốt → 1
    SELECT
        t.*,
        CASE
            WHEN EXISTS
            (
                SELECT 1
                FROM BANGLUONGCHINHLY bl
                WHERE bl.DuAnId = @iDuAnId
                    AND bl.NoiLamViecId = @iNoiLamViecId
                    AND FORMAT(bl.Thang, 'MM/yyyy') = FORMAT(t.NgayChamCong, 'MM/yyyy')
            )
            THEN CAST(0 AS BIT)
            ELSE CAST(1 AS BIT)
        END AS IsDieuChinh
    FROM #TEMP t

    ORDER BY t.NgayChamCong

    OFFSET @iPageIndex * @iRowsPerPage ROWS
    FETCH NEXT @iRowsPerPage ROWS ONLY;

    DROP TABLE #TEMP;
END

