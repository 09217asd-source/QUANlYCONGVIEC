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
    COMMIT;

    SELECT @lan LanId, (SELECT COUNT(*) FROM dbo.DUAN_DIEUHANH_LS WHERE LanId = @lan) SoO;
END
GO
