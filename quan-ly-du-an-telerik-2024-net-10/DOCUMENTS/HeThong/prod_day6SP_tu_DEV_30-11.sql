/* ĐÃ CHẠY PROD 01/12/2026 (người dùng duyệt «Chạy 6 SP lên PROD»). 30/11/2026 — 6 SP nhóm dev sửa trên DEV ngày 25/11 (vunx: chấm công / bảng lương chỉnh lý sắp theo tên + BANGLUONGCHINHLY; nhidh: hợp đồng dùng DM_LOAIHOPDONGLAODONG).
   Bảng phụ thuộc đã có trên PROD. Bản PROD cũ: _saoluu_PROD_truoc_day6SP_30-11.sql. */
-- ==========================================
-- vunx lấy thông tin bảng công
-- create date: 17/11/2026
-- ==========================================
CREATE OR ALTER PROC [dbo].[sp_BANGCONGCHINHLY_GetListPaging]
    @iDuAnId UNIQUEIDENTIFIER,
    @iNhanSuId UNIQUEIDENTIFIER,
    @iNoiLamViecId UNIQUEIDENTIFIER,
    @iThang DATETIME,
    @iPageIndex INT = 0,
    @iRowsPerPage INT = 20,
    @oTotalRow BIGINT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

	DECLARE @iIsDieuChinh BIT = 1;

	IF EXISTS
	(
		SELECT 1
		FROM BANGLUONGCHINHLY
		WHERE DuAnId = @iDuAnId
			AND NoiLamViecId = @iNoiLamViecId
			AND FORMAT(Thang, 'MM/yyyy') = FORMAT(@iThang, 'MM/yyyy')
	)
	BEGIN
		SET @iIsDieuChinh = 0;
	END

    DECLARE @TuNgay DATE =
        DATEFROMPARTS(YEAR(@iThang), MONTH(@iThang), 1);

    DECLARE @DenNgay DATE =
        EOMONTH(@iThang);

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

    OPTION (MAXRECURSION 31);

    -- 5. TỔNG SỐ DÒNG
    SET @oTotalRow =
    (
        SELECT COUNT(*)
        FROM #TEMP
    );

    -- 6. PHÂN TRANG
    SELECT *, @iIsDieuChinh AS IsDieuChinh
    FROM #TEMP

    ORDER BY NgayChamCong

    OFFSET @iPageIndex * @iRowsPerPage ROWS
    FETCH NEXT @iRowsPerPage ROWS ONLY;

    DROP TABLE #TEMP;
