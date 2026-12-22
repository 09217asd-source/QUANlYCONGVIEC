-- =============================================
-- Author:      nhidh
-- Create date: 05/11/2026
-- Description: Lấy phụ cấp xăng xe theo chức danh nhân sự.
--              - NHANSU_PHUCAP_XANGXE_CHITIET.PhuCap lưu phần trăm hưởng,
--                không còn là số tiền cố định.
--              - Mức phụ cấp đủ tháng = Lương tối thiểu vùng cấu hình x Phần trăm hưởng / 100.
--              - Số ngày làm việc truyền vào được dùng làm mẫu số quy đổi; không dùng số ngày công chuẩn.
--              - Tiền thực hưởng = Mức phụ cấp đủ tháng x Số ngày hưởng / Số ngày làm việc trong tháng.
--              - Khớp ChucDanhId theo cấu hình NHANSU_PHUCAP_XANGXE & _CHITIET.
--              - ChucDanhId trong chi tiết có thể là chuỗi nhiều GUID phân cách dấu phẩy.
--              - Chức danh thuộc nhóm Quản lý (IsQuanLy = 1): tăng 1 bậc.
--              - Trình độ từ Cao đẳng trở xuống (TrinhDoChuyenMonId < 4): giảm 1 bậc.
--              - Tất cả các trường hợp nghỉ và làm tại nhà (WFH) đều không được nhận phụ cấp.
-- =============================================
CREATE   FUNCTION [dbo].[fn_NHANSU_PHIEUINLUONG_GetPhuCapXangXe]
(
    @iNhanSuId                    UNIQUEIDENTIFIER,
    @iChucDanhId                  UNIQUEIDENTIFIER = NULL,
    @iThangNam                    DATETIME = NULL,
    @iSoNgayLamViec               FLOAT = 0,
    @iSoNgayCongTieuChuan         FLOAT = 0,
    @iSoNgayNghi                  FLOAT = 0,
    @iSoNgayWFH                   FLOAT = 0,
    @iLuongToiThieuVung           FLOAT = 0
)
RETURNS TABLE
AS
RETURN
(
    WITH
    NHANSU_INFO AS
    (
        SELECT TOP (1)
            NS.TrinhDoChuyenMonId AS TrinhDoChuyenMonId,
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
            ISNULL(NCD.IsQuanLy, 0) AS IsQuanLy
        FROM NHANSU_INFO NI
        LEFT JOIN dbo.DM_CHUCDANH CD
            ON CD.Id = NI.ChucDanhId
           AND ISNULL(CD.IsDeleted, 0) = 0
        LEFT JOIN dbo.DM_NHOMCHUCDANH NCD
            ON NCD.Id = CD.NhomChucDanhId
           AND ISNULL(NCD.IsDeleted, 0) = 0
    ),
    CAU_HINH_AP_DUNG AS
    (
        SELECT TOP (1) XX.Id AS PhuCapId
        FROM dbo.NHANSU_PHUCAP_XANGXE XX
        WHERE ISNULL(XX.IsDeleted, 0) = 0
          AND ISNULL(XX.IsActived, 1) = 1
          AND (@iThangNam IS NULL OR XX.NgayApDung <= EOMONTH(@iThangNam))
        ORDER BY
            CASE
                WHEN @iThangNam IS NOT NULL
                 AND YEAR(XX.NgayApDung) = YEAR(@iThangNam)
                 AND MONTH(XX.NgayApDung) = MONTH(@iThangNam) THEN 0
                ELSE 1
            END ASC,
            XX.NgayApDung DESC,
            XX.NgayTao DESC
    ),
    BASE_TIER AS
    (
        SELECT TOP (1)
            CAST(CT_XX.PhuCap AS FLOAT) AS PhanTramHuong
        FROM CAU_HINH_AP_DUNG CH
        INNER JOIN dbo.NHANSU_PHUCAP_XANGXE_CHITIET CT_XX
            ON CT_XX.PhuCapId = CH.PhuCapId
           AND ISNULL(CT_XX.IsDeleted, 0) = 0
        CROSS JOIN NHANSU_INFO NI
        WHERE NI.ChucDanhId IS NOT NULL
          AND EXISTS
          (
              SELECT 1
              FROM STRING_SPLIT(CT_XX.ChucDanhId, ',') S
              WHERE TRY_CAST(LTRIM(RTRIM(S.value)) AS UNIQUEIDENTIFIER) = NI.ChucDanhId
          )
        ORDER BY CT_XX.PhuCap DESC
    ),
    NEXT_TIER AS
    (
        SELECT TOP (1)
            CAST(CT_XX.PhuCap AS FLOAT) AS PhanTramHuong
        FROM CAU_HINH_AP_DUNG CH
        INNER JOIN BASE_TIER BT ON 1 = 1
        INNER JOIN dbo.NHANSU_PHUCAP_XANGXE_CHITIET CT_XX
            ON CT_XX.PhuCapId = CH.PhuCapId
           AND ISNULL(CT_XX.IsDeleted, 0) = 0
           AND CT_XX.PhuCap > BT.PhanTramHuong
        ORDER BY CT_XX.PhuCap ASC
    ),
    PREV_TIER AS
    (
        SELECT TOP (1)
            CAST(CT_XX.PhuCap AS FLOAT) AS PhanTramHuong
        FROM CAU_HINH_AP_DUNG CH
        INNER JOIN BASE_TIER BT ON 1 = 1
        INNER JOIN dbo.NHANSU_PHUCAP_XANGXE_CHITIET CT_XX
            ON CT_XX.PhuCapId = CH.PhuCapId
           AND ISNULL(CT_XX.IsDeleted, 0) = 0
           AND CT_XX.PhuCap < BT.PhanTramHuong
        ORDER BY CT_XX.PhuCap DESC
    ),
    FINAL_PHUCAP AS
    (
        SELECT
            CAST(
                CASE
                    WHEN QL.IsQuanLy = 1
                        THEN COALESCE(NT.PhanTramHuong, BT.PhanTramHuong, 0)
                    WHEN NI.TrinhDoChuyenMonId IS NOT NULL
                     AND NI.TrinhDoChuyenMonId < 4
                        THEN COALESCE(PT.PhanTramHuong, BT.PhanTramHuong, 0)
                    ELSE ISNULL(BT.PhanTramHuong, 0)
                END
                -- Gate: nếu kỳ được đánh dấu KHÔNG chi xăng xe (tháng không có dự án) thì về 0.
                * CASE WHEN @iThangNam IS NOT NULL AND EXISTS (
                        SELECT 1 FROM dbo.HR_CAUHINH_LUONG CHL
                        WHERE CHL.Nam = YEAR(@iThangNam) AND CHL.Thang = MONTH(@iThangNam)
                          AND ISNULL(CHL.IsDeleted, 0) = 0 AND ISNULL(CHL.ChiXangXe, 1) = 0)
                       THEN 0 ELSE 1 END
                AS FLOAT
            ) AS PhanTramHuong
        FROM NHANSU_INFO NI
        CROSS JOIN QUAN_LY_INFO QL
        LEFT JOIN BASE_TIER BT ON 1 = 1
        LEFT JOIN NEXT_TIER NT ON 1 = 1
        LEFT JOIN PREV_TIER PT ON 1 = 1
    ),
    CALC_RESULT AS
    (
        SELECT
            FP.PhanTramHuong,
            CAST(ISNULL(@iLuongToiThieuVung, 0) AS FLOAT) AS LuongToiThieuVungApDung,
            CAST(ISNULL(@iLuongToiThieuVung, 0) * ISNULL(FP.PhanTramHuong, 0) / 100.0 AS FLOAT) AS MucPcXangXe,
            CAST(
                CASE
                    WHEN ISNULL(@iSoNgayLamViec, 0) - ISNULL(@iSoNgayNghi, 0) - ISNULL(@iSoNgayWFH, 0) < 0 THEN 0
                    ELSE ISNULL(@iSoNgayLamViec, 0) - ISNULL(@iSoNgayNghi, 0) - ISNULL(@iSoNgayWFH, 0)
                END
                AS FLOAT
            ) AS SoNgayHuongXangXe,
            CAST(ISNULL(@iSoNgayLamViec, 0) AS FLOAT) AS SoNgayLamViecApDung
        FROM FINAL_PHUCAP FP
    )
    SELECT
        ISNULL(CR.PhanTramHuong, 0) AS PhanTramHuong,
        ISNULL(CR.LuongToiThieuVungApDung, 0) AS LuongToiThieuVungApDung,
        ISNULL(CR.MucPcXangXe, 0) AS MucPcXangXe,
        CAST(
            ROUND(
                ISNULL(CR.SoNgayHuongXangXe, 0)
                * ISNULL(CR.MucPcXangXe, 0)
                / NULLIF(CR.SoNgayLamViecApDung, 0),
                0
            ) AS FLOAT
        ) AS PcXangXe,
        ISNULL(CR.SoNgayHuongXangXe, 0) AS SoNgayHuongXangXe
    FROM (SELECT 1 AS dummy) D
    LEFT JOIN CALC_RESULT CR ON 1 = 1
);
