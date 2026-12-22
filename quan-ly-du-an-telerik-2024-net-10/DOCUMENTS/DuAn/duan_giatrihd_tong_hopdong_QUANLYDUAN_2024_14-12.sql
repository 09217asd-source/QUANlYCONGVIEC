-- Sinh QUANLYDUAN_2024 bởi duan_giatrihd_tong_hopdong_sinh_14-12.py — chỉ chèn thêm gọi sp_DUAN_GiaTriHD_DongBo ([GiaTriHD=Σ hợp đồng 14/12])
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
        EXEC dbo.sp_DUAN_GiaTriHD_DongBo @iDuAnId = @da;   -- [GiaTriHD=Σ hợp đồng 14/12]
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
    IF @da IS NOT NULL EXEC dbo.sp_DUAN_GiaTriHD_DongBo @iDuAnId = @da;   -- [GiaTriHD=Σ hợp đồng 14/12]
    COMMIT;
    SELECT CAST(1 AS bit) Ok, N'' ThongBao, @da DuAnId, (SELECT MaDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @da) MaDuAn, @taoMoi TaoMoi, @soViec SoViec;
END

GO
/* 03/12/2026 — sp_DUAN_DieuHanhTaiChinh_Sua: thêm Bang TUCHI (sửa tại ô chi trực tiếp/CTV trên «Đối chiếu chi phí», chung nhật ký DUAN_DIEUHANH_LS → phục hồi được). Bản cũ: scratchpad _saoluu_sp_DUAN_DieuHanhTaiChinh_Sua_0312.sql */
/* ===================================================================================================================
   SỬA TRÊN SHEET — @iDanhSach = [{"Bang":"DUAN|QUYTHUONG|DOTTT","Id":"…","DuAnId":"…","Truong":"…","GiaTri":"…"} …], @iLyDo
   Danh sách trắng:
     DUAN      : GiaTriHD (số) · TienDo (0..100) · ThoiGianKetThuc (ngày)
     QUYTHUONG : TyLe (0..100, trống = về mặc định) — dòng DUAN_QUYTHUONG_CAUHINH hiệu lực từ đầu năm hiện tại
     TUCHI     : NoiDungChi · SoTien · NgayChi · GhiChu (03/12/2026 — sửa tại ô trên «Đối chiếu chi phí»; dòng tự sinh từ bảng lương thời vụ không sửa ở đây)
     DOTTT     : TenDot · SoDot · SoTien · NgayDuKien · NgayNghiemThu · NgayThucTe · DaThanhToan · SoHoaDon · GhiChu ·
                 _THEM (Id mới do máy khách sinh, DuAnId bắt buộc; tự tạo hợp đồng chính nếu dự án chưa có) · _XOA (xoá mềm)
   Mỗi ô ghi DUAN_DIEUHANH_LS (giá trị cũ / mới) chung LanId → phục hồi được. Quyền do BE kiểm (CAPNHAT chi phí dự án).
   =================================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_DieuHanhTaiChinh_Sua
    @iUserName VARCHAR(256), @iDanhSach NVARCHAR(MAX), @iLyDo NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0) THROW 51411, N'Không xác định được người sửa.', 1;
    DECLARE @lan UNIQUEIDENTIFIER = NEWID();
    SELECT ROW_NUMBER() OVER (ORDER BY (SELECT 1)) Stt, j.Bang, j.Id, j.DuAnId, j.Truong, NULLIF(LTRIM(RTRIM(j.GiaTri)), N'') GiaTri
    INTO #s FROM OPENJSON(@iDanhSach) WITH (Bang VARCHAR(40), Id UNIQUEIDENTIFIER, DuAnId UNIQUEIDENTIFIER, Truong VARCHAR(40), GiaTri NVARCHAR(500)) j;
    -- cùng 1 ô gửi nhiều lần → giữ lần cuối
    DELETE s FROM #s s WHERE EXISTS (SELECT 1 FROM #s t WHERE t.Bang = s.Bang AND ISNULL(t.Id, t.DuAnId) = ISNULL(s.Id, s.DuAnId) AND t.Truong = s.Truong AND t.Stt > s.Stt);
    IF NOT EXISTS (SELECT 1 FROM #s) THROW 51412, N'Không có ô nào để lưu.', 1;
    IF EXISTS (SELECT 1 FROM #s WHERE NOT (
            (Bang = 'DUAN' AND Truong IN ('GiaTriHD', 'TienDo', 'ThoiGianKetThuc'))
         OR (Bang = 'QUYTHUONG' AND Truong = 'TyLe')
         OR (Bang = 'TUCHI' AND Truong IN ('NoiDungChi', 'SoTien', 'NgayChi', 'GhiChu'))
         OR (Bang = 'DOTTT' AND Truong IN ('TenDot', 'SoDot', 'SoTien', 'NgayDuKien', 'NgayNghiemThu', 'NgayThucTe', 'DaThanhToan', 'SoHoaDon', 'GhiChu', '_THEM', '_XOA'))))
        THROW 51413, N'Có ô không được phép sửa trên sheet.', 1;
    -- kiểm kiểu dữ liệu trước khi ghi
    IF EXISTS (SELECT 1 FROM #s WHERE Truong IN ('GiaTriHD', 'SoTien', 'TyLe', 'TienDo', 'SoDot') AND GiaTri IS NOT NULL AND TRY_CAST(REPLACE(GiaTri, ',', '') AS DECIMAL(18, 4)) IS NULL)
        THROW 51414, N'Giá trị số không hợp lệ.', 1;
    IF EXISTS (SELECT 1 FROM #s s JOIN dbo.DUAN_CHIPHI_TUCHI c ON c.Id = s.Id WHERE s.Bang = 'TUCHI' AND c.GhiChu = 'thoivu-chitra')
        THROW 51418, N'Khoản này tự sinh từ bảng lương thời vụ — sửa ở Sổ lương (thời vụ) để không lệch.', 1;
    IF EXISTS (SELECT 1 FROM #s WHERE Bang = 'TUCHI' AND Truong IN ('NoiDungChi', 'SoTien', 'NgayChi') AND GiaTri IS NULL)
        THROW 51419, N'Nội dung, số tiền, ngày chi không được để trống.', 1;
    IF EXISTS (SELECT 1 FROM #s WHERE Truong IN ('ThoiGianKetThuc', 'NgayDuKien', 'NgayNghiemThu', 'NgayThucTe', 'NgayChi') AND GiaTri IS NOT NULL AND TRY_CAST(GiaTri AS DATE) IS NULL)
        THROW 51415, N'Ngày không hợp lệ (định dạng yyyy-MM-dd).', 1;
    IF EXISTS (SELECT 1 FROM #s WHERE Truong IN ('TienDo', 'TyLe') AND TRY_CAST(GiaTri AS DECIMAL(18, 4)) NOT BETWEEN 0 AND 100)
        THROW 51416, N'Tiến độ / tỷ lệ phải từ 0 đến 100.', 1;
    IF EXISTS (SELECT 1 FROM #s WHERE Truong IN ('GiaTriHD', 'SoTien') AND TRY_CAST(REPLACE(GiaTri, ',', '') AS DECIMAL(18, 4)) < 0)
        THROW 51417, N'Số tiền không được âm.', 1;

    BEGIN TRAN;
    /* --- DUAN --- */
    INSERT dbo.DUAN_DIEUHANH_LS (LanId, Bang, BanGhiId, DuAnId, Truong, GiaTriCu, GiaTriMoi, LyDo, NguoiSua)
    SELECT @lan, 'DUAN', da.Id, da.Id, s.Truong,
           CASE s.Truong WHEN 'GiaTriHD' THEN CONVERT(NVARCHAR(50), CAST(da.GiaTriHD AS DECIMAL(18, 0))) WHEN 'TienDo' THEN CONVERT(NVARCHAR(50), da.TienDo) ELSE CONVERT(NVARCHAR(10), da.ThoiGianKetThuc, 23) END,
           s.GiaTri, @iLyDo, @iUserName
    FROM #s s JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = ISNULL(s.Id, s.DuAnId) WHERE s.Bang = 'DUAN';
    -- nhiều ô cùng 1 dòng: gom theo dòng rồi cập nhật 1 lần (UPDATE … FROM JOIN nhiều dòng khớp chỉ áp 1 dòng)
    SELECT ISNULL(Id, DuAnId) K,
           MAX(CASE WHEN Truong = 'GiaTriHD' THEN 1 ELSE 0 END) cGia, MAX(CASE WHEN Truong = 'GiaTriHD' THEN GiaTri END) vGia,
           MAX(CASE WHEN Truong = 'TienDo' THEN 1 ELSE 0 END) cTd, MAX(CASE WHEN Truong = 'TienDo' THEN GiaTri END) vTd,
           MAX(CASE WHEN Truong = 'ThoiGianKetThuc' THEN 1 ELSE 0 END) cKt, MAX(CASE WHEN Truong = 'ThoiGianKetThuc' THEN GiaTri END) vKt
    INTO #sd FROM #s WHERE Bang = 'DUAN' GROUP BY ISNULL(Id, DuAnId);
    UPDATE da SET
        GiaTriHD = CASE WHEN s.cGia = 1 THEN TRY_CAST(REPLACE(s.vGia, ',', '') AS FLOAT) ELSE da.GiaTriHD END,
        TienDo = CASE WHEN s.cTd = 1 THEN TRY_CAST(s.vTd AS FLOAT) ELSE da.TienDo END,
        ThoiGianKetThuc = CASE WHEN s.cKt = 1 THEN TRY_CAST(s.vKt AS DATE) ELSE da.ThoiGianKetThuc END,
        NgaySua = GETDATE(), NguoiSua = @iUserName
    FROM dbo.DUAN_QUANLYDUAN da JOIN #sd s ON da.Id = s.K;
    -- [GiaTriHD=Σ hợp đồng 14/12] giá trị dự án = tổng các hợp đồng: dự án đúng 1 hợp đồng → sửa luôn giá trị hợp đồng đó; nhiều hợp đồng → sửa ở Bảng giá hợp đồng
    IF EXISTS (SELECT 1 FROM #sd s WHERE s.cGia = 1 AND (SELECT COUNT(*) FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = s.K AND ISNULL(h.IsDeleted, 0) = 0) >= 2)
        THROW 51984, N'Dự án có nhiều hợp đồng — giá trị dự án là tổng các hợp đồng, sửa ở «Cập nhật dự án › 02. Giá trị hợp đồng».', 1;
    UPDATE h SET GiaTriHopDong = TRY_CAST(REPLACE(s.vGia, ',', '') AS FLOAT), NgaySua = GETDATE(), NguoiSua = LEFT(@iUserName, 256)
    FROM dbo.DUAN_QUANLYDUAN_HOPDONG h JOIN #sd s ON s.K = h.DuAnId AND s.cGia = 1 WHERE ISNULL(h.IsDeleted, 0) = 0;

    /* --- QUỸ THƯỞNG: 1 dòng hiệu lực đầu năm nay / dự án (cùng bảng sp_THUONGNAM_Tinh đọc) --- */
    DECLARE @hl DATE = DATEFROMPARTS(YEAR(GETDATE()), 1, 1);
    INSERT dbo.DUAN_DIEUHANH_LS (LanId, Bang, BanGhiId, DuAnId, Truong, GiaTriCu, GiaTriMoi, LyDo, NguoiSua)
    SELECT @lan, 'QUYTHUONG', s.DuAnId, s.DuAnId, 'TyLe',
           (SELECT TOP 1 CONVERT(NVARCHAR(50), q.TyLeTrichRieng) FROM dbo.DUAN_QUYTHUONG_CAUHINH q WHERE q.DuAnId = s.DuAnId AND ISNULL(q.IsDeleted, 0) = 0 AND q.HieuLucTu <= GETDATE() ORDER BY q.HieuLucTu DESC, q.NgayTao DESC),
           s.GiaTri, @iLyDo, @iUserName
    FROM #s s WHERE s.Bang = 'QUYTHUONG' AND s.DuAnId IS NOT NULL;
    UPDATE q SET IsDeleted = 1 FROM dbo.DUAN_QUYTHUONG_CAUHINH q JOIN #s s ON s.Bang = 'QUYTHUONG' AND q.DuAnId = s.DuAnId
    WHERE q.HieuLucTu = @hl AND q.CauHinhMa = 'DIEUHANH' AND ISNULL(q.IsDeleted, 0) = 0;
    INSERT dbo.DUAN_QUYTHUONG_CAUHINH (DuAnId, CauHinhMa, TyLeTrichRieng, HieuLucTu, GhiChu, NguoiTao)
    SELECT s.DuAnId, 'DIEUHANH', TRY_CAST(s.GiaTri AS DECIMAL(9, 4)), @hl, N'Sửa trên sheet Điều hành tài chính', @iUserName
    FROM #s s WHERE s.Bang = 'QUYTHUONG' AND s.DuAnId IS NOT NULL AND s.GiaTri IS NOT NULL;

    /* --- ĐỢT THU: thêm --- */
    DECLARE @them TABLE (Id UNIQUEIDENTIFIER, DuAnId UNIQUEIDENTIFIER, Stt INT);
    INSERT @them SELECT s.Id, s.DuAnId, MIN(s.Stt) FROM #s s WHERE s.Bang = 'DOTTT' AND s.Truong = '_THEM' AND s.Id IS NOT NULL AND s.DuAnId IS NOT NULL
        AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.Id = s.Id)
        GROUP BY s.Id, s.DuAnId;
    -- dự án chưa có hợp đồng → tạo «hợp đồng chính» từ thông tin hợp đồng đã khai trên dự án
    INSERT dbo.DUAN_QUANLYDUAN_HOPDONG (Id, DuAnId, SoHopDong, TenHopDong, GiaTriHopDong, NgayKy, TrangThai, GhiChu, NgayTao, NguoiTao, IsActived, IsDeleted)
    SELECT NEWID(), da.Id, COALESCE(NULLIF(da.HopDongSo, N''), NULLIF(da.SoHopDong, N''), N'HĐ ' + ISNULL(da.MaDuAn, N'')), N'Hợp đồng chính — ' + ISNULL(da.TenDuAn, N''),
           ISNULL(da.GiaTriHD, 0), da.KyNgay, 1, N'Tự tạo khi thêm đợt thu trên sheet Điều hành tài chính', GETDATE(), @iUserName, 1, 0
    FROM dbo.DUAN_QUANLYDUAN da
    WHERE da.Id IN (SELECT DuAnId FROM @them)
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = da.Id AND ISNULL(h.IsDeleted, 0) = 0);
    INSERT dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN (Id, HopDongId, DuAnId, SoDot, TenDot, SoTien, DaThanhToan, NgayTao, NguoiTao, NgaySua, NguoiSua, IsActived, IsDeleted)
    SELECT t.Id, (SELECT TOP 1 h.Id FROM dbo.DUAN_QUANLYDUAN_HOPDONG h WHERE h.DuAnId = t.DuAnId AND ISNULL(h.IsDeleted, 0) = 0 ORDER BY h.NgayTao),
           t.DuAnId, ISNULL((SELECT MAX(x.SoDot) FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x WHERE x.DuAnId = t.DuAnId AND ISNULL(x.IsDeleted, 0) = 0), 0)
                     + ROW_NUMBER() OVER (PARTITION BY t.DuAnId ORDER BY t.Stt),   -- thêm nhiều đợt 1 lần → đánh số tăng dần
           N'Đợt mới', 0, 0, GETDATE(), @iUserName, GETDATE(), @iUserName, 1, 0
    FROM @them t;
    INSERT dbo.DUAN_DIEUHANH_LS (LanId, Bang, BanGhiId, DuAnId, Truong, GiaTriCu, GiaTriMoi, LyDo, NguoiSua)
    SELECT @lan, 'DOTTT', t.Id, t.DuAnId, '_THEM', NULL, N'Thêm đợt thu', @iLyDo, @iUserName FROM @them t;

    /* --- ĐỢT THU: sửa từng ô --- */
    INSERT dbo.DUAN_DIEUHANH_LS (LanId, Bang, BanGhiId, DuAnId, Truong, GiaTriCu, GiaTriMoi, LyDo, NguoiSua)
    SELECT @lan, 'DOTTT', x.Id, x.DuAnId, s.Truong,
           CASE s.Truong WHEN 'TenDot' THEN x.TenDot WHEN 'SoDot' THEN CONVERT(NVARCHAR(20), x.SoDot) WHEN 'SoTien' THEN CONVERT(NVARCHAR(50), CAST(x.SoTien AS DECIMAL(18, 0)))
                WHEN 'NgayDuKien' THEN CONVERT(NVARCHAR(10), x.NgayDuKien, 23) WHEN 'NgayNghiemThu' THEN CONVERT(NVARCHAR(10), x.NgayNghiemThu, 23)
                WHEN 'NgayThucTe' THEN CONVERT(NVARCHAR(10), x.NgayThucTe, 23) WHEN 'DaThanhToan' THEN CONVERT(NVARCHAR(5), CAST(x.DaThanhToan AS INT))
                WHEN 'SoHoaDon' THEN x.SoHoaDon WHEN 'GhiChu' THEN x.GhiChu WHEN '_XOA' THEN N'(có)' END,
           CASE WHEN s.Truong = '_XOA' THEN N'Xoá đợt thu' ELSE s.GiaTri END, @iLyDo, @iUserName
    FROM #s s JOIN dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x ON x.Id = s.Id AND ISNULL(x.IsDeleted, 0) = 0
    WHERE s.Bang = 'DOTTT' AND s.Truong <> '_THEM';
    SELECT Id,
           MAX(CASE WHEN Truong = 'TenDot' THEN 1 ELSE 0 END) cTen, MAX(CASE WHEN Truong = 'TenDot' THEN GiaTri END) vTen,
           MAX(CASE WHEN Truong = 'SoDot' THEN 1 ELSE 0 END) cSo, MAX(CASE WHEN Truong = 'SoDot' THEN GiaTri END) vSo,
           MAX(CASE WHEN Truong = 'SoTien' THEN 1 ELSE 0 END) cTien, MAX(CASE WHEN Truong = 'SoTien' THEN GiaTri END) vTien,
           MAX(CASE WHEN Truong = 'NgayDuKien' THEN 1 ELSE 0 END) cDk, MAX(CASE WHEN Truong = 'NgayDuKien' THEN GiaTri END) vDk,
           MAX(CASE WHEN Truong = 'NgayNghiemThu' THEN 1 ELSE 0 END) cNt, MAX(CASE WHEN Truong = 'NgayNghiemThu' THEN GiaTri END) vNt,
           MAX(CASE WHEN Truong = 'NgayThucTe' THEN 1 ELSE 0 END) cTt, MAX(CASE WHEN Truong = 'NgayThucTe' THEN GiaTri END) vTt,
           MAX(CASE WHEN Truong = 'DaThanhToan' THEN 1 ELSE 0 END) cDa, MAX(CASE WHEN Truong = 'DaThanhToan' THEN GiaTri END) vDa,
           MAX(CASE WHEN Truong = 'SoHoaDon' THEN 1 ELSE 0 END) cHd, MAX(CASE WHEN Truong = 'SoHoaDon' THEN GiaTri END) vHd,
           MAX(CASE WHEN Truong = 'GhiChu' THEN 1 ELSE 0 END) cGc, MAX(CASE WHEN Truong = 'GhiChu' THEN GiaTri END) vGc,
           MAX(CASE WHEN Truong = '_XOA' THEN 1 ELSE 0 END) cXoa
    INTO #st FROM #s WHERE Bang = 'DOTTT' AND Truong <> '_THEM' AND Id IS NOT NULL GROUP BY Id;
    UPDATE x SET
        TenDot = CASE WHEN s.cTen = 1 THEN s.vTen ELSE x.TenDot END,
        SoDot = CASE WHEN s.cSo = 1 THEN TRY_CAST(s.vSo AS INT) ELSE x.SoDot END,
        SoTien = CASE WHEN s.cTien = 1 THEN ISNULL(TRY_CAST(REPLACE(s.vTien, ',', '') AS FLOAT), 0) ELSE x.SoTien END,
        NgayDuKien = CASE WHEN s.cDk = 1 THEN TRY_CAST(s.vDk AS DATE) ELSE x.NgayDuKien END,
        NgayNghiemThu = CASE WHEN s.cNt = 1 THEN TRY_CAST(s.vNt AS DATE) ELSE x.NgayNghiemThu END,
        NgayThucTe = CASE WHEN s.cTt = 1 THEN TRY_CAST(s.vTt AS DATE) ELSE x.NgayThucTe END,
        DaThanhToan = CASE WHEN s.cDa = 1 THEN CASE WHEN s.vDa IN ('1', 'true', N'có') THEN 1 ELSE 0 END
                           WHEN s.cTt = 1 THEN CASE WHEN s.vTt IS NOT NULL THEN 1 ELSE 0 END ELSE x.DaThanhToan END,   -- có ngày thu thực tế = đã thu
        SoHoaDon = CASE WHEN s.cHd = 1 THEN s.vHd ELSE x.SoHoaDon END,
        GhiChu = CASE WHEN s.cGc = 1 THEN s.vGc ELSE x.GhiChu END,
        IsDeleted = CASE WHEN s.cXoa = 1 THEN 1 ELSE x.IsDeleted END,
        NgayXoa = CASE WHEN s.cXoa = 1 THEN GETDATE() ELSE x.NgayXoa END,
        NguoiXoa = CASE WHEN s.cXoa = 1 THEN @iUserName ELSE x.NguoiXoa END,
        NgaySua = GETDATE(), NguoiSua = @iUserName
    FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x JOIN #st s ON s.Id = x.Id;

    /* --- CHI TRỰC TIẾP / CTV (DUAN_CHIPHI_TUCHI): sửa từng ô --- */
    INSERT dbo.DUAN_DIEUHANH_LS (LanId, Bang, BanGhiId, DuAnId, Truong, GiaTriCu, GiaTriMoi, LyDo, NguoiSua)
    SELECT @lan, 'TUCHI', c.Id, c.DuAnId, s.Truong,
           CASE s.Truong WHEN 'NoiDungChi' THEN LEFT(c.NoiDungChi, 500) WHEN 'SoTien' THEN CONVERT(NVARCHAR(50), CAST(c.SoTien AS DECIMAL(18, 0)))
                WHEN 'NgayChi' THEN CONVERT(NVARCHAR(10), c.NgayChi, 23) WHEN 'GhiChu' THEN LEFT(c.GhiChu, 500) END,
           s.GiaTri, @iLyDo, @iUserName
    FROM #s s JOIN dbo.DUAN_CHIPHI_TUCHI c ON c.Id = s.Id AND ISNULL(c.IsDeleted, 0) = 0 WHERE s.Bang = 'TUCHI';
    SELECT Id,
           MAX(CASE WHEN Truong = 'NoiDungChi' THEN 1 ELSE 0 END) cNd, MAX(CASE WHEN Truong = 'NoiDungChi' THEN GiaTri END) vNd,
           MAX(CASE WHEN Truong = 'SoTien' THEN 1 ELSE 0 END) cTien, MAX(CASE WHEN Truong = 'SoTien' THEN GiaTri END) vTien,
           MAX(CASE WHEN Truong = 'NgayChi' THEN 1 ELSE 0 END) cNg, MAX(CASE WHEN Truong = 'NgayChi' THEN GiaTri END) vNg,
           MAX(CASE WHEN Truong = 'GhiChu' THEN 1 ELSE 0 END) cGc, MAX(CASE WHEN Truong = 'GhiChu' THEN GiaTri END) vGc
    INTO #sc FROM #s WHERE Bang = 'TUCHI' AND Id IS NOT NULL GROUP BY Id;
    UPDATE c SET
        NoiDungChi = CASE WHEN s.cNd = 1 THEN s.vNd ELSE c.NoiDungChi END,
        SoTien = CASE WHEN s.cTien = 1 THEN TRY_CAST(REPLACE(s.vTien, ',', '') AS DECIMAL(18, 0)) ELSE c.SoTien END,
        NgayChi = CASE WHEN s.cNg = 1 THEN TRY_CAST(s.vNg AS DATE) ELSE c.NgayChi END,
        GhiChu = CASE WHEN s.cGc = 1 THEN s.vGc ELSE c.GhiChu END,
        NgaySua = GETDATE(), NguoiSua = @iUserName
    FROM dbo.DUAN_CHIPHI_TUCHI c JOIN #sc s ON s.Id = c.Id;
    DECLARE @dsDaHd NVARCHAR(MAX) = (SELECT N'[' + STRING_AGG(N'"' + CONVERT(NVARCHAR(36), x.K) + N'"', N',') + N']'
        FROM (SELECT DISTINCT COALESCE(DuAnId, CASE WHEN Bang = 'DUAN' THEN Id END) K FROM #s) x WHERE x.K IS NOT NULL);   -- [GiaTriHD=Σ hợp đồng 14/12]
    EXEC dbo.sp_DUAN_GiaTriHD_DongBo @iDsDuAn = @dsDaHd;
    COMMIT;

    SELECT @lan LanId, (SELECT COUNT(*) FROM dbo.DUAN_DIEUHANH_LS WHERE LanId = @lan) SoO;
END

GO
