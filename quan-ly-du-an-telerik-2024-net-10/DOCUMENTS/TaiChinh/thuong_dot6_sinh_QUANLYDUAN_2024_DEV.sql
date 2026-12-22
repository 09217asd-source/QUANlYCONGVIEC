
/* ---------- 10. Thưởng cuối năm: @iLaiLoJson = [{"DuAnId":"…","LaiLo":123}] (BE lấy từ sp_DUAN_LaiLo_GetList cả năm) ---------- */
/* 12/12/2026 cấu hình thưởng động đợt 3: đọc tham số qua dbo.fn_THUONG_* (nguồn chính giữ nguyên màn sửa cũ) */
/* 12/12/2026 cấu hình thưởng động đợt 4 chốt bất biến: kỳ / phân bổ đã chốt đọc số từ ảnh chụp THUONG_CHOT, không tính lại */
/* 12/12/2026 cấu hình thưởng động đợt 6 công thức động: chia quỹ theo công thức ceo đã duyệt (BE tính bằng bộ tính C#) */
CREATE OR ALTER PROCEDURE dbo.sp_THUONGNAM_Tinh
    @iNam int, @iLaiLoJson nvarchar(max), @iGhi bit = 0, @iUserName varchar(256) = NULL, @iChot bit = 0, @iChiaJson nvarchar(max) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF EXISTS (SELECT 1 FROM dbo.HR_THUONGNAM_QUY WHERE Nam = @iNam AND TrangThai = 1) AND @iGhi = 1 THROW 52031, N'Thưởng năm này đã chốt.', 1;
    DECLARE @js nvarchar(max) = (SELECT ThamSoJson FROM dbo.fn_DIEMTHANG_CauHinh(DATEFROMPARTS(@iNam, 12, 31)));
    DECLARE @cach varchar(10) = ISNULL(dbo.fn_THUONG_Chuoi('QUY.CACH_CHIA_NAM', DATEFROMPARTS(@iNam, 12, 31), NULL),'DUAN'), @tlMd decimal(9,4) = dbo.fn_THUONG_So('QUY.TRICH_DUAN_PCT', DATEFROMPARTS(@iNam, 12, 31), NULL);
    DECLARE @cuoi date = DATEFROMPARTS(@iNam, 12, 31);
    DECLARE @daChot bit = CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_THUONGNAM_QUY WHERE Nam = @iNam AND TrangThai = 1) THEN 1 ELSE 0 END;
    CREATE TABLE #ll (DuAnId uniqueidentifier PRIMARY KEY, LaiLo decimal(18,0), TyLe decimal(9,4), Quy decimal(18,0));
    INSERT INTO #ll (DuAnId, LaiLo)
    SELECT DuAnId, SUM(ISNULL(LaiLo,0)) FROM OPENJSON(@iLaiLoJson) WITH (DuAnId uniqueidentifier, LaiLo decimal(18,0)) WHERE DuAnId IS NOT NULL GROUP BY DuAnId;
    UPDATE l SET TyLe = ISNULL(dbo.fn_THUONG_TyLeTrichRieng(l.DuAnId, @cuoi), @tlMd)
    FROM #ll l;
    UPDATE #ll SET Quy = ROUND(CASE WHEN LaiLo > 0 THEN LaiLo * TyLe / 100.0 ELSE 0 END, 0);
    -- điểm tích luỹ cả năm theo dự án (mọi tháng đã tính; tháng chưa chốt vẫn tính để xem trước)
    CREATE TABLE #dd (TaiKhoanId uniqueidentifier, DuAnId uniqueidentifier, Diem decimal(16,2));
    INSERT INTO #dd SELECT d.TaiKhoanId, x.DuAnId, SUM(x.DiemTichLuy) FROM dbo.HR_DIEMTHANG_DUAN x JOIN dbo.HR_DIEMTHANG d ON d.Id = x.DiemThangId WHERE d.Nam = @iNam GROUP BY d.TaiKhoanId, x.DuAnId;
    -- 11/12/2026: người đã nghỉ (tài khoản khoá) không hiện / không chia quỹ thưởng năm; điểm tháng của họ vẫn giữ
    DELETE d FROM #dd d JOIN dbo.TAIKHOAN t ON t.Id = d.TaiKhoanId WHERE ISNULL(t.IsActived, 1) = 0;
    CREATE TABLE #q (QuyId uniqueidentifier, DuAnId uniqueidentifier NULL, LaiLo decimal(18,0), TyLe decimal(9,4), Quy decimal(18,0), TongDiem decimal(16,2));
    CREATE TABLE #c (QuyId uniqueidentifier, TaiKhoanId uniqueidentifier, Diem decimal(16,2), TyLe decimal(9,6), SoTien decimal(18,0));
    IF @cach = 'CHUNG'
    BEGIN
        DECLARE @qid uniqueidentifier = NEWID(), @tong decimal(16,2) = ISNULL((SELECT SUM(Diem) FROM #dd), 0);
        INSERT INTO #q SELECT @qid, NULL, SUM(LaiLo), NULL, SUM(Quy), @tong FROM #ll;
        INSERT INTO #c SELECT @qid, TaiKhoanId, SUM(Diem), CASE WHEN @tong > 0 THEN SUM(Diem) / @tong ELSE 0 END, 0 FROM #dd GROUP BY TaiKhoanId;
        UPDATE c SET SoTien = ROUND(q.Quy * c.TyLe, 0) FROM #c c JOIN #q q ON q.QuyId = c.QuyId;
    END
    ELSE
    BEGIN
        INSERT INTO #q SELECT NEWID(), l.DuAnId, l.LaiLo, l.TyLe, l.Quy, ISNULL((SELECT SUM(Diem) FROM #dd d WHERE d.DuAnId = l.DuAnId), 0) FROM #ll l;
        INSERT INTO #c SELECT q.QuyId, d.TaiKhoanId, d.Diem, CASE WHEN q.TongDiem > 0 THEN d.Diem / q.TongDiem ELSE 0 END, 0 FROM #q q JOIN #dd d ON d.DuAnId = q.DuAnId;
        UPDATE c SET SoTien = ROUND(q.Quy * c.TyLe, 0) FROM #c c JOIN #q q ON q.QuyId = c.QuyId;
    END
    /* 12/12/2026 đợt 6: công thức chia quỹ mới (ceo đã duyệt) → BE tính bằng bộ tính C# rồi gửi kết quả từng người; NULL = chia như cũ.
       Phải phủ ĐÚNG mọi dòng người × quỹ đang chia, không âm, tổng mỗi quỹ không vượt quỹ (cho lệch làm tròn ≤ 1đ/người). */
    IF @iChiaJson IS NOT NULL AND @daChot = 0
    BEGIN
        IF ISJSON(@iChiaJson) = 0 THROW 52932, N'Kết quả chia theo công thức mới không hợp lệ.', 1;
        CREATE TABLE #chia (DuAnId uniqueidentifier NULL, TaiKhoanId uniqueidentifier, TyLe decimal(9,6), SoTien decimal(18,0));
        INSERT INTO #chia SELECT DuAnId, TaiKhoanId, ISNULL(TyLe, 0), ISNULL(SoTien, 0)
        FROM OPENJSON(@iChiaJson) WITH (DuAnId uniqueidentifier, TaiKhoanId uniqueidentifier, TyLe decimal(9,6), SoTien decimal(18,0));
        IF EXISTS (SELECT 1 FROM #chia WHERE SoTien < 0 OR TyLe < 0) THROW 52932, N'Công thức chia ra số âm — không thưởng âm.', 1;
        IF (SELECT COUNT(*) FROM #chia) <> (SELECT COUNT(*) FROM #c)
           OR EXISTS (SELECT 1 FROM #c c JOIN #q q ON q.QuyId = c.QuyId WHERE NOT EXISTS (SELECT 1 FROM #chia j WHERE j.TaiKhoanId = c.TaiKhoanId AND (j.DuAnId = q.DuAnId OR (j.DuAnId IS NULL AND q.DuAnId IS NULL))))
            THROW 52932, N'Kết quả chia theo công thức mới không khớp danh sách người — tải lại rồi tính lại.', 1;
        UPDATE c SET TyLe = j.TyLe, SoTien = j.SoTien FROM #c c JOIN #q q ON q.QuyId = c.QuyId
        JOIN #chia j ON j.TaiKhoanId = c.TaiKhoanId AND (j.DuAnId = q.DuAnId OR (j.DuAnId IS NULL AND q.DuAnId IS NULL));
        IF EXISTS (SELECT 1 FROM #q q WHERE (SELECT ISNULL(SUM(c.SoTien), 0) FROM #c c WHERE c.QuyId = q.QuyId) > q.Quy + (SELECT COUNT(*) FROM #c c WHERE c.QuyId = q.QuyId))
            THROW 52932, N'Tổng chia theo công thức mới vượt quỹ thưởng.', 1;
    END
    /* 12/12/2026 đợt 4: năm đã chốt → đúng số đã chốt (HR_THUONGNAM_QUY / _CANHAN), không tính lại theo lãi lỗ / tham số hiện hành */
    IF @daChot = 1
    BEGIN
        DELETE FROM #c; DELETE FROM #q;
        INSERT INTO #q SELECT Id, DuAnId, LaiLo, CASE WHEN DuAnId IS NULL THEN NULL ELSE TyLeTrich END, SoTienQuy, TongDiem FROM dbo.HR_THUONGNAM_QUY WHERE Nam = @iNam AND TrangThai = 1;
        INSERT INTO #c SELECT c.QuyId, c.TaiKhoanId, c.DiemTichLuy, c.TyLe, c.SoTien FROM dbo.HR_THUONGNAM_CANHAN c JOIN #q q ON q.QuyId = c.QuyId;
        SET @cach = CASE WHEN EXISTS (SELECT 1 FROM #q WHERE DuAnId IS NULL) THEN 'CHUNG' ELSE 'DUAN' END;
    END
    /* 10/12/2026: truy thu cuối năm (ceo đã duyệt, HR_TRUYTHU_CUOINAM TrangThai = 2) trừ vào thưởng của chính người đó.
       Chưa chốt: xem trước số sẽ trừ = MIN(thưởng, còn phải thu). Chốt: ghi DaThu theo tháng (tháng sớm trước), dòng đã trừ khoá.
       Thưởng không đủ → «còn nợ» → khấu trừ kỳ lương sau (sp_HR_TruyThu_CuoiNam KHAUTRU). DaTruThuong = phần đã trừ vào thưởng. */
    CREATE TABLE #tt (TaiKhoanId uniqueidentifier PRIMARY KEY, Duyet decimal(18,0), DaTru decimal(18,0), ConLai decimal(18,0), Thuong decimal(18,0), TruLanNay decimal(18,0));
    INSERT INTO #tt (TaiKhoanId, Duyet, DaTru, ConLai)
    SELECT TaiKhoanId, SUM(SoTienDuyet), SUM(ISNULL(DaTruThuong, 0)), SUM(SoTienDuyet - ISNULL(DaThu, 0))
    FROM dbo.HR_TRUYTHU_CUOINAM WHERE Nam = @iNam AND TrangThai = 2 AND ISNULL(SoTienDuyet, 0) > 0 GROUP BY TaiKhoanId;
    UPDATE x SET Thuong = ISNULL((SELECT SUM(c.SoTien) FROM #c c WHERE c.TaiKhoanId = x.TaiKhoanId), 0) FROM #tt x;
    /* bản 7: thưởng chuyên cần cả năm */
    DECLARE @cfgK nvarchar(max) = (SELECT TOP 1 GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'TRUYTHU_CUOINAM');
    IF ISJSON(@cfgK) = 0 SET @cfgK = N'{}';
    DECLARE @ThuongCC decimal(18,0) = ISNULL(TRY_CAST(JSON_VALUE(@cfgK, '$.ThuongChuyenCan') AS decimal(18,0)), 0),
            @MinThangCC int = ISNULL(TRY_CAST(JSON_VALUE(@cfgK, '$.ChuyenCanSoThangToiThieu') AS int), 6);
    IF @MinThangCC < 1 OR @MinThangCC > 12 SET @MinThangCC = 6;
    CREATE TABLE #ccn (TaiKhoanId uniqueidentifier PRIMARY KEY, SoThang int, SoTien decimal(18,0));
    IF @daChot = 1
        INSERT INTO #ccn SELECT TaiKhoanId, MAX(SoThang), SUM(SoTien) FROM dbo.HR_THUONGNAM_CHUYENCAN WHERE Nam = @iNam AND TrangThai = 1 GROUP BY TaiKhoanId;
    ELSE IF @ThuongCC > 0
    BEGIN
        CREATE TABLE #cm (TaiKhoanId uniqueidentifier, Thang int, SoV int);
        DECLARE @m int = 1;
        WHILE @m <= 12
        BEGIN
            IF EOMONTH(DATEFROMPARTS(@iNam, @m, 1)) < CAST(GETDATE() AS date)
                INSERT INTO #cm (TaiKhoanId, Thang, SoV)
                SELECT c.TaiKhoanId, @m, ISNULL(MAX(v.SoV), 0)
                FROM dbo.HR_CONG_THANG c
                LEFT JOIN (SELECT TaiKhoanId, COUNT(*) SoV FROM dbo.fn_HR_ThieuChamCong_Ngay(@iNam, @m) WHERE Tinh = 1 AND Ma = 'V' GROUP BY TaiKhoanId) v ON v.TaiKhoanId = c.TaiKhoanId
                WHERE c.Thang = DATEFROMPARTS(@iNam, @m, 1) AND c.TaiKhoanId IS NOT NULL GROUP BY c.TaiKhoanId;
            SET @m += 1;
        END;
        DECLARE @thangCuoi int = (SELECT MAX(Thang) FROM #cm);
        INSERT INTO #ccn (TaiKhoanId, SoThang, SoTien)
        SELECT m.TaiKhoanId, COUNT(*), @ThuongCC FROM #cm m JOIN dbo.TAIKHOAN t ON t.Id = m.TaiKhoanId
        WHERE ISNULL(dbo.fn_HT_LaCeo(t.UserName), 0) = 0
        GROUP BY m.TaiKhoanId HAVING COUNT(*) >= @MinThangCC AND SUM(m.SoV) = 0 AND MAX(m.Thang) = @thangCuoi;
    END
    UPDATE #tt SET TruLanNay = CASE WHEN @daChot = 1 OR ConLai <= 0 OR Thuong <= 0 THEN 0 WHEN ConLai < Thuong THEN ConLai ELSE Thuong END;
    IF @iGhi = 1
    BEGIN
        BEGIN TRAN;
        DELETE FROM dbo.HR_THUONGNAM_QUY WHERE Nam = @iNam AND TrangThai = 0;
        INSERT INTO dbo.HR_THUONGNAM_QUY (Id, Nam, DuAnId, LaiLo, TyLeTrich, SoTienQuy, TongDiem, TrangThai, NgayTinh, NguoiChot, NgayChot)
        SELECT QuyId, @iNam, DuAnId, LaiLo, ISNULL(TyLe,0), Quy, TongDiem, CASE WHEN @iChot = 1 THEN 1 ELSE 0 END, GETDATE(), CASE WHEN @iChot = 1 THEN @iUserName END, CASE WHEN @iChot = 1 THEN GETDATE() END FROM #q;
        INSERT INTO dbo.HR_THUONGNAM_CANHAN (Id, QuyId, Nam, TaiKhoanId, DiemTichLuy, TyLe, SoTien) SELECT NEWID(), QuyId, @iNam, TaiKhoanId, Diem, TyLe, SoTien FROM #c;
        DELETE FROM dbo.HR_THUONGNAM_CHUYENCAN WHERE Nam = @iNam AND TrangThai = 0;   -- bản 7
        INSERT INTO dbo.HR_THUONGNAM_CHUYENCAN (Nam, TaiKhoanId, SoThang, SoTien, TrangThai, NguoiTao)
        SELECT @iNam, TaiKhoanId, SoThang, SoTien, CASE WHEN @iChot = 1 THEN 1 ELSE 0 END, @iUserName FROM #ccn;
        IF @iChot = 1 AND EXISTS (SELECT 1 FROM #tt WHERE TruLanNay > 0)
        BEGIN
            DECLARE @lanTT uniqueidentifier = NEWID();
            SELECT r.Id, r.SoTienDuyet - ISNULL(r.DaThu, 0) ConLai,
                   SUM(r.SoTienDuyet - ISNULL(r.DaThu, 0)) OVER (PARTITION BY r.TaiKhoanId ORDER BY r.Thang ROWS UNBOUNDED PRECEDING) LuyKe, x.TruLanNay
            INTO #pb FROM dbo.HR_TRUYTHU_CUOINAM r JOIN #tt x ON x.TaiKhoanId = r.TaiKhoanId
            WHERE r.Nam = @iNam AND r.TrangThai = 2 AND r.SoTienDuyet - ISNULL(r.DaThu, 0) > 0 AND x.TruLanNay > 0;
            UPDATE #pb SET TruLanNay = CASE WHEN TruLanNay - (LuyKe - ConLai) <= 0 THEN 0 WHEN TruLanNay - (LuyKe - ConLai) < ConLai THEN TruLanNay - (LuyKe - ConLai) ELSE ConLai END;
            INSERT INTO dbo.HR_TRUYTHU_CUOINAM_LS (TruyThuId, Nam, Lan, HanhDong, TruocJson, SauJson, LyDo, Nguoi)
            SELECT r.Id, r.Nam, @lanTT, 'TRU_THUONG', (SELECT r.TrangThai, r.SoTienDuyet, r.DaThu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                   (SELECT r.TrangThai, r.SoTienDuyet, DaThu = ISNULL(r.DaThu, 0) + p.TruLanNay, ThuQua = 'THUONGNAM' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                   N'Trừ vào thưởng cuối năm ' + CAST(@iNam AS varchar(4)) + N' khi chốt thưởng', @iUserName
            FROM dbo.HR_TRUYTHU_CUOINAM r JOIN #pb p ON p.Id = r.Id WHERE p.TruLanNay > 0;
            UPDATE r SET DaThu = ISNULL(r.DaThu, 0) + p.TruLanNay, DaTruThuong = ISNULL(r.DaTruThuong, 0) + p.TruLanNay, ThuQua = 'THUONGNAM', NgayThu = GETDATE(), NguoiThu = @iUserName, NgaySua = GETDATE(), NguoiSua = @iUserName
            FROM dbo.HR_TRUYTHU_CUOINAM r JOIN #pb p ON p.Id = r.Id WHERE p.TruLanNay > 0;
            UPDATE #tt SET DaTru = DaTru + TruLanNay, ConLai = ConLai - TruLanNay, TruLanNay = 0;
        END
        IF @iChot = 1   -- 12/12 đợt 4: ảnh chụp bất biến của lần chốt
        BEGIN
            DECLARE @anhJ nvarchar(max) = (SELECT 'THUONGNAM' Loai, @iNam Nam, CONVERT(varchar(10), DATEFROMPARTS(@iNam, 1, 1), 23) TuNgay,
                       CONVERT(varchar(10), @cuoi, 23) DenNgay, CONVERT(varchar(10), @cuoi, 23) NgayTinh,
                       JSON_QUERY(ISNULL((SELECT * FROM dbo.fn_THUONG_ThamSo_Bo(@cuoi, NULL) FOR JSON PATH), N'[]')) ThamSoJson,
                       JSON_QUERY(ISNULL((SELECT * FROM (SELECT * FROM dbo.fn_THUONG_CongThuc('QUY_DUAN', @cuoi, NULL) UNION ALL SELECT * FROM dbo.fn_THUONG_CongThuc('CHIA_THUONGNAM', @cuoi, NULL)) x FOR JSON PATH), N'[]')) CongThucJson,
                       JSON_QUERY((SELECT @cach CachChia, JSON_QUERY(ISNULL(@iLaiLoJson, N'[]')) LaiLo FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) DauVaoJson,
                       JSON_QUERY((SELECT JSON_QUERY(ISNULL((SELECT * FROM #q FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) Quy,
                                          JSON_QUERY(ISNULL((SELECT * FROM #c FOR JSON PATH, INCLUDE_NULL_VALUES), N'[]')) Nguoi,
                                          JSON_QUERY(ISNULL((SELECT * FROM #ccn FOR JSON PATH), N'[]')) ChuyenCan,
                                          JSON_QUERY(ISNULL((SELECT TaiKhoanId, DaTru FROM #tt FOR JSON PATH), N'[]')) TruyThu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)) KetQuaJson,
                       ISNULL((SELECT SUM(SoTien) FROM #c), 0) + ISNULL((SELECT SUM(SoTien) FROM #ccn), 0) TongTien
                     FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
            EXEC dbo.sp_THUONG_Chot_NoiBo 'GHI', @anhJ, @iUserName;
        END
        COMMIT;
    END
    -- 1) theo người · 2) theo quỹ
    -- TruyThu = đã ceo duyệt · TruThuong = đã trừ + sẽ trừ khi chốt · ThucNhan = thưởng − trừ · ConNo = truy thu chưa trừ hết
    SELECT p.TaiKhoanId, t.UserName, LTRIM(RTRIM(ISNULL(t.HoLot,'') + N' ' + ISNULL(t.Ten,''))) HoTen, p.DiemTichLuy, p.SoTien,
           ISNULL(x.Duyet, 0) TruyThu, ISNULL(x.DaTru, 0) + ISNULL(x.TruLanNay, 0) TruThuong,
           CASE WHEN p.SoTien - ISNULL(x.DaTru, 0) - ISNULL(x.TruLanNay, 0) > 0 THEN p.SoTien - ISNULL(x.DaTru, 0) - ISNULL(x.TruLanNay, 0) ELSE 0 END + ISNULL(cc.SoTien, 0) ThucNhan,
           ISNULL(x.ConLai, 0) - ISNULL(x.TruLanNay, 0) ConNo,
           ISNULL(cc.SoTien, 0) ThuongChuyenCan, cc.SoThang ThangChuyenCan   -- bản 7: ThucNhan đã gồm thưởng chuyên cần (cộng bên dưới)
    FROM (SELECT u.TaiKhoanId, ISNULL(c.Diem, 0) DiemTichLuy, ISNULL(c.SoTien, 0) SoTien
          FROM (SELECT TaiKhoanId FROM #c UNION SELECT TaiKhoanId FROM #tt UNION SELECT TaiKhoanId FROM #ccn) u
          LEFT JOIN (SELECT TaiKhoanId, SUM(Diem) Diem, SUM(SoTien) SoTien FROM #c GROUP BY TaiKhoanId) c ON c.TaiKhoanId = u.TaiKhoanId) p
    JOIN dbo.TAIKHOAN t ON t.Id = p.TaiKhoanId LEFT JOIN #tt x ON x.TaiKhoanId = p.TaiKhoanId LEFT JOIN #ccn cc ON cc.TaiKhoanId = p.TaiKhoanId
    ORDER BY p.SoTien + ISNULL(cc.SoTien, 0) DESC, p.DiemTichLuy DESC;
    SELECT q.DuAnId, d.MaDuAn, d.TenDuAn, q.LaiLo, q.TyLe TyLeTrich, q.Quy SoTienQuy, q.TongDiem, @cach CachChia
    FROM #q q LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = q.DuAnId ORDER BY q.Quy DESC;
    -- 3) truy thu chưa ceo duyệt (cần duyệt ở Sổ lương › Truy thu trước khi chốt)
    SELECT COUNT(*) SoDongCho, ISNULL(SUM(ISNULL(SoTienDuyet, SoTienGoiY)), 0) TienCho
    FROM dbo.HR_TRUYTHU_CUOINAM WHERE Nam = @iNam AND TrangThai IN (0, 1);
END

GO

/* ---------------- 5. SP công thức ---------------- */
/* DOC {Ma?} · LUU {Ma, Ten?, PhamVi, PhamViId?, BieuThuc, CachChia, LamTron?, DonLe?, BienDungJson, CaThuJson, HieuLucTu, LyDo, DaKiem:true}
   DUYET {Id, LyDo?} (ceo; hoặc người có quyền sửa khi chính ceo lập) · NGUNG {Id, LyDo}
   BE kiểm cú pháp + danh sách trắng + ca thử TRƯỚC khi gọi LUU (DaKiem = true); SP kiểm lại các ràng buộc dữ liệu. */
/* 12/12/2026 cấu hình thưởng động đợt 6 công thức động: chia quỹ theo công thức ceo đã duyệt (BE tính bằng bộ tính C#) */
CREATE OR ALTER PROCEDURE dbo.sp_THUONG_CongThuc
    @iLenh varchar(10), @iJson nvarchar(max) = NULL, @iUserName varchar(256)
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    SET @iJson = ISNULL(@iJson, N'{}');
    IF ISJSON(@iJson) = 0 THROW 52920, N'Dữ liệu gửi lên không hợp lệ.', 1;
    DECLARE @rong uniqueidentifier = '00000000-0000-0000-0000-000000000000';
    DECLARE @LyDo nvarchar(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.LyDo'))), N'');

    IF @iLenh = 'DOC'
    BEGIN
        IF dbo.fn_THUONG_Quyen(@iUserName, 'HETHONG', NULL) = 0 THROW 52921, N'Bạn không có quyền xem chính sách thưởng.', 1;
        DECLARE @dMa varchar(40) = NULLIF(JSON_VALUE(@iJson, '$.Ma'), '');
        SELECT (SELECT CAST(c.Id AS varchar(36)) Id, c.Ma, c.Ten, c.PhamVi, CAST(c.PhamViId AS varchar(36)) PhamViId, c.PhienBan, c.BieuThuc, c.CachChia, c.LamTron, c.DonLe, c.LamTronTyLe,
                       JSON_QUERY(c.BienDungJson) BienDung, JSON_QUERY(c.CaThuJson) CaThu, c.HieuLucTu, c.HieuLucDen, c.TrangThai, c.LyDo,
                       c.NguoiTao, c.NgayTao, c.NguoiDuyet, c.NgayDuyet,
                       CASE WHEN EXISTS (SELECT 1 FROM dbo.THUONG_CHOT h WHERE h.CongThucJson LIKE '%' + CAST(c.Id AS varchar(36)) + '%') THEN 1 ELSE 0 END DaDung
                FROM dbo.THUONG_CONGTHUC c WHERE @dMa IS NULL OR c.Ma = @dMa
                ORDER BY c.Ma, c.PhamVi, c.PhienBan DESC FOR JSON PATH) CongThuc,
               (SELECT k.TenBien, k.Ten, k.Nhom, k.KieuGiaTri FROM dbo.THUONG_KHOA k WHERE k.IsActived = 1 AND k.LaBien = 1 AND k.TenBien IS NOT NULL
                ORDER BY CASE WHEN k.Nhom = 'DAUVAO' THEN 0 ELSE 1 END, k.ThuTu FOR JSON PATH) Bien;
        RETURN;
    END

    IF @LyDo IS NULL THROW 52922, N'Phải nhập lý do thay đổi.', 1;

    IF @iLenh = 'LUU'
    BEGIN
        DECLARE @Ma varchar(40) = UPPER(LTRIM(RTRIM(JSON_VALUE(@iJson, '$.Ma')))), @Ten nvarchar(200) = JSON_VALUE(@iJson, '$.Ten'),
                @PhamVi varchar(10) = UPPER(ISNULL(NULLIF(JSON_VALUE(@iJson, '$.PhamVi'), ''), 'HETHONG')),
                @PhamViId uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.PhamViId') AS uniqueidentifier),
                @BieuThuc nvarchar(2000) = LTRIM(RTRIM(JSON_VALUE(@iJson, '$.BieuThuc'))),
                @CachChia varchar(12) = UPPER(JSON_VALUE(@iJson, '$.CachChia')),
                @LamTron int = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.LamTron') AS int), 0),
                @DonLe bit = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.DonLe') AS bit), 0),
                @LamTronTyLe int = TRY_CAST(JSON_VALUE(@iJson, '$.LamTronTyLe') AS int),
                @Bien nvarchar(1000) = JSON_QUERY(@iJson, '$.BienDungJson'),
                @CaThu nvarchar(max) = JSON_QUERY(@iJson, '$.CaThuJson'),
                @Tu date = TRY_CAST(JSON_VALUE(@iJson, '$.HieuLucTu') AS date),
                @DaKiem bit = ISNULL(TRY_CAST(JSON_VALUE(@iJson, '$.DaKiem') AS bit), 0);
        IF @PhamVi = 'HETHONG' SET @PhamViId = @rong;
        IF @PhamVi NOT IN ('HETHONG','LOAIDUAN','PHONGBAN','DUAN') OR (@PhamVi <> 'HETHONG' AND (@PhamViId IS NULL OR @PhamViId = @rong)) THROW 52923, N'Phạm vi không hợp lệ.', 1;
        IF dbo.fn_THUONG_Quyen(@iUserName, @PhamVi, @PhamViId) < 2 THROW 52921, N'Bạn không có quyền sửa công thức ở phạm vi này.', 1;
        IF @Ma IS NULL OR @Ma LIKE '%[^A-Z0-9_]%' THROW 52929, N'Mã công thức chỉ gồm chữ in, số, gạch dưới.', 1;
        IF @BieuThuc IS NULL OR LEN(@BieuThuc) > 2000 THROW 52929, N'Biểu thức trống hoặc quá dài (tối đa 2.000 ký tự).', 1;
        IF @CachChia NOT IN ('TRONGSO','TRUCTIEP') THROW 52929, N'Cách chia không hợp lệ.', 1;
        IF @LamTron NOT BETWEEN 0 AND 6 THROW 52929, N'Làm tròn từ 0 đến 6 chữ số.', 1;
        IF @DaKiem = 0 OR ISJSON(@Bien) = 0 OR ISJSON(@CaThu) = 0 OR (SELECT COUNT(*) FROM OPENJSON(@CaThu)) = 0
            THROW 52929, N'Công thức phải được kiểm tra (cú pháp, biến cho phép, ít nhất một ca thử đạt) trước khi lưu.', 1;
        IF EXISTS (SELECT 1 FROM OPENJSON(@Bien) b WHERE NOT EXISTS (SELECT 1 FROM dbo.THUONG_KHOA k WHERE k.TenBien = b.value AND k.IsActived = 1 AND k.LaBien = 1))
            THROW 52929, N'Biểu thức dùng biến không nằm trong danh sách cho phép.', 1;
        IF @Tu IS NULL THROW 52925, N'Thiếu ngày bắt đầu hiệu lực.', 1;
        DECLARE @pb int = ISNULL((SELECT MAX(PhienBan) FROM dbo.THUONG_CONGTHUC WHERE Ma = @Ma AND PhamVi = @PhamVi AND PhamViId = @PhamViId), 0) + 1;
        DECLARE @cId uniqueidentifier = NEWID();
        IF @LamTronTyLe IS NOT NULL AND @LamTronTyLe NOT BETWEEN 0 AND 12 THROW 52929, N'Làm tròn tỷ lệ từ 0 đến 12 chữ số.', 1;
        INSERT dbo.THUONG_CONGTHUC (Id, Ma, Ten, PhamVi, PhamViId, PhienBan, BieuThuc, CachChia, LamTron, DonLe, LamTronTyLe, BienDungJson, CaThuJson, HieuLucTu, TrangThai, LyDo, NguoiTao)
        VALUES (@cId, @Ma, @Ten, @PhamVi, @PhamViId, @pb, @BieuThuc, @CachChia, @LamTron, @DonLe, @LamTronTyLe, @Bien, @CaThu, @Tu, 0, @LyDo, @iUserName);
        INSERT dbo.THUONG_CONGTHUC_LS (CongThucId, HanhDong, SauJson, LyDo, Nguoi)
        VALUES (@cId, 'LUU', (SELECT @Ma Ma, @pb PhienBan, @BieuThuc BieuThuc, @CachChia CachChia, @LamTron LamTron, @Tu HieuLucTu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @LyDo, @iUserName);
        -- 12/12 đợt 6: nhắc ceo duyệt công thức nháp (kênh chung, chống trùng theo công thức)
        BEGIN TRY
            INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
            SELECT NEWID(), '00000000-0000-0000-0000-000000000000', t.Id, 'NHAC',
                   N'Công thức thưởng chờ duyệt: ' + @Ma + N' bản ' + CAST(@pb AS nvarchar(5)),
                   (SELECT Nd = LEFT(@BieuThuc + N' · từ ' + CONVERT(nvarchar(10), @Tu, 103) + N' · ' + @LyDo + N' (' + @iUserName + N')', 500), Kieu = 'MOTLAN',
                           Khoa = 'THUONGCT|' + CAST(@cId AS varchar(36)) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                   N'/ThongTinNhanSu/DiemDanhGia?tab=cs&gat=ct', 'warning', 0, 0, GETDATE(), @iUserName, GETDATE()
            FROM dbo.TAIKHOAN t WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 AND dbo.fn_HT_LaCeo(t.UserName) = 1 AND t.UserName <> @iUserName;
        END TRY BEGIN CATCH END CATCH;
        SELECT CAST(@cId AS varchar(36)) Id, @pb PhienBan;
        RETURN;
    END

    DECLARE @Id uniqueidentifier = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS uniqueidentifier);
    DECLARE @cMa varchar(40), @cPv varchar(10), @cPvId uniqueidentifier, @cTu date, @cTT tinyint, @cTao varchar(256);
    SELECT @cMa = Ma, @cPv = PhamVi, @cPvId = PhamViId, @cTu = HieuLucTu, @cTT = TrangThai, @cTao = NguoiTao FROM dbo.THUONG_CONGTHUC WHERE Id = @Id;
    IF @cMa IS NULL THROW 52928, N'Không tìm thấy công thức.', 1;

    IF @iLenh = 'DUYET'
    BEGIN
        IF @cTT <> 0 THROW 52929, N'Chỉ duyệt được công thức đang ở trạng thái nháp.', 1;
        -- người thứ hai: ceo duyệt; ceo tự lập thì tự duyệt được
        IF ISNULL(dbo.fn_HT_LaCeo(@iUserName), 0) = 0 THROW 52921, N'Công thức cần ceo duyệt.', 1;
        IF EXISTS (SELECT 1 FROM dbo.THUONG_CHOT c WHERE c.TrangThai = 1 AND c.DenNgay >= @cTu AND (@cPv <> 'DUAN' OR c.DuAnId IS NULL OR c.DuAnId = @cPvId))
            THROW 52902, N'Ngày hiệu lực giao với kỳ thưởng đã chốt — chọn ngày sau kỳ đã chốt.', 1;
        BEGIN TRAN;
        INSERT dbo.THUONG_CONGTHUC_LS (CongThucId, HanhDong, TruocJson, SauJson, LyDo, Nguoi)
        SELECT c.Id, 'DONG', (SELECT c.HieuLucDen FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), (SELECT DATEADD(day, -1, @cTu) HieuLucDen FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @LyDo, @iUserName
        FROM dbo.THUONG_CONGTHUC c WHERE c.Ma = @cMa AND c.PhamVi = @cPv AND c.PhamViId = @cPvId AND c.TrangThai = 1 AND c.HieuLucTu < @cTu AND c.HieuLucDenX >= @cTu;
        UPDATE dbo.THUONG_CONGTHUC SET HieuLucDen = DATEADD(day, -1, @cTu)
        WHERE Ma = @cMa AND PhamVi = @cPv AND PhamViId = @cPvId AND TrangThai = 1 AND HieuLucTu < @cTu AND HieuLucDenX >= @cTu;
        -- phiên bản đang hiệu lực bắt đầu cùng/ sau ngày đó → ngừng
        UPDATE dbo.THUONG_CONGTHUC SET TrangThai = 9
        WHERE Ma = @cMa AND PhamVi = @cPv AND PhamViId = @cPvId AND TrangThai = 1 AND HieuLucTu >= @cTu;
        UPDATE dbo.THUONG_CONGTHUC SET TrangThai = 1, NguoiDuyet = @iUserName, NgayDuyet = GETDATE() WHERE Id = @Id;
        INSERT dbo.THUONG_CONGTHUC_LS (CongThucId, HanhDong, SauJson, LyDo, Nguoi) VALUES (@Id, 'DUYET', (SELECT 1 TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @LyDo, @iUserName);
        COMMIT;
        SELECT CAST(@Id AS varchar(36)) Id;
        RETURN;
    END

    IF @iLenh = 'NGUNG'
    BEGIN
        IF dbo.fn_THUONG_Quyen(@iUserName, @cPv, @cPvId) < 2 THROW 52921, N'Bạn không có quyền sửa công thức ở phạm vi này.', 1;
        IF @cTT = 1 AND ISNULL(dbo.fn_HT_LaCeo(@iUserName), 0) = 0 THROW 52921, N'Ngừng công thức đang hiệu lực cần ceo.', 1;
        IF @cTT = 1 AND EXISTS (SELECT 1 FROM dbo.THUONG_CHOT c WHERE c.CongThucJson LIKE '%' + CAST(@Id AS varchar(36)) + '%' AND c.TrangThai = 1)
            THROW 52902, N'Công thức đã dùng cho kỳ thưởng đã chốt — duyệt phiên bản mới thay vì ngừng.', 1;
        UPDATE dbo.THUONG_CONGTHUC SET TrangThai = 9 WHERE Id = @Id;
        INSERT dbo.THUONG_CONGTHUC_LS (CongThucId, HanhDong, TruocJson, SauJson, LyDo, Nguoi)
        VALUES (@Id, 'NGUNG', (SELECT @cTT TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), (SELECT 9 TrangThai FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @LyDo, @iUserName);
        SELECT CAST(@Id AS varchar(36)) Id;
        RETURN;
    END;
    THROW 52920, N'Lệnh không hợp lệ.', 1;
END

GO