END
GO
/*
	vunx đổi lại order by theo tên nhân sự
	update date 25/11/2026
*/
CREATE OR ALTER PROC [dbo].[sp_BANGLUONGCHINHLY_GIAODICH_GetListPaging]
    @iDuAnId UNIQUEIDENTIFIER = NULL,
    @iNoiLamViecId UNIQUEIDENTIFIER = NULL,
    @iThang DATE,
    @iPageIndex INT = 0,
    @iRowsPerPage INT = 20,
    @oTotalRow BIGINT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    -- XÁC ĐỊNH KHOẢNG THỜI GIAN
    DECLARE @iTuNgay DATE =
        DATEFROMPARTS(
            YEAR(@iThang),
            MONTH(@iThang),
            1
        );

    DECLARE @iDenNgay DATE =
        DATEADD(MONTH, 1, @iTuNgay);

    ;WITH ChiTiet AS
    (
        SELECT
            ns.Id AS NhanSuId,
            ns.MaNhanSu,
            ns.HoTen,
			RIGHT(ns.HoTen, CHARINDEX(' ', REVERSE(ns.HoTen) + ' ') - 1) AS Ten,

            cc.NoiLamViecId,
            nlv.Ma AS MaNoiLamViec,

            cc.Id AS ChamCongId,
            cc_cv.Id AS ChamCongCongViecId,
            cc_cv.CongViecId,

            cv.TenGoi AS TenCongViec,

            cc.NgayChamCong,

            ISNULL(cv.LoaiChamCongId, 1) AS LoaiChamCongId,

            -- GIỜ CÔNG
            CAST(ISNULL(cc_cv.TGian, 0) AS FLOAT) AS TGian,
            CAST(ISNULL(cc_cv.OT_TGian, 0) AS FLOAT) AS OT_TGian,

            -- KHỐI LƯỢNG
            CAST(ISNULL(cc_cv.KLuong, 0) AS FLOAT) AS KLuong,
            CAST(ISNULL(cc_cv.OT_KLuong, 0) AS FLOAT) AS OT_KLuong,

            -- ĐƠN VỊ
            CAST(ISNULL(cc_cv.DonVi, 0) AS FLOAT) AS DonVi,

            -- ĐƠN GIÁ NGÀY
            CAST(ISNULL(dg.MucCong, 0) AS FLOAT) AS MucCong,

            -- THƯỞNG THÊM
            CAST(ISNULL(cc_cv.TienThuongThem, 0) AS FLOAT)
                AS TienThuongThem,

            dg.ChiTietDonGiaId,
            dg.NgayApDung,

            -- ĐƠN GIÁ
            CAST
            (
                CASE
                    -- CÔNG VIỆC TÍNH THEO GIỜ
                    WHEN ISNULL(cv.LoaiChamCongId, 1) = 1
                    THEN ISNULL(dg.MucCong, 0) / 8.0

                    -- CÔNG VIỆC TÍNH THEO KHỐI LƯỢNG
                    WHEN cv.LoaiChamCongId = 2
                    THEN
                        CASE
                            WHEN ISNULL(cc_cv.DonVi, 0) > 0
                            THEN ISNULL(dg.MucCong, 0)
                                 / CAST(cc_cv.DonVi AS FLOAT)
                            ELSE 0
                        END

                    ELSE 0
                END
                AS FLOAT
            ) AS DonGia,

            -- TIỀN CÔNG THƯỜNG
            CAST
            (
                CASE
                    WHEN ISNULL(cv.LoaiChamCongId, 1) = 1
                    THEN ISNULL(cc_cv.TGian, 0)
                         * (ISNULL(dg.MucCong, 0) / 8.0)

                    WHEN cv.LoaiChamCongId = 2
                    THEN
                        CASE
                            WHEN ISNULL(cc_cv.DonVi, 0) > 0
                            THEN ISNULL(cc_cv.KLuong, 0)
                                 * (
                                     ISNULL(dg.MucCong, 0)
                                     / CAST(cc_cv.DonVi AS FLOAT)
                                   )
                            ELSE 0
                        END

                    ELSE 0
                END
                AS FLOAT
            ) AS TienCongThuong,

            -- TIỀN CÔNG OT
            CAST
            (
                CASE
                    WHEN ISNULL(cv.LoaiChamCongId, 1) = 1
                    THEN ISNULL(cc_cv.OT_TGian, 0)
                         * (ISNULL(dg.MucCong, 0) / 8.0)

                    WHEN cv.LoaiChamCongId = 2
                    THEN
                        CASE
                            WHEN ISNULL(cc_cv.DonVi, 0) > 0
                            THEN ISNULL(cc_cv.OT_KLuong, 0)
                                 * (
                                     ISNULL(dg.MucCong, 0)
                                     / CAST(cc_cv.DonVi AS FLOAT)
                                   )
                            ELSE 0
                        END

                    ELSE 0
                END
                AS FLOAT
            ) AS TienCongOT

        FROM CHAMCONGNHANSUCHINHLY cc

        LEFT JOIN DM_NOILAMVIECCHINHLY nlv
            ON nlv.Id = cc.NoiLamViecId
            AND nlv.IsDeleted <> 1

        INNER JOIN THONGTINNHANSU ns
            ON ns.Id = cc.NhanSuId
            AND ns.IsDeleted <> 1

        INNER JOIN CHAMCONGNHANSUCHINHLY_CONGVIEC cc_cv
            ON cc_cv.ChamCongId = cc.Id
            AND cc_cv.IsDeleted <> 1

        LEFT JOIN DM_CONGVIEC cv
            ON cv.Id = cc_cv.CongViecId

        -- LẤY ĐƠN GIÁ CÓ HIỆU LỰC TẠI NGÀY CHẤM CÔNG
        OUTER APPLY
        (
            SELECT TOP 1
                ncl.Id AS NhanSuChinhLyId,
                nclcv.Id AS ChiTietDonGiaId,
                nclcv.MucCong,
                nclcv.NgayApDung

            FROM NHANSUCHINHLY ncl

            INNER JOIN NHANSUCHINHLY_CONGVIEC nclcv
                ON nclcv.NhanSuChinhLyId = ncl.Id
                AND nclcv.CongViecId = cc_cv.CongViecId
                AND nclcv.IsDeleted <> 1

            WHERE ncl.IsDeleted <> 1
                AND ncl.NhanSuId = cc.NhanSuId
                AND ncl.DuAnId = cc.DuAnId

                AND
                (
                    nclcv.NgayApDung IS NULL
                    OR nclcv.NgayApDung < DATEADD(DAY, 1, cc.NgayChamCong)
                )

            ORDER BY
                CASE
                    WHEN nclcv.NgayApDung IS NULL THEN 1
                    ELSE 0
                END,
                nclcv.NgayApDung DESC,
                ncl.NgayTao DESC,
                nclcv.Id DESC
        ) dg

        WHERE cc.IsDeleted <> 1

            AND cc.NgayChamCong >= @iTuNgay
            AND cc.NgayChamCong < @iDenNgay

            AND
            (
                @iDuAnId IS NULL
                OR cc.DuAnId = @iDuAnId
            )

            AND
            (
                @iNoiLamViecId IS NULL
                OR cc.NoiLamViecId = @iNoiLamViecId
            )

            -- NHÂN SỰ PHẢI ĐƯỢC PHÂN CÔNG TẠI NƠI LÀM VIỆC
            AND EXISTS
            (
                SELECT 1
                FROM NHANSUCHINHLY ncl

                INNER JOIN NHANSUCHINHLY_NOILAMVIEC nl
                    ON nl.NhanSuChinhLyId = ncl.Id
                    AND nl.IsDeleted <> 1

                WHERE ncl.IsDeleted <> 1
                    AND ncl.NhanSuId = cc.NhanSuId
                    AND ncl.DuAnId = cc.DuAnId
                    AND nl.NoiLamViecId = cc.NoiLamViecId
            )
    ),

    -- TỔNG HỢP THEO NHÂN SỰ, NƠI LÀM VIỆC
    TongHop AS
    (
        SELECT
            NhanSuId,
            MaNhanSu,
            HoTen,
			Ten,
            NoiLamViecId,
            MaNoiLamViec,

            -- TIỀN CÔNG THƯỜNG + OT
            SUM(TienCongThuong + TienCongOT) AS TongTienCong,

            -- TỔNG TIỀN THƯỞNG THÊM
            SUM(TienThuongThem) AS TongTienThuongThem

        FROM ChiTiet

        GROUP BY
            NhanSuId,
            MaNhanSu,
            HoTen,
            NoiLamViecId,
            MaNoiLamViec,
			Ten
    )

    -- KẾT QUẢ CHUYỂN KHOẢN
    SELECT
        ns.SoTaiKhoan,
        ns.ChuTaiKhoan,
        ns.NganHang,

        -- THÀNH TIỀN = TỔNG TIỀN CÔNG + TỔNG THƯỞNG
        CAST
        (
            ROUND
            (
                ISNULL(th.TongTienCong, 0)
                + ISNULL(th.TongTienThuongThem, 0),
                0
            )
            AS BIGINT
        ) AS SoTien,

        -- NỘI DUNG CHUYỂN KHOẢN
        N'chi tien cong chinh ly T'
            + FORMAT(@iThang, 'MM')
            + N' '
            + ISNULL(th.MaNoiLamViec, N'') AS NoiDung,
		th.Ten

    INTO #TEMP

    FROM TongHop th

    LEFT JOIN THONGTINNHANSU ns
        ON ns.Id = th.NhanSuId
        AND ns.IsDeleted <> 1;

    -- TỔNG SỐ BẢN GHI
    SET @oTotalRow =
    (
        SELECT COUNT(*)
        FROM #TEMP
    );

    -- PHÂN TRANG
    SELECT
        SoTaiKhoan,
        ChuTaiKhoan,
        NganHang,
        SoTien,
        NoiDung
    FROM #TEMP

    ORDER BY
        Ten

    OFFSET @iPageIndex * @iRowsPerPage ROWS
    FETCH NEXT @iRowsPerPage ROWS ONLY;

    DROP TABLE #TEMP;
