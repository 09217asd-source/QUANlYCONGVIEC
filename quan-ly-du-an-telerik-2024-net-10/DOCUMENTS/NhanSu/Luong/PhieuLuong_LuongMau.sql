/* =====================================================================================
   PHIẾU LƯƠNG theo công thức mẫu (NS 3341), 30/11/2026 — bản gốc = PROD 30/11/2026, thêm khối «LƯƠNG THEO CÔNG THỨC MẪU»
   ở cuối: người có tham số lương mẫu thì phiếu lấy số đã lưu ở HR_BANGLUONG_THANG (= roster). Người khác giữ nguyên cách cũ.
   Chạy sau LuongMau_NS3341.sql. Tạo y hệt trên DEV và PROD.
   ===================================================================================== */
CREATE OR ALTER PROCEDURE [dbo].[sp_NHANSU_PHIEUINLUONG_GETPHIEUINLUONG]
(
    @iNhanSuId       UNIQUEIDENTIFIER = NULL,
    @iThangNam       DATETIME = NULL
)
AS
BEGIN
    SET NOCOUNT ON;

    IF @iThangNam IS NULL
        SET @iThangNam = GETDATE();

    SELECT TOP (1)
        NS.Id                                                                       AS NhanSuId,
        ISNULL(NS.MaNhanSu, N'')                                                    AS MaNhanSu,
        ISNULL(NS.HoTen, N'')                                                       AS HoTen,
        MONTH(@iThangNam)                                                           AS Thang,
        YEAR(@iThangNam)                                                            AS Nam,
        @iThangNam                                                                  AS ThangNam,

        -- Vị trí việc làm & Bậc lương từ NHANSU_DIENBIENCHUCDANH (IsChucDanhChinh = 1, ngày bắt đầu mới nhất)
        ISNULL(DCD.ViTriViecLam, N'')                                               AS ViTriViecLam,
        FORMAT(COALESCE(CAST(QT_BAC.BacLuong AS FLOAT), DCD.BacLuong, CAST(ISNULL(NS.BacLuong, 0) AS FLOAT)), '#,##0.##', 'vi-VN') AS BacLuong,

        -- Hệ số lương: ưu tiên quá trình bậc lương (QT_BAC) để KHỚP với Lương cơ bản (hệ số × LTTV),
        -- nếu không có mới lấy theo diễn biến chức danh / trình độ.
        FORMAT(COALESCE(
            QT_BAC.HeSoLuong,
            DCD.HeSoLuong,
            CAST(
                CASE
                    WHEN NS.TrinhDoChuyenMonId IN (5, 6) OR ISNULL(NCD_NS.IsQuanLy, 0) = 1
                        THEN COALESCE(HSL_NS_NEXT.HeSoLuong, NS.HeSoLuong, 0)
                    WHEN NS.TrinhDoChuyenMonId IS NOT NULL AND NS.TrinhDoChuyenMonId < 4
                        THEN COALESCE(HSL_NS_PREV.HeSoLuong, NS.HeSoLuong, 0)
                    ELSE ISNULL(NS.HeSoLuong, 0)
                END
                AS FLOAT
            )
        ), '#,##0.##', 'vi-VN') AS HeSoLuong,

        -- Lương tối thiểu vùng (HR_CAUHINH_LUONG) & lương áp dụng.
        -- Phân biệt cộng tác viên dựa vào hợp đồng hiệu lực trong kỳ; lương cơ bản lấy theo mốc mới nhất giữa Lương hợp đồng và Lương cơ bản.
        FORMAT(ISNULL(CHL.LuongToiThieuVung, 0), '#,##0.##', 'vi-VN')               AS LuongToiThieuVung,
        CAST(ISNULL(HD_CURR.IsCongTacVien, 0) AS BIT)                               AS IsCongTacVien,
        FORMAT(ISNULL(LCB_VAL.LuongCoBan, 0), '#,##0.##', 'vi-VN')                  AS LuongCoBan,

        -- Cộng tác viên không tham gia bảo hiểm.
        FORMAT(CAST(CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8)) THEN 0 ELSE ISNULL(CHL.TyLeBhNld, 10.5) END AS FLOAT), '#,##0.##', 'vi-VN') AS TyLeBhNld,
        FORMAT(CAST(CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8)) THEN 0 ELSE ROUND(ISNULL(LCB_VAL.LuongCoBan, 0) * (ISNULL(CHL.TyLeBhNld, 10.5) / 100.0), 0) END AS FLOAT), '#,##0.##', 'vi-VN') AS TienBhNld,
        FORMAT(CAST(CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8)) THEN 0 ELSE ISNULL(CHL.TyLeBhCty, 21.5) END AS FLOAT), '#,##0.##', 'vi-VN') AS TyLeBhCty,
        FORMAT(CAST(CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8)) THEN 0 ELSE ROUND(ISNULL(LCB_VAL.LuongCoBan, 0) * (ISNULL(CHL.TyLeBhCty, 21.5) / 100.0), 0) END AS FLOAT), '#,##0.##', 'vi-VN') AS TienBhCty,
        FORMAT(CAST(CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8)) THEN 0 ELSE ISNULL(CHL.TyLeBhNld, 10.5) + ISNULL(CHL.TyLeBhCty, 21.5) END AS FLOAT), '#,##0.##', 'vi-VN') AS TongTyLeBh,
        FORMAT(CAST(CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8)) THEN 0 ELSE ROUND(ISNULL(LCB_VAL.LuongCoBan, 0) * ((ISNULL(CHL.TyLeBhNld, 10.5) + ISNULL(CHL.TyLeBhCty, 21.5)) / 100.0), 0) END AS FLOAT), '#,##0.##', 'vi-VN') AS TongTienBh,

        -- Dữ liệu giờ công & ngày làm việc
        FORMAT(ISNULL(GC.SoNgayLamViec, 0), '#,##0.##', 'vi-VN')                    AS SoNgayLamViec,
        FORMAT(ISNULL(GC.SoNgayCongTieuChuan, 0), '#,##0.##', 'vi-VN')              AS SoNgayTieuChuan,
        FORMAT(ISNULL(GC.SoNgayCongTieuChuan, 0), '#,##0.##', 'vi-VN')              AS SoNgayCongTieuChuan,
        FORMAT(ISNULL(GC.SoGioCong, 0), '#,##0.##', 'vi-VN')                        AS SoGioCong,
        FORMAT(ISNULL(GC.SoGioCongTieuChuan, 0), '#,##0.##', 'vi-VN')               AS SoGioCongTieuChuan,
        FORMAT(ISNULL(GC.SoGioOT, 0), '#,##0.##', 'vi-VN')                          AS SoGioOT,
        FORMAT(ISNULL(GC.SoGioCongOTWeekend, 0), '#,##0.##', 'vi-VN')               AS SoGioCongOTWeekend,
        FORMAT(ISNULL(GC.SoGioOTLe, 0), '#,##0.##', 'vi-VN')                        AS SoGioOTLe,
        FORMAT(ISNULL(GC.TongGioOT, 0), '#,##0.##', 'vi-VN')                        AS TongGioOT,
        FORMAT(ISNULL(OT.LuongGio, 0), '#,##0.##', 'vi-VN')                         AS LuongGio,
        FORMAT(ISNULL(CHL.HeSoOtNgayThuong, 1.5), '#,##0.##', 'vi-VN')              AS HeSoOtNgayThuong,
        FORMAT(ISNULL(CHL.HeSoOtNgayNghi, 2), '#,##0.##', 'vi-VN')                  AS HeSoOtNgayNghi,
        FORMAT(ISNULL(CHL.HeSoOtNgayLe, 3), '#,##0.##', 'vi-VN')                    AS HeSoOtNgayLe,
        FORMAT(ISNULL(OT.TienOtNgayThuong, 0), '#,##0.##', 'vi-VN')                 AS TienOtNgayThuong,
        FORMAT(ISNULL(OT.TienOtNgayNghi, 0), '#,##0.##', 'vi-VN')                   AS TienOtNgayNghi,
        FORMAT(ISNULL(OT.TienOtNgayLe, 0), '#,##0.##', 'vi-VN')                     AS TienOtNgayLe,
        FORMAT(ISNULL(OT.TienOt, 0), '#,##0.##', 'vi-VN')                           AS TienOt,
        FORMAT(ISNULL(GC.SoNgayNghi, 0), '#,##0.##', 'vi-VN')                       AS SoNgayNghi,
        FORMAT(ISNULL(GC.SoGioNghiHuongLuong, 0), '#,##0.##', 'vi-VN')              AS SoGioNghiHuongLuong,
        FORMAT(ISNULL(GC.SoGioNghiKhongHuongLuong, 0), '#,##0.##', 'vi-VN')         AS SoGioNghiKhongHuongLuong,
        FORMAT(ISNULL(GC.SoNgayNghiHuongLuong, 0), '#,##0.##', 'vi-VN')             AS SoNgayNghiHuongLuong,
        FORMAT(ISNULL(GC.SoNgayNghiKhongHuongLuong, 0), '#,##0.##', 'vi-VN')        AS SoNgayNghiKhongHuongLuong,
        FORMAT(ISNULL(GC.SoNgayWFH, 0), '#,##0.##', 'vi-VN')                        AS SoNgayWFH,

        -- Chi tiết các khoản giảm trừ tại Mục V.
        FORMAT(CAST(ISNULL(GIAM_TRU.LuongGioGiamTru, 0) AS FLOAT), '#,##0.##', 'vi-VN')          AS LuongGioGiamTru,
        FORMAT(CAST(ISNULL(GIAM_TRU.SoGioThieuCong, 0) AS FLOAT), '#,##0.##', 'vi-VN')           AS SoGioThieuCong,
        FORMAT(CAST(ISNULL(GIAM_TRU.TienThieuCong, 0) AS FLOAT), '#,##0.##', 'vi-VN')            AS TienThieuCong,
        FORMAT(CAST(ISNULL(GIAM_TRU.TienNghiKhongHuongLuong, 0) AS FLOAT), '#,##0.##', 'vi-VN')  AS TienNghiKhongHuongLuong,
        FORMAT(CAST(ISNULL(TAM_UNG.TienTamUng, 0) AS FLOAT), '#,##0.##', 'vi-VN')                AS TienTamUng,
        FORMAT(CAST(
            ISNULL(GIAM_TRU.TienThieuCong, 0)
            + ISNULL(GIAM_TRU.TienNghiKhongHuongLuong, 0)
            + ISNULL(TAM_UNG.TienTamUng, 0)
            + CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8)) THEN 0
                   ELSE ROUND(ISNULL(LCB_VAL.LuongCoBan, 0) * (ISNULL(CHL.TyLeBhNld, 10.5) / 100.0), 0)
              END
            AS FLOAT
        ), '#,##0.##', 'vi-VN') AS TongGiamTru,
        GIAM_TRU_JSON.DsGiamTruJson                                               AS DsGiamTruJson,

        -- Cộng tác viên không hưởng phụ cấp cơm trưa và xăng xe.
        -- Các phụ cấp khác vẫn được giữ nguyên ở phần phụ cấp ngoài lương.
        FORMAT(CAST(CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8)) THEN 0 ELSE ISNULL(PC_COM.MucPcComTrua, 0) END AS FLOAT), '#,##0.##', 'vi-VN') AS MucPcComTrua,
        FORMAT(CAST(CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8)) THEN 0 ELSE ISNULL(PC_COM.PcComTrua, 0) + ISNULL(PC_KHAC.TienPcComTrua, 0) END AS FLOAT), '#,##0.##', 'vi-VN') AS PcComTrua,
        FORMAT(CAST(CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8)) THEN 0 ELSE ISNULL(PC_COM.SoNgayHuongComTrua, 0) END AS FLOAT), '#,##0.##', 'vi-VN') AS SoNgayHuongComTrua,
        FORMAT(CAST(CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8)) THEN 0 ELSE ISNULL(PC_XX.MucPcXangXe, 0) END AS FLOAT), '#,##0.##', 'vi-VN') AS MucPcXangXe,
        FORMAT(CAST(CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8)) THEN 0 ELSE ISNULL(PC_XX.PcXangXe, 0) + ISNULL(PC_KHAC.TienPcXangXe, 0) END AS FLOAT), '#,##0.##', 'vi-VN') AS PcXangXe,
        FORMAT(CAST(CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8)) THEN 0 ELSE ISNULL(PC_XX.SoNgayHuongXangXe, 0) END AS FLOAT), '#,##0.##', 'vi-VN') AS SoNgayHuongXangXe,
        FORMAT(CAST(CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8)) THEN 0
                  ELSE ISNULL(PC_COM.PcComTrua, 0) + ISNULL(PC_KHAC.TienPcComTrua, 0)
                     + ISNULL(PC_XX.PcXangXe, 0) + ISNULL(PC_KHAC.TienPcXangXe, 0)
             END AS FLOAT), '#,##0.##', 'vi-VN') AS TongPcTheoLuong,

        -- PC Chuyên cần tạm thời tắt. Giữ nguyên đoạn code bên dưới để bật lại khi cần:
        -- ISNULL(PC_CC.TienChuyenCan, 0) AS PcChuyenCan,
        -- CAST(ISNULL(PC_KHAC.TongDinhMucNgoaiLuong, 0) + ISNULL(PC_CC.TienChuyenCan, 0) AS FLOAT) AS TongDinhMucNgoaiLuong,
        -- CAST(ROUND((ISNULL(PC_KHAC.TongDinhMucNgoaiLuong, 0) + ISNULL(PC_CC.TienChuyenCan, 0)) / ISNULL(NULLIF(CHL.SoNgayCongChuan, 0), 23.0), 0) AS TongUngDaNgay,
        -- CAST(ROUND(((ISNULL(PC_KHAC.TongDinhMucNgoaiLuong, 0) + ISNULL(PC_CC.TienChuyenCan, 0)) / ISNULL(NULLIF(CHL.SoNgayCongChuan, 0), 23.0)) * ISNULL(GC.SoNgayLamViec, 0), 0) AS TongPhuCapNgoaiLuong,
        FORMAT(CAST(0 AS FLOAT), '#,##0.##', 'vi-VN') AS PcChuyenCan,
        FORMAT(CAST(ISNULL(PC_KHAC.TongDinhMucNgoaiLuong, 0) AS FLOAT), '#,##0.##', 'vi-VN') AS TongDinhMucNgoaiLuong,
        -- Không còn phân bổ phụ cấp theo ngày; giữ field để tương thích DTO/API.
        FORMAT(CAST(0 AS FLOAT), '#,##0.##', 'vi-VN') AS TongUngDaNgay,
        FORMAT(CAST(ISNULL(PC_KHAC.TongDinhMucNgoaiLuong, 0) AS FLOAT), '#,##0.##', 'vi-VN') AS TongPhuCapNgoaiLuong,
        FORMAT(CAST(
            CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8)) THEN 0
                 ELSE ISNULL(PC_COM.PcComTrua, 0) + ISNULL(PC_KHAC.TienPcComTrua, 0)
                    + ISNULL(PC_XX.PcXangXe, 0) + ISNULL(PC_KHAC.TienPcXangXe, 0)
            END
            + ISNULL(PC_KHAC.TongDinhMucNgoaiLuong, 0)
            + CASE WHEN ISNULL(GC.TongGioOT, 0) > 0 THEN ISNULL(OT.TienOt, 0) ELSE 0 END
            AS FLOAT
        ), '#,##0.##', 'vi-VN') AS TongPhuCap,
        PC_NGOAILUONG_JSON.DsPhuCapNgoaiLuongJson                                   AS DsPhuCapNgoaiLuongJson,
        PC_JSON.DsPhuCapJson                                                        AS DsPhuCapJson,

        -- Thực lĩnh: tổng thu nhập trừ thiếu công, nghỉ không hưởng lương, tạm ứng lương và bảo hiểm NLĐ.
        FORMAT(CAST(ROUND(ISNULL(LCB_VAL.LuongCoBan, 0)
             + CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8)) THEN 0
                    ELSE ISNULL(PC_COM.PcComTrua, 0) + ISNULL(PC_KHAC.TienPcComTrua, 0)
                       + ISNULL(PC_XX.PcXangXe, 0) + ISNULL(PC_KHAC.TienPcXangXe, 0)
               END
             -- PC ngoài lương đã là số tiền thực tế, cộng thẳng; không phân bổ theo ngày công.
             -- + (((ISNULL(PC_KHAC.TongDinhMucNgoaiLuong, 0) + ISNULL(PC_CC.TienChuyenCan, 0)) / ISNULL(NULLIF(CHL.SoNgayCongChuan, 0), 23.0)) * ISNULL(GC.SoNgayLamViec, 0))
             + ISNULL(PC_KHAC.TongDinhMucNgoaiLuong, 0)
             + ISNULL(OT.TienOt, 0)
             - ISNULL(GIAM_TRU.TienThieuCong, 0)
             - ISNULL(GIAM_TRU.TienNghiKhongHuongLuong, 0)
             - ISNULL(TAM_UNG.TienTamUng, 0)
             - CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8)) THEN 0
                    ELSE ROUND(ISNULL(LCB_VAL.LuongCoBan, 0) * (ISNULL(CHL.TyLeBhNld, 10.5) / 100.0), 0)
               END, 0) AS FLOAT), '#,##0.##', 'vi-VN') AS ThucLinh

    INTO #PHIEU
    FROM dbo.THONGTINNHANSU NS
    LEFT JOIN dbo.DM_CHUCDANH CD_NS
        ON CD_NS.Id = NS.ChucDanhId
       AND ISNULL(CD_NS.IsDeleted, 0) = 0
    LEFT JOIN dbo.DM_NHOMCHUCDANH NCD_NS
        ON NCD_NS.Id = CD_NS.NhomChucDanhId
       AND ISNULL(NCD_NS.IsDeleted, 0) = 0
    LEFT JOIN dbo.DM_CHUCVU CV_NS
        ON CV_NS.Id = NS.ChucVuId
       AND ISNULL(CV_NS.IsDeleted, 0) = 0

    -- Lương tối thiểu vùng, Số ngày công chuẩn & Tỷ lệ bảo hiểm từ HR_CAUHINH_LUONG
    OUTER APPLY
    (
        SELECT TOP (1)
            CAST(ISNULL(CHL.LuongCoSo, 0) AS FLOAT) AS LuongCoSo,
            CAST(CHL.LuongToiThieuVung AS FLOAT) AS LuongToiThieuVung,
            CAST(ISNULL(CHL.TyLeThuViec, 0.85) AS FLOAT) AS TyLeThuViec,
            CAST(ISNULL(NULLIF(CHL.SoNgayCongChuan, 0), 23) AS FLOAT) AS SoNgayCongChuan,
            CAST(ISNULL(CHL.ChuyenCanMacDinh, 500000) AS FLOAT) AS ChuyenCanMacDinh,
            CAST(ISNULL(NULLIF(CHL.HeSoOtNgayThuong, 0), 1.5) AS FLOAT) AS HeSoOtNgayThuong,
            CAST(ISNULL(NULLIF(CHL.HeSoOtNgayNghi, 0), 2) AS FLOAT) AS HeSoOtNgayNghi,
            CAST(ISNULL(NULLIF(CHL.HeSoOtNgayLe, 0), 3) AS FLOAT) AS HeSoOtNgayLe,
            CAST(
                CASE
                    WHEN (ISNULL(CHL.TyLeBhxhNld, 0) + ISNULL(CHL.TyLeBhytNld, 0) + ISNULL(CHL.TyLeBhtnNld, 0)) <= 1
                        THEN (ISNULL(CHL.TyLeBhxhNld, 0.08) + ISNULL(CHL.TyLeBhytNld, 0.015) + ISNULL(CHL.TyLeBhtnNld, 0.01)) * 100.0
                    ELSE (ISNULL(CHL.TyLeBhxhNld, 8) + ISNULL(CHL.TyLeBhytNld, 1.5) + ISNULL(CHL.TyLeBhtnNld, 1))
                END AS FLOAT
            ) AS TyLeBhNld,
            CAST(
                CASE
                    WHEN (ISNULL(CHL.TyLeBhxhDv, 0) + ISNULL(CHL.TyLeBhytDv, 0) + ISNULL(CHL.TyLeBhtnDv, 0)) <= 1
                        THEN (ISNULL(CHL.TyLeBhxhDv, 0.175) + ISNULL(CHL.TyLeBhytDv, 0.03) + ISNULL(CHL.TyLeBhtnDv, 0.01)) * 100.0
                    ELSE (ISNULL(CHL.TyLeBhxhDv, 17.5) + ISNULL(CHL.TyLeBhytDv, 3) + ISNULL(CHL.TyLeBhtnDv, 1))
                END AS FLOAT
            ) AS TyLeBhCty
        FROM dbo.HR_CAUHINH_LUONG CHL
        WHERE ISNULL(CHL.IsDeleted, 0) = 0
          AND ISNULL(CHL.IsActived, 1) = 1
        ORDER BY
            CASE
                WHEN @iThangNam IS NOT NULL
                 AND CHL.Nam = YEAR(@iThangNam)
                 AND CHL.Thang = MONTH(@iThangNam) THEN 0
                WHEN @iThangNam IS NOT NULL
                 AND (CHL.Nam < YEAR(@iThangNam) OR (CHL.Nam = YEAR(@iThangNam) AND CHL.Thang <= MONTH(@iThangNam))) THEN 1
                ELSE 2
            END ASC,
            CHL.Nam DESC,
            CHL.Thang DESC,
            CHL.NgayTao DESC
    ) CHL

    -- Lương cơ bản từ NHANSU_LUONGCOBAN (mới nhất tính đến cuối kỳ)
    OUTER APPLY
    (
        SELECT TOP (1)
            LCB.NgayApDung,
            CAST(LCB.LuongCoBan AS FLOAT) AS LuongCoBan
        FROM dbo.NHANSU_LUONGCOBAN LCB
        WHERE LCB.NhanSuId = NS.Id
          AND ISNULL(LCB.IsDeleted, 0) = 0
          AND ISNULL(LCB.IsActived, 1) = 1
          AND (
                @iThangNam IS NULL
                OR LCB.NgayApDung <= EOMONTH(@iThangNam)
              )
        ORDER BY
            LCB.NgayApDung DESC,
            LCB.NgayTao DESC
    ) LCB

    -- Hợp đồng hiệu lực mới nhất trong kỳ (phân biệt cộng tác viên và nhân viên chính thức).
    OUTER APPLY
    (
        SELECT TOP (1)
            CAST(
                CASE WHEN HD.LoaiHopDongId = '08E546E7-B480-407D-AFD2-6FB4A381EB0F'
                     THEN 1 ELSE 0
                END AS BIT
            ) AS IsCongTacVien,
            HD.HD_TuNgay,
            CAST(NULLIF(HD.LuongHopDong, 0) AS FLOAT) AS LuongHopDong
        FROM dbo.NHANSU_QUANLYHOPDONG HD
        WHERE HD.NhanSuId = NS.Id
          AND ISNULL(HD.IsDeleted, 0) = 0
          AND ISNULL(HD.IsActived, 1) = 1
          AND HD.HD_TuNgay <= EOMONTH(@iThangNam)
          AND (HD.HD_DenNgay IS NULL OR HD.HD_DenNgay >= DATEFROMPARTS(YEAR(@iThangNam), MONTH(@iThangNam), 1))
        ORDER BY HD.HD_TuNgay DESC, HD.NgayTao DESC
    ) HD_CURR

    -- Hệ số lương hiệu lực trong kỳ, lấy từ QUÁ TRÌNH BẬC LƯƠNG (HR_QUATRINH_BACLUONG).
    -- Đây là NGUỒN CHUẨN tính Lương CB: chọn dòng có khoảng [TuNgay, DenNgay] phủ cuối kỳ @iThangNam.
    -- KHÔNG đọc MucLuongApDung lưu sẵn (có bản ghi lưu lệch) — chỉ lấy HeSoLuong rồi tự nhân LTTV của kỳ.
    OUTER APPLY
    (
        SELECT TOP (1)
            CAST(QT.HeSoLuong AS FLOAT) AS HeSoLuong,
            QT.BacLuong,
            QT.BacLuongText
        FROM dbo.HR_QUATRINH_BACLUONG QT
        WHERE QT.NhanSuId = NS.Id
          AND ISNULL(QT.IsDeleted, 0) = 0
          AND QT.HeSoLuong > 0
          AND (@iThangNam IS NULL OR QT.TuNgay <= EOMONTH(@iThangNam))
          AND (@iThangNam IS NULL OR QT.DenNgay IS NULL
               OR QT.DenNgay >= DATEFROMPARTS(YEAR(@iThangNam), MONTH(@iThangNam), 1))
        ORDER BY QT.TuNgay DESC, QT.NgayTao DESC
    ) QT_BAC

    -- Chọn Lương CB áp dụng trong kỳ.
    --  * Cộng tác viên: lấy lương hợp đồng/khoán (không áp hệ số × LTTV).
    --  * Nhân viên chính thức: Lương CB = Hệ số (quá trình bậc lương) × LTTV(kỳ) — tự tính.
    --    Sửa ở quá trình bậc lương là bảng lương tự đúng. Nếu CHƯA có quá trình thì mới
    --    fallback về lương cơ bản thủ công / lương hợp đồng / hệ số tĩnh (NS.HeSoLuong) × LTTV.
    -- [V2] So ngay lam viec (dung cho nhom B tra theo ngay) & tong khoan thang (nhom B khoan)
    OUTER APPLY dbo.fn_NHANSU_PHIEUINLUONG_GetThongTinGioCong(NS.Id, @iThangNam) GC0
    OUTER APPLY
    (
        SELECT CAST(ISNULL(SUM(ISNULL(LK.TongThucLanh, LK.ThanhTien)), 0) AS FLOAT) AS Tong
        FROM dbo.HR_LUONGKHOAN_THANG LK
        WHERE LK.NhanSuId = NS.Id
          AND ISNULL(LK.IsDeleted, 0) = 0
          AND LK.Nam = YEAR(@iThangNam)
          AND LK.Thang = MONTH(@iThangNam)
    ) KHOAN0

    OUTER APPLY
    (
        SELECT CAST(
            CASE
                -- [V2] Nhom B tra theo ngay (LoaiNhanVien=7): don gia/ngay (MucLuong) x so ngay lam viec
                WHEN NS.LoaiNhanVienId = 7
                    THEN ISNULL(NS.MucLuong, 0) * ISNULL(GC0.SoNgayLamViec, 0)
                -- [V2] Nhom B khoan thang (LoaiNhanVien=8): tong thuc lanh khoan trong ky
                WHEN NS.LoaiNhanVienId = 8
                    THEN ISNULL(KHOAN0.Tong, 0)
                -- [V2] Thu viec (LoaiNhanVien=2): Luong CB = (luong thoa thuan) x TyLeThuViec (mac dinh 85%)
                WHEN NS.LoaiNhanVienId = 2
                    THEN ROUND(COALESCE(
                            NULLIF(ISNULL(QT_BAC.HeSoLuong, 0) * ISNULL(CHL.LuongToiThieuVung, 0), 0),
                            NULLIF(LCB.LuongCoBan, 0),
                            NULLIF(HD_CURR.LuongHopDong, 0),
                            NULLIF(ISNULL(NS.HeSoLuong, 0) * ISNULL(CHL.LuongToiThieuVung, 0), 0),
                            NULLIF(ISNULL(NS.MucLuong, 0), 0),
                            0) * ISNULL(CHL.TyLeThuViec, 0.85), 0)
                WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8))
                    THEN COALESCE(LCB.LuongCoBan, HD_CURR.LuongHopDong, 0)
                ELSE COALESCE(
                        NULLIF(ISNULL(QT_BAC.HeSoLuong, 0) * ISNULL(CHL.LuongToiThieuVung, 0), 0),
                        LCB.LuongCoBan,
                        HD_CURR.LuongHopDong,
                        NULLIF(ISNULL(NS.HeSoLuong, 0) * ISNULL(CHL.LuongToiThieuVung, 0), 0),
                        0)
            END
            AS FLOAT
        ) AS LuongCoBan
    ) LCB_VAL

    -- Fallback bậc tiếp theo theo chức danh của nhân sự nếu không có diễn biến bậc lương
    OUTER APPLY
    (
        SELECT TOP (1) HSL_NEXT.HeSoLuong
        FROM dbo.DM_HESOLUONG HSL_NEXT
        WHERE HSL_NEXT.ChucDanhId = NS.ChucDanhId
          AND HSL_NEXT.BacLuong = ISNULL(NS.BacLuong, 0) + 1
          AND ISNULL(HSL_NEXT.IsDeleted, 0) = 0
          AND ISNULL(HSL_NEXT.IsActived, 1) = 1
    ) HSL_NS_NEXT

    -- Fallback bậc thấp hơn theo chức danh của nhân sự nếu không có diễn biến bậc lương
    OUTER APPLY
    (
        SELECT TOP (1) HSL_PREV.HeSoLuong
        FROM dbo.DM_HESOLUONG HSL_PREV
        WHERE HSL_PREV.ChucDanhId = NS.ChucDanhId
          AND HSL_PREV.BacLuong = ISNULL(NS.BacLuong, 0) - 1
          AND ISNULL(HSL_PREV.IsDeleted, 0) = 0
          AND ISNULL(HSL_PREV.IsActived, 1) = 1
    ) HSL_NS_PREV

    -- Lấy vị trí việc làm, chức danh chính và hệ số từ NHANSU_DIENBIENCHUCDANH (IsChucDanhChinh = 1, ngày bắt đầu mới nhất)
    OUTER APPLY
    (
        SELECT TOP (1)
            DCD.ChucDanhId                  AS ChucDanhId,
            CD.TenGoi                       AS ViTriViecLam,
            CAST(HSL.BacLuong AS FLOAT)     AS BacLuong,
            CAST(
                CASE
                    WHEN NS.TrinhDoChuyenMonId IN (5, 6) OR ISNULL(NCD.IsQuanLy, 0) = 1
                        THEN COALESCE(HSL_NEXT.HeSoLuong, HSL.HeSoLuong, DCD.HeSoDienBien)
                    WHEN NS.TrinhDoChuyenMonId IS NOT NULL AND NS.TrinhDoChuyenMonId < 4
                        THEN COALESCE(HSL_PREV.HeSoLuong, HSL.HeSoLuong, DCD.HeSoDienBien)
                    ELSE COALESCE(HSL.HeSoLuong, DCD.HeSoDienBien)
                END
                AS FLOAT
            ) AS HeSoLuong
        FROM dbo.NHANSU_DIENBIENCHUCDANH DCD
        LEFT JOIN dbo.DM_CHUCDANH CD
            ON CD.Id = DCD.ChucDanhId
           AND ISNULL(CD.IsDeleted, 0) = 0
           AND ISNULL(CD.IsActived, 1) = 1
        LEFT JOIN dbo.DM_NHOMCHUCDANH NCD
            ON NCD.Id = CD.NhomChucDanhId
           AND ISNULL(NCD.IsDeleted, 0) = 0
        OUTER APPLY
        (
            SELECT TOP (1) HSL_M.BacLuong, HSL_M.HeSoLuong
            FROM dbo.DM_HESOLUONG HSL_M
            WHERE HSL_M.ChucDanhId = DCD.ChucDanhId
              AND HSL_M.HeSoLuong = DCD.HeSoDienBien
              AND ISNULL(HSL_M.IsDeleted, 0) = 0
              AND ISNULL(HSL_M.IsActived, 1) = 1
            ORDER BY HSL_M.BacLuong ASC
        ) HSL

        -- Lấy hệ số lương của bậc tiếp theo (BacLuong + 1) cho nhân sự có TrinhDoChuyenMonId = 5, 6 hoặc Quản lý
        OUTER APPLY
        (
            SELECT TOP (1) HSL_N.HeSoLuong
            FROM dbo.DM_HESOLUONG HSL_N
            WHERE HSL_N.ChucDanhId = DCD.ChucDanhId
              AND HSL_N.BacLuong = HSL.BacLuong + 1
              AND ISNULL(HSL_N.IsDeleted, 0) = 0
              AND ISNULL(HSL_N.IsActived, 1) = 1
        ) HSL_NEXT

        -- Lấy hệ số lương của bậc thấp hơn (BacLuong - 1) cho nhân sự có TrinhDoChuyenMonId < 4
        OUTER APPLY
        (
            SELECT TOP (1) HSL_P.HeSoLuong
            FROM dbo.DM_HESOLUONG HSL_P
            WHERE HSL_P.ChucDanhId = DCD.ChucDanhId
              AND HSL_P.BacLuong = HSL.BacLuong - 1
              AND ISNULL(HSL_P.IsDeleted, 0) = 0
              AND ISNULL(HSL_P.IsActived, 1) = 1
        ) HSL_PREV

        WHERE DCD.NhanSuId = NS.Id
          AND ISNULL(DCD.IsDeleted, 0) = 0
          AND ISNULL(DCD.IsActived, 1) = 1
          AND ISNULL(DCD.IsChucDanhChinh, 0) = 1
          AND (
                @iThangNam IS NULL
                OR CAST(DCD.NgayBatDau AS DATE) <= EOMONTH(@iThangNam)
              )
        ORDER BY
            DCD.NgayBatDau DESC,
            DCD.NgayTao DESC
    ) DCD

    OUTER APPLY dbo.fn_NHANSU_PHIEUINLUONG_GetThongTinGioCong(NS.Id, @iThangNam) GC

    -- Đơn giá giờ dùng riêng cho giảm trừ thiếu công/nghỉ không hưởng lương.
    -- Dùng số giờ công tiêu chuẩn thực tế của tháng, không dùng mẫu số OT 22 x 8.
    OUTER APPLY
    (
        SELECT
            CAST(
                CASE
                    WHEN ISNULL(GC.SoGioCongTieuChuan, 0) > 0
                        THEN ISNULL(LCB_VAL.LuongCoBan, 0) / GC.SoGioCongTieuChuan
                    ELSE 0
                END
                AS FLOAT
            ) AS LuongGioGiamTru,
            CAST(
                CASE
                    WHEN ISNULL(GC.SoGioCongTieuChuan, 0) > 0
                        THEN
                            CASE
                                WHEN GC.SoGioCongTieuChuan
                                     - ISNULL(GC.SoGioNghiHuongLuong, 0)
                                     - ISNULL(GC.SoGioNghiKhongHuongLuong, 0)
                                     - ISNULL(GC.SoGioCong, 0) > 0
                                    THEN GC.SoGioCongTieuChuan
                                         - ISNULL(GC.SoGioNghiHuongLuong, 0)
                                         - ISNULL(GC.SoGioNghiKhongHuongLuong, 0)
                                         - ISNULL(GC.SoGioCong, 0)
                                ELSE 0
                            END
                    ELSE 0
                END
                AS FLOAT
            ) AS SoGioThieuCong
    ) GIAM_TRU_GIO
    OUTER APPLY
    (
        SELECT
            CAST(ISNULL(GIAM_TRU_GIO.LuongGioGiamTru, 0) AS FLOAT) AS LuongGioGiamTru,
            CAST(ISNULL(GIAM_TRU_GIO.SoGioThieuCong, 0) AS FLOAT) AS SoGioThieuCong,
            CAST(CASE WHEN NS.LoaiNhanVienId IN (7, 8) THEN 0 ELSE ROUND(
                ISNULL(GIAM_TRU_GIO.SoGioThieuCong, 0)
                * ISNULL(GIAM_TRU_GIO.LuongGioGiamTru, 0),
                0
            ) END AS FLOAT) AS TienThieuCong,
            CAST(CASE WHEN NS.LoaiNhanVienId IN (7, 8) THEN 0 ELSE ROUND(
                ISNULL(GC.SoGioNghiKhongHuongLuong, 0)
                * ISNULL(GIAM_TRU_GIO.LuongGioGiamTru, 0),
                0
            ) END AS FLOAT) AS TienNghiKhongHuongLuong
    ) GIAM_TRU
    OUTER APPLY
    (
        -- Tạm ứng lương đã chi trong kỳ, lấy từ phiếu quản lý tạm ứng.
        SELECT
            CAST(ISNULL(SUM(ISNULL(QLTU.SoTienTamUng, 0)), 0) AS FLOAT) AS TienTamUng
        FROM dbo.DM_QUANLYTAMUNG QLTU
        INNER JOIN dbo.TAIKHOAN TK_TAMUNG
            ON TK_TAMUNG.UserName = QLTU.NguoiYeuCau
           AND ISNULL(TK_TAMUNG.IsDeleted, 0) = 0
           AND ISNULL(TK_TAMUNG.IsActived, 1) = 1
        WHERE LTRIM(RTRIM(TK_TAMUNG.MaNV)) = LTRIM(RTRIM(NS.MaNhanSu))
          AND ISNULL(QLTU.isDeleted, 0) = 0
          AND ISNULL(QLTU.isActived, 1) = 1
          AND ISNULL(QLTU.IsTamUngLuong, 0) = 1
          AND ISNULL(QLTU.TrangThaiChiId, 0) = 1
          AND COALESCE(QLTU.NgayTamUng, QLTU.NgayTao) >= DATEFROMPARTS(YEAR(@iThangNam), MONTH(@iThangNam), 1)
          AND COALESCE(QLTU.NgayTamUng, QLTU.NgayTao) < DATEADD(MONTH, 1, DATEFROMPARTS(YEAR(@iThangNam), MONTH(@iThangNam), 1))
    ) TAM_UNG

    OUTER APPLY dbo.fn_NHANSU_PHIEUINLUONG_GetPhuCapComTrua(
        NS.Id,
        DCD.ChucDanhId,
        @iThangNam,
        GC.SoNgayLamViec,
        GC.SoNgayCongTieuChuan,
        GC.SoNgayNghi,
        GC.SoNgayWFH
    ) PC_COM
    OUTER APPLY dbo.fn_NHANSU_PHIEUINLUONG_GetPhuCapXangXe(
        NS.Id,
        DCD.ChucDanhId,
        @iThangNam,
        GC.SoNgayLamViec,
        GC.SoNgayCongTieuChuan,
        GC.SoNgayNghi,
        GC.SoNgayWFH,
        ISNULL(CHL.LuongToiThieuVung, 0)
    ) PC_XX

    -- Tiền OT: dùng 22 ngày x 8 giờ theo công thức sheet PC THEM GIO trong file Excel mẫu.
    -- Tách riêng khỏi HR_CAUHINH_LUONG.SoNgayCongChuan (đang phục vụ tính phụ cấp ngoài lương).
    -- Phụ cấp cơm ca được quản lý/tính theo nghiệp vụ riêng, không cộng vào tiền OT tại đây.
    OUTER APPLY
    (
        SELECT
            CAST(
                CASE WHEN NS.LoaiNhanVienId IN (7, 8) THEN 0 ELSE ISNULL(LCB_VAL.LuongCoBan, 0) / (22.0 * 8.0) END
                AS FLOAT
            ) AS LuongGio
    ) OT_LUONGGIO
    OUTER APPLY
    (
        SELECT
            OT_LUONGGIO.LuongGio,
            CAST(ROUND(
                OT_LUONGGIO.LuongGio
                * ISNULL(GC.SoGioOT, 0)
                * ISNULL(CHL.HeSoOtNgayThuong, 1.5),
                0
            ) AS FLOAT) AS TienOtNgayThuong,
            CAST(ROUND(
                OT_LUONGGIO.LuongGio
                * ISNULL(GC.SoGioCongOTWeekend, 0)
                * ISNULL(CHL.HeSoOtNgayNghi, 2),
                0
            ) AS FLOAT) AS TienOtNgayNghi,
            CAST(ROUND(
                OT_LUONGGIO.LuongGio
                * ISNULL(GC.SoGioOTLe, 0)
                * ISNULL(CHL.HeSoOtNgayLe, 3),
                0
            ) AS FLOAT) AS TienOtNgayLe
    ) OT_CHITIET
    OUTER APPLY
    (
        SELECT
            OT_CHITIET.LuongGio,
            OT_CHITIET.TienOtNgayThuong,
            OT_CHITIET.TienOtNgayNghi,
            OT_CHITIET.TienOtNgayLe,
            CAST(
                ISNULL(OT_CHITIET.TienOtNgayThuong, 0)
                + ISNULL(OT_CHITIET.TienOtNgayNghi, 0)
                + ISNULL(OT_CHITIET.TienOtNgayLe, 0)
                AS FLOAT
            ) AS TienOt
    ) OT

    -- Lấy dữ liệu Phụ cấp khác của nhân sự trong kỳ lương
    OUTER APPLY
    (
        SELECT
            CAST(ISNULL(SUM(CASE WHEN K.LoaiPhuCapId = '3B3C9FE5-37FE-46E8-845D-2333A5A5A02D' THEN ISNULL(CT.ThanhTienSauThue, CT.SoTien) ELSE 0 END), 0) AS FLOAT) AS TienPcComTrua,
            CAST(ISNULL(SUM(CASE WHEN K.LoaiPhuCapId = 'A43CAE76-0412-4F57-A66B-10EE11BF1127' THEN ISNULL(CT.ThanhTienSauThue, CT.SoTien) ELSE 0 END), 0) AS FLOAT) AS TienPcXangXe,
            CAST(CASE WHEN NS.LoaiNhanVienId IN (7, 8) THEN 0 ELSE ISNULL(SUM(CASE WHEN K.LoaiPhuCapId NOT IN ('3B3C9FE5-37FE-46E8-845D-2333A5A5A02D', 'A43CAE76-0412-4F57-A66B-10EE11BF1127') THEN ISNULL(CT.ThanhTienSauThue, CT.SoTien) ELSE 0 END), 0) END AS FLOAT) AS TongDinhMucNgoaiLuong
        FROM dbo.NHANSU_PHUCAP_KHAC_CHITIET CT
        INNER JOIN dbo.NHANSU_PHUCAP_KHAC K
            ON K.Id = CT.PhuCapKhacId
           AND ISNULL(K.IsDeleted, 0) = 0
           AND ISNULL(K.IsActived, 1) = 1
        WHERE CT.NhanSuId = NS.Id
          AND ISNULL(CT.IsDeleted, 0) = 0
          AND (
                (K.IsDinhKy = 1 AND (K.TuNgay <= EOMONTH(@iThangNam) AND (K.DenNgay IS NULL OR K.DenNgay >= DATEFROMPARTS(YEAR(@iThangNam), MONTH(@iThangNam), 1))))
                OR
                (K.IsDinhKy = 0 AND (YEAR(K.NgayThucHien) = YEAR(@iThangNam) AND MONTH(K.NgayThucHien) = MONTH(@iThangNam)))
              )
    ) PC_KHAC

    -- Phụ cấp chuyên cần mặc định từ HR_CAUHINH_LUONG (hưởng khi đi làm không nghỉ ngày nào)
    OUTER APPLY
    (
        SELECT
            CAST(
                CASE
                    WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8)) THEN 0
                    WHEN ISNULL(GC.SoNgayNghi, 0) = 0
                     AND ISNULL(GC.SoNgayLamViec, 0) > 0
                        THEN ISNULL(CHL.ChuyenCanMacDinh, 500000)
                    ELSE 0
                END AS FLOAT
            ) AS TienChuyenCan
    ) PC_CC

    -- Group theo loại phụ cấp cho các khoản ngoài lương (dạng JSON, bao gồm Chuyên cần mặc định nếu có)
    OUTER APPLY
    (
        SELECT
            (
                SELECT
                    T.LoaiPhuCapId,
                    T.TenLoaiPhuCap,
                    T.SoTien
                FROM
                (
                    SELECT
                        PC.Id AS LoaiPhuCapId,
                        ISNULL(PC.TenPhuCap, N'Phụ cấp khác') AS TenLoaiPhuCap,
                        FORMAT(CAST(SUM(ISNULL(CT.ThanhTienSauThue, CT.SoTien)) AS FLOAT), '#,##0.##', 'vi-VN') AS SoTien,
                        ISNULL(PC.ThuTu, 999) AS ThuTu
                    FROM dbo.NHANSU_PHUCAP_KHAC_CHITIET CT
                    INNER JOIN dbo.NHANSU_PHUCAP_KHAC K
                        ON K.Id = CT.PhuCapKhacId
                       AND ISNULL(K.IsDeleted, 0) = 0
                       AND ISNULL(K.IsActived, 1) = 1
                    LEFT JOIN dbo.HR_DM_PHUCAP PC
                        ON PC.Id = K.LoaiPhuCapId
                       AND ISNULL(PC.IsDeleted, 0) = 0
                    WHERE CT.NhanSuId = NS.Id
                      AND ISNULL(CT.IsDeleted, 0) = 0
                      AND K.LoaiPhuCapId NOT IN ('3B3C9FE5-37FE-46E8-845D-2333A5A5A02D', 'A43CAE76-0412-4F57-A66B-10EE11BF1127')
                      AND (
                            (K.IsDinhKy = 1 AND (K.TuNgay <= EOMONTH(@iThangNam) AND (K.DenNgay IS NULL OR K.DenNgay >= DATEFROMPARTS(YEAR(@iThangNam), MONTH(@iThangNam), 1))))
                            OR
                            (K.IsDinhKy = 0 AND (YEAR(K.NgayThucHien) = YEAR(@iThangNam) AND MONTH(K.NgayThucHien) = MONTH(@iThangNam)))
                          )
                    GROUP BY PC.Id, PC.TenPhuCap, PC.ThuTu
                    HAVING SUM(ISNULL(CT.ThanhTienSauThue, CT.SoTien)) > 0

                    -- PC Chuyên cần tạm thời tắt. Bỏ comment đoạn UNION ALL bên dưới để bật lại:
                    -- UNION ALL
                    --
                    -- SELECT
                    --     CAST(NULL AS UNIQUEIDENTIFIER) AS LoaiPhuCapId,
                    --     N'PC Chuyên cần' AS TenLoaiPhuCap,
                    --     PC_CC.TienChuyenCan AS SoTien,
                    --     1000 AS ThuTu
                    -- WHERE ISNULL(PC_CC.TienChuyenCan, 0) > 0
                ) T
                ORDER BY T.ThuTu, T.TenLoaiPhuCap
                FOR JSON PATH
            ) AS DsPhuCapNgoaiLuongJson
    ) PC_NGOAILUONG_JSON

    -- Danh sách toàn bộ phụ cấp hiển thị tại Mục II (Cơm trưa, Xăng xe, Ngoài lương, Làm thêm giờ).
    OUTER APPLY
    (
        SELECT
        (
            SELECT
                PC_ALL.TenPhuCap,
                PC_ALL.SoTien,
                PC_ALL.ThuTu
            FROM
            (
                SELECT
                    N'Phụ cấp cơm trưa' AS TenPhuCap,
                    FORMAT(CAST(ISNULL(PC_COM.PcComTrua, 0) + ISNULL(PC_KHAC.TienPcComTrua, 0) AS FLOAT), '#,##0.##', 'vi-VN') AS SoTien,
                    1 AS ThuTu
                WHERE ISNULL(HD_CURR.IsCongTacVien, 0) = 0
                  AND (ISNULL(PC_COM.PcComTrua, 0) + ISNULL(PC_KHAC.TienPcComTrua, 0)) > 0

                UNION ALL

                SELECT
                    N'Phụ cấp xăng xe' AS TenPhuCap,
                    FORMAT(CAST(ISNULL(PC_XX.PcXangXe, 0) + ISNULL(PC_KHAC.TienPcXangXe, 0) AS FLOAT), '#,##0.##', 'vi-VN') AS SoTien,
                    2 AS ThuTu
                WHERE ISNULL(HD_CURR.IsCongTacVien, 0) = 0
                  AND (ISNULL(PC_XX.PcXangXe, 0) + ISNULL(PC_KHAC.TienPcXangXe, 0)) > 0

                UNION ALL

                SELECT
                    ISNULL(PC.TenPhuCap, N'Phụ cấp khác') AS TenPhuCap,
                    FORMAT(CAST(SUM(ISNULL(CT.ThanhTienSauThue, CT.SoTien)) AS FLOAT), '#,##0.##', 'vi-VN') AS SoTien,
                    100 + ISNULL(PC.ThuTu, 999) AS ThuTu
                FROM dbo.NHANSU_PHUCAP_KHAC_CHITIET CT
                INNER JOIN dbo.NHANSU_PHUCAP_KHAC K
                    ON K.Id = CT.PhuCapKhacId
                   AND ISNULL(K.IsDeleted, 0) = 0
                   AND ISNULL(K.IsActived, 1) = 1
                LEFT JOIN dbo.HR_DM_PHUCAP PC
                    ON PC.Id = K.LoaiPhuCapId
                   AND ISNULL(PC.IsDeleted, 0) = 0
                WHERE CT.NhanSuId = NS.Id
                  AND ISNULL(CT.IsDeleted, 0) = 0
                  AND K.LoaiPhuCapId NOT IN ('3B3C9FE5-37FE-46E8-845D-2333A5A5A02D', 'A43CAE76-0412-4F57-A66B-10EE11BF1127')
                  AND (
                        (K.IsDinhKy = 1 AND (K.TuNgay <= EOMONTH(@iThangNam) AND (K.DenNgay IS NULL OR K.DenNgay >= DATEFROMPARTS(YEAR(@iThangNam), MONTH(@iThangNam), 1))))
                        OR
                        (K.IsDinhKy = 0 AND (YEAR(K.NgayThucHien) = YEAR(@iThangNam) AND MONTH(K.NgayThucHien) = MONTH(@iThangNam)))
                      )
                GROUP BY PC.Id, PC.TenPhuCap, PC.ThuTu
                HAVING SUM(ISNULL(CT.ThanhTienSauThue, CT.SoTien)) > 0

                UNION ALL

                SELECT
                    CONCAT(FORMAT(ISNULL(GC.TongGioOT, 0), '#,##0.##', 'vi-VN'), N' giờ làm thêm') AS TenPhuCap,
                    FORMAT(CAST(ISNULL(OT.TienOt, 0) AS FLOAT), '#,##0.##', 'vi-VN') AS SoTien,
                    2000 AS ThuTu
                WHERE ISNULL(GC.TongGioOT, 0) > 0
            ) PC_ALL
            ORDER BY PC_ALL.ThuTu, PC_ALL.TenPhuCap
            FOR JSON PATH
        ) AS DsPhuCapJson
    ) PC_JSON

    -- Danh sách giảm trừ hiển thị tại Mục V; chỉ trả về các khoản thực tế phát sinh.
    OUTER APPLY
    (
        SELECT
        (
            SELECT
                GT.MaLoaiGiamTru,
                GT.TenLoaiGiamTru,
                GT.SoTien,
                GT.ThuTu
            FROM
            (
                SELECT
                    N'THIEU_GIO_CONG' AS MaLoaiGiamTru,
                    CONCAT(N'Thiếu giờ công: ', FORMAT(ISNULL(GIAM_TRU.SoGioThieuCong, 0), N'0.##'), N' giờ') AS TenLoaiGiamTru,
                    FORMAT(CAST(ISNULL(GIAM_TRU.TienThieuCong, 0) AS FLOAT), '#,##0.##', 'vi-VN') AS SoTien,
                    1 AS ThuTu
                WHERE ISNULL(GIAM_TRU.TienThieuCong, 0) > 0

                UNION ALL

                SELECT
                    N'NGHI_KHONG_HUONG_LUONG' AS MaLoaiGiamTru,
                    CONCAT(N'Nghỉ không hưởng lương: ', FORMAT(ISNULL(GC.SoGioNghiKhongHuongLuong, 0), N'0.##'), N' giờ') AS TenLoaiGiamTru,
                    FORMAT(CAST(ISNULL(GIAM_TRU.TienNghiKhongHuongLuong, 0) AS FLOAT), '#,##0.##', 'vi-VN') AS SoTien,
                    2 AS ThuTu
                WHERE ISNULL(GIAM_TRU.TienNghiKhongHuongLuong, 0) > 0

                UNION ALL

                SELECT
                    N'TAM_UNG_LUONG' AS MaLoaiGiamTru,
                    N'Tạm ứng lương' AS TenLoaiGiamTru,
                    FORMAT(CAST(ISNULL(TAM_UNG.TienTamUng, 0) AS FLOAT), '#,##0.##', 'vi-VN') AS SoTien,
                    3 AS ThuTu
                WHERE ISNULL(TAM_UNG.TienTamUng, 0) > 0

                UNION ALL

                SELECT
                    N'BAO_HIEM_NLD' AS MaLoaiGiamTru,
                    N'Bảo hiểm NLĐ đóng' AS TenLoaiGiamTru,
                    FORMAT(CAST(
                        CASE WHEN (ISNULL(HD_CURR.IsCongTacVien, 0) = 1 OR NS.LoaiNhanVienId IN (7, 8)) THEN 0
                             ELSE ROUND(ISNULL(LCB_VAL.LuongCoBan, 0) * (ISNULL(CHL.TyLeBhNld, 10.5) / 100.0), 0)
                        END
                        AS FLOAT
                    ), '#,##0.##', 'vi-VN') AS SoTien,
                    4 AS ThuTu
                WHERE ISNULL(HD_CURR.IsCongTacVien, 0) = 0
                  AND ROUND(ISNULL(LCB_VAL.LuongCoBan, 0) * (ISNULL(CHL.TyLeBhNld, 10.5) / 100.0), 0) > 0
            ) GT
            ORDER BY GT.ThuTu
            FOR JSON PATH
        ) AS DsGiamTruJson
    ) GIAM_TRU_JSON
    WHERE NS.Id = @iNhanSuId
      AND ISNULL(NS.IsDeleted, 0) = 0;

    /* === LƯƠNG THEO CÔNG THỨC MẪU (sheet NS 3341, 30/11/2026) ===
       Người có tham số trong HR_LUONG_THAMSO_NHANSU: phiếu lương lấy số đã lưu ở HR_BANGLUONG_THANG — đúng số roster
       (sp_HR_BangLuong_GetListPaging, bước 13a) ghi ra — để phiếu lương, bảng lương và chi lương khớp nhau.
       Trình bày: Lương CB − thiếu công (E − E÷J5×G) − bảo hiểm NLĐ ± khoản thêm giờ/tạm ứng dự án + cơm trưa + xăng xe = Thực lĩnh. */
    IF OBJECT_ID('dbo.HR_LUONG_THAMSO_NHANSU') IS NOT NULL
       AND EXISTS (SELECT 1 FROM dbo.HR_LUONG_THAMSO_NHANSU T
                   WHERE T.NhanSuId = @iNhanSuId AND ISNULL(T.IsDeleted, 0) = 0 AND T.TuNgay <= EOMONTH(@iThangNam))
    BEGIN
        DECLARE @mE DECIMAL(18,2), @mH DECIMAL(18,2), @mF DECIMAL(18,2), @mI DECIMAL(18,2), @mX DECIMAL(18,2),
                @mK DECIMAL(18,2), @mO DECIMAL(18,2), @mG DECIMAL(18,2), @mJ5 DECIMAL(18,2);
        SELECT TOP (1) @mE = BL.LuongHopDong, @mH = BL.LuongTheoNgayCong, @mF = BL.TongBaoHiemNlD, @mI = BL.PhuCapAnTrua,
               @mX = BL.PhuCapXangXe, @mK = BL.PhuCapKhac, @mO = BL.ThucLinh, @mG = BL.SoNgayCongThucTe, @mJ5 = BL.SoNgayCongChuan
        FROM dbo.HR_BANGLUONG_THANG BL
        WHERE BL.NhanSuId = @iNhanSuId AND BL.Nam = YEAR(@iThangNam) AND BL.Thang = MONTH(@iThangNam) AND ISNULL(BL.IsDeleted, 0) = 0
        ORDER BY BL.TrangThaiDuyet DESC, BL.NgaySua DESC;

        -- chỉ dùng dòng cân theo công thức mẫu (dòng đã chốt theo công thức cũ → phiếu tính như cũ)
        IF @mE IS NOT NULL AND ABS(ISNULL(@mH, 0) - ISNULL(@mF, 0) + ISNULL(@mI, 0) + ISNULL(@mX, 0) + ISNULL(@mK, 0) - ISNULL(@mO, 0)) <= 2
        BEGIN
            DECLARE @mThieu DECIMAL(18,2) = CASE WHEN @mE - @mH > 0 THEN @mE - @mH ELSE 0 END,
                    @mTru DECIMAL(18,2) = CASE WHEN @mK < 0 THEN -@mK ELSE 0 END,
                    @mCong DECIMAL(18,2) = CASE WHEN @mK > 0 THEN @mK ELSE 0 END,
                    @mBhCty DECIMAL(18,2) = ROUND(@mE * 21.5 / 100.0, 0);
            UPDATE #PHIEU SET
                LuongCoBan = FORMAT(@mE, '#,##0.##', 'vi-VN'),
                TienBhNld = FORMAT(@mF, '#,##0.##', 'vi-VN'),
                TienBhCty = FORMAT(@mBhCty, '#,##0.##', 'vi-VN'),
                TongTienBh = FORMAT(@mF + @mBhCty, '#,##0.##', 'vi-VN'),
                SoNgayLamViec = FORMAT(@mG, '#,##0.##', 'vi-VN'),
                SoNgayTieuChuan = FORMAT(@mJ5, '#,##0.##', 'vi-VN'),
                SoNgayCongTieuChuan = FORMAT(@mJ5, '#,##0.##', 'vi-VN'),
                TienThieuCong = FORMAT(@mThieu, '#,##0.##', 'vi-VN'),
                TienNghiKhongHuongLuong = FORMAT(0, '#,##0.##', 'vi-VN'),
                TienTamUng = FORMAT(@mTru, '#,##0.##', 'vi-VN'),
                TongGiamTru = FORMAT(@mThieu + @mF + @mTru, '#,##0.##', 'vi-VN'),
                MucPcComTrua = FORMAT(CASE WHEN @mG > 0 THEN ROUND(@mI / @mG, 0) ELSE 0 END, '#,##0.##', 'vi-VN'),
                PcComTrua = FORMAT(@mI, '#,##0.##', 'vi-VN'),
                SoNgayHuongComTrua = FORMAT(@mG, '#,##0.##', 'vi-VN'),
                PcXangXe = FORMAT(@mX, '#,##0.##', 'vi-VN'),
                SoNgayHuongXangXe = FORMAT(@mG, '#,##0.##', 'vi-VN'),
                TongPhuCap = FORMAT(@mI + @mX + @mCong, '#,##0.##', 'vi-VN'),
                DsPhuCapJson = (
                    SELECT P.TenPhuCap, P.SoTien, P.ThuTu FROM (
                        SELECT N'Phụ cấp cơm trưa' AS TenPhuCap, FORMAT(@mI, '#,##0.##', 'vi-VN') AS SoTien, 1 AS ThuTu WHERE @mI > 0
                        UNION ALL SELECT N'Phụ cấp xăng xe', FORMAT(@mX, '#,##0.##', 'vi-VN'), 2 WHERE @mX > 0
                        UNION ALL SELECT N'Thêm giờ / mừng SN / tạm ứng dự án', FORMAT(@mCong, '#,##0.##', 'vi-VN'), 3 WHERE @mCong > 0
                    ) P ORDER BY P.ThuTu FOR JSON PATH),
                DsGiamTruJson = (
                    SELECT G.MaLoaiGiamTru, G.TenLoaiGiamTru, G.SoTien, G.ThuTu FROM (
                        SELECT N'THIEU_CONG' AS MaLoaiGiamTru, N'Lương CB chưa hưởng (ngày công ' + FORMAT(@mG, '#,##0.##', 'vi-VN') + N'/' + FORMAT(@mJ5, '#,##0.##', 'vi-VN') + N')' AS TenLoaiGiamTru,
                               FORMAT(@mThieu, '#,##0.##', 'vi-VN') AS SoTien, 1 AS ThuTu WHERE @mThieu > 0
                        UNION ALL SELECT N'TAM_UNG_DA', N'Hoàn tạm ứng dự án', FORMAT(@mTru, '#,##0.##', 'vi-VN'), 3 WHERE @mTru > 0
                        UNION ALL SELECT N'BAO_HIEM_NLD', N'Bảo hiểm NLĐ đóng', FORMAT(@mF, '#,##0.##', 'vi-VN'), 4 WHERE @mF > 0
                    ) G ORDER BY G.ThuTu FOR JSON PATH),
                ThucLinh = FORMAT(@mO, '#,##0.##', 'vi-VN');
        END
    END

    SELECT * FROM #PHIEU;
    DROP TABLE #PHIEU;
END;

GO
