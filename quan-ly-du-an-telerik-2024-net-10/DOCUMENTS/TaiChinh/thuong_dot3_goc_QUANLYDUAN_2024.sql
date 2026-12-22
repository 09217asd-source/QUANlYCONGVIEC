-- Bản gốc trước đợt 3 (12/12/2026) — chạy lại để phục hồi

/* ---------- 10. Thưởng cuối năm: @iLaiLoJson = [{"DuAnId":"…","LaiLo":123}] (BE lấy từ sp_DUAN_LaiLo_GetList cả năm) ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_THUONGNAM_Tinh
    @iNam int, @iLaiLoJson nvarchar(max), @iGhi bit = 0, @iUserName varchar(256) = NULL, @iChot bit = 0
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF EXISTS (SELECT 1 FROM dbo.HR_THUONGNAM_QUY WHERE Nam = @iNam AND TrangThai = 1) AND @iGhi = 1 THROW 52031, N'Thưởng năm này đã chốt.', 1;
    DECLARE @js nvarchar(max) = (SELECT ThamSoJson FROM dbo.fn_DIEMTHANG_CauHinh(DATEFROMPARTS(@iNam, 12, 31)));
    DECLARE @cach varchar(10) = ISNULL(JSON_VALUE(@js,'$.quy.cachChia'),'DUAN'), @tlMd decimal(9,4) = ISNULL(TRY_CAST(JSON_VALUE(@js,'$.quy.tyLeTrichMacDinh') AS decimal(9,4)), 10);
    DECLARE @cuoi date = DATEFROMPARTS(@iNam, 12, 31);
    DECLARE @daChot bit = CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_THUONGNAM_QUY WHERE Nam = @iNam AND TrangThai = 1) THEN 1 ELSE 0 END;
    CREATE TABLE #ll (DuAnId uniqueidentifier PRIMARY KEY, LaiLo decimal(18,0), TyLe decimal(9,4), Quy decimal(18,0));
    INSERT INTO #ll (DuAnId, LaiLo)
    SELECT DuAnId, SUM(ISNULL(LaiLo,0)) FROM OPENJSON(@iLaiLoJson) WITH (DuAnId uniqueidentifier, LaiLo decimal(18,0)) WHERE DuAnId IS NOT NULL GROUP BY DuAnId;
    UPDATE l SET TyLe = ISNULL((SELECT TOP 1 q.TyLeTrichRieng FROM dbo.DUAN_QUYTHUONG_CAUHINH q WHERE q.DuAnId = l.DuAnId AND ISNULL(q.IsDeleted,0) = 0 AND q.HieuLucTu <= @cuoi AND q.TyLeTrichRieng IS NOT NULL ORDER BY q.HieuLucTu DESC), @tlMd)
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

CREATE OR ALTER PROCEDURE dbo.sp_DUAN_ChiThuong_ChiTiet
    @iDuAnId UNIQUEIDENTIFIER, @iTuNgay DATE = '2025-01-01', @iDenNgay DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @iDenNgay IS NULL SET @iDenNgay = CAST(GETDATE() AS DATE);
    DECLARE @tlMd DECIMAL(9, 4) = ISNULL((SELECT TOP 1 TRY_CAST(JSON_VALUE(ThamSoJson, '$.quy.tyLeTrichMacDinh') AS DECIMAL(9, 4)) FROM dbo.fn_DIEMTHANG_CauHinh(@iDenNgay)), 10);
    DECLARE @ct UNIQUEIDENTIFIER, @quyA DECIMAL(18, 0), @tyLeA DECIMAL(9, 4), @tt TINYINT, @gc NVARCHAR(1000), @ngayChot DATETIME, @nguoiChot VARCHAR(256);
    SELECT TOP 1 @ct = Id, @quyA = QuyA, @tyLeA = TyLeA, @tt = TrangThai, @gc = GhiChu, @ngayChot = NgayChot, @nguoiChot = NguoiChot
    FROM dbo.DUAN_CHITHUONG WHERE DuAnId = @iDuAnId AND IsDeleted = 0 ORDER BY NgayTao DESC;
    DECLARE @thucThu DECIMAL(18, 0) = dbo.fn_DUAN_ThucThu(@iDuAnId);
    DECLARE @tlDA DECIMAL(9, 4) = COALESCE(@tyLeA, (SELECT TOP 1 q.TyLeTrichRieng FROM dbo.DUAN_QUYTHUONG_CAUHINH q WHERE q.DuAnId = @iDuAnId AND ISNULL(q.IsDeleted, 0) = 0 AND q.TyLeTrichRieng IS NOT NULL AND q.HieuLucTu <= @iDenNgay ORDER BY q.HieuLucTu DESC, q.NgayTao DESC), @tlMd);
    DECLARE @A DECIMAL(18, 0) = COALESCE(@quyA, CAST(ROUND(@thucThu * @tlDA / 100.0, 0) AS DECIMAL(18, 0)));

    -- giờ công theo người trong dự án
    SELECT g.TaiKhoanId, MAX(g.NhanSuId) NhanSuId, SUM(g.SoGio) SoGio INTO #g
    FROM dbo.fn_DUAN_GioCong_ThongKe(@iTuNgay, @iDenNgay) g WHERE g.DuAnId = @iDuAnId AND g.TaiKhoanId IS NOT NULL GROUP BY g.TaiKhoanId;

    CREATE TABLE #d (DongId UNIQUEIDENTIFIER NULL, TaiKhoanId UNIQUEIDENTIFIER NULL, HoTen NVARCHAR(255), VaiTro NVARCHAR(100), LaQuanLy BIT, TyLeQuanLy DECIMAL(9, 4),
                     SoGio DECIMAL(12, 2), SoGioTuDong DECIMAL(12, 2), MucPhucTap DECIMAL(6, 2), DaTamUng DECIMAL(18, 0), GhiChu NVARCHAR(500), ThuTu INT, GoiY BIT,
                     TyLeTre DECIMAL(9, 4) NULL);   -- 04/12: NULL = theo gợi ý trễ hạn
    IF @ct IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.DUAN_CHITHUONG_NGUOI WHERE ChiThuongId = @ct AND IsDeleted = 0)
        INSERT #d SELECT n.Id, n.TaiKhoanId, COALESCE(n.HoTen, m.HoTen, LTRIM(CONCAT(t.HoLot, N' ', t.Ten))), n.VaiTro, n.LaQuanLy, n.TyLeQuanLy,
                         COALESCE(n.SoGio, g.SoGio, 0), ISNULL(g.SoGio, 0), n.MucPhucTap, n.DaTamUng, n.GhiChu, n.ThuTu, 0, n.TyLeTre
        FROM dbo.DUAN_CHITHUONG_NGUOI n LEFT JOIN #g g ON g.TaiKhoanId = n.TaiKhoanId
        LEFT JOIN dbo.TAIKHOAN t ON t.Id = n.TaiKhoanId LEFT JOIN dbo.fn_DUAN_TaiKhoanNhanSu() m ON m.TaiKhoanId = n.TaiKhoanId
        WHERE n.ChiThuongId = @ct AND n.IsDeleted = 0;
    ELSE
    BEGIN
        DECLARE @ceo UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo'), @chuTri UNIQUEIDENTIFIER = (SELECT NguoiChuTriId FROM dbo.DUAN_QUANLYDUAN WHERE Id = @iDuAnId);
        INSERT #d SELECT NULL, @ceo, (SELECT LTRIM(CONCAT(HoLot, N' ', Ten)) FROM dbo.TAIKHOAN WHERE Id = @ceo), N'GĐ', 1, 12, 0, ISNULL((SELECT SoGio FROM #g WHERE TaiKhoanId = @ceo), 0), NULL, NULL, NULL, 1, 1, NULL WHERE @ceo IS NOT NULL;
        INSERT #d SELECT NULL, @chuTri, (SELECT LTRIM(CONCAT(HoLot, N' ', Ten)) FROM dbo.TAIKHOAN WHERE Id = @chuTri), N'Leader', 1, 10, 0, ISNULL((SELECT SoGio FROM #g WHERE TaiKhoanId = @chuTri), 0), NULL, NULL, NULL, 2, 1, NULL
        WHERE @chuTri IS NOT NULL AND ISNULL(@chuTri, '00000000-0000-0000-0000-000000000000') <> ISNULL(@ceo, '00000000-0000-0000-0000-000000000000');
        INSERT #d SELECT NULL, g.TaiKhoanId, COALESCE(m.HoTen, LTRIM(CONCAT(t.HoLot, N' ', t.Ten))), ISNULL(cv.TenChucVu, N'thực hiện'), 0, NULL, g.SoGio, g.SoGio,
                         COALESCE(dbo.fn_DUAN_MucPhucTapDMCN(@iDuAnId, g.TaiKhoanId), dbo.fn_DUAN_MucPhucTapMacDinh(cv.TenChucVu)),   -- 03/12: ưu tiên phân loại DMCN (dmcn_phanloai_mucphuctap_03-12.sql)
                         (SELECT SUM(ISNULL(x.SoTien, 0)) FROM dbo.HR_CHIPHI_DUAN_NHANSU x WHERE x.DuAnId = @iDuAnId AND x.NhanSuId = g.NhanSuId AND ISNULL(x.IsDeleted, 0) = 0),
                         NULL, 10 + ROW_NUMBER() OVER (ORDER BY g.SoGio DESC), 1, NULL
        FROM #g g LEFT JOIN dbo.TAIKHOAN t ON t.Id = g.TaiKhoanId LEFT JOIN dbo.fn_DUAN_TaiKhoanNhanSu() m ON m.TaiKhoanId = g.TaiKhoanId
        LEFT JOIN dbo.THONGTINNHANSU ns ON ns.Id = COALESCE(g.NhanSuId, m.NhanSuId) LEFT JOIN dbo.DM_CHUCVU cv ON cv.Id = ns.ChucVuId
        WHERE NOT EXISTS (SELECT 1 FROM #d d WHERE d.TaiKhoanId = g.TaiKhoanId);
    END

    -- tính: R = A − Σ%QL×A; điểm TH = giờ × mức phức tạp; thành tiền TH = R × điểm/Σđiểm TH
    DECLARE @tlQL DECIMAL(9, 4) = ISNULL((SELECT SUM(ISNULL(TyLeQuanLy, 0)) FROM #d WHERE LaQuanLy = 1), 0);
    DECLARE @diemTH DECIMAL(18, 4) = ISNULL((SELECT SUM(SoGio * ISNULL(MucPhucTap, 0)) FROM #d WHERE LaQuanLy = 0), 0);
    DECLARE @R DECIMAL(18, 4) = @A * (1 - @tlQL / 100.0);
    DECLARE @diemTong DECIMAL(18, 4) = CASE WHEN @tlQL < 100 THEN @diemTH / (1 - @tlQL / 100.0) ELSE @diemTH END;

    SELECT @ct ChiThuongId, da.Id DuAnId, da.MaDuAn, da.TenDuAn, ISNULL(cdt.TenToChuc, da.ChuDauTu) ChuDauTu, ld.TenGoi LoaiDuAn,
           CAST(ISNULL(da.GiaTriHD, 0) AS DECIMAL(18, 0)) GiaTriHD, @thucThu ThucThu, @tlDA TyLeA, CASE WHEN @tyLeA IS NULL THEN 0 ELSE 1 END TyLeARieng,
           @A QuyA, CASE WHEN @quyA IS NULL THEN 0 ELSE 1 END QuyANhapTay,
           ISNULL((SELECT SUM(ISNULL(DaTamUng, 0)) FROM #d), 0) DaChi, @A - ISNULL((SELECT SUM(ISNULL(DaTamUng, 0)) FROM #d), 0) ConLai,
           ISNULL(@tt, 0) TrangThai, @gc GhiChu, @ngayChot NgayChot, @nguoiChot NguoiChot, CASE WHEN @ct IS NULL THEN 1 ELSE 0 END LaGoiY,
           @tlQL TongTyLeQuanLy, @diemTong TongDiem, (SELECT SUM(SoGio) FROM #d WHERE LaQuanLy = 0) TongGio, @tlMd TyLeMacDinh,
           ct.UserName LeaderUser, LTRIM(CONCAT(ct.HoLot, N' ', ct.Ten)) Leader
    FROM dbo.DUAN_QUANLYDUAN da LEFT JOIN dbo.DM_CHUDAUTU cdt ON cdt.Id = da.ChuDauTuId LEFT JOIN dbo.DM_LOAIDUAN ld ON ld.Id = da.LoaiDuAnId
    LEFT JOIN dbo.TAIKHOAN ct ON ct.Id = da.NguoiChuTriId
    WHERE da.Id = @iDuAnId;

    SELECT d.*, t.UserName,
           CAST(CASE WHEN d.LaQuanLy = 1 THEN ISNULL(d.TyLeQuanLy, 0) / 100.0 * @diemTong ELSE d.SoGio * ISNULL(d.MucPhucTap, 0) END AS DECIMAL(18, 2)) Diem,
           CAST(CASE WHEN @A = 0 THEN 0 WHEN d.LaQuanLy = 1 THEN ISNULL(d.TyLeQuanLy, 0)
                     WHEN @diemTH = 0 THEN 0 ELSE 100.0 * (@R * d.SoGio * ISNULL(d.MucPhucTap, 0) / @diemTH) / @A END AS DECIMAL(9, 4)) TyLeThucHien,
           CAST(ROUND(CASE WHEN d.LaQuanLy = 1 THEN @A * ISNULL(d.TyLeQuanLy, 0) / 100.0
                           WHEN @diemTH = 0 THEN 0 ELSE @R * d.SoGio * ISNULL(d.MucPhucTap, 0) / @diemTH END, 0) AS DECIMAL(18, 0)) ThanhTien
    INTO #kq FROM #d d LEFT JOIN dbo.TAIKHOAN t ON t.Id = d.TaiKhoanId;
    -- 04/12/2026 (hình «Thưởng DA»): Thưởng = phần chia như cũ; % trễ = nhập tay hoặc gợi ý (giờ việc trễ / giờ việc của người trong DA);
    -- Trừ = Thưởng × % trễ; Thành tiền = Thưởng − Trừ; còn lại = Thành tiền − đã tạm ứng
    SELECT k.*, k.ThanhTien Thuong, CAST(ROUND(k.ThanhTien * x.Tre / 100.0, 0) AS DECIMAL(18, 0)) Tru, x.Tre TyLeTreApDung, x.GoiY TyLeTreGoiY,
           CAST(CASE WHEN k.TyLeTre IS NULL THEN 0 ELSE 1 END AS BIT) TyLeTreNhapTay
    INTO #kq2 FROM #kq k
    CROSS APPLY (SELECT dbo.fn_DUAN_TyLeTreGoiY(@iDuAnId, k.TaiKhoanId) GoiY) g
    CROSS APPLY (SELECT COALESCE(k.TyLeTre, g.GoiY, 0) Tre, g.GoiY) x;
    UPDATE #kq2 SET ThanhTien = Thuong - Tru;
    SELECT k.*, k.ThanhTien - ISNULL(k.DaTamUng, 0) ConLai,
           ISNULL(nk.TrangThaiCK, 0) TrangThaiCK, nk.NgayCK, nk.NguoiCK, nk.DiemDongGop, nk.SoTien SoTienPhanBo
    FROM #kq2 k LEFT JOIN dbo.DUAN_CHITHUONG_NGUOI nk ON nk.Id = k.DongId AND nk.IsDeleted = 0
    ORDER BY k.LaQuanLy DESC, k.ThuTu, k.ThanhTien DESC;
END

GO

/* ===== 2) Tính/điều phối phân bổ theo điểm đóng góp (Bể 1 dự án) ===== */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_ChiThuong_TinhPhanBo
    @iUserName VARCHAR(256) = NULL, @iDuAnId UNIQUEIDENTIFIER, @iTuNgay DATE = '2025-01-01', @iDenNgay DATE = NULL,
    @iGhi BIT = 0, @iLyDo NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF @iDenNgay IS NULL SET @iDenNgay = CAST(GETDATE() AS DATE);
    DECLARE @tlMd DECIMAL(9,4) = ISNULL((SELECT TOP 1 TRY_CAST(JSON_VALUE(ThamSoJson,'$.quy.tyLeTrichMacDinh') AS DECIMAL(9,4)) FROM dbo.fn_DIEMTHANG_CauHinh(@iDenNgay)), 10);
    DECLARE @ct UNIQUEIDENTIFIER, @quyA DECIMAL(18,0), @tyLeA DECIMAL(9,4);
    SELECT TOP 1 @ct = Id, @quyA = QuyA, @tyLeA = TyLeA FROM dbo.DUAN_CHITHUONG WHERE DuAnId = @iDuAnId AND IsDeleted = 0 ORDER BY NgayTao DESC;
    DECLARE @thucThu DECIMAL(18,0) = dbo.fn_DUAN_ThucThu(@iDuAnId);
    DECLARE @tlDA DECIMAL(9,4) = COALESCE(@tyLeA, (SELECT TOP 1 q.TyLeTrichRieng FROM dbo.DUAN_QUYTHUONG_CAUHINH q WHERE q.DuAnId=@iDuAnId AND ISNULL(q.IsDeleted,0)=0 AND q.TyLeTrichRieng IS NOT NULL AND q.HieuLucTu<=@iDenNgay ORDER BY q.HieuLucTu DESC, q.NgayTao DESC), @tlMd);
    DECLARE @A DECIMAL(18,0) = COALESCE(@quyA, CAST(ROUND(@thucThu * @tlDA / 100.0, 0) AS DECIMAL(18,0)));

    -- điểm đóng góp theo người: ưu tiên điểm tích luỹ KPI (HR_DIEMTHANG_DUAN) trong kỳ; kèm giờ công thực tế
    SELECT g.TaiKhoanId, ISNULL(dd.Diem, 0) DiemTL, ISNULL(g.SoGio, 0) SoGio
    INTO #p
    FROM (SELECT TaiKhoanId, SUM(SoGio) SoGio FROM dbo.fn_DUAN_GioCong_ThongKe(@iTuNgay, @iDenNgay) WHERE DuAnId = @iDuAnId AND TaiKhoanId IS NOT NULL GROUP BY TaiKhoanId) g
    LEFT JOIN (SELECT dt.TaiKhoanId, SUM(d2.DiemTichLuy) Diem
               FROM dbo.HR_DIEMTHANG_DUAN d2 JOIN dbo.HR_DIEMTHANG dt ON dt.Id = d2.DiemThangId
               WHERE d2.DuAnId = @iDuAnId AND DATEFROMPARTS(dt.Nam, dt.Thang, 1) BETWEEN DATEFROMPARTS(YEAR(@iTuNgay), MONTH(@iTuNgay), 1) AND @iDenNgay
               GROUP BY dt.TaiKhoanId) dd ON dd.TaiKhoanId = g.TaiKhoanId;
    -- cơ sở chia: điểm tích luỹ nếu có, không thì giờ công
    DECLARE @tongDiem DECIMAL(18,4) = ISNULL((SELECT SUM(DiemTL) FROM #p), 0);
    DECLARE @tongGio  DECIMAL(18,4) = ISNULL((SELECT SUM(SoGio) FROM #p), 0);
    DECLARE @dungDiem BIT = CASE WHEN @tongDiem > 0 THEN 1 ELSE 0 END;

    SELECT p.TaiKhoanId, LTRIM(CONCAT(t.HoLot, N' ', t.Ten)) HoTen, t.UserName,
           p.DiemTL DiemDongGop, p.SoGio,
           CAST(ROUND(CASE WHEN @dungDiem = 1 THEN (CASE WHEN @tongDiem=0 THEN 0 ELSE @A * p.DiemTL / @tongDiem END)
                           ELSE (CASE WHEN @tongGio=0 THEN 0 ELSE @A * p.SoGio / @tongGio END) END, 0) AS DECIMAL(18,0)) SoTien
    INTO #kq
    FROM #p p LEFT JOIN dbo.TAIKHOAN t ON t.Id = p.TaiKhoanId;

    IF @iGhi = 1
    BEGIN
        DECLARE @lan UNIQUEIDENTIFIER = NEWID();
        BEGIN TRAN;
        IF @ct IS NULL
        BEGIN
            SET @ct = NEWID();
            INSERT dbo.DUAN_CHITHUONG (Id, DuAnId, QuyA, TyLeA, TrangThai, GhiChu, NguoiTao) VALUES (@ct, @iDuAnId, @A, @tlDA, 0, N'Điều phối theo điểm đóng góp', @iUserName);
            INSERT dbo.DUAN_CHITHUONG_LS (LanId, ChiThuongId, DuAnId, Truong, GiaTriMoi, LyDo, NguoiSua) VALUES (@lan, @ct, @iDuAnId, '_TAO', N'Lập phân bổ (điểm đóng góp)', @iLyDo, @iUserName);
        END
        -- cập nhật người đã có
        UPDATE n SET DiemDongGop = k.DiemDongGop, SoTien = k.SoTien, SoGio = COALESCE(n.SoGio, k.SoGio), NgaySua = GETDATE(), NguoiSua = @iUserName
        FROM dbo.DUAN_CHITHUONG_NGUOI n JOIN #kq k ON k.TaiKhoanId = n.TaiKhoanId WHERE n.ChiThuongId = @ct AND n.IsDeleted = 0;
        -- thêm người mới có đóng góp mà chưa có dòng
        INSERT dbo.DUAN_CHITHUONG_NGUOI (Id, ChiThuongId, DuAnId, TaiKhoanId, HoTen, VaiTro, LaQuanLy, SoGio, DiemDongGop, SoTien, TrangThaiCK, ThuTu, NgayTao, NguoiTao, IsDeleted)
        SELECT NEWID(), @ct, @iDuAnId, k.TaiKhoanId, k.HoTen, N'thực hiện', 0, k.SoGio, k.DiemDongGop, k.SoTien, 0,
               100 + ROW_NUMBER() OVER (ORDER BY k.SoTien DESC), GETDATE(), @iUserName, 0
        FROM #kq k WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_CHITHUONG_NGUOI n WHERE n.ChiThuongId = @ct AND n.TaiKhoanId = k.TaiKhoanId AND n.IsDeleted = 0);
        INSERT dbo.DUAN_CHITHUONG_LS (LanId, ChiThuongId, DuAnId, Truong, GiaTriMoi, LyDo, NguoiSua) VALUES (@lan, @ct, @iDuAnId, '_PHANBO', N'Điều phối theo điểm đóng góp (' + CAST((SELECT COUNT(*) FROM #kq) AS NVARCHAR(10)) + N' người)', @iLyDo, @iUserName);
        COMMIT;
    END
    SELECT @ct ChiThuongId, @A QuyA, @tlDA TyLeA, @thucThu ThucThu, @dungDiem DungDiem, @tongDiem TongDiem, @tongGio TongGio FROM (SELECT 1 x) z;
    SELECT * FROM #kq ORDER BY SoTien DESC;
END

GO
/* ===== DANH SÁCH dự án (mẫu 1) ===== */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_ChiThuong_DanhSach
    @iTuNgay DATE = '2025-01-01', @iDenNgay DATE = NULL, @iTaiKhoanId UNIQUEIDENTIFIER = NULL, @iChiDuAnDuocPhanCong BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    IF @iDenNgay IS NULL SET @iDenNgay = CAST(GETDATE() AS DATE);
    DECLARE @tlMd DECIMAL(9, 4) = ISNULL((SELECT TOP 1 TRY_CAST(JSON_VALUE(ThamSoJson, '$.quy.tyLeTrichMacDinh') AS DECIMAL(9, 4)) FROM dbo.fn_DIEMTHANG_CauHinh(@iDenNgay)), 10);
    SELECT g.DuAnId, SUM(g.SoGio) SoGio, COUNT(DISTINCT g.TaiKhoanId) SoNguoi INTO #g
    FROM dbo.fn_DUAN_GioCong_ThongKe(@iTuNgay, @iDenNgay) g WHERE g.DuAnId IS NOT NULL GROUP BY g.DuAnId;
    SELECT da.Id DuAnId, da.MaDuAn, da.TenDuAn, ct.UserName Leader, LTRIM(CONCAT(ct.HoLot, N' ', ct.Ten)) TenLeader, CAST(ISNULL(da.GiaTriHD, 0) AS DECIMAL(18, 0)) GiaTriHD,
           -- «chức năng» = việc chính, phân loại theo giờ dự kiến (≤ 8h đơn giản · ≤ 40h trung bình · > 40h phức tạp)
           (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.DuAnId = da.Id AND ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.GioCongDuKien, 0) <= 8) CNDonGian,
           (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.DuAnId = da.Id AND ISNULL(c.IsDeleted, 0) = 0 AND c.GioCongDuKien > 8 AND c.GioCongDuKien <= 40) CNTrungBinh,
           (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC c WHERE c.DuAnId = da.Id AND ISNULL(c.IsDeleted, 0) = 0 AND c.GioCongDuKien > 40) CNPhucTap,
           ISNULL(g.SoGio, 0) SoGio, ISNULL(g.SoNguoi, 0) SoNguoi, dbo.fn_DUAN_ThucThu(da.Id) ThucThu,
           ch.Id ChiThuongId, ch.QuyA, ch.TyLeA, ISNULL(ch.TrangThai, 0) TrangThai,
           COALESCE(ch.TyLeA, (SELECT TOP 1 q.TyLeTrichRieng FROM dbo.DUAN_QUYTHUONG_CAUHINH q WHERE q.DuAnId = da.Id AND ISNULL(q.IsDeleted, 0) = 0 AND q.TyLeTrichRieng IS NOT NULL AND q.HieuLucTu <= @iDenNgay ORDER BY q.HieuLucTu DESC, q.NgayTao DESC), @tlMd) TyLe,
           ISNULL((SELECT SUM(ISNULL(n.DaTamUng, 0)) FROM dbo.DUAN_CHITHUONG_NGUOI n WHERE n.ChiThuongId = ch.Id AND n.IsDeleted = 0),
                  (SELECT SUM(ISNULL(x.SoTien, 0)) FROM dbo.HR_CHIPHI_DUAN_NHANSU x WHERE x.DuAnId = da.Id AND ISNULL(x.IsDeleted, 0) = 0)) DaTamUng
    INTO #k
    FROM dbo.DUAN_QUANLYDUAN da
    LEFT JOIN #g g ON g.DuAnId = da.Id
    LEFT JOIN dbo.TAIKHOAN ct ON ct.Id = da.NguoiChuTriId
    OUTER APPLY (SELECT TOP 1 * FROM dbo.DUAN_CHITHUONG c WHERE c.DuAnId = da.Id AND c.IsDeleted = 0 ORDER BY c.NgayTao DESC) ch
    WHERE ISNULL(da.IsDeleted, 0) = 0 AND (g.DuAnId IS NOT NULL OR ch.Id IS NOT NULL)
      AND (@iChiDuAnDuocPhanCong = 0 OR da.NguoiChuTriId = @iTaiKhoanId
           OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = da.Id AND ISNULL(p.IsDeleted, 0) = 0 AND p.NhanSuId = @iTaiKhoanId));
    SELECT k.*, k.CNDonGian + k.CNTrungBinh + k.CNPhucTap TongCN,
           COALESCE(k.QuyA, CAST(ROUND(k.ThucThu * k.TyLe / 100.0, 0) AS DECIMAL(18, 0))) SoTien,
           COALESCE(k.QuyA, CAST(ROUND(k.ThucThu * k.TyLe / 100.0, 0) AS DECIMAL(18, 0))) - ISNULL(k.DaTamUng, 0) ConLai
    FROM #k k ORDER BY CASE WHEN k.ChiThuongId IS NULL THEN 1 ELSE 0 END, k.SoGio DESC;
END
GO
/* dieuhanh_taichinh_xemtheo_11-12.sql — sp_DUAN_DieuHanhTaiChinh thêm @iPhamVi «Xem theo» (Tài chính › Tổng quan › Điều hành), chủ dự án chọn 11/12 khuya.
   Idempotent. Bản trước md5 B6AC9BB9 (DEV = PROD) — phục hồi: dieuhanh_taichinh_truoc_xemtheo_11-12.sql.
   ĐÃ CHẠY: DEV 11/12/2026 ✓ (không chọn Xem theo = như cũ) · PROD chưa */
/* ===================================================================================================================
   ĐỌC — 9 kết quả (9 = «Xem theo», thêm 11/12 khuya):
     1 TỔNG      (1 dòng)           2 DỰ ÁN (mỗi dự án 1 dòng)        3 THÁNG (dòng tiền trong kỳ)
     4 NHẮC VIỆC (cảnh báo + nhắc)   5 KHOẢN (chi tiết thu/chi trong kỳ — khi chọn 1 dự án)
     6 NHÂN CÔNG theo người (khi chọn 1 dự án, mức xem 2)          7 ĐỢT THU theo hợp đồng (khi chọn 1 dự án)
     8 CÔNG NỢ (phải thu / phải trả / tạm ứng chưa hoàn ứng, tuổi nợ — tại thời điểm hiện tại)
   Mức xem như sp_DUAN_LaiLo_GetList: 0 = không xem tiền; 1 = doanh thu + chi phí ngoài lương; 2 = đầy đủ (lương, LN, thưởng)
   Kỳ = [@iTuNgay, @iDenNgay]; LŨY KẾ = từ @iLuyKeTu đến @iDenNgay (so ngân sách, phải thu, quỹ thưởng); KỲ TRƯỚC = cùng độ dài liền trước.
   =================================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_DieuHanhTaiChinh
    @iTuNgay DATE, @iDenNgay DATE,
    @iDuAnId UNIQUEIDENTIFIER = NULL,
    @iTaiKhoanId UNIQUEIDENTIFIER = NULL,
    @iChiDuAnDuocPhanCong BIT = 0,
    @iMucXem INT = 2,
    @iLuyKeTu DATE = '2025-01-01',
    @iPhamVi VARCHAR(10) = NULL      -- 11/12 khuya «Xem theo»: 'TOI' (dự án tôi chủ trì / quản lý chấm công) · 'PHONG' (tôi + người tôi quản lý trực tiếp chủ trì) · NULL = như cũ
AS
BEGIN
    SET NOCOUNT ON;
    IF @iDenNgay < @iTuNgay BEGIN DECLARE @tmp DATE = @iTuNgay; SET @iTuNgay = @iDenNgay; SET @iDenNgay = @tmp; END;
    DECLARE @e DATE = DATEADD(DAY, 1, @iDenNgay);                               -- cuối kỳ (không gồm)
    DECLARE @len INT = DATEDIFF(DAY, @iTuNgay, @iDenNgay) + 1;
    DECLARE @p1 DATE = DATEADD(DAY, -@len, @iTuNgay), @p2 DATE = @iTuNgay;       -- kỳ trước [@p1, @p2)
    DECLARE @lk1 DATE = CASE WHEN @iLuyKeTu < @p1 THEN @iLuyKeTu ELSE @p1 END;   -- đầu dữ liệu cần đọc
    DECLARE @homNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @tlMd DECIMAL(9, 4) = ISNULL((SELECT TOP 1 TRY_CAST(JSON_VALUE(ThamSoJson, '$.quy.tyLeTrichMacDinh') AS DECIMAL(9, 4))
                                          FROM dbo.fn_DIEMTHANG_CauHinh(@iDenNgay)), 10);

    /* ---------- 11/12/2026 khuya — «Xem theo» (chủ dự án chọn «Tổng quan Tài chính theo vai»): chỉ THU HẸP trong phạm vi được xem, quyền / mức xem tiền không đổi ---------- */
    DECLARE @nsMe UNIQUEIDENTIFIER = (SELECT TOP 1 NhanSuId FROM dbo.TAIKHOAN WHERE Id = @iTaiKhoanId);
    DECLARE @nv TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT @nv SELECT t.Id FROM dbo.TAIKHOAN t WHERE @iTaiKhoanId IS NOT NULL AND t.NguoiQuanLyId = @iTaiKhoanId AND ISNULL(t.IsDeleted, 0) = 0
        UNION SELECT x.TaiKhoanId FROM dbo.TAIKHOAN_NGUOIQUANLY x WHERE @iTaiKhoanId IS NOT NULL AND x.NguoiQuanLyId = @iTaiKhoanId AND ISNULL(x.IsDeleted, 0) = 0 AND x.TaiKhoanId IS NOT NULL;
    DECLARE @daToi TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT @daToi SELECT d.Id FROM dbo.DUAN_QUANLYDUAN d WHERE @iTaiKhoanId IS NOT NULL AND ISNULL(d.IsDeleted, 0) = 0
        AND (d.NguoiChuTriId = @iTaiKhoanId OR (@nsMe IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_QUANLY q WHERE q.DuAnId = d.Id AND q.NhanSuId = @nsMe AND q.TrangThai = 1
                                                                                 AND ISNULL(CAST(q.HetHan AS DATE), '99991231') >= @homNay)));
    DECLARE @coToi BIT = CASE WHEN EXISTS (SELECT 1 FROM @daToi) THEN 1 ELSE 0 END, @coPhong BIT = CASE WHEN EXISTS (SELECT 1 FROM @nv) THEN 1 ELSE 0 END;
    SET @iPhamVi = UPPER(NULLIF(LTRIM(RTRIM(@iPhamVi)), ''));
    IF NOT ((@iPhamVi = 'TOI' AND @coToi = 1) OR (@iPhamVi = 'PHONG' AND @coPhong = 1)) SET @iPhamVi = NULL;

    /* ---------- dự án được xem ---------- */
    SELECT da.Id, da.MaDuAn, da.TenDuAn, da.NguoiChuTriId, ISNULL(da.TienDo, 0) TienDo, da.ThoiGianKetThuc, da.BaoHanh_DenNgay,
           CAST(ISNULL(da.GiaTriHD, 0) AS DECIMAL(18, 0)) GiaTriHDDuAn,
           LTRIM(RTRIM(ISNULL(ct.HoLot, N'') + N' ' + ISNULL(ct.Ten, N''))) ChuTri
    INTO #da
    FROM dbo.DUAN_QUANLYDUAN da
    LEFT JOIN dbo.TAIKHOAN ct ON ct.Id = da.NguoiChuTriId
    WHERE ISNULL(da.IsDeleted, 0) = 0 AND (@iDuAnId IS NULL OR da.Id = @iDuAnId)
      AND (@iChiDuAnDuocPhanCong = 0 OR da.NguoiChuTriId = @iTaiKhoanId
           OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_PHANCONGNHANSU p WHERE p.DuAnId = da.Id AND ISNULL(p.IsDeleted, 0) = 0 AND p.NhanSuId = @iTaiKhoanId))
      AND (@iPhamVi IS NULL
           OR (@iPhamVi = 'TOI' AND da.Id IN (SELECT Id FROM @daToi))
           OR (@iPhamVi = 'PHONG' AND (da.NguoiChuTriId = @iTaiKhoanId OR da.NguoiChuTriId IN (SELECT Id FROM @nv))));
    CREATE UNIQUE CLUSTERED INDEX IX_da ON #da (Id);

    /* ---------- các khoản CHI (đã ghi nhận) ---------- */
    CREATE TABLE #cp (DuAnId UNIQUEIDENTIFIER, Ngay DATE, Nguon VARCHAR(10), SoTien DECIMAL(18, 0), NguonId UNIQUEIDENTIFIER NULL, NoiDung NVARCHAR(500) NULL, TrangThai NVARCHAR(100) NULL);

    -- nhân công nội bộ (lương phân bổ theo giờ công) — chỉ mức 2
    CREATE TABLE #pb (Nam INT, Thang INT, NhanSuId UNIQUEIDENTIFIER, TaiKhoanId UNIQUEIDENTIFIER, HoTen NVARCHAR(255),
        DuAnId UNIQUEIDENTIFIER, MaDuAn NVARCHAR(255), TenDuAn NVARCHAR(MAX), Loai VARCHAR(10), SoGio FLOAT,
        TongGioThang FLOAT, GioChuan FLOAT, ChiPhiLuong DECIMAL(18, 0), ChiPhiBHCongTy DECIMAL(18, 0),
        TongChiPhiThang DECIMAL(18, 0), DonGiaGio DECIMAL(18, 2), ChiPhiPhanBo DECIMAL(18, 0), NguonChiPhi VARCHAR(20));
    IF @iMucXem >= 2
    BEGIN
        DECLARE @m DATE = DATEFROMPARTS(YEAR(@lk1), MONTH(@lk1), 1), @mCuoi DATE = DATEFROMPARTS(YEAR(@iDenNgay), MONTH(@iDenNgay), 1), @y INT, @t INT;
        IF @mCuoi > DATEFROMPARTS(YEAR(@homNay), MONTH(@homNay), 1) SET @mCuoi = DATEFROMPARTS(YEAR(@homNay), MONTH(@homNay), 1);   -- tháng tương lai chưa có lương
        WHILE @m <= @mCuoi
        BEGIN
            SELECT @y = YEAR(@m), @t = MONTH(@m);
            IF EXISTS (SELECT 1 FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @y AND Thang = @t AND IsDeleted = 0)
                INSERT #pb (Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, ChiPhiPhanBo)
                SELECT Nam, Thang, NhanSuId, TaiKhoanId, DuAnId, Loai, SoGio, ChiPhiPhanBo FROM dbo.DUAN_PHANBO_CHIPHINHANSU WHERE Nam = @y AND Thang = @t AND IsDeleted = 0;
            ELSE
                EXEC dbo.sp_DUAN_PhanBoChiPhiNhanSu_Tinh @iNam = @y, @iThang = @t, @iGhi = 0;   -- tự ghi vào #pb
            SET @m = DATEADD(MONTH, 1, @m);
        END
        INSERT #cp (DuAnId, Ngay, Nguon, SoTien, NoiDung)
        SELECT p.DuAnId, DATEFROMPARTS(p.Nam, p.Thang, 1), 'NC', SUM(ISNULL(p.ChiPhiPhanBo, 0)),
               CONCAT(N'Lương phân bổ T', p.Thang, N'/', p.Nam, N' · ', COUNT(DISTINCT COALESCE(p.NhanSuId, p.TaiKhoanId)), N' người · ', FORMAT(SUM(ISNULL(p.SoGio, 0)), 'N1'), N' giờ')
        FROM #pb p JOIN #da d ON d.Id = p.DuAnId
        WHERE p.Loai = 'DUAN'
        GROUP BY p.DuAnId, p.Nam, p.Thang;
        -- 10/12/2026: giảm trừ truy thu cuối năm đã thu (fn_DUAN_TruyThuGiamTru) — dòng âm nhân công theo tháng truy thu, như Lãi lỗ / Kế hoạch chi phí
        INSERT #cp (DuAnId, Ngay, Nguon, SoTien, NoiDung)
        SELECT g.DuAnId, DATEFROMPARTS(g.Nam, g.Thang, 1), 'NC', -SUM(g.SoTien),
               CONCAT(N'Giảm trừ nhắc nhở chấm công T', g.Thang, N'/', g.Nam, N' (đã thu) · ', COUNT(DISTINCT g.TaiKhoanId), N' người')
        FROM dbo.fn_DUAN_TruyThuGiamTru() g JOIN #da d ON d.Id = g.DuAnId
        WHERE DATEFROMPARTS(g.Nam, g.Thang, 1) BETWEEN DATEFROMPARTS(YEAR(@lk1), MONTH(@lk1), 1) AND @mCuoi
        GROUP BY g.DuAnId, g.Nam, g.Thang;
    END

    IF @iMucXem >= 1
    BEGIN
        -- 03/12/2026: mọi khoản chi thực tế từ NGUỒN DÙNG CHUNG fn_DUAN_ChiPhiThucTe (như Lãi/lỗ) — thay 4 khối tự cộng bảng.
        -- Mã hiển thị giữ nguyên: CTV (tự chi + chứng từ thời vụ + ghi nhận thực tế + QLDA 360, có ghi chú nguồn) · DNTT · CTP · CHI. Định kỳ giữ khối riêng bên dưới.
        INSERT #cp SELECT f.DuAnId, f.Ngay,
               CASE f.Nguon WHEN 'DNTT' THEN 'DNTT' WHEN 'CONGTAC' THEN 'CTP' WHEN 'PHIEUCHI' THEN 'CHI' ELSE 'CTV' END,
               f.SoTien, TRY_CAST(f.NguonId AS UNIQUEIDENTIFIER),
               LEFT(CASE f.Nguon WHEN 'THOIVU' THEN N'[Chứng từ thời vụ] ' WHEN 'GHINHAN' THEN N'[Ghi nhận thực tế] ' WHEN 'THUCHIEN' THEN N'[QLDA 360] ' WHEN 'TAISAN' THEN N'[Tài sản giao dự án] ' WHEN 'XE' THEN N'[Xe công ty] ' ELSE N'' END + ISNULL(f.NoiDung, N''), 500),
               CASE WHEN f.Nguon = 'TUCHI' THEN NULL ELSE f.TrangThai END
        FROM dbo.fn_DUAN_ChiPhiThucTe(@lk1, DATEADD(DAY, -1, @e)) f JOIN #da d ON d.Id = f.DuAnId
        WHERE f.TinhVao = 1 AND f.Nguon <> 'DINHKY'
        OPTION (MAXRECURSION 1000);
        -- server / license định kỳ: phân bổ đều theo tháng (chu kỳ 0 = một lần vào tháng bắt đầu)
        ;WITH th AS (SELECT DATEFROMPARTS(YEAR(@lk1), MONTH(@lk1), 1) T UNION ALL SELECT DATEADD(MONTH, 1, T) FROM th WHERE DATEADD(MONTH, 1, T) < @e)
        INSERT #cp SELECT c.DuAnId, th.T, 'DK',
               CAST(ROUND(CASE WHEN c.ChuKyThang = 0 THEN c.SoTienNguyenTe ELSE c.SoTienNguyenTe / c.ChuKyThang END
                          * COALESCE(c.TyGia, dbo.fn_TyGia(c.MaTienTe, th.T), 1), 0) AS DECIMAL(18, 0)), c.Id, NULL, NULL
        FROM dbo.DUAN_CHIPHI_DINHKY c JOIN #da d ON d.Id = c.DuAnId
        JOIN th ON th.T >= DATEFROMPARTS(YEAR(c.TuNgay), MONTH(c.TuNgay), 1)
               AND (c.ChuKyThang <> 0 OR th.T = DATEFROMPARTS(YEAR(c.TuNgay), MONTH(c.TuNgay), 1))
               AND (c.DenNgay IS NULL OR th.T <= c.DenNgay)
        WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.IsActived = 1
        OPTION (MAXRECURSION 400);
    END
    CREATE CLUSTERED INDEX IX_cp ON #cp (DuAnId, Ngay);

    /* ---------- DOANH THU / THU ---------- */
    CREATE TABLE #dt (DuAnId UNIQUEIDENTIFIER, Ngay DATE, Loai VARCHAR(4), SoTien DECIMAL(18, 0), NguonId UNIQUEIDENTIFIER NULL, NoiDung NVARCHAR(500) NULL);
    IF @iMucXem >= 1
    BEGIN
        INSERT #dt SELECT x.DuAnId, CAST(COALESCE(x.NgayNghiemThu, x.NgayThucTe) AS DATE), 'NT',
               CAST(ISNULL(x.SoTien, 0) * COALESCE(x.TyGia, h.TyGia, dbo.fn_TyGia(COALESCE(x.MaTienTe, h.MaTienTe), COALESCE(x.NgayNghiemThu, x.NgayThucTe)), 1) AS DECIMAL(18, 0)),
               x.Id, x.TenDot
        FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x JOIN #da d ON d.Id = x.DuAnId
        LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = x.HopDongId
        WHERE ISNULL(x.IsDeleted, 0) = 0 AND COALESCE(x.NgayNghiemThu, x.NgayThucTe) >= @lk1 AND COALESCE(x.NgayNghiemThu, x.NgayThucTe) < @e;
        -- đợt thu đã thu (có ngày thu thực tế / đã thanh toán) mà chưa có phiếu thu liên kết (KT_HOPDONG_THUTRUOC) → thực thu
        INSERT #dt SELECT x.DuAnId, CAST(COALESCE(x.NgayThucTe, x.NgayNghiemThu, x.NgayDuKien) AS DATE), 'THU',
               CAST(ISNULL(x.SoTien, 0) * COALESCE(x.TyGia, h.TyGia, dbo.fn_TyGia(COALESCE(x.MaTienTe, h.MaTienTe), COALESCE(x.NgayThucTe, x.NgayDuKien)), 1) AS DECIMAL(18, 0)),
               x.Id, CONCAT(N'Đợt thu: ', x.TenDot)
        FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x JOIN #da d ON d.Id = x.DuAnId
        LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = x.HopDongId
        WHERE ISNULL(x.IsDeleted, 0) = 0 AND (x.NgayThucTe IS NOT NULL OR x.DaThanhToan = 1)
          AND COALESCE(x.NgayThucTe, x.NgayNghiemThu, x.NgayDuKien) >= @lk1 AND COALESCE(x.NgayThucTe, x.NgayNghiemThu, x.NgayDuKien) < @e
          AND NOT EXISTS (SELECT 1 FROM dbo.KT_HOPDONG_THUTRUOC t WHERE t.DotThanhToanId = x.Id AND ISNULL(t.IsDeleted, 0) = 0 AND t.Loai = 'CANTRU');
        INSERT #dt SELECT t.DuAnId, CAST(COALESCE(t.NgayChungTu, t.NgayTao) AS DATE), 'THU', ISNULL(t.TongThu, 0), t.Id, LEFT(ISNULL(t.NoiDungThu, t.LyDo), 500)
        FROM dbo.TAICHINH_QUANLYTHU t JOIN #da d ON d.Id = t.DuAnId
        WHERE ISNULL(t.IsDeleted, 0) = 0 AND COALESCE(t.NgayChungTu, t.NgayTao) >= @lk1 AND COALESCE(t.NgayChungTu, t.NgayTao) < @e;
    END

    /* ---------- ngân sách (kế hoạch chi phí mới nhất, ưu tiên đã duyệt) · hợp đồng · chờ duyệt · tỷ lệ thưởng ---------- */
    SELECT k.DuAnId, k.Id KeHoachId, CAST(ISNULL(k.TongChiPhiKeHoach, 0) AS DECIMAL(18, 0)) NganSach, CAST(ISNULL(k.ChiPhiThuong, 0) AS DECIMAL(18, 0)) ThuongKeHoach,
           k.TrangThai TrangThaiKeHoach, k.PhienBan
    INTO #ns
    FROM (SELECT k.*, ROW_NUMBER() OVER (PARTITION BY k.DuAnId ORDER BY CASE WHEN k.TrangThai = 2 THEN 0 ELSE 1 END, k.PhienBan DESC, k.NgayKeHoach DESC, k.NgayTao DESC) rn
          FROM dbo.DUAN_KEHOACH_CHIPHI k JOIN #da d ON d.Id = k.DuAnId WHERE ISNULL(k.IsDeleted, 0) = 0) k
    WHERE k.rn = 1;

    SELECT h.DuAnId, CAST(SUM(ISNULL(h.GiaTriHopDong, 0) * COALESCE(h.TyGia, dbo.fn_TyGia(h.MaTienTe, h.NgayKy), 1)) AS DECIMAL(18, 0)) GiaTri, COUNT(*) SoHD
    INTO #hd FROM dbo.DUAN_QUANLYDUAN_HOPDONG h JOIN #da d ON d.Id = h.DuAnId WHERE ISNULL(h.IsDeleted, 0) = 0 GROUP BY h.DuAnId;

    SELECT DuAnId, SUM(SoTien) SoTien, COUNT(*) SoPhieu INTO #cd FROM (
        SELECT x.DuAnId, ISNULL(x.SoTienThanhToan, 0) SoTien FROM dbo.DM_QUANLYDENGHITHANHTOAN x JOIN #da d ON d.Id = x.DuAnId WHERE ISNULL(x.isDeleted, 0) = 0 AND ISNULL(x.IsDuyet, 0) = 0
        UNION ALL
        SELECT u.DuAnId, ISNULL(u.SoTienTamUng, 0) FROM dbo.DM_QUANLYTAMUNG u JOIN #da d ON d.Id = u.DuAnId WHERE ISNULL(u.isDeleted, 0) = 0 AND ISNULL(u.IsDuyet, 0) = 0
    ) z GROUP BY DuAnId;

    /* ---------- tổng hợp theo dự án ---------- */
    SELECT d.Id DuAnId, d.MaDuAn, d.TenDuAn, d.ChuTri, d.NguoiChuTriId, d.TienDo, d.ThoiGianKetThuc, d.BaoHanh_DenNgay,
           CASE WHEN ISNULL(h.GiaTri, 0) > 0 THEN h.GiaTri ELSE d.GiaTriHDDuAn END GiaTriHD, ISNULL(h.SoHD, 0) SoHopDong,
           ns.KeHoachId, ISNULL(ns.NganSach, 0) NganSach, ISNULL(ns.ThuongKeHoach, 0) ThuongKeHoach, ns.TrangThaiKeHoach,
           -- kỳ
           ISNULL(k.NT, 0) NghiemThuKy, ISNULL(k.THU, 0) ThucThuKy,
           ISNULL(k.NC, 0) NhanCongKy, ISNULL(k.CTV, 0) CTVKy, ISNULL(k.DNTT, 0) DeNghiTTKy, ISNULL(k.CTP, 0) CongTacPhiKy, ISNULL(k.CHI, 0) PhieuChiKy, ISNULL(k.DK, 0) DinhKyKy,
           ISNULL(k.NC, 0) + ISNULL(k.CTV, 0) + ISNULL(k.DNTT, 0) + ISNULL(k.CTP, 0) + ISNULL(k.CHI, 0) + ISNULL(k.DK, 0) ChiPhiKy,
           ISNULL(kt.CP, 0) ChiPhiKyTruoc, ISNULL(kt.DT, 0) DoanhThuKyTruoc,
           -- lũy kế
           ISNULL(l.NT, 0) NghiemThuLK, ISNULL(l.THU, 0) ThucThuLK, ISNULL(l.CP, 0) ChiPhiLK,
           ISNULL(cd.SoTien, 0) ChoDuyet, ISNULL(cd.SoPhieu, 0) SoPhieuChoDuyet,
           ISNULL(g.SoGio, 0) SoGioKy,
           COALESCE(qt.TyLe, @tlMd) TyLeThuong, CASE WHEN qt.TyLe IS NULL THEN 0 ELSE 1 END TyLeThuongRieng
    INTO #kq
    FROM #da d
    LEFT JOIN #hd h ON h.DuAnId = d.Id
    LEFT JOIN #ns ns ON ns.DuAnId = d.Id
    LEFT JOIN #cd cd ON cd.DuAnId = d.Id
    OUTER APPLY (SELECT SUM(CASE WHEN c.Nguon = 'NC' THEN c.SoTien END) NC, SUM(CASE WHEN c.Nguon = 'CTV' THEN c.SoTien END) CTV,
                        SUM(CASE WHEN c.Nguon = 'DNTT' THEN c.SoTien END) DNTT, SUM(CASE WHEN c.Nguon = 'CTP' THEN c.SoTien END) CTP,
                        SUM(CASE WHEN c.Nguon = 'CHI' THEN c.SoTien END) CHI, SUM(CASE WHEN c.Nguon = 'DK' THEN c.SoTien END) DK,
                        (SELECT SUM(CASE WHEN r.Loai = 'NT' THEN r.SoTien END) FROM #dt r WHERE r.DuAnId = d.Id AND r.Ngay >= @iTuNgay AND r.Ngay < @e) NT,
                        (SELECT SUM(CASE WHEN r.Loai = 'THU' THEN r.SoTien END) FROM #dt r WHERE r.DuAnId = d.Id AND r.Ngay >= @iTuNgay AND r.Ngay < @e) THU
                 FROM #cp c WHERE c.DuAnId = d.Id AND c.Ngay >= @iTuNgay AND c.Ngay < @e) k
    OUTER APPLY (SELECT (SELECT SUM(c.SoTien) FROM #cp c WHERE c.DuAnId = d.Id AND c.Ngay >= @p1 AND c.Ngay < @p2) CP,
                        (SELECT SUM(r.SoTien) FROM #dt r WHERE r.DuAnId = d.Id AND r.Ngay >= @p1 AND r.Ngay < @p2 AND r.Loai = 'NT') DT) kt
    OUTER APPLY (SELECT (SELECT SUM(c.SoTien) FROM #cp c WHERE c.DuAnId = d.Id AND c.Ngay >= @iLuyKeTu) CP,
                        (SELECT SUM(r.SoTien) FROM #dt r WHERE r.DuAnId = d.Id AND r.Ngay >= @iLuyKeTu AND r.Loai = 'NT') NT,
                        (SELECT SUM(r.SoTien) FROM #dt r WHERE r.DuAnId = d.Id AND r.Ngay >= @iLuyKeTu AND r.Loai = 'THU') THU) l
    OUTER APPLY (SELECT SUM(p.SoGio) SoGio FROM #pb p WHERE p.DuAnId = d.Id AND p.Loai = 'DUAN' AND DATEFROMPARTS(p.Nam, p.Thang, 1) >= DATEFROMPARTS(YEAR(@iTuNgay), MONTH(@iTuNgay), 1) AND DATEFROMPARTS(p.Nam, p.Thang, 1) < @e) g
    OUTER APPLY (SELECT TOP 1 q.TyLeTrichRieng TyLe FROM dbo.DUAN_QUYTHUONG_CAUHINH q WHERE q.DuAnId = d.Id AND ISNULL(q.IsDeleted, 0) = 0 AND q.HieuLucTu <= @iDenNgay AND q.TyLeTrichRieng IS NOT NULL ORDER BY q.HieuLucTu DESC, q.NgayTao DESC) qt;

    -- chỉ giữ dự án có số liệu (hoặc đang xem 1 dự án)
    DELETE FROM #kq WHERE @iDuAnId IS NULL AND GiaTriHD = 0 AND NganSach = 0 AND ChiPhiLK = 0 AND NghiemThuLK = 0 AND ThucThuLK = 0 AND ChoDuyet = 0 AND ChiPhiKyTruoc = 0;

    -- đợt thu quá hạn / đến hạn (cho sức khỏe + nhắc)
    SELECT x.Id, x.DuAnId, x.TenDot, x.SoDot, CAST(ISNULL(x.SoTien, 0) AS DECIMAL(18, 0)) SoTien, CAST(x.NgayDuKien AS DATE) NgayDuKien, DATEDIFF(DAY, x.NgayDuKien, @homNay) TreNgay
    INTO #dot
    FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x JOIN #kq k ON k.DuAnId = x.DuAnId
    WHERE ISNULL(x.IsDeleted, 0) = 0 AND ISNULL(x.DaThanhToan, 0) = 0 AND x.NgayThucTe IS NULL AND x.NgayDuKien IS NOT NULL AND x.NgayDuKien < DATEADD(DAY, 8, @homNay);

    /* chỉ số dẫn xuất (doanh thu ghi nhận = nghiệm thu, chưa có nghiệm thu thì lấy thực thu) */
    SELECT k.*,
           CASE WHEN k.NghiemThuKy > 0 THEN k.NghiemThuKy ELSE k.ThucThuKy END DoanhThuKy,
           CASE WHEN k.NghiemThuLK > 0 THEN k.NghiemThuLK ELSE k.ThucThuLK END DoanhThuLK,
           CASE WHEN k.NghiemThuLK > k.ThucThuLK THEN k.NghiemThuLK - k.ThucThuLK ELSE 0 END PhaiThu,
           CASE WHEN k.NganSach > 0 THEN ROUND(100.0 * k.ChiPhiLK / k.NganSach, 1) END TyLeNganSach,
           CASE WHEN k.TienDo >= 5 AND k.TienDo <= 100 THEN CAST(ROUND(k.ChiPhiLK * 100.0 / k.TienDo, 0) AS DECIMAL(18, 0)) END DuBaoChiPhi,
           (SELECT COUNT(*) FROM #dot o WHERE o.DuAnId = k.DuAnId AND o.TreNgay > 0) SoDotQuaHan,
           (SELECT SUM(o.SoTien) FROM #dot o WHERE o.DuAnId = k.DuAnId AND o.TreNgay > 0) TienDotQuaHan
    INTO #kq2 FROM #kq k;

    SELECT k.*,
           CASE WHEN @iMucXem >= 2 THEN k.DoanhThuKy - k.ChiPhiKy END LoiNhuanKy,
           CASE WHEN @iMucXem >= 2 AND k.DoanhThuKy <> 0 THEN ROUND(100.0 * (k.DoanhThuKy - k.ChiPhiKy) / k.DoanhThuKy, 1) END BienLoiNhuanKy,
           CASE WHEN @iMucXem >= 2 THEN k.DoanhThuLK - k.ChiPhiLK END LoiNhuanLK,
           CASE WHEN @iMucXem >= 2 AND k.DuBaoChiPhi IS NOT NULL AND k.GiaTriHD > 0 THEN k.GiaTriHD - k.DuBaoChiPhi END DuBaoLoiNhuan,
           CASE WHEN @iMucXem >= 2 THEN CAST(ROUND(CASE WHEN k.DoanhThuLK - k.ChiPhiLK > 0 THEN (k.DoanhThuLK - k.ChiPhiLK) * k.TyLeThuong / 100.0 ELSE 0 END, 0) AS DECIMAL(18, 0)) END QuyThuong,
           CASE WHEN k.ChiPhiKyTruoc > 0 THEN ROUND(100.0 * (k.ChiPhiKy - k.ChiPhiKyTruoc) / k.ChiPhiKyTruoc, 1) END TangChiPhi
    INTO #kq3 FROM #kq2 k;

    /* đèn sức khỏe: Đỏ / Vàng / Xanh + lý do */
    SELECT k.*,
           CASE WHEN (@iMucXem >= 2 AND k.DoanhThuLK > 0 AND k.LoiNhuanLK < 0) OR k.TyLeNganSach >= 100 OR (@iMucXem >= 2 AND k.DuBaoLoiNhuan < 0) OR k.SoDotQuaHan > 0 THEN 'DO'
                WHEN k.TyLeNganSach >= 80 OR (k.ChiPhiLK > 0 AND k.DoanhThuLK = 0) OR k.ChoDuyet > 0 OR (k.ThoiGianKetThuc < @homNay AND k.TienDo < 100 AND k.ChiPhiKy > 0) THEN 'VANG'
                ELSE 'XANH' END SucKhoe,
           STUFF(CONCAT(
                CASE WHEN @iMucXem >= 2 AND k.DoanhThuLK > 0 AND k.LoiNhuanLK < 0 THEN N' · Đang lỗ' END,
                CASE WHEN k.TyLeNganSach >= 100 THEN CONCAT(N' · Vượt ngân sách (', FORMAT(k.TyLeNganSach, 'N0'), N'%)') WHEN k.TyLeNganSach >= 80 THEN CONCAT(N' · Đã dùng ', FORMAT(k.TyLeNganSach, 'N0'), N'% ngân sách') END,
                CASE WHEN @iMucXem >= 2 AND k.DuBaoLoiNhuan < 0 THEN N' · Dự báo lỗ khi hoàn thành' END,
                CASE WHEN k.SoDotQuaHan > 0 THEN CONCAT(N' · ', k.SoDotQuaHan, N' đợt thu quá hạn') END,
                CASE WHEN k.ChiPhiLK > 0 AND k.DoanhThuLK = 0 THEN N' · Có chi, chưa có doanh thu' END,
                CASE WHEN k.ChoDuyet > 0 THEN CONCAT(N' · ', k.SoPhieuChoDuyet, N' phiếu chờ duyệt') END,
                CASE WHEN k.ThoiGianKetThuc < @homNay AND k.TienDo < 100 AND k.ChiPhiKy > 0 THEN N' · Quá hạn kết thúc' END), 1, 3, N'') LyDo
    INTO #kq4 FROM #kq3 k;

    /* ===== 1. TỔNG ===== */
    SELECT COUNT(*) SoDuAn,
           SUM(CASE WHEN SucKhoe = 'DO' THEN 1 ELSE 0 END) SoDo, SUM(CASE WHEN SucKhoe = 'VANG' THEN 1 ELSE 0 END) SoVang, SUM(CASE WHEN SucKhoe = 'XANH' THEN 1 ELSE 0 END) SoXanh,
           SUM(GiaTriHD) GiaTriHD, SUM(NganSach) NganSach, SUM(DoanhThuKy) DoanhThuKy, SUM(ThucThuKy) ThucThuKy,
           SUM(NhanCongKy) NhanCongKy, SUM(CTVKy) CTVKy, SUM(DeNghiTTKy) DeNghiTTKy, SUM(CongTacPhiKy) CongTacPhiKy, SUM(PhieuChiKy) PhieuChiKy, SUM(DinhKyKy) DinhKyKy,
           SUM(ChiPhiKy) ChiPhiKy, SUM(ChiPhiKyTruoc) ChiPhiKyTruoc, SUM(DoanhThuKyTruoc) DoanhThuKyTruoc,
           SUM(LoiNhuanKy) LoiNhuanKy, CASE WHEN SUM(DoanhThuKy) <> 0 AND @iMucXem >= 2 THEN ROUND(100.0 * SUM(LoiNhuanKy) / SUM(DoanhThuKy), 1) END BienLoiNhuanKy,
           SUM(DoanhThuLK) DoanhThuLK, SUM(ThucThuLK) ThucThuLK, SUM(ChiPhiLK) ChiPhiLK, SUM(LoiNhuanLK) LoiNhuanLK, SUM(PhaiThu) PhaiThu,
           SUM(ChoDuyet) ChoDuyet, SUM(SoPhieuChoDuyet) SoPhieuChoDuyet, SUM(QuyThuong) QuyThuong, SUM(ThuongKeHoach) ThuongKeHoach, SUM(SoGioKy) SoGioKy,
           CASE WHEN SUM(SoGioKy) > 0 AND @iMucXem >= 2 THEN ROUND(SUM(NhanCongKy) / SUM(SoGioKy), 0) END ChiPhiMoiGio,
           @iMucXem MucXem, @tlMd TyLeThuongMacDinh, @iTuNgay TuNgay, @iDenNgay DenNgay, @p1 KyTruocTu, DATEADD(DAY, -1, @p2) KyTruocDen, @iLuyKeTu LuyKeTu
    FROM #kq4;

    /* ===== 2. DỰ ÁN ===== */
    SELECT * FROM #kq4
    ORDER BY CASE SucKhoe WHEN 'DO' THEN 0 WHEN 'VANG' THEN 1 ELSE 2 END, ChiPhiKy DESC, ChiPhiLK DESC;

    /* ===== 3. THÁNG (dòng tiền trong kỳ) ===== */
    ;WITH th AS (SELECT DATEFROMPARTS(YEAR(@iTuNgay), MONTH(@iTuNgay), 1) T UNION ALL SELECT DATEADD(MONTH, 1, T) FROM th WHERE DATEADD(MONTH, 1, T) < @e)
    SELECT YEAR(th.T) Nam, MONTH(th.T) Thang,
           ISNULL((SELECT SUM(r.SoTien) FROM #dt r JOIN #kq4 k ON k.DuAnId = r.DuAnId WHERE r.Loai = 'NT' AND r.Ngay >= th.T AND r.Ngay < DATEADD(MONTH, 1, th.T) AND r.Ngay >= @iTuNgay AND r.Ngay < @e), 0) NghiemThu,
           ISNULL((SELECT SUM(r.SoTien) FROM #dt r JOIN #kq4 k ON k.DuAnId = r.DuAnId WHERE r.Loai = 'THU' AND r.Ngay >= th.T AND r.Ngay < DATEADD(MONTH, 1, th.T) AND r.Ngay >= @iTuNgay AND r.Ngay < @e), 0) ThucThu,
           ISNULL(SUM(CASE WHEN c.Nguon = 'NC' THEN c.SoTien END), 0) NhanCong, ISNULL(SUM(CASE WHEN c.Nguon = 'CTV' THEN c.SoTien END), 0) CTV,
           ISNULL(SUM(CASE WHEN c.Nguon = 'DNTT' THEN c.SoTien END), 0) DeNghiTT, ISNULL(SUM(CASE WHEN c.Nguon = 'CTP' THEN c.SoTien END), 0) CongTacPhi,
           ISNULL(SUM(CASE WHEN c.Nguon = 'CHI' THEN c.SoTien END), 0) PhieuChi, ISNULL(SUM(CASE WHEN c.Nguon = 'DK' THEN c.SoTien END), 0) DinhKy,
           ISNULL(SUM(c.SoTien), 0) ChiPhi
    FROM th
    LEFT JOIN (SELECT c.* FROM #cp c JOIN #kq4 k ON k.DuAnId = c.DuAnId) c ON c.Ngay >= th.T AND c.Ngay < DATEADD(MONTH, 1, th.T) AND c.Ngay >= @iTuNgay AND c.Ngay < @e
    GROUP BY th.T ORDER BY th.T
    OPTION (MAXRECURSION 400);

    /* ===== 4. NHẮC VIỆC / CẢNH BÁO ===== */
    CREATE TABLE #nhac (Loai VARCHAR(30), MucDo VARCHAR(6), DuAnId UNIQUEIDENTIFIER NULL, MaDuAn NVARCHAR(255) NULL, TenDuAn NVARCHAR(MAX) NULL,
                        TieuDe NVARCHAR(300), NoiDung NVARCHAR(1000), SoTien DECIMAL(18, 0) NULL, Han DATE NULL, SoNgay INT NULL,
                        NguonId UNIQUEIDENTIFIER NULL, Url NVARCHAR(300) NULL);
    IF @iMucXem >= 1
    BEGIN
        -- đề nghị thanh toán chờ duyệt
        INSERT #nhac SELECT 'DNTT_CHODUYET', CASE WHEN DATEDIFF(DAY, COALESCE(x.NgayDeNghi, x.NgayTao), @homNay) > 7 THEN 'DO' WHEN DATEDIFF(DAY, COALESCE(x.NgayDeNghi, x.NgayTao), @homNay) > 3 THEN 'CAM' ELSE 'XANH' END,
               x.DuAnId, d.MaDuAn, d.TenDuAn, CONCAT(N'Đề nghị thanh toán chờ duyệt · ', ISNULL(x.NguoiDeNghi, N'')),
               CONCAT(LEFT(ISNULL(x.LyDo, x.GhiChu), 200), N' — chờ ', DATEDIFF(DAY, COALESCE(x.NgayDeNghi, x.NgayTao), @homNay), N' ngày (bước ', ISNULL(x.Level, 1), N')'),
               ISNULL(x.SoTienThanhToan, 0), CAST(COALESCE(x.NgayDeNghi, x.NgayTao) AS DATE), DATEDIFF(DAY, COALESCE(x.NgayDeNghi, x.NgayTao), @homNay), x.Id, '/QuanLyDeNghiThanhToan/Index'
        FROM dbo.DM_QUANLYDENGHITHANHTOAN x JOIN #da d ON d.Id = x.DuAnId WHERE ISNULL(x.isDeleted, 0) = 0 AND ISNULL(x.IsDuyet, 0) = 0;
        -- tạm ứng chờ duyệt
        INSERT #nhac SELECT 'TU_CHODUYET', CASE WHEN DATEDIFF(DAY, COALESCE(u.NgayTamUng, u.NgayTao), @homNay) > 7 THEN 'DO' WHEN DATEDIFF(DAY, COALESCE(u.NgayTamUng, u.NgayTao), @homNay) > 3 THEN 'CAM' ELSE 'XANH' END,
               u.DuAnId, d.MaDuAn, d.TenDuAn, CONCAT(N'Tạm ứng chờ duyệt · ', ISNULL(u.NguoiYeuCau, N'')),
               CONCAT(LEFT(u.LyDo, 200), N' — chờ ', DATEDIFF(DAY, COALESCE(u.NgayTamUng, u.NgayTao), @homNay), N' ngày'),
               ISNULL(u.SoTienTamUng, 0), CAST(COALESCE(u.NgayTamUng, u.NgayTao) AS DATE), DATEDIFF(DAY, COALESCE(u.NgayTamUng, u.NgayTao), @homNay), u.Id, '/QuanLyTamUng/Index'
        FROM dbo.DM_QUANLYTAMUNG u JOIN #da d ON d.Id = u.DuAnId WHERE ISNULL(u.isDeleted, 0) = 0 AND ISNULL(u.IsDuyet, 0) = 0;
        -- đã duyệt, chưa chi
        INSERT #nhac SELECT 'DNTT_CHUACHI', 'CAM', x.DuAnId, d.MaDuAn, d.TenDuAn, CONCAT(N'Đã duyệt, chưa chi · ', ISNULL(x.NguoiDeNghi, N'')),
               LEFT(ISNULL(x.LyDo, x.GhiChu), 300), ISNULL(x.SoTienThanhToan, 0), CAST(COALESCE(x.NgayDeNghi, x.NgayTao) AS DATE),
               DATEDIFF(DAY, COALESCE(x.NgayDeNghi, x.NgayTao), @homNay), x.Id, '/QuanLyDeNghiThanhToan/Index'
        FROM dbo.DM_QUANLYDENGHITHANHTOAN x JOIN #da d ON d.Id = x.DuAnId WHERE ISNULL(x.isDeleted, 0) = 0 AND x.IsDuyet = 1 AND ISNULL(x.TrangThaiChiId, 0) <> 1;
        -- tạm ứng đã chi > 30 ngày chưa quyết toán
        INSERT #nhac SELECT 'TU_CHUAQT', CASE WHEN DATEDIFF(DAY, COALESCE(u.NgayTamUng, u.NgayTao), @homNay) > 60 THEN 'DO' ELSE 'CAM' END,
               u.DuAnId, d.MaDuAn, d.TenDuAn, CONCAT(N'Tạm ứng chưa quyết toán · ', ISNULL(u.NguoiYeuCau, N'')),
               CONCAT(LEFT(u.LyDo, 200), N' — đã ', DATEDIFF(DAY, COALESCE(u.NgayTamUng, u.NgayTao), @homNay), N' ngày'),
               ISNULL(u.SoTienTamUng, 0), CAST(COALESCE(u.NgayTamUng, u.NgayTao) AS DATE), DATEDIFF(DAY, COALESCE(u.NgayTamUng, u.NgayTao), @homNay), u.Id, '/QuanLyThanhToanTamUng/Index'
        FROM dbo.DM_QUANLYTAMUNG u JOIN #da d ON d.Id = u.DuAnId
        WHERE ISNULL(u.isDeleted, 0) = 0 AND u.IsDuyet = 1 AND u.TrangThaiChiId = 1 AND ISNULL(u.IsTamUngLuong, 0) = 0
          AND DATEDIFF(DAY, COALESCE(u.NgayTamUng, u.NgayTao), @homNay) > 30
          AND NOT EXISTS (SELECT 1 FROM dbo.DM_QUANLYTHANHTOANTAMUNG t WHERE t.TamUngId = u.Id AND ISNULL(t.isDeleted, 0) = 0);
        -- đợt thu hợp đồng quá hạn / đến hạn trong 7 ngày
        INSERT #nhac SELECT 'DOT_THU', CASE WHEN o.TreNgay > 0 THEN 'DO' ELSE 'CAM' END, o.DuAnId, k.MaDuAn, k.TenDuAn,
               CASE WHEN o.TreNgay > 0 THEN CONCAT(N'Đợt thu quá hạn ', o.TreNgay, N' ngày') ELSE CONCAT(N'Đợt thu đến hạn ', FORMAT(o.NgayDuKien, 'dd/MM')) END,
               CONCAT(N'Đợt ', ISNULL(CAST(o.SoDot AS NVARCHAR(10)), N''), N' ', ISNULL(o.TenDot, N''), N' — chưa thu'), o.SoTien, o.NgayDuKien, o.TreNgay, o.Id, '/DashBoardTaiChinh/Index#dieu-hanh'
        FROM #dot o JOIN #kq4 k ON k.DuAnId = o.DuAnId;
        -- dự án: vượt / sát ngân sách
        INSERT #nhac SELECT 'VUOT_NS', CASE WHEN k.TyLeNganSach >= 100 THEN 'DO' ELSE 'CAM' END, k.DuAnId, k.MaDuAn, k.TenDuAn,
               CASE WHEN k.TyLeNganSach >= 100 THEN N'Vượt ngân sách' ELSE N'Sắp hết ngân sách' END,
               CONCAT(N'Đã chi ', FORMAT(k.ChiPhiLK, 'N0'), N' / ngân sách ', FORMAT(k.NganSach, 'N0'), N' (', FORMAT(k.TyLeNganSach, 'N0'), N'%)'),
               k.ChiPhiLK - k.NganSach, NULL, NULL, k.KeHoachId, '/KeHoachChiPhi/Index'
        FROM #kq4 k WHERE k.TyLeNganSach >= 80;
        -- dự án lỗ / dự báo lỗ (mức 2)
        INSERT #nhac SELECT 'LO', 'DO', k.DuAnId, k.MaDuAn, k.TenDuAn,
               CASE WHEN k.DoanhThuLK > 0 AND k.LoiNhuanLK < 0 THEN N'Dự án đang lỗ' ELSE N'Dự báo lỗ khi hoàn thành' END,
               CASE WHEN k.DoanhThuLK > 0 AND k.LoiNhuanLK < 0 THEN CONCAT(N'Doanh thu ', FORMAT(k.DoanhThuLK, 'N0'), N' · chi phí ', FORMAT(k.ChiPhiLK, 'N0'))
                    ELSE CONCAT(N'Tiến độ ', FORMAT(k.TienDo, 'N0'), N'% đã chi ', FORMAT(k.ChiPhiLK, 'N0'), N' → ước ', FORMAT(k.DuBaoChiPhi, 'N0'), N' trên HĐ ', FORMAT(k.GiaTriHD, 'N0')) END,
               CASE WHEN k.DoanhThuLK > 0 AND k.LoiNhuanLK < 0 THEN k.LoiNhuanLK ELSE k.DuBaoLoiNhuan END, NULL, NULL, NULL, '/DashBoardTaiChinh/Index#dieu-hanh'
        FROM #kq4 k WHERE @iMucXem >= 2 AND ((k.DoanhThuLK > 0 AND k.LoiNhuanLK < 0) OR k.DuBaoLoiNhuan < 0);
        -- có chi nhưng chưa có thu (nhắc thu tiền)
        INSERT #nhac SELECT 'CHI_CHUA_THU', 'CAM', k.DuAnId, k.MaDuAn, k.TenDuAn, N'Đã chi nhưng chưa có doanh thu / thu',
               CONCAT(N'Đã chi ', FORMAT(k.ChiPhiLK, 'N0'), CASE WHEN k.GiaTriHD > 0 THEN CONCAT(N' · HĐ ', FORMAT(k.GiaTriHD, 'N0')) ELSE N' · chưa có giá trị HĐ' END, N' — lập đợt thu / nghiệm thu'),
               k.ChiPhiLK, NULL, NULL, NULL, '/DashBoardTaiChinh/Index#dieu-hanh'
        FROM #kq4 k WHERE k.ChiPhiKy > 0 AND k.DoanhThuLK = 0;   -- chỉ dự án có chi trong kỳ (đang chạy)
        -- hợp đồng / dự án sắp hết hạn hoặc quá hạn kết thúc
        INSERT #nhac SELECT 'DA_HETHAN', CASE WHEN k.ThoiGianKetThuc < @homNay THEN 'DO' ELSE 'CAM' END, k.DuAnId, k.MaDuAn, k.TenDuAn,
               CASE WHEN k.ThoiGianKetThuc < @homNay THEN CONCAT(N'Quá hạn kết thúc ', DATEDIFF(DAY, k.ThoiGianKetThuc, @homNay), N' ngày') ELSE CONCAT(N'Sắp hết hạn ', FORMAT(k.ThoiGianKetThuc, 'dd/MM/yyyy')) END,
               CONCAT(N'Tiến độ ', FORMAT(k.TienDo, 'N0'), N'% — gia hạn hoặc nghiệm thu, thanh lý'), NULL, CAST(k.ThoiGianKetThuc AS DATE),
               DATEDIFF(DAY, k.ThoiGianKetThuc, @homNay), NULL, '/QuanLyDuAn/Index'
        FROM #kq4 k WHERE k.TienDo < 100 AND k.ThoiGianKetThuc IS NOT NULL AND k.ThoiGianKetThuc < DATEADD(DAY, 31, @homNay) AND k.ThoiGianKetThuc > DATEADD(DAY, -365, @homNay)
          AND (k.ChiPhiKy > 0 OR k.ChoDuyet > 0);   -- chỉ dự án còn phát sinh
        -- bảo hành sắp hết
        INSERT #nhac SELECT 'DA_BAOHANH', 'XANH', k.DuAnId, k.MaDuAn, k.TenDuAn, CONCAT(N'Bảo hành hết hạn ', FORMAT(k.BaoHanh_DenNgay, 'dd/MM/yyyy')),
               N'Rà soát thu hồi bảo lãnh bảo hành / thanh lý hợp đồng', NULL, CAST(k.BaoHanh_DenNgay AS DATE), DATEDIFF(DAY, k.BaoHanh_DenNgay, @homNay), NULL, '/QuanLyDuAn/Index'
        FROM #kq4 k WHERE k.BaoHanh_DenNgay BETWEEN @homNay AND DATEADD(DAY, 30, @homNay);
    END
    SELECT n.*, CONCAT(n.Loai, '|', ISNULL(CAST(n.NguonId AS VARCHAR(36)), CAST(n.DuAnId AS VARCHAR(36)))) Khoa,
           -- đã gửi nhắc hôm nay chưa (chống gửi trùng)
           CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC t WHERE t.LoaiNhac = 'TAICHINH' AND t.NgayTao >= @homNay
                                  AND JSON_VALUE(t.NoiDung, '$.Khoa') = CONCAT('DH|', n.Loai, '|', ISNULL(CAST(n.NguonId AS VARCHAR(36)), CAST(n.DuAnId AS VARCHAR(36))))) THEN 1 ELSE 0 END AS BIT) DaGuiHomNay,
           (SELECT STRING_AGG(LTRIM(RTRIM(ISNULL(t.HoLot, N'') + N' ' + ISNULL(t.Ten, N''))), N', ') FROM dbo.fn_DUAN_DH_NguoiNhan(n.Loai, n.NguonId, n.DuAnId) f JOIN dbo.TAIKHOAN t ON t.Id = f.UserId) NguoiNhan
    FROM #nhac n
    ORDER BY CASE n.MucDo WHEN 'DO' THEN 0 WHEN 'CAM' THEN 1 ELSE 2 END, ABS(ISNULL(n.SoTien, 0)) DESC;

    /* ===== 5. KHOẢN THU/CHI trong kỳ (1 dự án) ===== */
    IF @iDuAnId IS NOT NULL
        SELECT TOP 2000 x.* FROM (
            SELECT c.Ngay, c.Nguon, CAST(-c.SoTien AS DECIMAL(18, 0)) SoTien, c.NguonId, c.NoiDung, c.TrangThai FROM #cp c WHERE c.DuAnId = @iDuAnId AND c.Ngay >= @iTuNgay AND c.Ngay < @e
            UNION ALL
            SELECT r.Ngay, r.Loai, r.SoTien, r.NguonId, r.NoiDung, NULL FROM #dt r WHERE r.DuAnId = @iDuAnId AND r.Ngay >= @iTuNgay AND r.Ngay < @e
        ) x ORDER BY x.Ngay DESC;
    ELSE SELECT TOP 0 CAST(NULL AS DATE) Ngay, CAST(NULL AS VARCHAR(10)) Nguon, CAST(NULL AS DECIMAL(18, 0)) SoTien, CAST(NULL AS UNIQUEIDENTIFIER) NguonId, CAST(NULL AS NVARCHAR(500)) NoiDung, CAST(NULL AS NVARCHAR(100)) TrangThai;

    /* ===== 6. NHÂN CÔNG theo người trong kỳ (1 dự án, mức 2) ===== */
    IF @iDuAnId IS NOT NULL AND @iMucXem >= 2
        SELECT COALESCE(n.HoTen, m.HoTen, p.HoTen) HoTen, SUM(ISNULL(p.SoGio, 0)) SoGio, SUM(ISNULL(p.ChiPhiPhanBo, 0)) ChiPhi,
               CASE WHEN SUM(ISNULL(p.SoGio, 0)) > 0 THEN ROUND(SUM(ISNULL(p.ChiPhiPhanBo, 0)) / SUM(p.SoGio), 0) END DonGiaGio
        FROM #pb p
        LEFT JOIN dbo.THONGTINNHANSU n ON n.Id = p.NhanSuId
        LEFT JOIN dbo.fn_DUAN_TaiKhoanNhanSu() m ON m.TaiKhoanId = p.TaiKhoanId AND p.NhanSuId IS NULL
        WHERE p.Loai = 'DUAN' AND p.DuAnId = @iDuAnId AND DATEFROMPARTS(p.Nam, p.Thang, 1) >= DATEFROMPARTS(YEAR(@iTuNgay), MONTH(@iTuNgay), 1) AND DATEFROMPARTS(p.Nam, p.Thang, 1) < @e
        GROUP BY COALESCE(n.HoTen, m.HoTen, p.HoTen)
        ORDER BY ChiPhi DESC;
    ELSE SELECT TOP 0 CAST(NULL AS NVARCHAR(255)) HoTen, CAST(NULL AS FLOAT) SoGio, CAST(NULL AS DECIMAL(18, 0)) ChiPhi, CAST(NULL AS DECIMAL(18, 0)) DonGiaGio;

    /* ===== 7. ĐỢT THU theo hợp đồng (1 dự án) ===== */
    IF @iDuAnId IS NOT NULL AND @iMucXem >= 1
        SELECT x.Id, x.HopDongId, h.SoHopDong, x.SoDot, x.TenDot, x.MocDieuKien, CAST(ISNULL(x.SoTien, 0) AS DECIMAL(18, 0)) SoTien, x.TyLePhanTram,
               CAST(x.NgayDuKien AS DATE) NgayDuKien, x.NgayNghiemThu, CAST(x.NgayThucTe AS DATE) NgayThucTe, x.DaThanhToan, x.SoHoaDon, x.NgayXuatHoaDon, x.GhiChu,
               CASE WHEN ISNULL(x.DaThanhToan, 0) = 1 OR x.NgayThucTe IS NOT NULL THEN N'Đã thu' WHEN x.NgayDuKien < @homNay THEN N'Quá hạn' WHEN x.NgayNghiemThu IS NOT NULL THEN N'Đã nghiệm thu' ELSE N'Chưa đến hạn' END TrangThai
        FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x LEFT JOIN dbo.DUAN_QUANLYDUAN_HOPDONG h ON h.Id = x.HopDongId
        WHERE x.DuAnId = @iDuAnId AND ISNULL(x.IsDeleted, 0) = 0
        ORDER BY ISNULL(x.SoDot, 999), x.NgayDuKien;
    ELSE SELECT TOP 0 CAST(NULL AS UNIQUEIDENTIFIER) Id;

    /* ===== 8. CÔNG NỢ (03/12/2026): phải thu khách hàng · phải trả · tạm ứng chưa hoàn ứng — tuổi nợ theo hạn ===== */
    IF @iMucXem >= 1
    BEGIN
        SELECT z.*, CASE WHEN z.Han IS NULL OR z.Han >= @homNay THEN 'CHUADEN' WHEN DATEDIFF(DAY, z.Han, @homNay) <= 30 THEN 'D30'
                         WHEN DATEDIFF(DAY, z.Han, @homNay) <= 60 THEN 'D60' WHEN DATEDIFF(DAY, z.Han, @homNay) <= 90 THEN 'D90' ELSE 'TREN90' END TuoiNo,
               CASE WHEN z.Han < @homNay THEN DATEDIFF(DAY, z.Han, @homNay) END SoNgayQuaHan,
               CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC t WHERE t.LoaiNhac = 'TAICHINH' AND t.NgayTao >= @homNay
                                      AND JSON_VALUE(t.NoiDung, '$.Khoa') = CONCAT('DH|', z.LoaiNhac, '|', CAST(z.NguonId AS VARCHAR(36)))) THEN 1 ELSE 0 END AS BIT) DaGuiHomNay
        FROM (
            -- phải thu: đợt thu hợp đồng chưa thu (đã nghiệm thu = đến hạn đòi tiền)
            SELECT 'PHAITHU' Nhom, 'DOT_THU' LoaiNhac, x.DuAnId, d.MaDuAn, d.TenDuAn, ISNULL(cdt.TenToChuc, da.ChuDauTu) DoiTuong,
                   CONCAT(N'Đợt ', x.SoDot, N' · ', ISNULL(x.TenDot, N''), CASE WHEN x.NgayNghiemThu IS NOT NULL THEN N' · đã nghiệm thu' END) NoiDung,
                   CAST(ISNULL(x.SoTien, 0) AS DECIMAL(18, 0)) SoTien, CAST(COALESCE(x.NgayDuKien, x.NgayNghiemThu) AS DATE) Han, x.Id NguonId, '/DashBoardTaiChinh/Index#dieu-hanh' Url,
                   CASE WHEN x.NgayNghiemThu IS NOT NULL THEN N'Đã nghiệm thu, chưa thu' ELSE N'Chưa nghiệm thu' END TrangThai
            FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN x JOIN #da d ON d.Id = x.DuAnId
            JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = x.DuAnId LEFT JOIN dbo.DM_CHUDAUTU cdt ON cdt.Id = da.ChuDauTuId
            WHERE ISNULL(x.IsDeleted, 0) = 0 AND ISNULL(x.DaThanhToan, 0) = 0 AND x.NgayThucTe IS NULL AND ISNULL(x.SoTien, 0) > 0
            UNION ALL
            -- phải trả: đề nghị thanh toán đã duyệt chưa chi + đang chờ duyệt (cam kết chi)
            SELECT 'PHAITRA', CASE WHEN x.IsDuyet = 1 THEN 'DNTT_CHUACHI' ELSE 'DNTT_CHODUYET' END, x.DuAnId, d.MaDuAn, d.TenDuAn,
                   CONCAT(ISNULL(x.NguoiDeNghi, N''), CASE WHEN x.BoPhan IS NOT NULL THEN CONCAT(N' · ', x.BoPhan) END), LEFT(ISNULL(x.LyDo, x.GhiChu), 300),
                   CAST(ISNULL(x.SoTienThanhToan, 0) AS DECIMAL(18, 0)), CAST(COALESCE(x.NgayDeNghi, x.NgayTao) AS DATE), x.Id, '/QuanLyDeNghiThanhToan/Index',
                   CASE WHEN x.IsDuyet = 1 THEN N'Đã duyệt, chưa chi' ELSE N'Chờ duyệt' END
            FROM dbo.DM_QUANLYDENGHITHANHTOAN x JOIN #da d ON d.Id = x.DuAnId
            WHERE ISNULL(x.isDeleted, 0) = 0 AND (ISNULL(x.IsDuyet, 0) = 0 OR ISNULL(x.TrangThaiChiId, 0) <> 1)
            UNION ALL
            -- tạm ứng đã chi, chưa hoàn ứng hết (nhân viên còn nợ công ty) — hạn hoàn ứng 30 ngày
            SELECT 'TAMUNG', 'TU_CHUAQT', u.DuAnId, d.MaDuAn, d.TenDuAn, u.NguoiYeuCau, LEFT(u.LyDo, 300),
                   CAST(ISNULL(u.SoTienTamUng, 0) - ISNULL(qt.SoQT, 0) AS DECIMAL(18, 0)), CAST(DATEADD(DAY, 30, COALESCE(u.NgayTamUng, u.NgayTao)) AS DATE), u.Id, '/QuanLyThanhToanTamUng/Index',
                   CASE WHEN qt.SoQT IS NULL THEN N'Chưa quyết toán' ELSE N'Quyết toán một phần' END
            FROM dbo.DM_QUANLYTAMUNG u JOIN #da d ON d.Id = u.DuAnId
            OUTER APPLY (SELECT SUM(ISNULL(t.SoTienThanhToanTamUngDeNghi, 0)) SoQT FROM dbo.DM_QUANLYTHANHTOANTAMUNG t WHERE t.TamUngId = u.Id AND ISNULL(t.isDeleted, 0) = 0 AND t.IsDuyet = 1) qt
            WHERE ISNULL(u.isDeleted, 0) = 0 AND u.IsDuyet = 1 AND u.TrangThaiChiId = 1 AND ISNULL(u.IsTamUngLuong, 0) = 0
              AND ISNULL(u.SoTienTamUng, 0) - ISNULL(qt.SoQT, 0) > 0
        ) z
        ORDER BY z.Nhom, CASE WHEN z.Han IS NULL THEN 1 ELSE 0 END, z.Han;
    END
    ELSE SELECT TOP 0 CAST(NULL AS VARCHAR(10)) Nhom;

    /* 9. «Xem theo» (11/12 khuya) */
    SELECT @coToi CoToi, @coPhong CoPhong, CAST(CASE WHEN @iChiDuAnDuocPhanCong = 0 THEN 1 ELSE 0 END AS BIT) CoCongTy, ISNULL(@iPhamVi, '') Dang;

    DROP TABLE #pb;
END

GO
/* 04/12/2026 — SỬA LỖI sp_TaiChinhCaNhan: dòng phân bổ chi thưởng để «số giờ tự động» (DUAN_CHITHUONG_NGUOI.SoGio NULL) bị tính 0 giờ
   → thưởng cá nhân 0 trong Tài chính cá nhân, trong khi màn chi tiết (sp_DUAN_ChiThuong_ChiTiet) lấy giờ công thật.
   Nay lấy giờ công cùng nguồn, cùng kỳ (fn_DUAN_GioCong_ThongKe 01/01/2025 → hôm nay) → hai màn ra cùng số. Dựa trên bản trong chithuong_tre_tru_04-12.sql.
   ĐÃ CHẠY DEV + PROD 04/12/2026 (đối chiếu DEV 12/12 người khớp màn chi tiết; PROD chạy theo lời chủ dự án «Chạy lên PROD»). */
CREATE OR ALTER PROCEDURE dbo.sp_TaiChinhCaNhan
    @iTaiKhoanId UNIQUEIDENTIFIER, @iNam INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ns UNIQUEIDENTIFIER = (SELECT TOP 1 NhanSuId FROM dbo.fn_DUAN_TaiKhoanNhanSu() WHERE TaiKhoanId = @iTaiKhoanId);
    -- 12 tháng
    ;WITH th AS (SELECT 1 Thang UNION ALL SELECT Thang + 1 FROM th WHERE Thang < 12)
    SELECT th.Thang, b.TongThuNhap, b.ThucLinh, b.TamUng, b.TrangThaiDuyet,
           CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.HR_TRALUONG_THANG r WHERE r.NhanSuId = @ns AND r.Nam = @iNam AND r.Thang = th.Thang AND ISNULL(r.IsDeleted, 0) = 0)
                       OR ISNULL(b.TrangThaiDuyet, 0) >= 3 THEN 1 ELSE 0 END AS BIT) DaNhan
    INTO #l
    FROM th OUTER APPLY (SELECT TOP 1 * FROM dbo.HR_BANGLUONG_THANG x WHERE x.NhanSuId = @ns AND x.Nam = @iNam AND x.Thang = th.Thang AND ISNULL(x.IsDeleted, 0) = 0 ORDER BY x.NgayTao DESC) b;

    -- thưởng dự án (phân bổ đã lập), tính lại như sp_DUAN_ChiThuong_ChiTiet cho đúng người
    SELECT ch.Id ChiThuongId, ch.DuAnId, da.MaDuAn, da.TenDuAn, ch.TrangThai,
           COALESCE(ch.QuyA, CAST(ROUND(dbo.fn_DUAN_ThucThu(ch.DuAnId) * COALESCE(ch.TyLeA,
                (SELECT TOP 1 q.TyLeTrichRieng FROM dbo.DUAN_QUYTHUONG_CAUHINH q WHERE q.DuAnId = ch.DuAnId AND ISNULL(q.IsDeleted, 0) = 0 AND q.TyLeTrichRieng IS NOT NULL ORDER BY q.HieuLucTu DESC),
                (SELECT TOP 1 TRY_CAST(JSON_VALUE(ThamSoJson, '$.quy.tyLeTrichMacDinh') AS DECIMAL(9, 4)) FROM dbo.fn_DIEMTHANG_CauHinh(GETDATE())), 10) / 100.0, 0) AS DECIMAL(18, 0))) A
    INTO #ch
    FROM dbo.DUAN_CHITHUONG ch JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = ch.DuAnId
    WHERE ch.IsDeleted = 0 AND EXISTS (SELECT 1 FROM dbo.DUAN_CHITHUONG_NGUOI n WHERE n.ChiThuongId = ch.Id AND n.IsDeleted = 0 AND n.TaiKhoanId = @iTaiKhoanId);
    -- 04/12 (sửa lỗi): dòng để «số giờ tự động» (SoGio NULL) lấy giờ công như sp_DUAN_ChiThuong_ChiTiet (fn_DUAN_GioCong_ThongKe 01/01/2025 → hôm nay), trước đây bị tính 0
    SELECT g.DuAnId, g.TaiKhoanId, SUM(g.SoGio) SoGio INTO #gc
    FROM dbo.fn_DUAN_GioCong_ThongKe('2025-01-01', CAST(GETDATE() AS DATE)) g
    WHERE g.TaiKhoanId IS NOT NULL AND g.DuAnId IN (SELECT DuAnId FROM #ch) GROUP BY g.DuAnId, g.TaiKhoanId;
    SELECT n.ChiThuongId, n.TaiKhoanId, n.VaiTro, n.LaQuanLy, n.TyLeQuanLy, COALESCE(n.SoGio, gc.SoGio, 0) SoGio, ISNULL(n.MucPhucTap, 0) MucPhucTap, ISNULL(n.DaTamUng, 0) DaTamUng, n.TyLeTre
    INTO #n FROM dbo.DUAN_CHITHUONG_NGUOI n JOIN #ch c ON c.ChiThuongId = n.ChiThuongId LEFT JOIN #gc gc ON gc.DuAnId = c.DuAnId AND gc.TaiKhoanId = n.TaiKhoanId WHERE n.IsDeleted = 0;
    SELECT c.*, x.VaiTro, x.LaQuanLy, x.DaTamUng,
           CAST(ROUND(CASE WHEN x.LaQuanLy = 1 THEN c.A * ISNULL(x.TyLeQuanLy, 0) / 100.0
                           WHEN s.DiemTH = 0 THEN 0 ELSE c.A * (1 - s.TlQL / 100.0) * x.SoGio * x.MucPhucTap / s.DiemTH END, 0) AS DECIMAL(18, 0)) ThanhTien,
           COALESCE(x.TyLeTre, dbo.fn_DUAN_TyLeTreGoiY(c.DuAnId, @iTaiKhoanId), 0) TyLeTre
    INTO #t
    FROM #ch c JOIN #n x ON x.ChiThuongId = c.ChiThuongId AND x.TaiKhoanId = @iTaiKhoanId
    CROSS APPLY (SELECT ISNULL(SUM(CASE WHEN LaQuanLy = 1 THEN ISNULL(TyLeQuanLy, 0) END), 0) TlQL, ISNULL(SUM(CASE WHEN LaQuanLy = 0 THEN SoGio * MucPhucTap END), 0) DiemTH
                 FROM #n WHERE ChiThuongId = c.ChiThuongId) s;
    -- 04/12: trừ trễ hạn như sp_DUAN_ChiThuong_ChiTiet (Thành tiền = Thưởng − Thưởng × % trễ)
    UPDATE #t SET ThanhTien = ThanhTien - CAST(ROUND(ThanhTien * TyLeTre / 100.0, 0) AS DECIMAL(18, 0));

    SELECT (SELECT SUM(ISNULL(TongThuNhap, 0)) FROM #l) LuongNam, (SELECT SUM(ISNULL(TongThuNhap, 0)) FROM #l WHERE DaNhan = 1) LuongDaNhan,
           (SELECT SUM(ThanhTien) FROM #t) ThuongKeHoach,
           (SELECT SUM(CASE WHEN TrangThai = 2 THEN ThanhTien ELSE DaTamUng END) FROM #t) ThuongDaNhan,
           (SELECT SUM(DaTamUng) FROM #t) ThuongDaTamUng,
           (SELECT SUM(ThanhTien) - SUM(CASE WHEN TrangThai = 2 THEN ThanhTien ELSE DaTamUng END) FROM #t) ThuongConLai,
           (SELECT LTRIM(CONCAT(HoLot, N' ', Ten)) FROM dbo.TAIKHOAN WHERE Id = @iTaiKhoanId) HoTen, @iNam Nam;
    SELECT * FROM #l ORDER BY Thang;
    SELECT MaDuAn, TenDuAn, VaiTro, LaQuanLy, TrangThai, ThanhTien, DaTamUng, ThanhTien - DaTamUng ConLai, DuAnId FROM #t ORDER BY LaQuanLy, ThanhTien DESC;
END

GO
/* mức phức tạp mặc định theo vai trò / chức danh (mẫu: triển khai 2 · tester 3 · coder 4 · kt 4) */
CREATE OR ALTER FUNCTION dbo.fn_DUAN_MucPhucTapMacDinh (@VaiTro NVARCHAR(200))
RETURNS DECIMAL(6, 2)
AS
BEGIN
    RETURN CASE WHEN @VaiTro LIKE N'%lập trình%' OR @VaiTro LIKE N'%coder%' OR @VaiTro LIKE N'%dev%' THEN 4
                WHEN @VaiTro LIKE N'%kỹ thuật%' OR @VaiTro LIKE N'%kế toán%' OR @VaiTro = N'kt' THEN 4
                WHEN @VaiTro LIKE N'%kiểm thử%' OR @VaiTro LIKE N'%test%' THEN 3
                WHEN @VaiTro LIKE N'%triển khai%' THEN 2
                ELSE 3 END;
END
GO
