/* =============================================================================
   Phase 13 (30/11/2026) — phần còn lại: Báo giá (CRM) → dự án + hợp đồng + đợt thanh toán · Lọc nguồn lực theo kỹ năng
   Kế thừa: KH_COHOI (CRM), DM_CHUDAUTU, DUAN_QUANLYDUAN/_GOITHAU/_HOPDONG/_DOTTHANHTOAN, DM_KEHOACHMAU(_CHITIET) + DM_GIAIDOANDUAN,
            NHANSU_KYNANG. Thêm 3 bảng KH_BAOGIA*, 1 SP mới; SỬA sp_DUAN_NGUONLUC_Heatmap (thêm 2 tham số tùy chọn, mặc định như cũ).
   Idempotent. DEV trước rồi PROD.
   ============================================================================= */
IF OBJECT_ID('dbo.KH_BAOGIA') IS NULL
CREATE TABLE dbo.KH_BAOGIA (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_KH_BAOGIA PRIMARY KEY DEFAULT NEWID(),
    SoBaoGia NVARCHAR(30) NOT NULL,
    CoHoiId UNIQUEIDENTIFIER NULL CONSTRAINT FK_KH_BAOGIA_COHOI REFERENCES dbo.KH_COHOI(Id),
    ChuDauTuId UNIQUEIDENTIFIER NOT NULL,          -- DM_CHUDAUTU
    TieuDe NVARCHAR(500) NOT NULL,
    NgayBaoGia DATE NOT NULL, HieuLucDen DATE NULL,
    LoaiTinhPhi TINYINT NULL,                      -- như HOPDONG: 1 T&M · 2 theo mốc · 3 trọn gói · 4 thuê bao
    ThueSuat DECIMAL(5,2) NOT NULL CONSTRAINT DF_KH_BAOGIA_ThueSuat DEFAULT 10,
    TongTruocThue DECIMAL(18,0) NOT NULL CONSTRAINT DF_KH_BAOGIA_TongTruocThue DEFAULT 0,
    TienThue DECIMAL(18,0) NOT NULL CONSTRAINT DF_KH_BAOGIA_TienThue DEFAULT 0,
    TongCong DECIMAL(18,0) NOT NULL CONSTRAINT DF_KH_BAOGIA_TongCong DEFAULT 0,
    DieuKhoan NVARCHAR(MAX) NULL,
    TrangThai TINYINT NOT NULL CONSTRAINT DF_KH_BAOGIA_TrangThai DEFAULT 1,   -- 1 Nháp · 2 Đã gửi · 3 Chấp nhận · 4 Từ chối · 5 Hết hạn
    DuAnId UNIQUEIDENTIFIER NULL, HopDongId UNIQUEIDENTIFIER NULL, NgayChapNhan DATETIME NULL,
    NgayTao DATETIME NOT NULL DEFAULT GETDATE(), NguoiTao VARCHAR(256) NULL, NgaySua DATETIME NULL, NguoiSua VARCHAR(256) NULL,
    IsDeleted BIT NOT NULL DEFAULT 0,
    CONSTRAINT CK_KH_BAOGIA CHECK (TrangThai BETWEEN 1 AND 5 AND (LoaiTinhPhi IS NULL OR LoaiTinhPhi BETWEEN 1 AND 4) AND ThueSuat BETWEEN 0 AND 100)
);
IF OBJECT_ID('dbo.KH_BAOGIA_DONG') IS NULL
CREATE TABLE dbo.KH_BAOGIA_DONG (
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_KH_BAOGIA_DONG PRIMARY KEY DEFAULT NEWID(),
    BaoGiaId UNIQUEIDENTIFIER NOT NULL CONSTRAINT FK_KH_BAOGIA_DONG_BG REFERENCES dbo.KH_BAOGIA(Id),
    Dong INT NOT NULL,
    NhomDoanhThu VARCHAR(20) NULL,                 -- LICENSE · TUVAN · TRIENKHAI · BAOTRI · KHAC (tách doanh thu)
    NoiDung NVARCHAR(1000) NOT NULL, DonViTinh NVARCHAR(50) NULL,
    SoLuong DECIMAL(18,2) NOT NULL, DonGia DECIMAL(18,0) NOT NULL, ThanhTien DECIMAL(18,0) NOT NULL,
    CONSTRAINT CK_KH_BAOGIA_DONG CHECK (SoLuong >= 0 AND DonGia >= 0)
);
IF OBJECT_ID('dbo.KH_BAOGIA_DOT') IS NULL
CREATE TABLE dbo.KH_BAOGIA_DOT (                  -- kế hoạch thanh toán → DOTTHANHTOAN khi chấp nhận
    Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_KH_BAOGIA_DOT PRIMARY KEY DEFAULT NEWID(),
    BaoGiaId UNIQUEIDENTIFIER NOT NULL CONSTRAINT FK_KH_BAOGIA_DOT_BG REFERENCES dbo.KH_BAOGIA(Id),
    SoDot INT NOT NULL, TenDot NVARCHAR(300) NOT NULL, MocDieuKien NVARCHAR(1000) NULL,
    TyLePhanTram DECIMAL(5,2) NOT NULL, SoNgaySauKy INT NULL,
    CONSTRAINT CK_KH_BAOGIA_DOT CHECK (TyLePhanTram > 0 AND TyLePhanTram <= 100)
);
GO

