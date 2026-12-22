/* =============================================================================
   Phase 10 (30/11/2026) — Giai đoạn 2: Helpdesk SLA · Thuê bao MRR/ARR · Heatmap nguồn lực
   Kế thừa: DUAN_NOIDUNGYEUCAU (+ SYS_DOUUTIEN/TINHTRANG), DUAN_QUANLYDUAN_HOPDONG (+PHULUCHD), DUAN_QUANLYCONGVIEC (+_CHITIET).
   Chỉ THÊM: dữ liệu danh mục ưu tiên (khi rỗng), cột NULL, SP mới. Không sửa SP/dữ liệu nghiệp vụ cũ. Idempotent. DEV trước rồi PROD.
   ============================================================================= */

/* ---------- 1. Mức ưu tiên yêu cầu + SLA (giờ) ----------
   PROD đang rỗng → màn Nội dung yêu cầu không tạo được (DoUuTienId NOT NULL, code mặc định = 2). Dùng đúng bộ của DEV. */
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_DOUUTIENNOIDUNGYEUCAU WHERE Id = 1) INSERT INTO dbo.SYS_DOUUTIENNOIDUNGYEUCAU (Id, TenGoi, Class) VALUES (1, N'Cao', 'badge-danger');
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_DOUUTIENNOIDUNGYEUCAU WHERE Id = 2) INSERT INTO dbo.SYS_DOUUTIENNOIDUNGYEUCAU (Id, TenGoi, Class) VALUES (2, N'Bình thường', 'badge-warning');
IF NOT EXISTS (SELECT 1 FROM dbo.SYS_DOUUTIENNOIDUNGYEUCAU WHERE Id = 3) INSERT INTO dbo.SYS_DOUUTIENNOIDUNGYEUCAU (Id, TenGoi, Class) VALUES (3, N'Thấp', 'badge-success');
IF COL_LENGTH('dbo.SYS_DOUUTIENNOIDUNGYEUCAU', 'PhanHoiGio') IS NULL ALTER TABLE dbo.SYS_DOUUTIENNOIDUNGYEUCAU ADD PhanHoiGio INT NULL; -- SLA phản hồi lần đầu (giờ)
IF COL_LENGTH('dbo.SYS_DOUUTIENNOIDUNGYEUCAU', 'XuLyGio') IS NULL ALTER TABLE dbo.SYS_DOUUTIENNOIDUNGYEUCAU ADD XuLyGio INT NULL;       -- SLA xử lý xong (giờ)
GO
UPDATE dbo.SYS_DOUUTIENNOIDUNGYEUCAU SET PhanHoiGio = CASE Id WHEN 1 THEN 2 WHEN 2 THEN 8 ELSE 24 END WHERE PhanHoiGio IS NULL;
UPDATE dbo.SYS_DOUUTIENNOIDUNGYEUCAU SET XuLyGio = CASE Id WHEN 1 THEN 8 WHEN 2 THEN 24 ELSE 72 END WHERE XuLyGio IS NULL;
IF COL_LENGTH('dbo.DUAN_NOIDUNGYEUCAU', 'NgayPhanHoi') IS NULL ALTER TABLE dbo.DUAN_NOIDUNGYEUCAU ADD NgayPhanHoi DATETIME NULL;          -- lần phản hồi đầu
IF COL_LENGTH('dbo.DUAN_NOIDUNGYEUCAU', 'KenhTiepNhan') IS NULL ALTER TABLE dbo.DUAN_NOIDUNGYEUCAU ADD KenhTiepNhan NVARCHAR(50) NULL;   -- Điện thoại / Email / Zalo / Web / Trực tiếp
GO

/* ---------- 2. Hàng đợi hỗ trợ + trạng thái SLA ----------
   Hạn phản hồi = NgayYeuCau + PhanHoiGio; hạn xử lý = NgayYeuCau + XuLyGio (giờ lịch).
   Đóng = tình trạng 2 Đã xử lý · 3 Hoàn thành · 4 Đã publish (thời điểm đóng = NgayXuLy, thiếu thì NgaySua). */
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
    SELECT Y.*,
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
    ORDER BY CASE WHEN Y.NgayDong IS NULL THEN 0 ELSE 1 END, Y.HanXuLy;
END
GO

