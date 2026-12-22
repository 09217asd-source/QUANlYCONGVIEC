-- =============================================
-- Author:      nhidh
-- Create date: 05/11/2026
-- Description: Lấy mức phụ cấp cơm trưa và thành tiền theo thâm niên nhân sự
--              - Thâm niên tính theo số năm từ NgayKyHopDong
--              - Điều chỉnh bậc theo TrinhDoChuyenMonId và Cấp quản lý (IsQuanLy):
--                  + TrinhDoChuyenMonId IN (5, 6) HOẶC IsQuanLy = 1: tính lên 1 bậc
--                  + TrinhDoChuyenMonId < 4: tính xuống 1 bậc (min bậc thấp nhất)
--                  + Còn lại: giữ đúng bậc theo thâm niên
--              - Nghỉ và làm tại nhà (WFH): không nhận phụ cấp, trừ thâm niên > 9 năm hưởng trọn theo ngày công chuẩn
-- =============================================
CREATE   FUNCTION [dbo].[fn_NHANSU_PHIEUINLUONG_GetPhuCapComTrua]
(
    @iNhanSuId              UNIQUEIDENTIFIER,
    @iChucDanhId            UNIQUEIDENTIFIER = NULL,
    @iThangNam              DATETIME = NULL,
    @iSoNgayLamViec         FLOAT = 0,
    @iSoNgayCongTieuChuan   FLOAT = 0,
    @iSoNgayNghi            FLOAT = 0,
    @iSoNgayWFH             FLOAT = 0
)
RETURNS TABLE
AS
RETURN
(
    WITH
    NHANSU_INFO AS
    (
        SELECT TOP (1)
            NS.NgayKyHopDong                        AS NgayBatDau,
            NS.TrinhDoChuyenMonId                   AS TrinhDoChuyenMonId,
            COALESCE(
                @iChucDanhId,
                (
                    SELECT TOP (1) DCD.ChucDanhId
                    FROM dbo.NHANSU_DIENBIENCHUCDANH DCD
                    WHERE DCD.NhanSuId = NS.Id
                      AND ISNULL(DCD.IsDeleted, 0) = 0
                      AND ISNULL(DCD.IsActived, 1) = 1
                      AND ISNULL(DCD.IsChucDanhChinh, 0) = 1
                      AND (@iThangNam IS NULL OR CAST(DCD.NgayBatDau AS DATE) <= EOMONTH(@iThangNam))
                    ORDER BY DCD.NgayBatDau DESC, DCD.NgayTao DESC
                ),
                NS.ChucDanhId,
                NS.ChucVuId
            ) AS ChucDanhId
        FROM dbo.THONGTINNHANSU NS
        WHERE NS.Id = @iNhanSuId
          AND ISNULL(NS.IsDeleted, 0) = 0
    ),
    QUAN_LY_INFO AS
    (
        SELECT TOP (1)
            CASE WHEN ISNULL(NCD.IsQuanLy, 0) = 1 OR ISNULL(CV.IsLeader, 0) = 1 THEN 1 ELSE 0 END AS IsQuanLy
        FROM NHANSU_INFO NI
        LEFT JOIN dbo.DM_CHUCDANH CD
            ON CD.Id = NI.ChucDanhId
           AND ISNULL(CD.IsDeleted, 0) = 0
        LEFT JOIN dbo.DM_NHOMCHUCDANH NCD
            ON NCD.Id = CD.NhomChucDanhId
           AND ISNULL(NCD.IsDeleted, 0) = 0
        LEFT JOIN dbo.DM_CHUCVU CV
            ON CV.Id = NI.ChucDanhId
           AND ISNULL(CV.IsDeleted, 0) = 0
    ),
    THAM_NIEN AS
    (
        SELECT
            CASE
                WHEN NI.NgayBatDau IS NULL THEN 0
                WHEN @iThangNam IS NULL THEN 0
                WHEN DATEDIFF(MONTH, NI.NgayBatDau, EOMONTH(@iThangNam)) < 0 THEN 0
                ELSE FLOOR(DATEDIFF(MONTH, NI.NgayBatDau, EOMONTH(@iThangNam)) / 12.0)
            END AS SoNam,
            NI.TrinhDoChuyenMonId,
            QL.IsQuanLy
        FROM NHANSU_INFO NI
        CROSS JOIN QUAN_LY_INFO QL
    ),
    CAU_HINH_AP_DUNG AS
    (
        SELECT TOP (1) COM.Id AS PhuCapId
        FROM dbo.NHANSU_PHUCAP_COMTRUA COM
        WHERE ISNULL(COM.IsDeleted, 0) = 0
          AND ISNULL(COM.IsActived, 1) = 1
          AND (@iThangNam IS NULL OR COM.NgayApDung <= EOMONTH(@iThangNam))
        ORDER BY
            CASE
                WHEN @iThangNam IS NOT NULL
                 AND YEAR(COM.NgayApDung) = YEAR(@iThangNam)
                 AND MONTH(COM.NgayApDung) = MONTH(@iThangNam) THEN 0
                ELSE 1
            END ASC,
            COM.NgayApDung DESC,
            COM.NgayTao DESC
    ),
    BASE_TIER AS
    (
        SELECT TOP (1)
            CT.Nam,
            CT.PhuCap
        FROM CAU_HINH_AP_DUNG CH
        INNER JOIN dbo.NHANSU_PHUCAP_COMTRUA_CHITIET CT
            ON CT.PhuCapId = CH.PhuCapId
           AND ISNULL(CT.IsDeleted, 0) = 0
        CROSS JOIN THAM_NIEN TN
        WHERE CT.Nam <= TN.SoNam
        ORDER BY CT.Nam DESC
    ),
    NEXT_TIER AS
    (
        SELECT TOP (1)
            CT.PhuCap
        FROM CAU_HINH_AP_DUNG CH
        INNER JOIN BASE_TIER BT ON 1 = 1
        INNER JOIN dbo.NHANSU_PHUCAP_COMTRUA_CHITIET CT
            ON CT.PhuCapId = CH.PhuCapId
           AND ISNULL(CT.IsDeleted, 0) = 0
           AND CT.Nam > BT.Nam
        ORDER BY CT.Nam ASC
    ),
    PREV_TIER AS
    (
        SELECT TOP (1)
            CT.PhuCap
        FROM CAU_HINH_AP_DUNG CH
        INNER JOIN BASE_TIER BT ON 1 = 1
        INNER JOIN dbo.NHANSU_PHUCAP_COMTRUA_CHITIET CT
            ON CT.PhuCapId = CH.PhuCapId
           AND ISNULL(CT.IsDeleted, 0) = 0
           AND CT.Nam < BT.Nam
        ORDER BY CT.Nam DESC
    ),
    FINAL_PHUCAP AS
    (
        SELECT
            CAST(
                CASE
                    -- Thạc sĩ/Tiến sĩ (5, 6) hoặc Quản lý (IsQuanLy = 1): tính lên 1 bậc
                    WHEN TN.TrinhDoChuyenMonId IN (5, 6) OR TN.IsQuanLy = 1
                        THEN COALESCE(NT.PhuCap, BT.PhuCap, 0)

                    -- Trình độ dưới 4 (< 4): tính xuống 1 bậc (min bậc 1)
                    WHEN TN.TrinhDoChuyenMonId IS NOT NULL AND TN.TrinhDoChuyenMonId < 4
                        THEN COALESCE(PT.PhuCap, BT.PhuCap, 0)

                    -- Còn lại giữ đúng bậc thâm niên
                    ELSE ISNULL(BT.PhuCap, 0)
                END
                AS FLOAT
            ) AS MucPcComTrua,
            TN.SoNam
        FROM THAM_NIEN TN
        LEFT JOIN BASE_TIER BT ON 1 = 1
        LEFT JOIN NEXT_TIER NT ON 1 = 1
        LEFT JOIN PREV_TIER PT ON 1 = 1
    ),
    CALC_RESULT AS
    (
        SELECT
            FP.MucPcComTrua,
            FP.SoNam,
            CAST(
                CASE
                    -- Thâm niên trên 9 năm (> 9): Hưởng trọn phụ cấp theo số ngày công tiêu chuẩn
                    WHEN FP.SoNam > 9
                        THEN CASE
                            WHEN ISNULL(@iSoNgayCongTieuChuan, 0) > 0 THEN @iSoNgayCongTieuChuan
                            ELSE ISNULL(@iSoNgayLamViec, 0)
                        END
                    -- Thâm niên <= 9 năm: Nghỉ và làm tại nhà không được nhận phụ cấp
                    ELSE CASE
                        WHEN (ISNULL(@iSoNgayLamViec, 0) - ISNULL(@iSoNgayNghi, 0) - ISNULL(@iSoNgayWFH, 0)) < 0 THEN 0
                        ELSE (ISNULL(@iSoNgayLamViec, 0) - ISNULL(@iSoNgayNghi, 0) - ISNULL(@iSoNgayWFH, 0))
                    END
                END
                AS FLOAT
            ) AS SoNgayHuongComTrua
        FROM FINAL_PHUCAP FP
    )
    SELECT
        ISNULL(CR.MucPcComTrua, 0)          AS MucPcComTrua,
        CAST(
            ROUND(
                ISNULL(CR.SoNgayHuongComTrua, 0) * ISNULL(CR.MucPcComTrua, 0),
                0
            ) AS FLOAT
        )                                   AS PcComTrua,
        ISNULL(CR.SoNgayHuongComTrua, 0)    AS SoNgayHuongComTrua
    FROM (SELECT 1 AS dummy) D
    LEFT JOIN CALC_RESULT CR ON 1 = 1
);
