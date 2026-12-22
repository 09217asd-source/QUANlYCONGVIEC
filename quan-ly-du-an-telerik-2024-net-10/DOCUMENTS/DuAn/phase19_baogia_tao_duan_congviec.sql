/* =====================================================================
   Phase 19 (30/11/2026) — BÁO GIÁ MỚI TỰ PHÁT SINH DỰ ÁN + CÔNG VIỆC (giờ công báo giá → công việc)
   ---------------------------------------------------------------------
   - Báo giá mới chưa gắn dự án, chọn "Dự án mới (tạo tự động)" → lưu là tạo DUAN_QUANLYDUAN
     (mã = số báo giá / mã người dùng nhập, tên = tiêu đề, ChuDauTuId = khách hàng — DM_CHUDAUTU dùng chung,
      ChuDauTu chỉ đồng bộ tên; GiaTriHD = tổng báo giá; giai đoạn đầu tiên = chuẩn bị) và gán KH_BAOGIA.DuAnId.
   - Mỗi hạng mục báo giá (KH_BAOGIA_DONG) → 1 công việc chính của dự án (ParentId NULL, chưa phân công).
     ĐVT giờ / ngày công / tháng-người → GioCongDuKien = SL × 1 | 8 | 176 giờ → heatmap nguồn lực, Duyệt giờ công, P&L dùng ngay.
     Liên kết KH_BAOGIA_CONGVIEC (khóa = nội dung hạng mục) → tạo MỘT lần, lưu lại / chấp nhận không nhân bản;
     việc chưa bắt đầu (chưa phân công, chưa có giờ thực tế) được cập nhật giờ dự kiến theo báo giá mới nhất.
   - Dự án do báo giá tự tạo (KH_BAOGIA.DuAnTuTao = 1): tên, khách, giá trị đồng bộ theo báo giá khi còn Nháp/Đã gửi.
   - sp_KH_BAOGIA_ChapNhan: dùng dự án đã gắn (không tạo trùng); việc khung theo kế hoạch mẫu vẫn tạo nếu người dùng chọn
     (chặn trùng); đồng bộ công việc từ hạng mục; cập nhật giá trị HĐ của dự án.
   Chạy được nhiều lần. PROD tạo gì thì DEV tạo nấy.
   ===================================================================== */

IF COL_LENGTH('dbo.KH_BAOGIA', 'DuAnTuTao') IS NULL ALTER TABLE dbo.KH_BAOGIA ADD DuAnTuTao bit NOT NULL CONSTRAINT DF_KH_BAOGIA_DuAnTuTao DEFAULT 0;
GO
IF OBJECT_ID('dbo.KH_BAOGIA_CONGVIEC') IS NULL
BEGIN
    CREATE TABLE dbo.KH_BAOGIA_CONGVIEC (
        Id          uniqueidentifier NOT NULL CONSTRAINT PK_KH_BAOGIA_CONGVIEC PRIMARY KEY DEFAULT NEWID(),
        BaoGiaId    uniqueidentifier NOT NULL CONSTRAINT FK_KH_BGCV_BAOGIA REFERENCES dbo.KH_BAOGIA(Id),
        CongViecId  uniqueidentifier NOT NULL CONSTRAINT FK_KH_BGCV_CONGVIEC REFERENCES dbo.DUAN_QUANLYCONGVIEC(Id),
        KhoaNoiDung varbinary(32)    NOT NULL,   -- SHA-256 của nội dung hạng mục (chữ hoa, bỏ khoảng trắng đầu/cuối)
        NgayTao     datetime         NOT NULL DEFAULT GETDATE()
    );
    CREATE UNIQUE INDEX UX_KH_BGCV_Khoa ON dbo.KH_BAOGIA_CONGVIEC(BaoGiaId, KhoaNoiDung);
    CREATE INDEX IX_KH_BGCV_CongViec ON dbo.KH_BAOGIA_CONGVIEC(CongViecId);
END
GO

