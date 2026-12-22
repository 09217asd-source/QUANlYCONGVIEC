/* 15/12/2026 — Nhận diện nhanh công việc: Độ ưu tiên (4 mức) · Độ khó + điểm tích luỹ ước tính · Mức tác động.
   Trạng thái: ĐÃ chạy DEV 15/12/2026; PROD ✓ 15/12/2026. Chạy lại được.
   - Độ ưu tiên: dùng cột sẵn có DUAN_QUANLYCONGVIEC.MucUuTien — 1 Thấp · 2 Trung bình · 3 Cao · 4 Khẩn cấp; NULL = chưa đặt, coi như Trung bình.
   - Độ khó: dùng DUAN_CONGVIEC_SAO (một nguồn với chấm sao). Đặt trước khi xong việc = DoKhoDeXuat (DỰ KIẾN, không đổi điểm);
     việc đang chờ duyệt / hoàn thành thì đi qua sp_QCV_SAO_Luu 'CHAM' (giữ nguyên quyền + chặn tháng điểm đã chốt).
   - Điểm = giờ × hệ số độ khó (fn_QCV_SAO_Bang) × $.tichLuy.diemMoiGio — cùng công thức sp_DIEMTHANG_Tinh, chưa nhân hệ số xếp loại tháng → chỉ là ƯỚC TÍNH.
   - Mức tác động: bảng phụ mới DUAN_CONGVIEC_TACDONG (không thêm cột vào bảng EF) — 1 Tiêu chuẩn · 2 Quan trọng · 3 Trọng yếu. */