END
GO
-- ==========================================
-- vunx cập nhật thêm tiền thưởng thêm
-- update date: 16/11/2026
-- vunx cập nhật tính đơn giá trung bình: cộng tiền thưởng thêm vào khi tính
-- update date: 17/11/2026
-- vunx đổi lại order by theo tên nhân sự
-- update date 25/11/2026
-- ==========================================
CREATE OR ALTER PROC [dbo].[sp_BANGLUONGCHINHLY_GetListPaging]
    @iDuAnId UNIQUEIDENTIFIER = NULL,
    @iNoiLamViecId UNIQUEIDENTIFIER = NULL,
    @iThang DATE,
    @iPageIndex INT = 0,
    @iRowsPerPage INT = 20,
    @oTotalRow BIGINT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

	DECLARE @iIsDieuChinh BIT = 1;

	IF EXISTS
	(
		SELECT 1
		FROM BANGLUONGCHINHLY
		WHERE DuAnId = @iDuAnId
			AND NoiLamViecId = @iNoiLamViecId
			AND FORMAT(Thang, 'MM/yyyy') = FORMAT(@iThang, 'MM/yyyy')
	)
	BEGIN
		SET @iIsDieuChinh = 0;
	END

    DECLARE @iTuNgay DATE =
        DATEFROMPARTS(YEAR(@iThang), MONTH(@iThang), 1);

    DECLARE @iDenNgay DATE =
        DATEADD(MONTH, 1, @iTuNgay);

    ;WITH ChiTiet AS
    (
        SELECT
            ns.Id AS NhanSuId,
            ns.MaNhanSu,
            ns.HoTen,
			RIGHT(ns.HoTen, CHARINDEX(' ', REVERSE(ns.HoTen) + ' ') - 1) AS Ten,

            cc.NoiLamViecId,
            nlv.Ma AS MaNoiLamViec,

            cc.Id AS ChamCongId,
            cc_cv.Id AS ChamCongCongViecId,

            cc_cv.CongViecId,
            cv.TenGoi AS TenCongViec,

            cc.NgayChamCong,

            ISNULL(cv.LoaiChamCongId, 1) AS LoaiChamCongId,

            CAST(ISNULL(cc_cv.TGian, 0) AS FLOAT) AS TGian,
            CAST(ISNULL(cc_cv.OT_TGian, 0) AS FLOAT) AS OT_TGian,

            CAST(ISNULL(cc_cv.KLuong, 0) AS FLOAT) AS KLuong,
            CAST(ISNULL(cc_cv.OT_KLuong, 0) AS FLOAT) AS OT_KLuong,

            CAST(ISNULL(cc_cv.DonVi, 0) AS FLOAT) AS DonVi,

            CAST(ISNULL(dg.MucCong, 0) AS FLOAT) AS MucCong,

            CAST(ISNULL(cc_cv.TienThuongThem, 0) AS FLOAT)
                AS TienThuongThem,

            dg.ChiTietDonGiaId,
            dg.NgayApDung,

            -- ĐƠN GIÁ
            CAST
            (
                CASE
                    WHEN ISNULL(cv.LoaiChamCongId, 1) = 1
                    THEN ISNULL(dg.MucCong, 0) / 8.0

                    WHEN cv.LoaiChamCongId = 2
                    THEN
                        CASE
                            WHEN ISNULL(cc_cv.DonVi, 0) > 0
                            THEN ISNULL(dg.MucCong, 0)
                                 / CAST(cc_cv.DonVi AS FLOAT)
                            ELSE 0
                        END

                    ELSE 0
                END
                AS FLOAT
            ) AS DonGia,

            -- TIỀN CÔNG THƯỜNG
            CAST
            (
                CASE
                    WHEN ISNULL(cv.LoaiChamCongId, 1) = 1
                    THEN ISNULL(cc_cv.TGian, 0)
                         * (ISNULL(dg.MucCong, 0) / 8.0)

                    WHEN cv.LoaiChamCongId = 2
                    THEN
                        CASE
                            WHEN ISNULL(cc_cv.DonVi, 0) > 0
                            THEN ISNULL(cc_cv.KLuong, 0)
                                 * (ISNULL(dg.MucCong, 0)
                                    / CAST(cc_cv.DonVi AS FLOAT))
                            ELSE 0
                        END

                    ELSE 0
                END
                AS FLOAT
            ) AS TienCongThuong,

            -- TIỀN CÔNG OT
            CAST
            (
                CASE
                    WHEN ISNULL(cv.LoaiChamCongId, 1) = 1
                    THEN ISNULL(cc_cv.OT_TGian, 0)
                         * (ISNULL(dg.MucCong, 0) / 8.0)

                    WHEN cv.LoaiChamCongId = 2
                    THEN
                        CASE
                            WHEN ISNULL(cc_cv.DonVi, 0) > 0
                            THEN ISNULL(cc_cv.OT_KLuong, 0)
                                 * (ISNULL(dg.MucCong, 0)
                                    / CAST(cc_cv.DonVi AS FLOAT))
                            ELSE 0
                        END

                    ELSE 0
                END
                AS FLOAT
            ) AS TienCongOT

        FROM CHAMCONGNHANSUCHINHLY cc

        LEFT JOIN DM_NOILAMVIECCHINHLY nlv
            ON nlv.Id = cc.NoiLamViecId
            AND nlv.IsDeleted <> 1

        INNER JOIN THONGTINNHANSU ns
            ON ns.Id = cc.NhanSuId
            AND ns.IsDeleted <> 1

        INNER JOIN CHAMCONGNHANSUCHINHLY_CONGVIEC cc_cv
            ON cc_cv.ChamCongId = cc.Id
            AND cc_cv.IsDeleted <> 1

        LEFT JOIN DM_CONGVIEC cv
            ON cv.Id = cc_cv.CongViecId

        OUTER APPLY
        (
            SELECT TOP 1
                ncl.Id AS NhanSuChinhLyId,
                nclcv.Id AS ChiTietDonGiaId,
                nclcv.MucCong,
                nclcv.NgayApDung

            FROM NHANSUCHINHLY ncl

            INNER JOIN NHANSUCHINHLY_CONGVIEC nclcv
                ON nclcv.NhanSuChinhLyId = ncl.Id
                AND nclcv.CongViecId = cc_cv.CongViecId
                AND nclcv.IsDeleted <> 1

            WHERE ncl.IsDeleted <> 1
                AND ncl.NhanSuId = cc.NhanSuId
                AND ncl.DuAnId = cc.DuAnId
                AND
                (
                    nclcv.NgayApDung IS NULL
                    OR nclcv.NgayApDung < DATEADD(DAY, 1, cc.NgayChamCong)
                )

            ORDER BY
                CASE
                    WHEN nclcv.NgayApDung IS NULL THEN 1
                    ELSE 0
                END,
                nclcv.NgayApDung DESC,
                ncl.NgayTao DESC,
                nclcv.Id DESC
        ) dg

        WHERE cc.IsDeleted <> 1
            AND cc.NgayChamCong >= @iTuNgay
            AND cc.NgayChamCong < @iDenNgay

            AND
            (
                @iDuAnId IS NULL
                OR cc.DuAnId = @iDuAnId
            )

            AND
            (
                @iNoiLamViecId IS NULL
                OR cc.NoiLamViecId = @iNoiLamViecId
            )

            AND EXISTS
            (
                SELECT 1
                FROM NHANSUCHINHLY ncl

                INNER JOIN NHANSUCHINHLY_NOILAMVIEC nl
                    ON nl.NhanSuChinhLyId = ncl.Id
                    AND nl.IsDeleted <> 1

                WHERE ncl.IsDeleted <> 1
                    AND ncl.NhanSuId = cc.NhanSuId
                    AND ncl.DuAnId = cc.DuAnId
                    AND nl.NoiLamViecId = cc.NoiLamViecId
            )
    ),

    -- 3. TỔNG HỢP LƯƠNG THEO NHÂN SỰ, NƠI LÀM VIỆC
    TongHop AS
    (
        SELECT
            NhanSuId,
            MaNhanSu,
            HoTen,
			Ten,
            NoiLamViecId,
            MaNoiLamViec,

            -- GIỜ CÔNG THƯỜNG
            SUM
            (
                CASE
                    WHEN LoaiChamCongId = 1 THEN TGian
                    ELSE 0
                END
            ) AS TongGioThuong,

            -- KHỐI LƯỢNG THƯỜNG
            SUM
            (
                CASE
                    WHEN LoaiChamCongId = 2 THEN KLuong
                    ELSE 0
                END
            ) AS TongKhoiLuongThuong,

            -- GIỜ CÔNG OT
            SUM
            (
                CASE
                    WHEN LoaiChamCongId = 1 THEN OT_TGian
                    ELSE 0
                END
            ) AS TongGioOT,

            -- KHỐI LƯỢNG OT
            SUM
            (
                CASE
                    WHEN LoaiChamCongId = 2 THEN OT_KLuong
                    ELSE 0
                END
            ) AS TongKhoiLuongOT,

            -- TỔNG TIỀN CÔNG
            SUM(TienCongThuong + TienCongOT) AS TongTienCong,

            -- TỔNG TIỀN THƯỞNG
            SUM(TienThuongThem) AS TongTienThuongThem,

            -- TỔNG ĐƠN VỊ TÍNH THEO GIỜ
            SUM
            (
                CASE
                    WHEN LoaiChamCongId = 1
                        AND ChiTietDonGiaId IS NOT NULL
                    THEN TGian + OT_TGian
                    ELSE 0
                END
            ) AS TongDonViGio,

            -- TỔNG ĐƠN VỊ TÍNH THEO KHỐI LƯỢNG
            SUM
            (
                CASE
                    WHEN LoaiChamCongId = 2
                        AND ChiTietDonGiaId IS NOT NULL
                    THEN KLuong + OT_KLuong
                    ELSE 0
                END
            ) AS TongDonViKhoiLuong,

            -- TIỀN CÔNG THEO GIỜ
            SUM
            (
                CASE
                    WHEN LoaiChamCongId = 1
                    THEN TienCongThuong + TienCongOT
                    ELSE 0
                END
            ) AS TienCongTheoGio,

            -- TIỀN CÔNG THEO KHỐI LƯỢNG
            SUM
            (
                CASE
                    WHEN LoaiChamCongId = 2
                    THEN TienCongThuong + TienCongOT
                    ELSE 0
                END
            ) AS TienCongTheoKhoiLuong,

            -- THƯỞNG THEO GIỜ
            SUM
            (
                CASE
                    WHEN LoaiChamCongId = 1 THEN TienThuongThem
                    ELSE 0
                END
            ) AS ThuongTheoGio,

            -- THƯỞNG THEO KHỐI LƯỢNG
            SUM
            (
                CASE
                    WHEN LoaiChamCongId = 2 THEN TienThuongThem
                    ELSE 0
                END
            ) AS ThuongTheoKhoiLuong

        FROM ChiTiet

        GROUP BY
            NhanSuId,
            MaNhanSu,
            HoTen,
            NoiLamViecId,
            MaNoiLamViec,
			Ten
    ),

    -- 4. TỔNG HỢP CHI TIẾT CÔNG VIỆC
    ChiTietGhiChu AS
    (
        SELECT
            NhanSuId,
            NoiLamViecId,
            CongViecId,
            TenCongViec,
            LoaiChamCongId,
            DonGia,

            SUM(TGian) AS TongGioCongThuong,
            SUM(OT_TGian) AS TongGioCongOT,

            SUM
            (
                CASE
                    WHEN LoaiChamCongId = 1
                        THEN TGian + OT_TGian
                    WHEN LoaiChamCongId = 2
                        THEN KLuong + OT_KLuong
                    ELSE 0
                END
            ) AS TongGioCong,

            SUM(KLuong) AS TongKLuong,
            SUM(OT_KLuong) AS TongOT_KLuong,

            SUM(TienCongThuong + TienCongOT) AS TongTienCong,

            SUM(TienThuongThem) AS TienThuongThem

        FROM ChiTiet

        GROUP BY
            NhanSuId,
            NoiLamViecId,
            CongViecId,
            TenCongViec,
            LoaiChamCongId,
            DonGia
    ),

    -- 5. GHÉP GHI CHÚ CÔNG VIỆC
    TongHopGhiChu AS
    (
        SELECT
            gc.NhanSuId,
            gc.NoiLamViecId,

            STUFF
            (
                (
                    SELECT
                        CHAR(13) + CHAR(10)
                        + N'- '
                        + ISNULL(gc2.TenCongViec, N'')

                        + CASE
                            WHEN gc2.LoaiChamCongId = 1
                            THEN
                                N' ('
                                + FORMAT
                                (
                                    ROUND(ISNULL(gc2.TongGioCong, 0), 2),
                                    'N2',
                                    'vi-VN'
                                )
                                + N' giờ)'

                            WHEN gc2.LoaiChamCongId = 2
                            THEN
                                N' (Khối lượng: '
                                + FORMAT
                                (
                                    ROUND
                                    (
                                        ISNULL(gc2.TongKLuong, 0)
                                        + ISNULL(gc2.TongOT_KLuong, 0),
                                        2
                                    ),
                                    'N2',
                                    'vi-VN'
                                )
                                + N')'

                            ELSE N''
                          END

                        + N' | Tiền công: '
                        + FORMAT
                        (
                            ROUND(ISNULL(gc2.TongTienCong, 0), 0),
                            'N0',
                            'vi-VN'
                        )

                        + CASE
                            WHEN ISNULL(gc2.TienThuongThem, 0) <> 0
                            THEN
                                N' | Thưởng thêm: '
                                + FORMAT
                                (
                                    ROUND(ISNULL(gc2.TienThuongThem, 0), 0),
                                    'N0',
                                    'vi-VN'
                                )
                            ELSE N''
                          END

                    FROM ChiTietGhiChu gc2

                    WHERE gc2.NhanSuId = gc.NhanSuId
                        AND gc2.NoiLamViecId = gc.NoiLamViecId

                    ORDER BY
                        gc2.TenCongViec,
                        gc2.CongViecId,
                        gc2.DonGia

                    FOR XML PATH(''), TYPE
                ).value('.', 'NVARCHAR(MAX)'),

                1,
                2,
                N''
            ) AS GhiChu

        FROM ChiTietGhiChu gc

        GROUP BY
            gc.NhanSuId,
            gc.NoiLamViecId
    )

    -- 6. KẾT QUẢ BẢNG LƯƠNG
    SELECT
        th.NhanSuId,
        th.MaNhanSu,
        th.HoTen,
        th.NoiLamViecId,
        th.MaNoiLamViec,

        -- GIỜ CÔNG THƯỜNG / KHỐI LƯỢNG THƯỜNG
        CONCAT
        (
            FORMAT
            (
                ROUND(ISNULL(th.TongGioThuong, 0), 2),
                '0.##',
                'vi-VN'
            ),
            N'/',
            FORMAT
            (
                ROUND(ISNULL(th.TongKhoiLuongThuong, 0), 2),
                '0.##',
                'vi-VN'
            )
        ) AS TongGioCongThuong,

        -- GIỜ OT / KHỐI LƯỢNG OT
        CONCAT
        (
            FORMAT
            (
                ROUND(ISNULL(th.TongGioOT, 0), 2),
                '0.##',
                'vi-VN'
            ),
            N'/',
            FORMAT
            (
                ROUND(ISNULL(th.TongKhoiLuongOT, 0), 2),
                '0.##',
                'vi-VN'
            )
        ) AS TongGioCongOT,

        -- TỔNG GIỜ / TỔNG KHỐI LƯỢNG
        CONCAT
        (
            FORMAT
            (
                ROUND
                (
                    ISNULL(th.TongGioThuong, 0)
                    + ISNULL(th.TongGioOT, 0),
                    2
                ),
                '0.##',
                'vi-VN'
            ),
            N'/',
            FORMAT
            (
                ROUND
                (
                    ISNULL(th.TongKhoiLuongThuong, 0)
                    + ISNULL(th.TongKhoiLuongOT, 0),
                    2
                ),
                '0.##',
                'vi-VN'
            )
        ) AS TongGioCong,

        -- ĐƠN GIÁ TRUNG BÌNH THEO GIỜ / KHỐI LƯỢNG
        CONCAT
        (
            FORMAT
            (
                ROUND
                (
                    CASE
                        WHEN ISNULL(th.TongDonViGio, 0) > 0
                        THEN
                            (
                                ISNULL(th.TienCongTheoGio, 0)
                                + ISNULL(th.ThuongTheoGio, 0)
                            ) / NULLIF(th.TongDonViGio, 0)
                        ELSE 0
                    END,
                    0
                ),
                'N0',
                'vi-VN'
            ),
            N'/',
            FORMAT
            (
                ROUND
                (
                    CASE
                        WHEN ISNULL(th.TongDonViKhoiLuong, 0) > 0
                        THEN
                            (
                                ISNULL(th.TienCongTheoKhoiLuong, 0)
                                + ISNULL(th.ThuongTheoKhoiLuong, 0)
                            ) / NULLIF(th.TongDonViKhoiLuong, 0)
                        ELSE 0
                    END,
                    0
                ),
                'N0',
                'vi-VN'
            )
        ) AS DonGiaTrungBinh,

        -- THÀNH TIỀN
        CAST
        (
            ROUND
            (
                ISNULL(th.TongTienCong, 0)
                + ISNULL(th.TongTienThuongThem, 0),
                0
            )
            AS FLOAT
        ) AS ThanhTien,

        ISNULL(gh.GhiChu, N'') AS GhiChu,
		@iIsDieuChinh AS IsDieuChinh,
		th.Ten

    INTO #TEMP

    FROM TongHop th

    LEFT JOIN TongHopGhiChu gh
        ON gh.NhanSuId = th.NhanSuId
        AND gh.NoiLamViecId = th.NoiLamViecId;

    -- 7. TỔNG SỐ DÒNG
    SET @oTotalRow =
    (
        SELECT COUNT(*)
        FROM #TEMP
    );

    -- 8. PHÂN TRANG
    SELECT *
    FROM #TEMP

    ORDER BY
        Ten

    OFFSET @iPageIndex * @iRowsPerPage ROWS
    FETCH NEXT @iRowsPerPage ROWS ONLY;

    DROP TABLE #TEMP;