/* Đồng bộ công việc từ hạng mục báo giá vào dự án. Không trả result set (gọi lồng từ SP khác). */
CREATE OR ALTER PROCEDURE dbo.sp_KH_BAOGIA_DongBoCongViec
    @iBaoGiaId uniqueidentifier, @iDuAnId uniqueidentifier, @iNguoi varchar(256) = NULL, @oSoViec int = 0 OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    SET @oSoViec = 0;
    IF @iDuAnId IS NULL RETURN;
    DECLARE @so nvarchar(30) = (SELECT SoBaoGia FROM dbo.KH_BAOGIA WHERE Id = @iBaoGiaId);
    DECLARE @D TABLE (Khoa varbinary(32) PRIMARY KEY, Dong int, NoiDung nvarchar(500), Nhom nvarchar(200), Gio float);
    INSERT INTO @D (Khoa, Dong, NoiDung, Nhom, Gio)
    SELECT x.Khoa, MIN(x.Dong), MIN(x.NoiDung), MIN(x.Nhom), SUM(x.Gio)
    FROM (
        SELECT HASHBYTES('SHA2_256', UPPER(LTRIM(RTRIM(d.NoiDung)))) Khoa, d.Dong, LEFT(LTRIM(RTRIM(d.NoiDung)), 500) NoiDung,
               ISNULL(n.Ten, d.NhomDoanhThu) Nhom,
               CAST(d.SoLuong * CASE
                    WHEN LTRIM(RTRIM(d.DonViTinh)) COLLATE Latin1_General_CI_AI IN (N'gio', N'h', N'gio cong', N'hour', N'hours', N'gio/nguoi') THEN 1
                    WHEN LTRIM(RTRIM(d.DonViTinh)) COLLATE Latin1_General_CI_AI IN (N'ngay', N'ngay cong', N'md', N'man-day', N'manday', N'ngay/nguoi', N'nguoi ngay', N'nguoi-ngay') THEN 8
                    WHEN LTRIM(RTRIM(d.DonViTinh)) COLLATE Latin1_General_CI_AI IN (N'thang nguoi', N'thang-nguoi', N'nguoi thang', N'nguoi-thang', N'thang/nguoi', N'mm', N'man-month', N'manmonth') THEN 176
                    ELSE NULL END AS float) Gio
        FROM dbo.KH_BAOGIA_DONG d LEFT JOIN dbo.KT_NHOMDOANHTHU n ON n.Ma = d.NhomDoanhThu
        WHERE d.BaoGiaId = @iBaoGiaId AND NULLIF(LTRIM(RTRIM(d.NoiDung)), N'') IS NOT NULL
    ) x GROUP BY x.Khoa;

    -- việc đã tạo, chưa bắt đầu → cập nhật giờ dự kiến theo báo giá mới nhất
    UPDATE cv SET GioCongDuKien = d.Gio, NgaySua = GETDATE(), NguoiSua = ISNULL(@iNguoi, 'system')
    FROM dbo.KH_BAOGIA_CONGVIEC k JOIN @D d ON d.Khoa = k.KhoaNoiDung JOIN dbo.DUAN_QUANLYCONGVIEC cv ON cv.Id = k.CongViecId
    WHERE k.BaoGiaId = @iBaoGiaId AND cv.IsDeleted = 0 AND cv.TrangThaiId = 1 AND ISNULL(cv.SoGioThucTe, 0) = 0
      AND ISNULL(cv.GioCongDuKien, -1) <> ISNULL(d.Gio, -1);

    -- hạng mục chưa có việc → tạo công việc chính
    DECLARE @M TABLE (Khoa varbinary(32), CongViecId uniqueidentifier);
    INSERT INTO @M (Khoa, CongViecId) SELECT d.Khoa, NEWID() FROM @D d
    WHERE NOT EXISTS (SELECT 1 FROM dbo.KH_BAOGIA_CONGVIEC k WHERE k.BaoGiaId = @iBaoGiaId AND k.KhoaNoiDung = d.Khoa);
    INSERT INTO dbo.DUAN_QUANLYCONGVIEC (Id, TenCongViec, DuAnId, TrangThaiId, GioCongDuKien, GhiChu, NgayTao, NguoiTao, IsActived, IsDeleted, IsXacNhan, IsKeHoach)
    SELECT m.CongViecId, d.NoiDung, @iDuAnId, 1, d.Gio, N'Hạng mục báo giá ' + ISNULL(@so, N'') + N' · ' + ISNULL(d.Nhom, N''), GETDATE(), ISNULL(@iNguoi, 'system'), 1, 0, 0, 1
    FROM @M m JOIN @D d ON d.Khoa = m.Khoa;
    SET @oSoViec = @@ROWCOUNT;
    INSERT INTO dbo.KH_BAOGIA_CONGVIEC (Id, BaoGiaId, CongViecId, KhoaNoiDung) SELECT NEWID(), @iBaoGiaId, m.CongViecId, m.Khoa FROM @M m;
END
GO

