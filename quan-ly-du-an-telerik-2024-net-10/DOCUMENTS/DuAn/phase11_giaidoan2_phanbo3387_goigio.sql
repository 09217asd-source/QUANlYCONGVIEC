/* =============================================================================
   Phase 11 (30/11/2026) — Giai đoạn 2 (phần còn lại)
   1. TK 3387 "Doanh thu chưa thực hiện" (TT200 + TT133, con của 338) — cần cho phân bổ doanh thu thuê bao thu trước.
   2. KT_HOADON.KyTu / KyDen: kỳ dịch vụ của hóa đơn thuê bao → phân bổ 3387 → 511 theo tháng.
   3. DUAN_QUANLYDUAN_HOPDONG.SoGioGoi: gói giờ hỗ trợ trả trước; dùng = giờ timesheet của công việc sinh từ yêu cầu hỗ trợ (DUAN_QUANLYCONGVIEC.YeuCauId có sẵn).
   Chỉ THÊM (dòng danh mục khi thiếu, cột NULL, SP mới). Idempotent. DEV trước rồi PROD.
   ============================================================================= */
IF NOT EXISTS (SELECT 1 FROM dbo.KT_TAIKHOAN WHERE CheDo = 'TT200' AND SoHieu = '3387' AND IsDeleted = 0)
    INSERT INTO dbo.KT_TAIKHOAN (Id, CheDo, SoHieu, Ten, CapTK, SoHieuCha, LoaiTK, TinhChat, IsTongHop, GhiChu, IsDeleted, NguoiTao, NgayTao)
    VALUES (NEWID(), 'TT200', '3387', N'Doanh thu chưa thực hiện', 2, '338', N'Nợ phải trả', N'Lưỡng tính', 0, N'Thu trước nhiều kỳ (thuê bao, bảo trì) — phân bổ dần sang 511', 0, 'phase11', GETDATE());
IF NOT EXISTS (SELECT 1 FROM dbo.KT_TAIKHOAN WHERE CheDo = 'TT133' AND SoHieu = '3387' AND IsDeleted = 0)
    INSERT INTO dbo.KT_TAIKHOAN (Id, CheDo, SoHieu, Ten, CapTK, SoHieuCha, LoaiTK, TinhChat, IsTongHop, GhiChu, IsDeleted, NguoiTao, NgayTao)
    VALUES (NEWID(), 'TT133', '3387', N'Doanh thu chưa thực hiện', 2, '338', N'Nợ phải trả', N'Lưỡng tính', 0, N'Thu trước nhiều kỳ (thuê bao, bảo trì) — phân bổ dần sang 511', 0, 'phase11', GETDATE());
IF COL_LENGTH('dbo.KT_HOADON', 'KyTu') IS NULL ALTER TABLE dbo.KT_HOADON ADD KyTu DATE NULL;
IF COL_LENGTH('dbo.KT_HOADON', 'KyDen') IS NULL ALTER TABLE dbo.KT_HOADON ADD KyDen DATE NULL;
IF COL_LENGTH('dbo.DUAN_QUANLYDUAN_HOPDONG', 'SoGioGoi') IS NULL ALTER TABLE dbo.DUAN_QUANLYDUAN_HOPDONG ADD SoGioGoi FLOAT NULL;
GO
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = 'CK_DUAN_HOPDONG_SoGioGoi')
    ALTER TABLE dbo.DUAN_QUANLYDUAN_HOPDONG WITH CHECK ADD CONSTRAINT CK_DUAN_HOPDONG_SoGioGoi CHECK (SoGioGoi IS NULL OR SoGioGoi >= 0);
GO