END
GO
/*
	vunx đổi lại order by theo tên nhân sự, thêm check nếu có khối lượng thì vẫn hiện thông tin chấm công
	update date 25/11/2026
*/
CREATE OR ALTER PROC [dbo].[sp_CHAMCONGNHANSUCHINHLY_BANGCHAMCONG_Export]
	@iThang				DATE,
	@iDuAnId			UNIQUEIDENTIFIER = NULL,
	@iNoiLamViecId		UNIQUEIDENTIFIER = NULL
AS
BEGIN
	SET DATEFIRST 1;

	SELECT
		ns.HoTen,
		RIGHT(ns.HoTen, CHARINDEX(' ', REVERSE(ns.HoTen) + ' ') - 1) AS Ten,
		cv.TenGoi AS CongViec,
		CAST(cc.NgayChamCong AS DATE) AS Ngay,

		CASE DATEPART(WEEKDAY, CAST(cc.NgayChamCong AS DATE))
			WHEN 1 THEN N'Thứ 2'
			WHEN 2 THEN N'Thứ 3'
			WHEN 3 THEN N'Thứ 4'
			WHEN 4 THEN N'Thứ 5'
			WHEN 5 THEN N'Thứ 6'
			WHEN 6 THEN N'Thứ 7'
			WHEN 7 THEN N'Chủ nhật'
		END AS Thu,

		ISNULL(SUM(ISNULL(ct.TGian, 0)), 0) + ISNULL(SUM(ISNULL(ct.OT_TGian, 0)), 0) AS TGian,

		cv.Ma AS Loai,

		STRING_AGG(
			CAST(
				NULLIF(LTRIM(RTRIM(ct.NoiDung)), N'')
				AS NVARCHAR(MAX)
			),
			N'; '
		) AS NoiDung,

		SUM(ISNULL(ct.KLuong, 0)) AS KLuong

	FROM CHAMCONGNHANSUCHINHLY cc

	INNER JOIN CHAMCONGNHANSUCHINHLY_CONGVIEC ct
		ON ct.ChamCongId = cc.Id
		AND ct.IsDeleted = 0

	LEFT JOIN DM_CONGVIEC cv
		ON cv.Id = ct.CongViecId
		AND cv.IsDeleted = 0

	INNER JOIN THONGTINNHANSU ns
		ON ns.Id = cc.NhanSuId
		AND ns.IsDeleted = 0

	WHERE
		cc.IsDeleted = 0

		-- Lọc theo tháng
		AND cc.NgayChamCong >= DATEFROMPARTS(
			YEAR(@iThang),
			MONTH(@iThang),
			1
		)
		AND cc.NgayChamCong < DATEADD(
			MONTH,
			1,
			DATEFROMPARTS(YEAR(@iThang), MONTH(@iThang), 1)
		)

		-- Lọc theo dự án
		AND (
			@iDuAnId IS NULL
			OR cc.DuAnId = @iDuAnId
		)

		-- Lọc theo nơi làm việc
		AND (
			@iNoiLamViecId IS NULL
			OR cc.NoiLamViecId = @iNoiLamViecId
		)

	GROUP BY
		cc.NhanSuId,
		ns.HoTen,
		CAST(cc.NgayChamCong AS DATE),
		ct.CongViecId,
		cv.TenGoi,
		cv.Ma,
		RIGHT(ns.HoTen, CHARINDEX(' ', REVERSE(ns.HoTen) + ' ') - 1)

	-- Chỉ lấy nhóm có tổng thời gian khác 0
	HAVING
		(
			SUM(ISNULL(ct.TGian, 0))
			+ SUM(ISNULL(ct.OT_TGian, 0))
		) <> 0

		OR SUM(ISNULL(ct.KLuong, 0)) > 0

	ORDER BY
		RIGHT(ns.HoTen, CHARINDEX(' ', REVERSE(ns.HoTen) + ' ') - 1);