/* Gắn / tạo dự án cho báo giá (gọi sau khi lưu báo giá).
   @iTaoDuAn = 1: chưa có dự án → tạo mới. Dự án do báo giá tự tạo: đồng bộ tên/khách/giá trị + công việc. */
CREATE OR ALTER PROCEDURE dbo.sp_KH_BAOGIA_TaoDuAn
    @iBaoGiaId uniqueidentifier, @iUserNameId uniqueidentifier = NULL, @iMaDuAn nvarchar(50) = NULL, @iTaoDuAn bit = 0
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @u varchar(256) = ISNULL((SELECT TOP 1 UserName FROM dbo.TAIKHOAN WHERE Id = @iUserNameId), 'system');
    DECLARE @tt int, @da uniqueidentifier, @co uniqueidentifier, @cdt uniqueidentifier, @tieuDe nvarchar(500), @so nvarchar(30), @tong decimal(18,0), @tuTao bit;
    SELECT @tt = TrangThai, @da = DuAnId, @co = CoHoiId, @cdt = ChuDauTuId, @tieuDe = TieuDe, @so = SoBaoGia, @tong = TongCong, @tuTao = DuAnTuTao
    FROM dbo.KH_BAOGIA WHERE Id = @iBaoGiaId AND IsDeleted = 0;
    IF @tt IS NULL BEGIN SELECT CAST(0 AS bit) Ok, N'Không tìm thấy báo giá' ThongBao, CAST(NULL AS uniqueidentifier) DuAnId, CAST(NULL AS nvarchar(50)) MaDuAn, CAST(0 AS bit) TaoMoi, 0 SoViec; RETURN; END;
    IF @da IS NULL AND @co IS NOT NULL SELECT @da = DuAnId FROM dbo.KH_COHOI WHERE Id = @co;
    DECLARE @tenCdt nvarchar(500) = (SELECT LEFT(TenToChuc, 500) FROM dbo.DM_CHUDAUTU WHERE Id = @cdt);
    DECLARE @taoMoi bit = 0, @soViec int = 0, @ma nvarchar(50);
    BEGIN TRAN;
        IF @da IS NULL AND @iTaoDuAn = 1 AND @tt IN (1, 2)
        BEGIN
            SET @ma = LEFT(COALESCE(NULLIF(LTRIM(RTRIM(@iMaDuAn)), N''), @so), 50);
            IF EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE MaDuAn = @ma AND ISNULL(IsDeleted,0) = 0)
                SET @ma = LEFT(@ma, 44) + N'-' + LEFT(CONVERT(nvarchar(36), NEWID()), 4);
            SET @da = NEWID(); SET @taoMoi = 1;
            INSERT INTO dbo.DUAN_QUANLYDUAN (Id, MaDuAn, TenDuAn, ChuDauTuId, ChuDauTu, GiaTriHD, NguoiChuTriId, NgayBatDau, GiaiDoanId, NgayTao, NguoiTao, IsActived, IsDeleted)
            VALUES (@da, @ma, LEFT(@tieuDe, 500), @cdt, @tenCdt, @tong,
                    ISNULL((SELECT NguoiPhuTrachId FROM dbo.KH_COHOI WHERE Id = @co), @iUserNameId), CAST(GETDATE() AS date),
                    (SELECT TOP 1 Id FROM dbo.DM_GIAIDOANDUAN WHERE ISNULL(IsDeleted,0) = 0 ORDER BY Sort),
                    GETDATE(), @u, 1, 0);
            UPDATE dbo.KH_BAOGIA SET DuAnId = @da, DuAnTuTao = 1, NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @iBaoGiaId;
            IF @co IS NOT NULL UPDATE dbo.KH_COHOI SET DuAnId = @da, NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @co AND DuAnId IS NULL;
            SET @tuTao = 1;
        END
        ELSE IF @da IS NOT NULL AND ISNULL(@tuTao, 0) = 1 AND @tt IN (1, 2)
            UPDATE dbo.DUAN_QUANLYDUAN SET TenDuAn = LEFT(@tieuDe, 500), ChuDauTuId = @cdt, ChuDauTu = @tenCdt, GiaTriHD = @tong, NgaySua = GETDATE(), NguoiSua = @u
            WHERE Id = @da AND ISNULL(IsDeleted,0) = 0;
        -- công việc từ hạng mục: chỉ khi dự án do báo giá tạo (dự án sẵn có thì tạo lúc khách chấp nhận)
        IF @da IS NOT NULL AND ISNULL(@tuTao, 0) = 1
            EXEC dbo.sp_KH_BAOGIA_DongBoCongViec @iBaoGiaId, @da, @u, @soViec OUTPUT;
    COMMIT;
    SELECT CAST(1 AS bit) Ok, N'' ThongBao, @da DuAnId, (SELECT MaDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @da) MaDuAn, @taoMoi TaoMoi, @soViec SoViec;
