-- =============================================
-- Author:      nhidh
-- Create date: 04/11/2026
-- Description: Lấy số ngày làm việc, số ngày công tiêu chuẩn, số giờ công,
--              OT ngày thường, ngày nghỉ và ngày lễ của nhân sự theo tháng
--              - Ngày lễ được xác định theo HR_DM_NGAYNGHI_LE và được ưu tiên
--                hơn phân loại ngày nghỉ cuối tuần.
--              - Nhân sự cấu hình Đủ công chuẩn tháng (THONGTINNHANSU.IsChamCong = 0):
--                Tự động lấy số ngày công & số giờ công = Tiêu chuẩn tháng (không xét công việc)
--              - Nhân sự Tính theo giờ công việc (THONGTINNHANSU.IsChamCong = 1 hoặc NULL):
--                tính theo công việc hoàn thành từ DUAN_QUANLYCONGVIEC (tối đa không vượt quá ngày/giờ công tiêu chuẩn)
-- =============================================
CREATE   FUNCTION [dbo].[fn_NHANSU_PHIEUINLUONG_GetThongTinGioCong]
(
    @iNhanSuId   UNIQUEIDENTIFIER,
    @iThangNam   DATETIME
)
RETURNS TABLE
AS
RETURN
(
    WITH
    DATE_RANGE AS
    (
        SELECT
            DATEFROMPARTS(YEAR(@iThangNam), MONTH(@iThangNam), 1) AS TuNgay,
            EOMONTH(DATEFROMPARTS(YEAR(@iThangNam), MONTH(@iThangNam), 1)) AS DenNgay
    ),

    -- Tách danh sách ngày lễ riêng để JOIN trước khi tổng hợp.
    -- Không dùng EXISTS/NOT EXISTS trực tiếp trong SUM(CASE ...) vì SQL Server không hỗ trợ aggregate chứa subquery.
    NGAY_LE AS
    (
        SELECT DISTINCT CAST(NL.Ngay AS DATE) AS NgayLe
        FROM dbo.HR_DM_NGAYNGHI_LE NL
        CROSS JOIN DATE_RANGE DR
        WHERE ISNULL(NL.IsDeleted, 0) = 0
          AND ISNULL(NL.IsActived, 1) = 1
          AND CAST(NL.Ngay AS DATE) BETWEEN DR.TuNgay AND DR.DenNgay
    ),

    -- 0. Số ngày công và giờ công tiêu chuẩn trong tháng (trừ Thứ 7, CN)
    SOGIOTIEUCHUAN AS
    (
        SELECT
            COUNT(*) * 8 AS TongSoGioCongTieuChuan,
            COUNT(*)     AS TongSoNgayCongTieuChuan
        FROM (
            SELECT DATEADD(DAY, number, DR.TuNgay) AS work_date
            FROM master.dbo.spt_values
            CROSS JOIN DATE_RANGE DR
            WHERE type = 'P'
              AND number BETWEEN 0 AND DAY(DR.DenNgay) - 1
        ) d
        WHERE ((DATEPART(dw, work_date) + @@DATEFIRST - 2) % 7 + 1) NOT IN (6, 7)
    ),

    -- Kiểm tra chế độ tính công của nhân sự (IsChamCong = 0: Đủ công chuẩn tháng; 1/NULL: Tính theo giờ công việc)
    CHAM_CONG_CHECK AS
    (
        SELECT TOP (1)
            CAST(ISNULL(NS.IsChamCong, 1) AS BIT) AS IsChamCong
        FROM dbo.THONGTINNHANSU NS
        WHERE NS.Id = @iNhanSuId
          AND ISNULL(NS.IsDeleted, 0) = 0
    ),

    USER_INFO AS
    (
        SELECT TOP (1)
            TK.Id AS UserId,
            TK.UserName
        FROM dbo.THONGTINNHANSU NS
        INNER JOIN dbo.TAIKHOAN TK
            ON ISNULL(NS.MaNhanSu, N'') <> N''
           AND LTRIM(RTRIM(TK.MaNV)) = LTRIM(RTRIM(NS.MaNhanSu))
        WHERE NS.Id = @iNhanSuId
          AND ISNULL(NS.IsDeleted, 0) = 0
          AND ISNULL(TK.IsDeleted, 0) = 0
          AND ISNULL(TK.IsActived, 1) = 1
    ),

    -- 1. Giờ công chi tiết theo công việc của nhân sự
    TONGGIOCONGCVCT AS
    (
        SELECT
            CT.CongViecId,
            SUM(CASE WHEN CT.IsOT = 0 THEN ISNULL(CT.SoGioCong, 0) ELSE 0 END) AS SoGioCong,
            SUM(CASE
                    WHEN CT.IsOT = 1
                     AND NL.NgayLe IS NULL
                     AND ((DATEPART(dw, CT.NgayHoanThanh) + @@DATEFIRST - 2) % 7 + 1) NOT IN (6, 7)
                        THEN ISNULL(CT.SoGioCong, 0)
                    ELSE 0
                END) AS SoGioCongOT,
            SUM(CASE
                    WHEN CT.IsOT = 1
                     AND NL.NgayLe IS NULL
                     AND ((DATEPART(dw, CT.NgayHoanThanh) + @@DATEFIRST - 2) % 7 + 1) IN (6, 7)
                        THEN ISNULL(CT.SoGioCong, 0)
                    ELSE 0
                END) AS SoGioCongOTWeekend,
            SUM(CASE
                    WHEN CT.IsOT = 1
                     AND NL.NgayLe IS NOT NULL
                        THEN ISNULL(CT.SoGioCong, 0)
                    ELSE 0
                END) AS SoGioCongOTLe
        FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT
        INNER JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = CT.CongViecId
        CROSS JOIN DATE_RANGE DR
        LEFT JOIN NGAY_LE NL ON NL.NgayLe = CAST(CT.NgayHoanThanh AS DATE)
        CROSS JOIN USER_INFO U
        WHERE ISNULL(CT.IsDeleted, 0) = 0
          AND ISNULL(CV.IsDeleted, 0) = 0
          AND CV.NguoiThucHienId = U.UserId
          AND CT.NgayHoanThanh >= DR.TuNgay
          AND CT.NgayHoanThanh <= DR.DenNgay
        GROUP BY CT.CongViecId
    ),

    -- 2. Giờ fix bug theo công việc
    FIXBUGLOICONGVIEC AS
    (
        SELECT
            CVL.CongViecId,
            SUM(ISNULL(CVL.SoGioFix, 0)) AS SoGioFix
        FROM dbo.DUAN_QUANLYCONGVIEC_LOI CVL
        INNER JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = CVL.CongViecId
        CROSS JOIN DATE_RANGE DR
        CROSS JOIN USER_INFO U
        WHERE ISNULL(CVL.IsDeleted, 0) = 0
          AND ISNULL(CV.IsDeleted, 0) = 0
          AND CV.NguoiThucHienId = U.UserId
          AND CVL.NgayFix >= DR.TuNgay
          AND CVL.NgayFix <= DR.DenNgay
        GROUP BY CVL.CongViecId
    ),

    -- 3. Giờ test theo tài khoản (UserName)
    TESTCONGVIEC AS
    (
        SELECT
            ISNULL(SUM(CASE WHEN CVL.IsOT = 0 THEN ISNULL(CVL.SoGioTest, 0) ELSE 0 END), 0) AS SoGioTest,
            ISNULL(SUM(CASE
                            WHEN CVL.IsOT = 1
                             AND NL.NgayLe IS NULL
                             AND ((DATEPART(dw, CVL.NgayTest) + @@DATEFIRST - 2) % 7 + 1) NOT IN (6, 7)
                                THEN ISNULL(CVL.SoGioTest, 0)
                            ELSE 0
                        END), 0) AS SoGioTestOT,
            ISNULL(SUM(CASE
                            WHEN CVL.IsOT = 1
                             AND NL.NgayLe IS NULL
                             AND ((DATEPART(dw, CVL.NgayTest) + @@DATEFIRST - 2) % 7 + 1) IN (6, 7)
                                THEN ISNULL(CVL.SoGioTest, 0)
                            ELSE 0
                        END), 0) AS SoGioTestOTWeekend,
            ISNULL(SUM(CASE
                            WHEN CVL.IsOT = 1
                             AND NL.NgayLe IS NOT NULL
                                THEN ISNULL(CVL.SoGioTest, 0)
                            ELSE 0
                        END), 0) AS SoGioTestOTLe
        FROM dbo.DUAN_QUANLYCONGVIEC_LOI CVL
        INNER JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET CT ON CT.Id = CVL.ChiTietCongViecId
        INNER JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = CVL.CongViecId
        CROSS JOIN DATE_RANGE DR
        LEFT JOIN NGAY_LE NL ON NL.NgayLe = CAST(CVL.NgayTest AS DATE)
        CROSS JOIN USER_INFO U
        WHERE ISNULL(CVL.IsDeleted, 0) = 0
          AND ISNULL(CT.IsDeleted, 0) = 0
          AND ISNULL(CV.IsDeleted, 0) = 0
          AND CT.NguoiTao <> CVL.NguoiTao
          AND CVL.NguoiTao = U.UserName
          AND CVL.NgayTest >= DR.TuNgay
          AND CVL.NgayTest <= DR.DenNgay
    ),

    -- 4. Tổng hợp giờ công việc đã hoàn thành (TrangThaiId = 6)
    CONGVIEC_SUMMARY AS
    (
        SELECT
            ISNULL(SUM(ISNULL(CT.SoGioCong, 0) + ISNULL(FX.SoGioFix, 0)), 0) AS SoGioCongViec,
            ISNULL(SUM(ISNULL(CT.SoGioCongOT, 0)), 0) AS SoGioOTCongViec,
            ISNULL(SUM(ISNULL(CT.SoGioCongOTWeekend, 0)), 0) AS SoGioOTWeekendCongViec,
            ISNULL(SUM(ISNULL(CT.SoGioCongOTLe, 0)), 0) AS SoGioOTLeCongViec
        FROM dbo.DUAN_QUANLYCONGVIEC CV
        CROSS JOIN USER_INFO U
        LEFT JOIN TONGGIOCONGCVCT CT ON CT.CongViecId = CV.Id
        LEFT JOIN FIXBUGLOICONGVIEC FX ON FX.CongViecId = CV.Id
        WHERE ISNULL(CV.IsDeleted, 0) = 0
          AND ISNULL(CV.TrangThaiId, 0) = 6
          AND CV.NguoiThucHienId = U.UserId
    ),

    -- 5. Nghỉ phép đã duyệt trong tháng
    NGHI_PHEP_SUMMARY AS
    (
        SELECT
            -- Giữ tổng ngày nghỉ để phục vụ các nghiệp vụ phụ cấp hiện có.
            -- Đồng thời tách riêng giờ nghỉ hưởng lương/không hưởng lương để tính lương.
            ISNULL(
                ROUND(
                    SUM(
                        CASE
                            WHEN (ISNULL(NP.GioHuongLuong, 0) + ISNULL(NP.GioKhongHuongLuong, 0)) > 0
                                THEN (ISNULL(NP.GioHuongLuong, 0) + ISNULL(NP.GioKhongHuongLuong, 0)) / 8.0
                            ELSE DATEDIFF(DAY,
                                          CASE WHEN NP.TuNgay < DR.TuNgay THEN DR.TuNgay ELSE NP.TuNgay END,
                                          CASE WHEN NP.DenNgay > DR.DenNgay THEN DR.DenNgay ELSE NP.DenNgay END
                                 ) + 1
                        END
                    ),
                    2
                ),
                0
            ) AS SoNgayNghi,
            ISNULL(ROUND(SUM(ISNULL(NP.GioHuongLuong, 0)), 2), 0) AS SoGioNghiHuongLuong,
            ISNULL(ROUND(SUM(ISNULL(NP.GioKhongHuongLuong, 0)), 2), 0) AS SoGioNghiKhongHuongLuong
        FROM dbo.NS_NGHIPHEP NP
        CROSS JOIN DATE_RANGE DR
        CROSS JOIN USER_INFO U
        WHERE ISNULL(NP.IsDeleted, 0) = 0
          AND NP.TrangThaiDuyetId = 2
          AND NP.UserId = U.UserId
          AND NP.TuNgay <= DR.DenNgay
          AND NP.DenNgay >= DR.TuNgay
    ),

    -- 6. Làm việc tại nhà đã duyệt trong tháng
    LAM_VIEC_TAI_NHA_SUMMARY AS
    (
        SELECT
            ISNULL(CAST(COUNT(DISTINCT CAST(WN.ThoiGian AS DATE)) AS FLOAT), 0) AS SoNgayWFH
        FROM dbo.NS_LAMVIECTAINHA WN
        CROSS JOIN DATE_RANGE DR
        CROSS JOIN USER_INFO U
        WHERE ISNULL(WN.IsDeleted, 0) = 0
          AND ISNULL(WN.IsActived, 1) = 1
          AND WN.TrangThaiDuyetId = 2
          AND WN.UserId = U.UserId
          AND WN.ThoiGian >= DR.TuNgay
          AND WN.ThoiGian <= DR.DenNgay
    )

    -- 7. Kết quả trả về
    SELECT
        CAST(
            CASE
                WHEN ISNULL(CC.IsChamCong, 1) = 0
                    THEN ISNULL(TC.TongSoNgayCongTieuChuan, 0)
                WHEN ROUND((ISNULL(CS.SoGioCongViec, 0) + ISNULL(T.SoGioTest, 0)) / 8.0, 2) > ISNULL(TC.TongSoNgayCongTieuChuan, 0)
                    THEN ISNULL(TC.TongSoNgayCongTieuChuan, 0)
                ELSE ROUND(
                    (ISNULL(CS.SoGioCongViec, 0) + ISNULL(T.SoGioTest, 0)) / 8.0,
                    2
                )
            END AS FLOAT
        ) AS SoNgayLamViec,

        CAST(
            ISNULL(TC.TongSoNgayCongTieuChuan, 0)
            AS FLOAT
        ) AS SoNgayCongTieuChuan,

        CAST(
            CASE
                WHEN ISNULL(CC.IsChamCong, 1) = 0
                    THEN ISNULL(TC.TongSoGioCongTieuChuan, 0)
                WHEN (ISNULL(CS.SoGioCongViec, 0) + ISNULL(T.SoGioTest, 0)) > ISNULL(TC.TongSoGioCongTieuChuan, 0)
                    THEN ISNULL(TC.TongSoGioCongTieuChuan, 0)
                ELSE ISNULL(CS.SoGioCongViec, 0) + ISNULL(T.SoGioTest, 0)
            END AS FLOAT
        ) AS SoGioCong,

        CAST(
            ISNULL(TC.TongSoGioCongTieuChuan, 0)
            AS FLOAT
        ) AS SoGioCongTieuChuan,

        CAST(
            ISNULL(CS.SoGioOTCongViec, 0) + ISNULL(T.SoGioTestOT, 0)
            AS FLOAT
        ) AS SoGioOT,

        CAST(
            ISNULL(CS.SoGioOTWeekendCongViec, 0) + ISNULL(T.SoGioTestOTWeekend, 0)
            AS FLOAT
        ) AS SoGioCongOTWeekend,

        CAST(
            ISNULL(CS.SoGioOTLeCongViec, 0) + ISNULL(T.SoGioTestOTLe, 0)
            AS FLOAT
        ) AS SoGioOTLe,

        CAST(
            (ISNULL(CS.SoGioOTCongViec, 0) + ISNULL(T.SoGioTestOT, 0))
            + (ISNULL(CS.SoGioOTWeekendCongViec, 0) + ISNULL(T.SoGioTestOTWeekend, 0))
            + (ISNULL(CS.SoGioOTLeCongViec, 0) + ISNULL(T.SoGioTestOTLe, 0))
            AS FLOAT
        ) AS TongGioOT,

        CAST(ISNULL(NPS.SoNgayNghi, 0) AS FLOAT) AS SoNgayNghi,
        CAST(ISNULL(NPS.SoGioNghiHuongLuong, 0) AS FLOAT) AS SoGioNghiHuongLuong,
        CAST(ISNULL(NPS.SoGioNghiKhongHuongLuong, 0) AS FLOAT) AS SoGioNghiKhongHuongLuong,
        CAST(ISNULL(NPS.SoGioNghiHuongLuong, 0) / 8.0 AS FLOAT) AS SoNgayNghiHuongLuong,
        CAST(ISNULL(NPS.SoGioNghiKhongHuongLuong, 0) / 8.0 AS FLOAT) AS SoNgayNghiKhongHuongLuong,
        CAST(ISNULL(WFHS.SoNgayWFH, 0) AS FLOAT) AS SoNgayWFH

    FROM SOGIOTIEUCHUAN TC
    CROSS JOIN CHAM_CONG_CHECK CC
    CROSS JOIN CONGVIEC_SUMMARY CS
    CROSS JOIN TESTCONGVIEC T
    CROSS JOIN NGHI_PHEP_SUMMARY NPS
    CROSS JOIN LAM_VIEC_TAI_NHA_SUMMARY WFHS
);