IF OBJECT_ID('dbo.DUAN_CONGVIEC_TACDONG') IS NULL
CREATE TABLE dbo.DUAN_CONGVIEC_TACDONG
(
    CongViecId uniqueidentifier NOT NULL CONSTRAINT PK_DUAN_CONGVIEC_TACDONG PRIMARY KEY,
    TacDong tinyint NOT NULL CONSTRAINT CK_DUAN_CONGVIEC_TACDONG CHECK (TacDong BETWEEN 1 AND 3),
    NguoiSua varchar(256) NOT NULL,
    NgaySua datetime NOT NULL CONSTRAINT DF_DUAN_CONGVIEC_TACDONG_Ngay DEFAULT GETDATE()
);
GO
CREATE OR ALTER PROCEDURE dbo.sp_QCV_NhanDien
    @iUserName varchar(256), @iThaoTac varchar(10), @iIds nvarchar(max) = NULL, @iCongViecId uniqueidentifier = NULL, @iMuc tinyint = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @me uniqueidentifier = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    IF @me IS NULL THROW 52301, N'Không xác định được tài khoản.', 1;
    DECLARE @qt bit = dbo.fn_QCV_LaQuanTri(@iUserName);
    SET @iThaoTac = LOWER(ISNULL(@iThaoTac, ''));

    -- 'datmoi': sau khi tạo việc — @iIds = {"CongViecId","Ten","DuAnId","UuTien","DoKho","TacDong"}; không có CongViecId thì lấy việc tôi vừa tạo (10 phút) đúng tên + dự án
    IF @iThaoTac = 'datmoi'
    BEGIN
        IF ISJSON(@iIds) <> 1 THROW 52309, N'Dữ liệu không hợp lệ.', 1;
        DECLARE @u tinyint = TRY_CAST(JSON_VALUE(@iIds, '$.UuTien') AS tinyint), @k tinyint = TRY_CAST(JSON_VALUE(@iIds, '$.DoKho') AS tinyint), @t tinyint = TRY_CAST(JSON_VALUE(@iIds, '$.TacDong') AS tinyint),
                @da uniqueidentifier = TRY_CAST(JSON_VALUE(@iIds, '$.DuAnId') AS uniqueidentifier), @tenCv nvarchar(500) = LTRIM(RTRIM(JSON_VALUE(@iIds, '$.Ten')));
        SET @iCongViecId = ISNULL(@iCongViecId, TRY_CAST(JSON_VALUE(@iIds, '$.CongViecId') AS uniqueidentifier));
        IF @iCongViecId IS NULL
            SELECT TOP (1) @iCongViecId = Id FROM dbo.DUAN_QUANLYCONGVIEC WHERE ISNULL(IsDeleted, 0) = 0 AND NguoiTao = @iUserName AND NgayTao >= DATEADD(MINUTE, -10, GETDATE())
               AND LTRIM(RTRIM(TenCongViec)) = @tenCv AND (@da IS NULL OR DuAnId = @da) ORDER BY NgayTao DESC;
        IF @iCongViecId IS NULL THROW 52302, N'Không tìm thấy công việc vừa tạo.', 1;
        IF @u BETWEEN 1 AND 4 EXEC dbo.sp_QCV_DatUuTien @iUserName, @iCongViecId, @u;
        IF @t BETWEEN 2 AND 3 EXEC dbo.sp_QCV_NhanDien @iUserName, 'tacdong', NULL, @iCongViecId, @t;
        IF @k BETWEEN 1 AND 4 EXEC dbo.sp_QCV_NhanDien @iUserName, 'dokho', NULL, @iCongViecId, @k;
        SET @iIds = N'["' + CAST(@iCongViecId AS nvarchar(36)) + N'"]'; SET @iThaoTac = 'ds';
    END
    IF @iThaoTac = 'uutien'
    BEGIN
        EXEC dbo.sp_QCV_DatUuTien @iUserName, @iCongViecId, @iMuc;   -- một nguồn quyền + lịch sử
        SET @iIds = N'["' + CAST(@iCongViecId AS nvarchar(36)) + N'"]'; SET @iThaoTac = 'ds';
    END

    IF @iThaoTac IN ('dokho', 'tacdong')
    BEGIN
        DECLARE @tt int, @nth uniqueidentifier, @lienQuan bit = 0, @duyet bit = 0;
        SELECT @tt = ISNULL(CV.TrangThaiId, 0), @nth = CV.NguoiThucHienId,
               @lienQuan = CASE WHEN @qt = 1 OR CV.NguoiTao = @iUserName OR DA.NguoiChuTriId = @me OR NTH.NguoiQuanLyId = @me
                     OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_NGUOIQUANLY Q WHERE Q.NguoiQuanLyId = @me AND Q.TaiKhoanId = CV.NguoiThucHienId AND ISNULL(Q.IsDeleted, 0) = 0) THEN 1 ELSE 0 END
        FROM dbo.DUAN_QUANLYCONGVIEC CV
        LEFT JOIN dbo.DUAN_QUANLYDUAN DA ON DA.Id = CV.DuAnId
        LEFT JOIN dbo.TAIKHOAN NTH ON NTH.Id = CV.NguoiThucHienId
        WHERE CV.Id = @iCongViecId AND ISNULL(CV.IsDeleted, 0) = 0;
        IF @tt IS NULL THROW 52302, N'Không tìm thấy công việc.', 1;

        IF @iThaoTac = 'tacdong'
        BEGIN
            IF ISNULL(@iMuc, 0) NOT BETWEEN 1 AND 3 THROW 52303, N'Mức tác động không hợp lệ.', 1;
            IF @lienQuan = 0 THROW 52304, N'Bạn không có quyền đổi mức tác động của việc này.', 1;
            DECLARE @tdCu tinyint = ISNULL((SELECT TacDong FROM dbo.DUAN_CONGVIEC_TACDONG WHERE CongViecId = @iCongViecId), 1);
            IF @tdCu <> @iMuc
            BEGIN
                BEGIN TRAN;
                UPDATE dbo.DUAN_CONGVIEC_TACDONG SET TacDong = @iMuc, NguoiSua = @iUserName, NgaySua = GETDATE() WHERE CongViecId = @iCongViecId;
                IF @@ROWCOUNT = 0 INSERT dbo.DUAN_CONGVIEC_TACDONG (CongViecId, TacDong, NguoiSua) VALUES (@iCongViecId, @iMuc, @iUserName);
                INSERT dbo.DUAN_QUANLYCONGVIEC_LICHSU (Id, CongViecId, TrangThaiCu, TrangThaiMoi, NguoiThucHienId, NoiDung, CreatedBy)
                VALUES (NEWID(), @iCongViecId, @tt, @tt, @nth, N'[TACDONG] Đổi mức tác động: ' + CHOOSE(@tdCu, N'Tiêu chuẩn', N'Quan trọng', N'Trọng yếu') + N' → ' + CHOOSE(@iMuc, N'Tiêu chuẩn', N'Quan trọng', N'Trọng yếu') + N', bởi ' + @iUserName + N'.', @me);
                COMMIT;
            END
        END
        ELSE
        BEGIN
            -- @iMuc: 1 Dễ · 2 Trung bình · 3 Khó · 4 Chuyên sâu  → sao 2 · 3 · 4 · 5
            IF ISNULL(@iMuc, 0) NOT BETWEEN 1 AND 4 THROW 52305, N'Độ khó không hợp lệ.', 1;
            DECLARE @sao tinyint = @iMuc + 1, @dx tinyint, @ngDx varchar(256), @ngCham varchar(256), @saoCu tinyint;
            SELECT @dx = DoKhoDeXuat, @ngDx = NguoiDeXuat, @ngCham = NguoiCham, @saoCu = ISNULL(DoKho, DoKhoDeXuat) FROM dbo.DUAN_CONGVIEC_SAO WHERE CongViecId = @iCongViecId;
            IF @tt IN (4, 5, 6)
                EXEC dbo.sp_QCV_SAO_Luu @iCongViecId = @iCongViecId, @iUserName = @iUserName, @iThaoTac = 'CHAM', @iDoKho = @sao;
            ELSE
            BEGIN
                SET @duyet = CASE WHEN @qt = 1 OR dbo.fn_QCV_CoQuyenDuyet(@iCongViecId, @iUserName) = 1 THEN 1 ELSE 0 END;
                IF @ngCham IS NOT NULL THROW 52306, N'Việc đã được chấm độ khó — đổi ở lần duyệt hoàn thành.', 1;
                IF @duyet = 0 AND @lienQuan = 0 AND NOT (@me = @nth AND ISNULL(@ngDx, @iUserName) = @iUserName) THROW 52307, N'Bạn không có quyền đổi độ khó của việc này.', 1;
                IF ISNULL(@dx, 0) <> @sao
                BEGIN
                    BEGIN TRAN;
                    UPDATE dbo.DUAN_CONGVIEC_SAO SET DoKhoDeXuat = @sao, LyDoDeXuat = NULL, NguoiDeXuat = @iUserName, NgayDeXuat = GETDATE() WHERE CongViecId = @iCongViecId;
                    IF @@ROWCOUNT = 0 INSERT dbo.DUAN_CONGVIEC_SAO (CongViecId, DoKhoDeXuat, NguoiDeXuat, NgayDeXuat) VALUES (@iCongViecId, @sao, @iUserName, GETDATE());
                    INSERT dbo.DUAN_CONGVIEC_SAO_LS (CongViecId, ThaoTac, DoKhoDeXuat, Nguoi) VALUES (@iCongViecId, 'DEXUAT', @sao, @iUserName);
                    COMMIT;
                END
            END
        END
        SET @iIds = N'["' + CAST(@iCongViecId AS nvarchar(36)) + N'"]'; SET @iThaoTac = 'ds';
    END

    IF @iThaoTac <> 'ds' THROW 52308, N'Thao tác không hợp lệ.', 1;
    DECLARE @js nvarchar(max) = (SELECT ThamSoJson FROM dbo.fn_DIEMTHANG_CauHinh(CAST(GETDATE() AS date)));
    DECLARE @dmg decimal(9,4) = ISNULL(TRY_CAST(JSON_VALUE(@js, '$.tichLuy.diemMoiGio') AS decimal(9,4)), 1),
            @bat bit = CASE WHEN JSON_VALUE(@js, '$.saoDanhGia.bat') = 'false' THEN 0 ELSE 1 END;
    DECLARE @b TABLE (Sao int PRIMARY KEY, HeSo decimal(9,4));
    INSERT @b SELECT Sao, GiaTri FROM dbo.fn_QCV_SAO_Bang(@js) WHERE Loai = 'doKho';
    DECLARE @id TABLE (Id uniqueidentifier PRIMARY KEY);
    INSERT @id SELECT DISTINCT TOP (300) x.Id FROM (SELECT TRY_CAST(value AS uniqueidentifier) Id FROM OPENJSON(CASE WHEN ISJSON(@iIds) = 1 THEN @iIds ELSE N'[]' END)) x WHERE x.Id IS NOT NULL;

    SELECT v.Id, v.UuTien, v.Sao, CASE WHEN v.Sao IS NULL THEN NULL WHEN v.Sao <= 2 THEN 1 ELSE v.Sao - 1 END DoKho, v.DaCham,
           v.NguoiDat, ISNULL(v.TacDong, 1) TacDong, v.Gio, h.HeSo, CAST(ROUND(v.Gio * h.HeSo * @dmg, 1) AS decimal(12,1)) Diem,
           CAST(CASE WHEN v.TT <> 6 AND (v.LienQuan = 1 OR v.LaNth = 1 OR v.LaXl = 1) THEN 1 ELSE 0 END AS bit) SuaUuTien,
           CAST(CASE WHEN v.TT IN (4,5,6) THEN CASE WHEN v.LaNth = 0 AND v.Duyet = 1 THEN 1 ELSE 0 END
                     WHEN v.DaCham = 1 THEN 0
                     WHEN v.Duyet = 1 OR v.LienQuan = 1 OR (v.LaNth = 1 AND ISNULL(v.NguoiDat, @iUserName) = @iUserName) THEN 1 ELSE 0 END AS bit) SuaDoKho,
           CAST(v.LienQuan AS bit) SuaTacDong
    FROM (
        SELECT CV.Id, ISNULL(CV.TrangThaiId, 0) TT, CV.MucUuTien UuTien, td.TacDong,
               CASE WHEN s.DoKho IS NOT NULL THEN s.DoKho WHEN CV.TrangThaiId = 6 THEN NULL ELSE s.DoKhoDeXuat END Sao,
               CAST(CASE WHEN s.NguoiCham IS NOT NULL THEN 1 ELSE 0 END AS bit) DaCham, CASE WHEN s.DoKho IS NOT NULL THEN s.NguoiCham ELSE s.NguoiDeXuat END NguoiDat,
               CAST(CASE WHEN CV.TrangThaiId = 6 OR ISNULL(CV.GioCongDuKien, 0) <= 0 THEN g.Gio ELSE CV.GioCongDuKien END AS decimal(12,2)) Gio,
               CASE WHEN CV.NguoiThucHienId = @me THEN 1 ELSE 0 END LaNth, CASE WHEN CV.AssignTo = @me THEN 1 ELSE 0 END LaXl,
               CASE WHEN @qt = 1 THEN 1 ELSE CAST(dbo.fn_QCV_CoQuyenDuyet(CV.Id, @iUserName) AS int) END Duyet,
               CASE WHEN @qt = 1 OR CV.NguoiTao = @iUserName OR DA.NguoiChuTriId = @me OR NTH.NguoiQuanLyId = @me
                     OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_NGUOIQUANLY Q WHERE Q.NguoiQuanLyId = @me AND Q.TaiKhoanId = CV.NguoiThucHienId AND ISNULL(Q.IsDeleted, 0) = 0) THEN 1 ELSE 0 END LienQuan
        FROM @id i JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = i.Id AND ISNULL(CV.IsDeleted, 0) = 0
        LEFT JOIN dbo.DUAN_QUANLYDUAN DA ON DA.Id = CV.DuAnId
        LEFT JOIN dbo.TAIKHOAN NTH ON NTH.Id = CV.NguoiThucHienId
        LEFT JOIN dbo.DUAN_CONGVIEC_SAO s ON s.CongViecId = CV.Id
        LEFT JOIN dbo.DUAN_CONGVIEC_TACDONG td ON td.CongViecId = CV.Id
        OUTER APPLY (SELECT SUM(ISNULL(d.SoGioCong, 0)) Gio FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d WHERE d.CongViecId = CV.Id AND ISNULL(d.IsDeleted, 0) = 0) g
    ) v
    OUTER APPLY (SELECT CASE WHEN @bat = 0 OR v.Sao IS NULL THEN CAST(1 AS decimal(9,4)) ELSE ISNULL((SELECT b.HeSo FROM @b b WHERE b.Sao = v.Sao), 1) END HeSo) h;
END
GO