END
GO

/* Chấp nhận báo giá → (1) dự án (dùng dự án đã gắn báo giá / cơ hội nếu có) (2) gói thầu "Báo giá trực tiếp" (3) hợp đồng (4) đợt thanh toán
   (5) việc khung theo kế hoạch mẫu (mỗi giai đoạn 1 việc, không tạo trùng) (6) công việc từ hạng mục báo giá (giờ công → GioCongDuKien)
   (7) cơ hội → "Đã ký hợp đồng" + gắn dự án. Một giao dịch. Gọi lại → trả kết quả đã tạo. */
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
    DECLARE @ngay DATE = CAST(GETDATE() AS DATE), @soDot INT = 0, @soViec INT = 0, @soViecHM INT = 0, @gt UNIQUEIDENTIFIER = NEWID();
    BEGIN TRAN;
        IF @da IS NULL
        BEGIN
            SET @da = NEWID();
            INSERT INTO dbo.DUAN_QUANLYDUAN (Id, MaDuAn, TenDuAn, ChuDauTuId, ChuDauTu, GiaTriHD, NguoiChuTriId, NgayBatDau, GiaiDoanId, NgayTao, NguoiTao, IsActived, IsDeleted)
            VALUES (@da, COALESCE(NULLIF(LTRIM(RTRIM(@iMaDuAn)), N''), @so), @tieuDe, @cdt, @tenCdt, @tong,
                    ISNULL((SELECT NguoiPhuTrachId FROM dbo.KH_COHOI WHERE Id = @co), @iUserNameId), @ngay,
                    (SELECT TOP 1 C.GiaiDoanId FROM dbo.DM_KEHOACHMAU_CHITIET C WHERE C.KeHoachMauId = @iKeHoachMauId AND C.IsDeleted = 0 ORDER BY C.Sort),
                    GETDATE(), ISNULL(@u, 'system'), 1, 0);
        END
        ELSE
            UPDATE dbo.DUAN_QUANLYDUAN SET GiaTriHD = @tong, NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @da AND ISNULL(GiaTriHD, 0) = 0;
        -- việc khung theo kế hoạch mẫu: mỗi giai đoạn 1 việc (chưa phân công) — kể cả khi dự án đã có sẵn, không tạo trùng
        IF @iKeHoachMauId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC WHERE DuAnId = @da AND IsDeleted = 0 AND GhiChu = N'Việc khung từ báo giá ' + @so)
        BEGIN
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
        -- công việc từ hạng mục báo giá (giờ công → GioCongDuKien); đã tạo lúc lưu báo giá thì không nhân bản
        EXEC dbo.sp_KH_BAOGIA_DongBoCongViec @iBaoGiaId, @da, @u, @soViecHM OUTPUT;
        IF @co IS NOT NULL
        BEGIN
            DECLARE @gdCu INT = (SELECT GiaiDoanId FROM dbo.KH_COHOI WHERE Id = @co), @gdKy INT = (SELECT TOP 1 Id FROM dbo.SYS_GIAIDOANCOHOI WHERE KetQua = 1 ORDER BY ThuTu);
            UPDATE dbo.KH_COHOI SET GiaiDoanId = @gdKy, XacSuat = 100, NgayDong = GETDATE(), DuAnId = @da, GiaTriDuKien = @tong, NgaySua = GETDATE(), NguoiSua = @u WHERE Id = @co;
            IF @gdCu <> @gdKy
                INSERT INTO dbo.KH_COHOI_LICHSU (Id, CoHoiId, TuGiaiDoanId, DenGiaiDoanId, GiaTriDuKien, NgayTao, NguoiTao, GhiChu)
                VALUES (NEWID(), @co, @gdCu, @gdKy, @tong, GETDATE(), ISNULL(@u, 'system'), N'Khách chấp nhận báo giá ' + @so);
        END
    COMMIT;
    SELECT CAST(1 AS BIT) Ok, N'' ThongBao, @da DuAnId, @hd HopDongId, @soDot SoDot, @soViec + @soViecHM SoViec;
END
GO
