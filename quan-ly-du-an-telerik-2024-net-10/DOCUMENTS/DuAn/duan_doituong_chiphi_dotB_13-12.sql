/* =====================================================================================================================
   13/12/2026 — ĐỐI TƯỢNG CHI PHÍ — Đợt B (chủ dự án «Đợt B» 13/12, sau Đợt A duan_doituong_chiphi_dotA_13-12.sql)
   Đưa việc chung về hợp đồng NGAY tại nơi nhân viên làm việc, không đợi Kế toán dọn cuối tháng:
   · dtc-toi   {Tu, Den}  việc chung CHƯA GÁN của tôi + của nhân viên tôi quản lý (đếm, giờ, số có gợi ý) — ô đếm trên dải «Việc của tôi còn»
                           và cảnh báo trong hộp «Nộp tuần» (cảnh báo, KHÔNG chặn nộp).
   · dtc-viec  {Id}       sau khi lưu một việc (sự kiện sb:qlcvDaLuu): việc ở dự án chung, có giờ, chưa gán, mình được gán → tính gợi ý
                           riêng việc đó (dùng lại dtc-goiy của Đợt A trong khoảng ngày của việc) → thẻ nhỏ «Gán về …?».
   · sp_DUAN_DoiTuongCP_Nen (job NhacVanHanh): việc chung mới (35 ngày) chưa có gợi ý → tính gợi ý; thứ Hai sau 8 giờ chuông cho người
                           có ≥ 4 giờ việc chung chưa gán trong 4 tuần qua (một lần / tuần, link mở hàng chờ ?sbdtc=1).
   Thủ tục Đợt A (sp_DUAN_DoiTuongCP) KHÔNG đổi — BE chuyển dtc-toi / dtc-viec sang sp_DUAN_DoiTuongCP_CaNhan.
   Không đổi DuAnId / giờ / KPI / lương; gán vẫn qua dtc-gan (lịch sử + hoàn tác).
   Chạy: DEV + PROD 13/12/2026 (md5 sp_DUAN_DoiTuongCP_CaNhan C604032F, sp_DUAN_DoiTuongCP_Nen 8C47AB51 khớp; PROD chạy thử job 2,1 s → 116 gợi ý cho việc chung 35 ngày, chưa gán việc nào).
   Phục hồi: DROP PROCEDURE dbo.sp_DUAN_DoiTuongCP_CaNhan; DROP PROCEDURE dbo.sp_DUAN_DoiTuongCP_Nen;
             (chuông đã gửi: DUAN_THONGBAO_NHACVIEC NguoiTao 'he-thong:nhacbs-doituongcp').
   ===================================================================================================================== */