/* Chấp nhận báo giá → (1) dự án (dùng dự án đã gắn cơ hội nếu có) (2) gói thầu "Báo giá trực tiếp" (3) hợp đồng (4) đợt thanh toán theo kế hoạch
   (5) việc khung theo kế hoạch mẫu (mỗi giai đoạn 1 việc) (6) cơ hội → "Đã ký hợp đồng" + gắn dự án. Một giao dịch. Gọi lại → trả kết quả đã tạo. */
CREATE OR ALTER PROCEDURE dbo.sp_KH_BAOGIA_ChapNhan
(
    @iBaoGiaId UNIQUEIDENTIFIER,
    @iUserNameId UNIQUEIDENTIFIER,
    @iKeHoachMauId UNIQUEIDENTIFIER = NULL,
    @iMaDuAn NVARCHAR(100) = NULL
)
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @u VARCHAR(256) = (SELECT TOP 1 UserName FROM dbo.TAIKHOAN WHERE Id = @iUserNameId);
    DECLARE @tt TINYINT, @da UNIQUEIDENTIFIER, @hd UNIQUEIDENTIFIER, @co UNIQUEIDENTIFIER, @cdt UNIQUEIDENTIFIER, @tieuDe NVARCHAR(500), @so NVARCHAR(30),
            @tong DECIMAL(18,0), @truoc DECIMAL(18,0), @loai TINYINT, @hl DATE;
    SELECT @tt = TrangThai, @da = DuAnId, @hd = HopDongId, @co = CoHoiId, @cdt = ChuDauTuId, @tieuDe = TieuDe, @so = SoBaoGia, @tong = TongCong, @truoc = TongTruocThue, @loai = LoaiTinhPhi
    FROM dbo.KH_BAOGIA WHERE Id = @iBaoGiaId AND IsDeleted = 0;
    IF @tt IS NULL BEGIN SELECT CAST(0 AS BIT) Ok, N'Không tìm thấy báo giá' ThongBao, CAST(NULL AS UNIQUEIDENTIFIER) DuAnId, CAST(NULL AS UNIQUEIDENTIFIER) HopDongId, 0 SoDot, 0 SoViec; RETURN; END;
    IF @tt = 3 AND @hd IS NOT NULL BEGIN SELECT CAST(1 AS BIT) Ok, N'Báo giá đã được chấp nhận trước đó' ThongBao, @da DuAnId, @hd HopDongId, 0 SoDot, 0 SoViec; RETURN; END;
    IF @tt = 4 BEGIN SELECT CAST(0 AS BIT) Ok, N'Báo giá đã bị từ chối' ThongBao, CAST(NULL AS UNIQUEIDENTIFIER) DuAnId, CAST(NULL AS UNIQUEIDENTIFIER) HopDongId, 0 SoDot, 0 SoViec; RETURN; END;
    IF ISNULL(@tong, 0) <= 0 BEGIN SELECT CAST(0 AS BIT) Ok, N'Báo giá chưa có giá trị' ThongBao, CAST(NULL AS UNIQUEIDENTIFIER) DuAnId, CAST(NULL AS UNIQUEIDENTIFIER) HopDongId, 0 SoDot, 0 SoViec; RETURN; END;
    IF EXISTS (SELECT 1 FROM dbo.KH_BAOGIA_DOT WHERE BaoGiaId = @iBaoGiaId) AND (SELECT SUM(TyLePhanTram) FROM dbo.KH_BAOGIA_DOT WHERE BaoGiaId = @iBaoGiaId) <> 100
    BEGIN SELECT CAST(0 AS BIT) Ok, N'Tổng tỷ lệ các đợt thanh toán phải bằng 100%' ThongBao, CAST(NULL AS UNIQUEIDENTIFIER) DuAnId, CAST(NULL AS UNIQUEIDENTIFIER) HopDongId, 0 SoDot, 0 SoViec; RETURN; END;
    IF @da IS NULL AND @co IS NOT NULL SELECT @da = DuAnId FROM dbo.KH_COHOI WHERE Id = @co;
    DECLARE @tenCdt NVARCHAR(1000) = (SELECT TenToChuc FROM dbo.DM_CHUDAUTU WHERE Id = @cdt);
    DECLARE @ngay DATE = CAST(GETDATE() AS DATE), @soDot INT = 0, @soViec INT = 0, @gt UNIQUEIDENTIFIER = NEWID();
    BEGIN TRAN;
        IF @da IS NULL
        BEGIN
            SET @da = NEWID();
            INSERT INTO dbo.DUAN_QUANLYDUAN (Id, MaDuAn, TenDuAn, ChuDauTuId, ChuDauTu, GiaTriHD, NguoiChuTriId, NgayBatDau, GiaiDoanId, NgayTao, NguoiTao, IsActived, IsDeleted)
            VALUES (@da, COALESCE(NULLIF(LTRIM(RTRIM(@iMaDuAn)), N''), @so), @tieuDe, @cdt, @tenCdt, @tong,
                    ISNULL((SELECT NguoiPhuTrachId FROM dbo.KH_COHOI WHERE Id = @co), @iUserNameId), @ngay,
                    (SELECT TOP 1 C.GiaiDoanId FROM dbo.DM_KEHOACHMAU_CHITIET C WHERE C.KeHoachMauId = @iKeHoachMauId AND C.IsDeleted = 0 ORDER BY C.Sort),
                    GETDATE(), ISNULL(@u, 'system'), 1, 0);
            -- việc khung theo kế hoạch mẫu: mỗi giai đoạn 1 việc (chưa phân công)
            INSERT INTO dbo.DUAN_QUANLYCONGVIEC (Id, TenCongViec, DuAnId, GiaiDoanId, TrangThaiId, GhiChu, NgayTao, NguoiTao, IsActived, IsDeleted, IsXacNhan, IsKeHoach)
            SELECT NEWID(), GD.TenGoi, @da, C.GiaiDoanId, 1, N'Việc khung từ báo giá ' + @so, GETDATE(), ISNULL(@u, 'system'), 1, 0, 0, 1
            FROM dbo.DM_KEHOACHMAU_CHITIET C JOIN dbo.DM_GIAIDOANDUAN GD ON GD.Id = C.GiaiDoanId
            WHERE C.KeHoachMauId = @iKeHoachMauId AND C.IsDeleted = 0;
            SET @soViec = @@ROWCOUNT;
        END
        INSERT INTO dbo.DUAN_QUANLYDUAN_GOITHAU (Id, DuAnId, MaGoiThau, TenGoiThau, HinhThucLuaChon, GiaGoiThau, TrangThai, NgayChonThau, NgayKyHD, GhiChu, NgayTao, NguoiTao, IsActived, IsDeleted)
        VALUES (@gt, @da, @so, N'Báo giá trực tiếp ' + @so, 4, @tong, 4, GETDATE(), GETDATE(), N'Tạo từ báo giá được chấp nhận', GETDATE(), @u, 1, 0);
        SET @hd = NEWID();
        INSERT INTO dbo.DUAN_QUANLYDUAN_HOPDONG (Id, DuAnId, GoiThauId, SoHopDong, TenHopDong, NhaThau, GiaTriHopDong, NgayKy, HieuLuc_TuNgay, TrangThai, LoaiTinhPhi, GhiChu, NgayTao, NguoiTao, IsActived, IsDeleted)
        VALUES (@hd, @da, @gt, @so, @tieuDe, @tenCdt, @tong, GETDATE(), GETDATE(), 1, @loai, N'Dự thảo từ báo giá ' + @so + N' — cập nhật số hợp đồng khi ký', GETDATE(), @u, 1, 0);
        INSERT INTO dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN (Id, HopDongId, DuAnId, SoDot, TenDot, MocDieuKien, TyLePhanTram, SoTien, NgayDuKien, DaThanhToan, GhiChu, NgayTao, NguoiTao, IsActived, IsDeleted)
        SELECT NEWID(), @hd, @da, D.SoDot, D.TenDot, D.MocDieuKien, D.TyLePhanTram, ROUND(@tong * D.TyLePhanTram / 100, 0),
               CASE WHEN D.SoNgaySauKy IS NULL THEN NULL ELSE DATEADD(DAY, D.SoNgaySauKy, CAST(GETDATE() AS DATE)) END, 0, N'Từ báo giá ' + @so, GETDATE(), @u, 1, 0
        FROM dbo.KH_BAOGIA_DOT D WHERE D.BaoGiaId = @iBaoGiaId;
        SET @soDot = @@ROWCOUNT;
        UPDATE dbo.KH_BAOGIA SET TrangThai = 3, DuAnId = @da, HopDongId = @hd, NgayChapNhan = GETDATE(), NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @iBaoGiaId;
        IF @co IS NOT NULL
        BEGIN
            DECLARE @gdCu INT = (SELECT GiaiDoanId FROM dbo.KH_COHOI WHERE Id = @co), @gdKy INT = (SELECT TOP 1 Id FROM dbo.SYS_GIAIDOANCOHOI WHERE KetQua = 1 ORDER BY ThuTu);
            UPDATE dbo.KH_COHOI SET GiaiDoanId = @gdKy, XacSuat = 100, NgayDong = GETDATE(), DuAnId = @da, GiaTriDuKien = @tong, NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @co;
            IF @gdCu <> @gdKy
                INSERT INTO dbo.KH_COHOI_LICHSU (Id, CoHoiId, TuGiaiDoanId, DenGiaiDoanId, GiaTriDuKien, NgayTao, NguoiTao, GhiChu)
                VALUES (NEWID(), @co, @gdCu, @gdKy, @tong, GETDATE(), ISNULL(@u, 'system'), N'Khách chấp nhận báo giá ' + @so);
        END
    COMMIT;
    SELECT CAST(1 AS BIT) Ok, N'' ThongBao, @da DuAnId, @hd HopDongId, @soDot SoDot, @soViec SoViec;