END
GO
-- =============================================
-- Author:       vunx
-- Create date: 18-11-2026
-- Description:  Lấy danh sách chấm công nhân sự chỉnh lý - chấm công

-- Author:       vunx
-- Create date: 25-11-2026
-- Description:  đổi lại order by theo tên nhân sự
-- =============================================
CREATE OR ALTER PROCEDURE [dbo].[sp_CHAMCONGNHANSUCHINHLY_CHAMCONG_GetListPaging]
    @iDuAnId           UNIQUEIDENTIFIER = NULL,
    @iNoiLamViecId     UNIQUEIDENTIFIER = NULL,
    @iNgayChamCong     DATETIME = NULL,
    @iPageIndex        INT = 0,
    @iRowsPerPage      INT = 20,
    @oTotalRow         BIGINT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

	DECLARE @iIsDieuChinh BIT = 1;

	IF EXISTS
	(
		SELECT 1
		FROM BANGLUONGCHINHLY
		WHERE DuAnId = @iDuAnId
			AND NoiLamViecId = @iNoiLamViecId
			AND FORMAT(Thang, 'MM/yyyy') = FORMAT(@iNgayChamCong, 'MM/yyyy')
	)
	BEGIN
		SET @iIsDieuChinh = 0;
	END

    -- =====================================================
    -- 1. Chuẩn hóa danh sách nhân sự
    -- Mỗi nhân sự chỉ lấy một NHANSUCHINHLY
    -- =====================================================

    IF OBJECT_ID('tempdb..#TEMP_NHANSU') IS NOT NULL
        DROP TABLE #TEMP_NHANSU;

    ;WITH CTE_NHANSU AS
    (
        SELECT
            nscl.Id AS NhanSuChinhLyId,
            nscl.NhanSuId,
            nscl.DuAnId,
            ROW_NUMBER() OVER
            (
                PARTITION BY nscl.NhanSuId, nscl.DuAnId
                ORDER BY nscl.Id
            ) AS RN
        FROM NHANSUCHINHLY nscl
        WHERE nscl.DuAnId = @iDuAnId
            AND nscl.IsDeleted <> 1
            AND EXISTS
            (
                SELECT 1
                FROM NHANSUCHINHLY_NOILAMVIEC nslv
                WHERE nslv.NhanSuChinhLyId = nscl.Id
                    AND nslv.NoiLamViecId = @iNoiLamViecId
                    AND nslv.IsDeleted <> 1
            )
    )
    SELECT
        NhanSuChinhLyId,
        NhanSuId,
        DuAnId
    INTO #TEMP_NHANSU
    FROM CTE_NHANSU
    WHERE RN = 1;


    -- =====================================================
    -- 2. Lấy danh sách ChamCongId
    -- =====================================================

    IF OBJECT_ID('tempdb..#TEMP_CHAMCONG_ID') IS NOT NULL
        DROP TABLE #TEMP_CHAMCONG_ID;

    SELECT
        ns.NhanSuChinhLyId,
        ns.NhanSuId,
        ns.DuAnId,
        ISNULL(cc.Id, NEWID()) AS ChamCongId
    INTO #TEMP_CHAMCONG_ID
    FROM #TEMP_NHANSU ns
    OUTER APPLY
    (
        SELECT TOP 1
            cc.Id
        FROM CHAMCONGNHANSUCHINHLY cc
        WHERE cc.NhanSuId = ns.NhanSuId
            AND cc.DuAnId = ns.DuAnId
            AND cc.NoiLamViecId = @iNoiLamViecId
            AND cc.NgayChamCong >= CAST(@iNgayChamCong AS DATE)
            AND cc.NgayChamCong < DATEADD(DAY, 1, CAST(@iNgayChamCong AS DATE))
            AND cc.IsDeleted <> 1
        ORDER BY cc.Id DESC
    ) cc;


    -- =====================================================
    -- 3. Lấy danh sách công việc
    -- Ưu tiên công việc đã có trong chấm công
    -- Sau đó bổ sung công việc được phân công
    -- =====================================================

    IF OBJECT_ID('tempdb..#TEMP_CONGVIEC') IS NOT NULL
        DROP TABLE #TEMP_CONGVIEC;

    CREATE TABLE #TEMP_CONGVIEC
    (
        NhanSuChinhLyId UNIQUEIDENTIFIER,
        CongViecId UNIQUEIDENTIFIER,
        DinhMuc NVARCHAR(255),
        MucCong FLOAT NULL,
        DonVi FLOAT NULL,
        DonVi_GioCong FLOAT NULL,
        ThuTu INT,
        IsHienThiXoa BIT
    );

    -- 3.1. Công việc đã tồn tại trong chấm công
    ;WITH CTE_CONGVIEC_DA_CHAMCONG AS
    (
        SELECT
            tempCC.NhanSuChinhLyId,
            ct.CongViecId,
            ct.DinhMuc,
			ct.MucCong,
			ct.DonVi,
			ct.DonVi_GioCong,
            ROW_NUMBER() OVER
            (
                PARTITION BY tempCC.NhanSuChinhLyId, ct.CongViecId
                ORDER BY ct.Id DESC
            ) AS RN
        FROM #TEMP_CHAMCONG_ID tempCC
        INNER JOIN CHAMCONGNHANSUCHINHLY_CONGVIEC ct
            ON ct.ChamCongId = tempCC.ChamCongId
            AND ct.IsDeleted <> 1
        -- Chỉ lấy một dòng cho mỗi nhân sự + công việc
    )
    INSERT INTO #TEMP_CONGVIEC
    (
        NhanSuChinhLyId,
        CongViecId,
        DinhMuc,
        MucCong,
        DonVi,
        DonVi_GioCong,
        ThuTu,
        IsHienThiXoa
    )
    SELECT
        ct.NhanSuChinhLyId,
        ct.CongViecId,
        ct.DinhMuc,
        ct.MucCong,
        ct.DonVi,
        ct.DonVi_GioCong,
        1,
        CAST(1 AS BIT)
    FROM CTE_CONGVIEC_DA_CHAMCONG ct
    WHERE ct.RN = 1;


    -- 3.2. Bổ sung công việc được phân công nhưng chưa chấm công
    INSERT INTO #TEMP_CONGVIEC
    (
        NhanSuChinhLyId,
        CongViecId,
        DinhMuc,
        MucCong,
        DonVi,
        DonVi_GioCong,
        ThuTu,
        IsHienThiXoa
    )
    SELECT
        nscv.NhanSuChinhLyId,
        nscv.CongViecId,
        nscv.DinhMuc,
        nscv.MucCong,
        nscv.DonVi,
        nscv.DonVi_GioCong,
        2,
        CAST(0 AS BIT)
    FROM NHANSUCHINHLY_CONGVIEC nscv
    INNER JOIN #TEMP_NHANSU nscl
        ON nscl.NhanSuChinhLyId = nscv.NhanSuChinhLyId
    WHERE nscv.IsDeleted <> 1
        AND NOT EXISTS
        (
            SELECT 1
            FROM #TEMP_CONGVIEC temp
            WHERE temp.NhanSuChinhLyId = nscv.NhanSuChinhLyId
                AND temp.CongViecId = nscv.CongViecId
        );


    -- =====================================================
    -- 4. Lấy dữ liệu chấm công
    -- =====================================================

    IF OBJECT_ID('tempdb..#TEMP') IS NOT NULL
        DROP TABLE #TEMP;

    SELECT
        -- Thông tin chung
        @iDuAnId AS DuAnId,
        @iNoiLamViecId AS NoiLamViecId,
        @iNgayChamCong AS NgayChamCong,

        -- Thông tin chấm công
        ISNULL(cccv.Id, NEWID()) AS Id,
        tempCC.ChamCongId,

        -- Thông tin nhân sự
        nscl.NhanSuId,
        ns.MaNhanSu,
        ns.HoTen,
		RIGHT(ns.HoTen, CHARINDEX(' ', REVERSE(ns.HoTen) + ' ') - 1) AS Ten,

        -- Thông tin công việc
        cv.Id AS CongViecId,
        cv.TenGoi AS CongViec,

        -- Định mức
        nscv.MucCong,
        nscv.DinhMuc,

        -- Thông tin chấm công thường
        cccv.TGian,
        ISNULL(cccv.Loai, cv.Ma) AS Loai,
        ISNULL(cccv.NoiDung, cv.TenGoi) AS NoiDung,
        cccv.KLuong,

        -- Thông tin chấm công OT
        cccv.OT_TGian,
        ISNULL(cccv.OT_Loai, cv.Ma) AS OT_Loai,
        ISNULL(cccv.OT_NoiDung, cv.TenGoi) AS OT_NoiDung,
        cccv.OT_KLuong,

        -- Thông tin khác
        nscv.DonVi,
        nscv.DonVi_GioCong,
        cccv.TienThuongThem,

        N'[' + ns.MaNhanSu + N'] ' + ns.HoTen AS NhanSuHienThi,

        nscv.IsHienThiXoa

    INTO #TEMP
    FROM #TEMP_NHANSU nscl

    INNER JOIN #TEMP_CHAMCONG_ID tempCC
        ON tempCC.NhanSuChinhLyId = nscl.NhanSuChinhLyId

    INNER JOIN THONGTINNHANSU ns
        ON ns.Id = nscl.NhanSuId
        AND ns.IsDeleted <> 1

    INNER JOIN #TEMP_CONGVIEC nscv
        ON nscv.NhanSuChinhLyId = nscl.NhanSuChinhLyId

    INNER JOIN DM_CONGVIEC cv
        ON cv.Id = nscv.CongViecId
        AND cv.IsDeleted <> 1

    OUTER APPLY
    (
        SELECT TOP 1
            ct.Id,
            ct.TGian,
            ct.Loai,
            ct.NoiDung,
            ct.KLuong,
            ct.OT_TGian,
            ct.OT_Loai,
            ct.OT_NoiDung,
            ct.OT_KLuong,
            ct.DinhMuc,
            ct.TienThuongThem
        FROM CHAMCONGNHANSUCHINHLY_CONGVIEC ct
        WHERE ct.ChamCongId = tempCC.ChamCongId
            AND ct.CongViecId = nscv.CongViecId
            AND ct.IsDeleted <> 1
        ORDER BY ct.Id DESC
    ) cccv;


    -- =====================================================
    -- 5. Phân trang
    -- =====================================================

    SET @oTotalRow = (SELECT COUNT(*) FROM #TEMP);

    SELECT *, @iIsDieuChinh AS IsDieuChinh
    FROM #TEMP
    ORDER BY Ten
    OFFSET @iPageIndex * @iRowsPerPage ROWS
    FETCH NEXT @iRowsPerPage ROWS ONLY;


    -- =====================================================
    -- 6. Dọn dữ liệu tạm
    -- =====================================================

    DROP TABLE #TEMP;
    DROP TABLE #TEMP_CONGVIEC;
    DROP TABLE #TEMP_CHAMCONG_ID;
    DROP TABLE #TEMP_NHANSU;
END
GO
-- =============================================
-- Author:		nhidh
-- Create date: 23-10-2026
-- Description:	Lấy danh sách hợp đồng
-- Update:		25-11-2026 - nhidh - Đổi loại hợp đồng sang DM_LOAIHOPDONGLAODONG
-- =============================================
CREATE OR ALTER PROCEDURE sp_NHANSU_QUANLYHOPDONG_GetData
	-- Add the parameters for the stored procedure here
	@iNhanSuId UNIQUEIDENTIFIER
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here
	SELECT
		HD.Id,
		HD.NhanSuId,
		HD.SoHopDong,
		HD.LoaiHopDongId,
		HD.NgayHopDong,
		HD.HD_TuNgay,
		HD.HD_DenNgay,
		HD.LuongHopDong,
		LHD.TenGoi AS LoaiHopDong
	FROM NHANSU_QUANLYHOPDONG HD
	LEFT JOIN DM_LOAIHOPDONGLAODONG LHD
		ON LHD.Id = HD.LoaiHopDongId AND ISNULL(LHD.IsDeleted, 0) = 0 AND ISNULL(LHD.IsActived, 1) = 1
	WHERE HD.NhanSuId = @iNhanSuId
	  AND ISNULL(HD.IsDeleted, 0) = 0
	ORDER BY HD.HD_TuNgay DESC, HD.NgayTao DESC;
END
GO
