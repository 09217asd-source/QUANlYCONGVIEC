/* =====================================================================================================
   04/12/2026 — THỐNG NHẤT QUY TẮC TÍNH TIỀN chấm công chỉnh lý ↔ sổ SHSL (BM12) — người dùng chọn «theo sổ SHSL / Excel, áp từ nay».
   Quy tắc (giống công thức file BM12 «CP NC chi tiet» / «CP NC chi tiet CN»):
     - Việc tính theo giờ (DM_CONGVIEC.LoaiChamCongId = 1 = CC):   giờ / 8 × mức công
     - Việc tính theo sản lượng (= 2 = NS):                           khối lượng / định mức × mức công
     - Phần OT (CC.OT / NS.OT):  như trên × hệ số OT;  OT ngày CHỦ NHẬT × hệ số CN (thay cho hệ số OT)
     - Mức công theo việc + ngày áp dụng (NHANSUCHINHLY_CONGVIEC); hệ số OT / CN theo người-dự án (NHANSUCHINHLY, mặc định 1,3 như file)
   «Từ nay»: chỉ áp cho ngày chấm công >= dbo.fn_CL_QuyTacTien_TuNgay() (04/12/2026) — tháng trước, tháng đã chi KHÔNG đổi.
   Sao lưu SP trước khi sửa: _saoluu_sp_BANGLUONGCHINHLY_GIAODICH_GetListPaging_{PROD,DEV}_truoc_04-12.sql. Chạy y hệt DEV + PROD.
   ===================================================================================================== */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
IF COL_LENGTH('dbo.NHANSUCHINHLY', 'HeSoOT') IS NULL ALTER TABLE dbo.NHANSUCHINHLY ADD HeSoOT FLOAT NULL;
GO
IF COL_LENGTH('dbo.NHANSUCHINHLY', 'HeSoCN') IS NULL ALTER TABLE dbo.NHANSUCHINHLY ADD HeSoCN FLOAT NULL;
GO
CREATE OR ALTER FUNCTION dbo.fn_CL_QuyTacTien_TuNgay()
RETURNS DATE
AS
BEGIN
    RETURN '2026-12-04';   -- mốc áp quy tắc thống nhất (C#: ChamCongNhanSuChinhLyService.QUY_TAC_TU_NGAY phải trùng)
END
GO
/*
	vunx đổi lại order by theo tên nhân sự
	update date 25/11/2026
	04/12/2026: thống nhất quy tắc tiền với sổ SHSL (BM12) — từ ngày chấm công dbo.fn_CL_QuyTacTien_TuNgay():
	OT × hệ số OT (NHANSUCHINHLY.HeSoOT, mặc định 1,3); OT ngày chủ nhật × hệ số CN (HeSoCN, mặc định 1,3). Trước mốc: giữ cách cũ (OT = giá thường).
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
                * CASE WHEN cc.NgayChamCong < dbo.fn_CL_QuyTacTien_TuNgay() THEN 1.0
                       WHEN DATEDIFF(DAY, '19000107', cc.NgayChamCong) % 7 = 0 THEN ISNULL(dg.HeSoCN, 1.3)   -- chủ nhật
                       ELSE ISNULL(dg.HeSoOT, 1.3) END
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
                nclcv.NgayApDung,
                ncl.HeSoOT,
                ncl.HeSoCN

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