END
GO

/* Heatmap nguồn lực: thêm lọc theo kỹ năng (@iKyNangId, @iCapToiThieu) */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_NGUONLUC_Heatmap
(
    @iTuNgay DATE,
    @iSoTuan INT = 12,
    @iPhongBanId UNIQUEIDENTIFIER = NULL,
    @iDuAnId UNIQUEIDENTIFIER = NULL,
    @iKyNangId UNIQUEIDENTIFIER = NULL,   -- phase 13: chỉ người có kỹ năng này
    @iCapToiThieu INT = 3                 -- … đạt cấp tối thiểu (NHANSU_KYNANG.CapDo)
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
    OUTER APPLY (SELECT MAX(K.CapDo) AS CapDo FROM dbo.fn_DUAN_TaiKhoanNhanSu() M JOIN dbo.NHANSU_KYNANG K ON K.NhanSuId = M.NhanSuId AND K.IsDeleted = 0
                 WHERE M.TaiKhoanId = G.TaiKhoanId AND K.KyNangId = @iKyNangId) KN
    WHERE (@iPhongBanId IS NULL OR TK.PhongBanId = @iPhongBanId)
      AND (@iKyNangId IS NULL OR KN.CapDo >= ISNULL(@iCapToiThieu, 1))
    ORDER BY HoTen, G.Tuan;
END
GO