SET NOCOUNT ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_DoiTuongCP_CaNhan
    @iLenh  VARCHAR(30),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, ''))), @kq NVARCHAR(MAX), @bg DATETIME = GETDATE();
    DECLARE @me UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    IF @me IS NULL THROW 52801, N'Chưa đăng nhập.', 1;
    SET @iJson = CASE WHEN ISJSON(ISNULL(NULLIF(@iJson, ''), '{}')) = 1 THEN ISNULL(NULLIF(@iJson, ''), '{}') ELSE '{}' END;
    DECLARE @laCeo BIT = CASE WHEN @u = 'ceo' OR ISNULL(dbo.fn_HT_LaCeo(@u), 0) = 1 THEN 1 ELSE 0 END;
    DECLARE @ganTat BIT = CASE WHEN @laCeo = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'duan_doituongchiphicontroller') & 4 = 4 THEN 1 ELSE 0 END;

    /* dự án giỏ chung = nội bộ chưa gắn trung tâm (như Đợt A) */
    DECLARE @gio TABLE (DuAnId UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT @gio SELECT q.DuAnId FROM dbo.DUAN_QUANTRI_CO q WHERE q.LaNoiBo = 1 AND q.TrungTamMa IS NULL;

    /* nhân viên tôi quản lý trực tiếp */
    DECLARE @nv TABLE (UserName NVARCHAR(256) PRIMARY KEY);
    INSERT @nv SELECT DISTINCT a.UserName FROM dbo.TAIKHOAN a
    WHERE ISNULL(a.IsDeleted, 0) = 0 AND a.Id <> @me
      AND (a.NguoiQuanLyId = @me OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_NGUOIQUANLY q WHERE q.TaiKhoanId = a.Id AND q.NguoiQuanLyId = @me AND ISNULL(q.IsDeleted, 0) = 0));

    /* ===================== việc chung chưa gán của tôi / nhân viên tôi ===================== */
    IF @iLenh = 'dtc-toi'
    BEGIN
        DECLARE @tu DATE = TRY_CAST(JSON_VALUE(@iJson, '$.Tu') AS DATE), @den DATE = TRY_CAST(JSON_VALUE(@iJson, '$.Den') AS DATE);
        IF @tu IS NULL SET @tu = DATEFROMPARTS(YEAR(@bg), 1, 1);
        IF @den IS NULL SET @den = CAST(@bg AS DATE);
        ;WITH v AS (
            SELECT cv.Id, NguoiTao = MAX(ct.NguoiTao), Gio = SUM(ct.SoGioCong)
            FROM dbo.DUAN_QUANLYCONGVIEC cv
            JOIN @gio g ON g.DuAnId = cv.DuAnId
            JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET ct ON ct.CongViecId = cv.Id AND ISNULL(ct.IsDeleted, 0) = 0 AND ISNULL(ct.SoGioCong, 0) > 0
                 AND ct.NgayHoanThanh >= @tu AND ct.NgayHoanThanh < DATEADD(DAY, 1, @den)
            WHERE ISNULL(cv.IsDeleted, 0) = 0
              AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_DOITUONG d WHERE d.CongViecId = cv.Id)
            GROUP BY cv.Id
        ), x AS (
            SELECT v.*, LaToi = CASE WHEN v.NguoiTao = @u THEN 1 ELSE 0 END,
                   CoGy = CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_DOITUONG_GOIY gy WHERE gy.CongViecId = v.Id) THEN 1 ELSE 0 END
            FROM v WHERE v.NguoiTao = @u OR v.NguoiTao IN (SELECT UserName FROM @nv))
        SELECT @kq = (SELECT Tu = @tu, Den = @den,
            Toi = JSON_QUERY((SELECT ISNULL(SUM(LaToi), 0) SoViec, CAST(ISNULL(SUM(CASE WHEN LaToi = 1 THEN Gio END), 0) AS DECIMAL(12,1)) Gio,
                                     ISNULL(SUM(CASE WHEN LaToi = 1 THEN CoGy END), 0) GoiY FROM x FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
            NhanVien = JSON_QUERY((SELECT ISNULL(SUM(1 - LaToi), 0) SoViec, CAST(ISNULL(SUM(CASE WHEN LaToi = 0 THEN Gio END), 0) AS DECIMAL(12,1)) Gio,
                                          COUNT(DISTINCT CASE WHEN LaToi = 0 THEN NguoiTao END) SoNguoi FROM x FOR JSON PATH, WITHOUT_ARRAY_WRAPPER))
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        SELECT @kq; RETURN;
    END

    /* ===================== một việc vừa lưu: có cần gán không + gợi ý ===================== */
    IF @iLenh = 'dtc-viec'
    BEGIN
        DECLARE @id UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS UNIQUEIDENTIFIER);
        DECLARE @da UNIQUEIDENTIFIER, @ten NVARCHAR(1000), @nguoi NVARCHAR(256), @gioV DECIMAL(12,2), @d1 DATE, @d2 DATE;
        SELECT @da = cv.DuAnId, @ten = cv.TenCongViec FROM dbo.DUAN_QUANLYCONGVIEC cv WHERE cv.Id = @id AND ISNULL(cv.IsDeleted, 0) = 0;
        IF @da IS NULL OR NOT EXISTS (SELECT 1 FROM @gio WHERE DuAnId = @da) OR EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_DOITUONG d WHERE d.CongViecId = @id)
        BEGIN SELECT '{"Can":0}'; RETURN; END
        SELECT @nguoi = MAX(ct.NguoiTao), @gioV = SUM(ct.SoGioCong), @d1 = MIN(CAST(ct.NgayHoanThanh AS DATE)), @d2 = MAX(CAST(ct.NgayHoanThanh AS DATE))
        FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct WHERE ct.CongViecId = @id AND ISNULL(ct.IsDeleted, 0) = 0 AND ISNULL(ct.SoGioCong, 0) > 0;
        /* chưa có giờ → chưa phải chi phí, chưa hỏi; mình phải là người khai / quản lý trực tiếp / có quyền gán */
        IF ISNULL(@gioV, 0) <= 0 OR NOT (@ganTat = 1 OR @nguoi = @u OR @nguoi IN (SELECT UserName FROM @nv))
        BEGIN SELECT '{"Can":0}'; RETURN; END
        /* tính gợi ý trong khoảng ngày của việc (thủ tục Đợt A, phạm vi theo người đang lưu) */
        DECLARE @kqGy TABLE (J NVARCHAR(MAX));
        DECLARE @jGy NVARCHAR(200) = (SELECT @d1 Tu, @d2 Den FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        IF NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_DOITUONG_GOIY WHERE CongViecId = @id AND NgayTinh > DATEADD(HOUR, -1, @bg))
            INSERT @kqGy EXEC dbo.sp_DUAN_DoiTuongCP @iLenh = 'dtc-goiy', @iJson = @jGy, @iNguoi = @u;
        SELECT @kq = (SELECT Can = 1, Id = CAST(@id AS VARCHAR(36)), TenCongViec = @ten, DuAnChung = (SELECT MaDuAn FROM dbo.DUAN_QUANLYDUAN WHERE Id = @da),
                             NguoiTao = @nguoi, Gio = CAST(@gioV AS DECIMAL(12,1)), Tu = @d1, Den = @d2,
                             GoiY = JSON_QUERY((SELECT CAST(gy.DuAnId AS VARCHAR(36)) DuAnId, d.MaDuAn, d.TenDuAn, gy.TrungTamMa, t.TenGoi TenTrungTam, gy.DoTinCay, gy.LyDo
                                                FROM dbo.DUAN_CONGVIEC_DOITUONG_GOIY gy
                                                LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = gy.DuAnId
                                                LEFT JOIN dbo.DM_DUAN_TRUNGTAM t ON t.Ma = gy.TrungTamMa
                                                WHERE gy.CongViecId = @id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES))
                      FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        SELECT @kq; RETURN;
    END;

    THROW 52811, N'Lệnh không hợp lệ.', 1;
END
GO
/* ---------- job nền (NhacVanHanh): gợi ý cho việc chung mới + chuông thứ Hai ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_DoiTuongCP_Nen
AS
BEGIN
    SET NOCOUNT ON;
    IF OBJECT_ID('dbo.DUAN_CONGVIEC_DOITUONG_GOIY') IS NULL RETURN;
    DECLARE @bg DATETIME = GETDATE(), @homNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @tu35 DATE = DATEADD(DAY, -35, @homNay);
    DECLARE @gio TABLE (DuAnId UNIQUEIDENTIFIER PRIMARY KEY);
    INSERT @gio SELECT q.DuAnId FROM dbo.DUAN_QUANTRI_CO q WHERE q.LaNoiBo = 1 AND q.TrungTamMa IS NULL;
    IF NOT EXISTS (SELECT 1 FROM @gio) RETURN;

    /* 1) việc chung có giờ trong 35 ngày, chưa gán, chưa có gợi ý → tính gợi ý (thủ tục Đợt A, quyền ceo = mọi việc) */
    IF EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC cv JOIN @gio g ON g.DuAnId = cv.DuAnId
               JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET ct ON ct.CongViecId = cv.Id AND ISNULL(ct.IsDeleted, 0) = 0 AND ISNULL(ct.SoGioCong, 0) > 0 AND ct.NgayHoanThanh >= @tu35
               WHERE ISNULL(cv.IsDeleted, 0) = 0
                 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_DOITUONG d WHERE d.CongViecId = cv.Id)
                 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_DOITUONG_GOIY y WHERE y.CongViecId = cv.Id))
       AND EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0)
    BEGIN
        DECLARE @kq TABLE (J NVARCHAR(MAX));
        DECLARE @j NVARCHAR(200) = (SELECT @tu35 Tu, @homNay Den FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        BEGIN TRY
            INSERT @kq EXEC dbo.sp_DUAN_DoiTuongCP @iLenh = 'dtc-goiy', @iJson = @j, @iNguoi = 'ceo';
        END TRY
        BEGIN CATCH
            IF XACT_STATE() <> 0 ROLLBACK;
        END CATCH
    END

    /* 2) thứ Hai sau 8 giờ: chuông cho người có ≥ 4 giờ việc chung chưa gán trong 4 tuần qua */
    IF DATEDIFF(DAY, '19000101', @homNay) % 7 <> 0 OR DATEPART(HOUR, @bg) < 8 RETURN;
    DECLARE @tu4 DATE = DATEADD(WEEK, -4, @homNay);
    ;WITH v AS (
        SELECT cv.Id, NguoiTao = MAX(ct.NguoiTao), Gio = SUM(ct.SoGioCong),
               CoGy = MAX(CASE WHEN y.CongViecId IS NOT NULL THEN 1 ELSE 0 END)
        FROM dbo.DUAN_QUANLYCONGVIEC cv
        JOIN @gio g ON g.DuAnId = cv.DuAnId
        JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET ct ON ct.CongViecId = cv.Id AND ISNULL(ct.IsDeleted, 0) = 0 AND ISNULL(ct.SoGioCong, 0) > 0
             AND ct.NgayHoanThanh >= @tu4 AND ct.NgayHoanThanh < @homNay
        LEFT JOIN dbo.DUAN_CONGVIEC_DOITUONG_GOIY y ON y.CongViecId = cv.Id
        WHERE ISNULL(cv.IsDeleted, 0) = 0 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_CONGVIEC_DOITUONG d WHERE d.CongViecId = cv.Id)
        GROUP BY cv.Id
    ), n AS (SELECT a.Id UserId, COUNT(*) SoViec, SUM(v.Gio) Gio, SUM(v.CoGy) SoGy
             FROM v JOIN dbo.TAIKHOAN a ON a.UserName = v.NguoiTao AND ISNULL(a.IsDeleted, 0) = 0
             GROUP BY a.Id HAVING SUM(v.Gio) >= 4)
    SELECT n.UserId, CONCAT(n.SoViec, N' việc chung chưa gán hợp đồng') TieuDe,
           CONCAT(FORMAT(n.Gio, '0.#'), N' giờ trong 4 tuần qua ở dự án chung chưa rõ thuộc hợp đồng nào', CASE WHEN n.SoGy > 0 THEN CONCAT(N' — ', n.SoGy, N' việc đã có gợi ý, bấm áp là xong') ELSE N'' END, N'.') Nd,
           N'/QuanLyCongViec/Index?sbdtc=1' Url, 'info' MucDo, N'DTC|' + CONVERT(varchar(10), @homNay, 23) Khoa
    INTO #NhacGui FROM n;
    IF EXISTS (SELECT 1 FROM #NhacGui)
    BEGIN
        DECLARE @sc TABLE (SoChuong int);
        INSERT @sc EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'doituongcp', @iLoaiNhac = N'NHAC';
    END
END
GO