/* Gói giờ hỗ trợ theo hợp đồng: đã dùng = Σ giờ timesheet của công việc có YeuCauId (yêu cầu hỗ trợ cùng dự án) trong thời hạn hợp đồng */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_GOIGIO_TongHop
(
    @iDuAnId UNIQUEIDENTIFIER = NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT H.Id AS HopDongId, H.SoHopDong, H.TenHopDong, H.DuAnId, DA.MaDuAn, DA.TenDuAn, CAST(H.SoGioGoi AS FLOAT) AS SoGioGoi,
           CAST(H.HieuLuc_TuNgay AS DATE) AS TuNgay, CAST(H.HieuLuc_DenNgay AS DATE) AS DenNgay,
           CAST(ISNULL(D.DaDung, 0) AS FLOAT) AS DaDung, CAST(H.SoGioGoi - ISNULL(D.DaDung, 0) AS FLOAT) AS ConLai,
           CAST(ROUND(100.0 * ISNULL(D.DaDung, 0) / NULLIF(H.SoGioGoi, 0), 1) AS FLOAT) AS TyLe, ISNULL(D.SoYeuCau, 0) AS SoYeuCau
    FROM dbo.DUAN_QUANLYDUAN_HOPDONG H
    LEFT JOIN dbo.DUAN_QUANLYDUAN DA ON DA.Id = H.DuAnId
    OUTER APPLY (
        SELECT SUM(CAST(CT.SoGioCong AS FLOAT)) AS DaDung, COUNT(DISTINCT CV.YeuCauId) AS SoYeuCau
        FROM dbo.DUAN_QUANLYCONGVIEC CV
        JOIN dbo.DUAN_NOIDUNGYEUCAU Y ON Y.Id = CV.YeuCauId AND Y.IsDeleted = 0 AND Y.DuAnId = H.DuAnId
        JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET CT ON CT.CongViecId = CV.Id AND ISNULL(CT.IsDeleted, 0) = 0 AND ISNULL(CT.SoGioCong, 0) > 0
        WHERE CV.IsDeleted = 0
          AND (H.HieuLuc_TuNgay IS NULL OR CT.NgayHoanThanh >= CAST(H.HieuLuc_TuNgay AS DATE))
          AND (H.HieuLuc_DenNgay IS NULL OR CT.NgayHoanThanh < DATEADD(DAY, 1, CAST(H.HieuLuc_DenNgay AS DATE)))
    ) D
    WHERE H.IsDeleted = 0 AND ISNULL(H.SoGioGoi, 0) > 0 AND (@iDuAnId IS NULL OR H.DuAnId = @iDuAnId)
    ORDER BY CASE WHEN H.SoGioGoi - ISNULL(D.DaDung, 0) < 0 THEN 0 ELSE 1 END, TyLe DESC;
END
GO

/* Hàng đợi hỗ trợ (bản phase 11): thêm công việc sinh từ yêu cầu + giờ đã ghi */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_HELPDESK_GetList
(
    @iTuNgay DATETIME = NULL,
    @iDenNgay DATETIME = NULL,
    @iDuAnId UNIQUEIDENTIFIER = NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Nay DATETIME = GETDATE();
    ;WITH Y AS (
        SELECT Y.Id, Y.DuAnId, DA.MaDuAn, DA.TenDuAn, Y.PhanHe, Y.NoiDung, Y.NgayYeuCau, Y.DoUuTienId, UT.TenGoi AS TenDoUuTien,
               ISNULL(Y.TinhTrangId, 0) AS TinhTrangId, TT.TenGoi AS TenTinhTrang, Y.NgayPhanHoi, Y.KenhTiepNhan, Y.PhongBan,
               LTRIM(RTRIM(ISNULL(NYC.HoLot, '') + N' ' + ISNULL(NYC.Ten, ''))) AS NguoiYeuCau,
               LTRIM(RTRIM(ISNULL(NXL.HoLot, '') + N' ' + ISNULL(NXL.Ten, ''))) AS NguoiXuLy,
               DATEADD(HOUR, ISNULL(UT.PhanHoiGio, 8), Y.NgayYeuCau) AS HanPhanHoi,
               DATEADD(HOUR, ISNULL(UT.XuLyGio, 24), Y.NgayYeuCau) AS HanXuLy,
               CASE WHEN Y.TinhTrangId IN (2, 3, 4) THEN COALESCE(Y.NgayXuLy, Y.NgaySua) END AS NgayDong
        FROM dbo.DUAN_NOIDUNGYEUCAU Y
        LEFT JOIN dbo.DUAN_QUANLYDUAN DA ON DA.Id = Y.DuAnId
        LEFT JOIN dbo.SYS_DOUUTIENNOIDUNGYEUCAU UT ON UT.Id = Y.DoUuTienId
        LEFT JOIN dbo.SYS_TINHTRANGNOIDUNGYEUCAU TT ON TT.Id = Y.TinhTrangId
        LEFT JOIN dbo.TAIKHOAN NYC ON NYC.Id = Y.NguoiYeuCauId
        LEFT JOIN dbo.TAIKHOAN NXL ON NXL.Id = Y.NguoiXuLyId
        WHERE Y.IsDeleted = 0
          AND (@iDuAnId IS NULL OR Y.DuAnId = @iDuAnId)
          AND (@iTuNgay IS NULL OR Y.NgayYeuCau >= @iTuNgay OR Y.TinhTrangId IS NULL OR Y.TinhTrangId NOT IN (2, 3, 4))
          AND (@iDenNgay IS NULL OR Y.NgayYeuCau < DATEADD(DAY, 1, CONVERT(DATE, @iDenNgay)))
    )
    SELECT Y.*, CV.CongViecId, CV.TenTrangThaiCV, CV.NguoiThucHienCV, ISNULL(CV.GioDaGhi, 0) AS GioDaGhi,
           CAST(CASE WHEN Y.NgayDong IS NULL THEN 1 ELSE 0 END AS BIT) AS DangMo,
           CASE
               WHEN Y.NgayDong IS NOT NULL THEN CASE WHEN Y.NgayDong <= Y.HanXuLy THEN N'Đạt SLA' ELSE N'Trễ SLA' END
               WHEN @Nay > Y.HanXuLy THEN N'Quá hạn xử lý'
               WHEN Y.NgayPhanHoi IS NULL AND @Nay > Y.HanPhanHoi THEN N'Quá hạn phản hồi'
               WHEN DATEDIFF(MINUTE, @Nay, Y.HanXuLy) <= 0.25 * DATEDIFF(MINUTE, Y.NgayYeuCau, Y.HanXuLy) THEN N'Sắp đến hạn'
               ELSE N'Trong hạn' END AS TrangThaiSla,
           CASE WHEN Y.NgayDong IS NULL THEN DATEDIFF(MINUTE, @Nay, Y.HanXuLy) END AS ConLaiPhut,
           CAST(CASE WHEN Y.NgayPhanHoi IS NULL THEN NULL WHEN Y.NgayPhanHoi <= Y.HanPhanHoi THEN 1 ELSE 0 END AS BIT) AS PhanHoiDung
    FROM Y
    OUTER APPLY (   -- công việc sinh từ yêu cầu (DUAN_QUANLYCONGVIEC.YeuCauId) + giờ đã ghi
        SELECT TOP (1) C.Id AS CongViecId, TT.TenGoi AS TenTrangThaiCV, LTRIM(RTRIM(ISNULL(N.HoLot, '') + N' ' + ISNULL(N.Ten, ''))) AS NguoiThucHienCV,
               (SELECT SUM(CAST(CT.SoGioCong AS FLOAT)) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT JOIN dbo.DUAN_QUANLYCONGVIEC C2 ON C2.Id = CT.CongViecId
                 WHERE C2.YeuCauId = Y.Id AND C2.IsDeleted = 0 AND ISNULL(CT.IsDeleted, 0) = 0) AS GioDaGhi
        FROM dbo.DUAN_QUANLYCONGVIEC C
        LEFT JOIN dbo.SYS_TRANGTHAICONGVIEC TT ON TT.Id = C.TrangThaiId
        LEFT JOIN dbo.TAIKHOAN N ON N.Id = C.NguoiThucHienId
        WHERE C.YeuCauId = Y.Id AND C.IsDeleted = 0
        ORDER BY C.NgayTao DESC
    ) CV
    ORDER BY CASE WHEN Y.NgayDong IS NULL THEN 0 ELSE 1 END, Y.HanXuLy;
END
GO