/* Ghi nhận phản hồi lần đầu / nhận xử lý: NgayPhanHoi (nếu chưa có), chưa có tình trạng → 1 Đang thực hiện, gán người xử lý nếu trống */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_HELPDESK_PhanHoi
(
    @iId UNIQUEIDENTIFIER,
    @iUserNameId UNIQUEIDENTIFIER
)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @u VARCHAR(256) = (SELECT TOP 1 UserName FROM dbo.TAIKHOAN WHERE Id = @iUserNameId);
    UPDATE dbo.DUAN_NOIDUNGYEUCAU
       SET NgayPhanHoi = ISNULL(NgayPhanHoi, GETDATE()),
           TinhTrangId = ISNULL(TinhTrangId, 1),
           NguoiXuLyId = ISNULL(NguoiXuLyId, @iUserNameId),
           NgaySua = GETDATE(), NguoiSua = ISNULL(@u, NguoiSua)
     WHERE Id = @iId AND IsDeleted = 0;
    SELECT @@ROWCOUNT AS SoDong;
END
GO

/* ---------- 3. Heatmap nguồn lực: người × tuần — giờ KẾ HOẠCH vs THỰC TẾ ----------
   Kế hoạch: GioCongDuKien của công việc chia đều theo NGÀY LÀM VIỆC (T2–T6) trong [DuKienTuNgay, DuKienDenNgay] (tối đa 400 ngày).
   Thực tế: dòng chi tiết công việc (timesheet, gồm bấm giờ) SoGioCong theo NgayHoanThanh của người ghi. */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_NGUONLUC_Heatmap
(
    @iTuNgay DATE,
    @iSoTuan INT = 12,
    @iPhongBanId UNIQUEIDENTIFIER = NULL,
    @iDuAnId UNIQUEIDENTIFIER = NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    IF @iSoTuan IS NULL OR @iSoTuan < 1 SET @iSoTuan = 12;
    IF @iSoTuan > 26 SET @iSoTuan = 26;
    -- về thứ Hai (1900-01-01 là thứ Hai, không phụ thuộc DATEFIRST)
    DECLARE @Tu DATE = DATEADD(DAY, -(DATEDIFF(DAY, '19000101', @iTuNgay) % 7), @iTuNgay);
    DECLARE @Den DATE = DATEADD(DAY, 7 * @iSoTuan - 1, @Tu);

    ;WITH N AS (SELECT TOP (400) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) - 1 AS n FROM sys.all_objects),
    CV AS (
        SELECT C.Id, C.NguoiThucHienId AS TaiKhoanId, CAST(C.GioCongDuKien AS FLOAT) AS Gio,
               CAST(C.DuKienTuNgay AS DATE) AS A,
               CAST(CASE WHEN C.DuKienDenNgay IS NULL OR C.DuKienDenNgay < C.DuKienTuNgay THEN C.DuKienTuNgay ELSE C.DuKienDenNgay END AS DATE) AS B
        FROM dbo.DUAN_QUANLYCONGVIEC C
        WHERE C.IsDeleted = 0 AND C.NguoiThucHienId IS NOT NULL AND ISNULL(C.GioCongDuKien, 0) > 0 AND C.DuKienTuNgay IS NOT NULL
          AND C.DuKienTuNgay <= @Den AND ISNULL(C.DuKienDenNgay, C.DuKienTuNgay) >= @Tu
          AND (@iDuAnId IS NULL OR C.DuAnId = @iDuAnId)
    ),
    NGAY AS (
        SELECT CV.Id, CV.TaiKhoanId, CV.Gio, DATEADD(DAY, N.n, CV.A) AS D
        FROM CV JOIN N ON N.n <= DATEDIFF(DAY, CV.A, CV.B)
        WHERE DATEDIFF(DAY, '19000101', DATEADD(DAY, N.n, CV.A)) % 7 < 5
    ),
    PB AS (SELECT Id, TaiKhoanId, Gio / COUNT(*) OVER (PARTITION BY Id) AS GioNgay, D FROM NGAY),
    KH AS (
        SELECT TaiKhoanId, DATEADD(DAY, -(DATEDIFF(DAY, '19000101', D) % 7), D) AS Tuan, SUM(GioNgay) AS GioKeHoach, COUNT(DISTINCT Id) AS SoViec
        FROM PB WHERE D BETWEEN @Tu AND @Den GROUP BY TaiKhoanId, DATEADD(DAY, -(DATEDIFF(DAY, '19000101', D) % 7), D)
    ),
    TT AS (
        SELECT TK.Id AS TaiKhoanId, DATEADD(DAY, -(DATEDIFF(DAY, '19000101', CAST(CT.NgayHoanThanh AS DATE)) % 7), CAST(CT.NgayHoanThanh AS DATE)) AS Tuan,
               SUM(CAST(CT.SoGioCong AS FLOAT)) AS GioThucTe
        FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT
        JOIN dbo.DUAN_QUANLYCONGVIEC C ON C.Id = CT.CongViecId AND C.IsDeleted = 0
        JOIN dbo.TAIKHOAN TK ON TK.UserName = CT.NguoiTao
        WHERE ISNULL(CT.IsDeleted, 0) = 0 AND ISNULL(CT.SoGioCong, 0) > 0
          AND CT.NgayHoanThanh >= @Tu AND CT.NgayHoanThanh < DATEADD(DAY, 1, @Den)
          AND (@iDuAnId IS NULL OR C.DuAnId = @iDuAnId)
        GROUP BY TK.Id, DATEADD(DAY, -(DATEDIFF(DAY, '19000101', CAST(CT.NgayHoanThanh AS DATE)) % 7), CAST(CT.NgayHoanThanh AS DATE))
    ),
    G AS (
        SELECT COALESCE(KH.TaiKhoanId, TT.TaiKhoanId) AS TaiKhoanId, COALESCE(KH.Tuan, TT.Tuan) AS Tuan,
               ISNULL(KH.GioKeHoach, 0) AS GioKeHoach, ISNULL(TT.GioThucTe, 0) AS GioThucTe, ISNULL(KH.SoViec, 0) AS SoViec
        FROM KH FULL JOIN TT ON TT.TaiKhoanId = KH.TaiKhoanId AND TT.Tuan = KH.Tuan
    )
    SELECT G.TaiKhoanId, LTRIM(RTRIM(ISNULL(TK.HoLot, '') + N' ' + ISNULL(TK.Ten, ''))) AS HoTen, TK.UserName, PB.TenGoi AS PhongBan,
           G.Tuan, ROUND(G.GioKeHoach, 2) AS GioKeHoach, ROUND(G.GioThucTe, 2) AS GioThucTe, G.SoViec
    FROM G
    JOIN dbo.TAIKHOAN TK ON TK.Id = G.TaiKhoanId AND ISNULL(TK.IsDeleted, 0) = 0
    LEFT JOIN dbo.DM_PHONGBAN PB ON PB.Id = TK.PhongBanId
    WHERE (@iPhongBanId IS NULL OR TK.PhongBanId = @iPhongBanId)
    ORDER BY HoTen, G.Tuan;
