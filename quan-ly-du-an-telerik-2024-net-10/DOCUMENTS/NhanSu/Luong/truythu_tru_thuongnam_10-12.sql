/* =====================================================================================================================
   10/12/2026 — TRỪ TRUY THU CUỐI NĂM VÀO THƯỞNG CUỐI NĂM (chủ dự án «Làm tiếp phần thu thực tế trừ vào thưởng cuối năm»).
   - sp_THUONGNAM_Tinh (bản gốc phase20, DEV = PROD md5 1939CF33) + khoản truy thu ceo đã duyệt (HR_TRUYTHU_CUOINAM TrangThai 2):
     kết quả 1 thêm cột TruyThu · TruThuong · ThucNhan · ConNo (người có truy thu mà không có thưởng vẫn hiện);
     kết quả 3 mới: số dòng / tiền truy thu chưa ceo duyệt. Chốt thưởng (@iChot = 1) → ghi DaThu / ThuQua = 'THUONGNAM' theo tháng
     (sớm trước) + lịch sử TRU_THUONG; dòng truy thu đã trừ bị khoá ở sp_HR_TruyThu_CuoiNam (51958). Bảng lương không đổi.
   - Cần chạy TRƯỚC: truythu_cuoinam_kpi_10-12.sql bản 4 (cột DaThu / ThuQua / NgayThu / NguoiThu / DaTruThuong).
   Đã chạy: DEV 10/12/2026 (thử: thưởng 3tr / truy thu 5tr → trừ 3tr, nợ 2tr, trừ tháng sớm trước; dòng đã trừ khoá SUA/TRALAI/PHUCHOI; dữ liệu thử đã xoá). PROD 10/12/2026 ✓ (chủ dự án «Chạy PROD»; md5 F466B7CC khớp DEV; chỉ đọc thử, không ghi dữ liệu) (chờ «chạy PROD»).
   Bản 7 (10/12, khuyến khích chuyên cần — chủ dự án chọn «Thưởng chuyên cần cả năm»): người không phải ceo, có ≥ ChuyenCanSoThangToiThieu (mặc định 6)
     tháng đã hết có bảng công (HR_CONG_THANG), còn bảng công tháng gần nhất và MỌI tháng 0 ngày vắng (V) đã xác nhận → cộng ThuongChuyenCan
     (HT_CAUHINH_CHUNG «TRUYTHU_CUOINAM», mặc định 0 = chưa bật, chỉ ceo đặt) vào thưởng cuối năm. Kết quả 1 thêm ThuongChuyenCan, ThucNhan cộng vào;
     lưu / chốt ghi HR_THUONGNAM_CHUYENCAN (TrangThai 1 khi chốt; đã chốt thì đọc lại số đã chốt). DEV 10/12/2026 ✓, PROD 10/12/2026 ✓ (md5 2F2775FC khớp DEV). Sao lưu PROD trước khi chạy: _bk_<SP>_PROD_truoc_nhacnho_ban6-7_20261210.sql (cùng thư mục).
   Phục hồi: chạy lại định nghĩa gốc trong _bk_sp_THUONGNAM_Tinh_truoc_truythu_20261210.sql (cùng thư mục).
   ===================================================================================================================== */
IF OBJECT_ID('dbo.HR_THUONGNAM_CHUYENCAN') IS NULL
CREATE TABLE dbo.HR_THUONGNAM_CHUYENCAN (
    Id int IDENTITY(1,1) NOT NULL CONSTRAINT PK_HR_THUONGNAM_CHUYENCAN PRIMARY KEY,
    Nam int NOT NULL, TaiKhoanId uniqueidentifier NOT NULL, SoThang int NOT NULL, SoTien decimal(18,0) NOT NULL,
    TrangThai tinyint NOT NULL DEFAULT 0,          -- 0 tính thử / lưu · 1 đã chốt cùng thưởng năm
    NgayTao datetime NOT NULL DEFAULT GETDATE(), NguoiTao nvarchar(256) NULL
);
GO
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