END
GO

/* ---------- 4. Thuê bao: MRR / ARR / khách mới / rời bỏ theo tháng + danh sách hợp đồng ----------
   Hợp đồng thuê bao = LoaiTinhPhi = 4 hoặc ChuKyThueBaoThang > 0. MRR tháng M = (GiaTriMoiKy + Σ phụ lục GiaTriThayDoi đã ký ≤ cuối M) / ChuKy (tháng).
   Hiệu lực trong M: HieuLuc_TuNgay ≤ cuối M và (HieuLuc_DenNgay trống hoặc ≥ đầu M). Rời bỏ: HieuLuc_DenNgay rơi trong M.
   Trả 2 bảng gộp bằng cột Loai: 'THANG' (chuỗi 12 tháng đến @iDenThang) và 'HD' (từng hợp đồng). */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_THUEBAO_TongHop
(
    @iDenThang DATE = NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Cuoi DATE = EOMONTH(ISNULL(@iDenThang, GETDATE()));
    DECLARE @Dau12 DATE = DATEADD(DAY, 1, EOMONTH(@Cuoi, -12));

    SELECT H.Id, H.DuAnId, H.SoHopDong, H.TenHopDong, H.NhaThau, H.ChuKyThueBaoThang, H.GiaTriMoiKy, H.NgayXuatHDKeTiep,
           CAST(H.HieuLuc_TuNgay AS DATE) AS TuNgay, CAST(H.HieuLuc_DenNgay AS DATE) AS DenNgay, H.MaTienTe, ISNULL(H.TyGia, 1) AS TyGia
    INTO #HD
    FROM dbo.DUAN_QUANLYDUAN_HOPDONG H
    WHERE H.IsDeleted = 0 AND (H.LoaiTinhPhi = 4 OR ISNULL(H.ChuKyThueBaoThang, 0) > 0) AND H.HieuLuc_TuNgay IS NOT NULL;

    ;WITH T AS (SELECT TOP (12) EOMONTH(@Dau12, ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) - 1) AS CuoiThang FROM sys.all_objects),
    M AS (
        SELECT T.CuoiThang, H.Id,
               (ISNULL(H.GiaTriMoiKy, 0) + ISNULL((SELECT SUM(P.GiaTriThayDoi) FROM dbo.DUAN_QUANLYDUAN_PHULUCHD P WHERE P.HopDongId = H.Id AND P.IsDeleted = 0 AND P.NgayKy <= T.CuoiThang), 0))
                   * H.TyGia / NULLIF(CASE WHEN ISNULL(H.ChuKyThueBaoThang, 0) > 0 THEN H.ChuKyThueBaoThang ELSE 1 END, 0) AS MRR,
               CASE WHEN H.TuNgay BETWEEN DATEADD(DAY, 1, EOMONTH(T.CuoiThang, -1)) AND T.CuoiThang THEN 1 ELSE 0 END AS LaMoi,
               CASE WHEN H.DenNgay BETWEEN DATEADD(DAY, 1, EOMONTH(T.CuoiThang, -1)) AND T.CuoiThang THEN 1 ELSE 0 END AS LaRoi
        FROM T JOIN #HD H ON H.TuNgay <= T.CuoiThang AND (H.DenNgay IS NULL OR H.DenNgay >= DATEADD(DAY, 1, EOMONTH(T.CuoiThang, -1)))
    )
    SELECT 'THANG' AS Loai, CONVERT(VARCHAR(7), T.CuoiThang, 120) AS Thang,
           ROUND(ISNULL(SUM(M.MRR), 0), 0) AS MRR, ROUND(ISNULL(SUM(M.MRR), 0) * 12, 0) AS ARR, COUNT(M.Id) AS SoHD,
           ISNULL(SUM(CASE WHEN M.LaMoi = 1 THEN M.MRR END), 0) AS MRRMoi, ISNULL(SUM(CASE WHEN M.LaRoi = 1 THEN M.MRR END), 0) AS MRRMat,
           SUM(ISNULL(M.LaMoi, 0)) AS SoMoi, SUM(ISNULL(M.LaRoi, 0)) AS SoRoi,
           CAST(NULL AS UNIQUEIDENTIFIER) AS HopDongId, CAST(NULL AS NVARCHAR(400)) AS SoHopDong, CAST(NULL AS NVARCHAR(2000)) AS TenHopDong, CAST(NULL AS NVARCHAR(2000)) AS KhachHang,
           CAST(NULL AS NVARCHAR(2000)) AS TenDuAn, CAST(NULL AS INT) AS ChuKyThang, CAST(NULL AS FLOAT) AS GiaTriMoiKy, CAST(NULL AS DATE) AS NgayXuatHDKeTiep,
           CAST(NULL AS DATE) AS TuNgay, CAST(NULL AS DATE) AS DenNgay, CAST(NULL AS NVARCHAR(30)) AS TrangThai
    FROM T LEFT JOIN M ON M.CuoiThang = T.CuoiThang
    GROUP BY T.CuoiThang
    UNION ALL
    SELECT 'HD', NULL,
           ROUND((ISNULL(H.GiaTriMoiKy, 0) + ISNULL((SELECT SUM(P.GiaTriThayDoi) FROM dbo.DUAN_QUANLYDUAN_PHULUCHD P WHERE P.HopDongId = H.Id AND P.IsDeleted = 0 AND P.NgayKy <= @Cuoi), 0))
                 * H.TyGia / CASE WHEN ISNULL(H.ChuKyThueBaoThang, 0) > 0 THEN H.ChuKyThueBaoThang ELSE 1 END, 0), NULL, NULL, NULL, NULL, NULL, NULL,
           H.Id, H.SoHopDong, H.TenHopDong, COALESCE(CDT.TenToChuc, DA.ChuDauTu, H.NhaThau), DA.TenDuAn, H.ChuKyThueBaoThang, H.GiaTriMoiKy,
           -- kỳ xuất HĐ kế tiếp: đã lưu, chưa có thì tính từ ngày hiệu lực theo chu kỳ
           ISNULL(H.NgayXuatHDKeTiep, DATEADD(MONTH, ISNULL(NULLIF(H.ChuKyThueBaoThang, 0), 1) *
                  ((DATEDIFF(MONTH, H.TuNgay, GETDATE()) + ISNULL(NULLIF(H.ChuKyThueBaoThang, 0), 1) - 1) / ISNULL(NULLIF(H.ChuKyThueBaoThang, 0), 1)), H.TuNgay)),
           H.TuNgay, H.DenNgay,
           CASE WHEN H.DenNgay IS NOT NULL AND H.DenNgay < CAST(GETDATE() AS DATE) THEN N'Đã hết hạn'
                WHEN H.DenNgay IS NOT NULL AND H.DenNgay <= DATEADD(DAY, 60, CAST(GETDATE() AS DATE)) THEN N'Sắp hết hạn'
                WHEN H.TuNgay > CAST(GETDATE() AS DATE) THEN N'Chưa hiệu lực'
                ELSE N'Đang hiệu lực' END
    FROM #HD H
    LEFT JOIN dbo.DUAN_QUANLYDUAN DA ON DA.Id = H.DuAnId
    LEFT JOIN dbo.DM_CHUDAUTU CDT ON CDT.Id = DA.ChuDauTuId
    ORDER BY Loai DESC, Thang;

    DROP TABLE #HD;
END
GO
