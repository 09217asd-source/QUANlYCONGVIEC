/* =====================================================================================================
   P1-A «Nộp tuần · duyệt tuần» (đề xuất QLCV 13/12/2026, chủ dự án chọn P1-A; chạy SONG SONG duyệt giờ từng dòng)
   - Nhân viên «Nộp tuần» các dòng giờ đã khai (DUAN_QUANLYCONGVIEC_CHITIET, NguoiTao = người khai, theo NgayHoanThanh).
     Không nộp thì tuần đã qua (trước Thứ Hai tuần này) tự coi là đã nộp — không cần job, không siết.
   - Người duyệt thấy mỗi người × tuần một dòng, «Duyệt tuần» = gọi NGUYÊN dbo.sp_DUAN_GIOCONG_Duyet cho mọi dòng chờ của tuần đó
     mà mình được duyệt (cùng quy tắc màn Duyệt giờ công: ceo · chủ trì dự án · người kiểm tra việc · người quản lý; không tự duyệt;
     dòng đã vào đợt thanh toán bỏ qua). «Trả lại» = DuyetGio 2 + lý do cho các dòng đó. Duyệt từng dòng ở màn cũ vẫn dùng như trước.
   - CV_TUAN_NOP: trạng thái tuần (NOP / DUYET / TRALAI) + CV_TUAN_NOP_LS lịch sử.
   - dbo.sp_CV_TuanNop @iLenh, @iJson, @iNguoi (3 tham số, BE api/chamcongnhanvien/chamnhanh-tn-*, trả một chuỗi JSON):
       tn-toi {Tuan?}           tuần của tôi (8 tuần) + dòng của tuần chọn
       tn-nop {Tuan}            nộp tuần (tuần hiện tại / đã qua); nộp lại thì dòng bị trả lại về chờ duyệt
       tn-cho {}                người × tuần có dòng chờ mà tôi được duyệt (8 tuần, đã nộp hoặc tuần đã qua)
       tn-ct  {TkId, Tuan}      dòng của một người × tuần + được duyệt hay không
       tn-duyet / tn-tralai {TkId, Tuan, LyDo}
   Bản 2 (chuông trả lại + chuông thứ Hai người duyệt, sp_CV_TuanNop_NhacTuan): DEV + PROD 13/12/2026 (md5 sp_CV_TuanNop 1FA18829, sp_CV_TuanNop_NhacTuan 428150AB khớp).
   Bản 1 chạy: DEV 13/12/2026 · PROD 13/12/2026 (md5 sp_CV_TuanNop 91BC7069 khớp; sp_DUAN_GIOCONG_Duyet hai bên cùng D17BA6EC; chỉ tạo đối tượng mới, chưa đổi dòng giờ nào).
   Phục hồi: DROP PROCEDURE dbo.sp_CV_TuanNop_NhacTuan; DROP PROCEDURE dbo.sp_CV_TuanNop; DROP TABLE dbo.CV_TUAN_NOP_LS; DROP TABLE dbo.CV_TUAN_NOP;
             (dòng giờ đã duyệt qua tuần: CV_TUAN_NOP_LS ghi danh sách Id — bỏ duyệt bằng sp_DUAN_GIOCONG_Duyet @iDuyet = 0 nếu cần)
   ===================================================================================================== */
IF OBJECT_ID('dbo.CV_TUAN_NOP') IS NULL
CREATE TABLE dbo.CV_TUAN_NOP (
    TaiKhoanId uniqueidentifier NOT NULL, Tuan date NOT NULL, TrangThai varchar(10) NOT NULL,
    NgayNop datetime NULL, NguoiNop varchar(256) NULL, NgayDuyet datetime NULL, NguoiDuyet varchar(256) NULL, LyDo nvarchar(500) NULL,
    CONSTRAINT PK_CV_TUAN_NOP PRIMARY KEY (TaiKhoanId, Tuan));
GO
IF OBJECT_ID('dbo.CV_TUAN_NOP_LS') IS NULL
CREATE TABLE dbo.CV_TUAN_NOP_LS (
    Id bigint IDENTITY(1, 1) NOT NULL CONSTRAINT PK_CV_TUAN_NOP_LS PRIMARY KEY, TaiKhoanId uniqueidentifier NOT NULL, Tuan date NOT NULL,
    ThaoTac varchar(10) NOT NULL, SoDong int NULL, SoGio decimal(9, 2) NULL, LyDo nvarchar(500) NULL, Ids nvarchar(max) NULL,
    Nguoi varchar(256) NOT NULL, Ngay datetime NOT NULL CONSTRAINT DF_CV_TUAN_NOP_LS_Ngay DEFAULT GETDATE());
GO
CREATE OR ALTER PROCEDURE dbo.sp_CV_TuanNop
    @iLenh varchar(30), @iJson nvarchar(max) = NULL, @iNguoi nvarchar(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @j nvarchar(max) = ISNULL(NULLIF(@iJson, N''), N'{}');
    IF ISJSON(@j) = 0 THROW 52701, N'Dữ liệu gửi lên không hợp lệ.', 1;
    DECLARE @u varchar(256) = LTRIM(RTRIM(ISNULL(@iNguoi, N'')));
    DECLARE @me uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    IF @me IS NULL THROW 52702, N'Cần đăng nhập tài khoản.', 1;
    DECLARE @ceo bit = CASE WHEN LOWER(@u) = 'ceo' THEN 1 ELSE 0 END;
    DECLARE @homNay date = CAST(GETDATE() AS date);
    DECLARE @tuanNay date = DATEADD(DAY, -(DATEDIFF(DAY, '19000101', @homNay) % 7), @homNay);   -- Thứ Hai tuần này (01/01/1900 là Thứ Hai)
    DECLARE @tu8 date = DATEADD(WEEK, -7, @tuanNay);
    DECLARE @tuan date = TRY_CAST(JSON_VALUE(@j, '$.Tuan') AS date);
    IF @tuan IS NOT NULL SET @tuan = DATEADD(DAY, -(DATEDIFF(DAY, '19000101', @tuan) % 7), @tuan);
    DECLARE @kq nvarchar(max);

    /* ---------- tuần của tôi ---------- */
    IF @iLenh = 'tn-toi'
    BEGIN
        SET @tuan = ISNULL(@tuan, @tuanNay);
        ;WITH d AS (
            SELECT DATEADD(DAY, -(DATEDIFF(DAY, '19000101', CAST(CT.NgayHoanThanh AS date)) % 7), CAST(CT.NgayHoanThanh AS date)) Tuan,
                   CAST(ISNULL(CT.SoGioCong, 0) AS decimal(9, 2)) Gio, ISNULL(CT.DuyetGio, 0) DuyetGio
            FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = CT.CongViecId AND ISNULL(CV.IsDeleted, 0) = 0
            WHERE CT.NguoiTao = @u AND ISNULL(CT.IsDeleted, 0) = 0 AND ISNULL(CT.SoGioCong, 0) > 0
              AND CT.NgayHoanThanh >= @tu8 AND CT.NgayHoanThanh < DATEADD(DAY, 7, @tuanNay))
        , w AS (SELECT DATEADD(WEEK, n, @tu8) Tuan FROM (VALUES (0), (1), (2), (3), (4), (5), (6), (7)) v(n))
        SELECT @kq = (SELECT
            (SELECT w.Tuan, COUNT(d.Gio) SoDong, ISNULL(SUM(d.Gio), 0) Gio,
                    SUM(CASE WHEN d.DuyetGio = 1 THEN 1 ELSE 0 END) DaDuyet, SUM(CASE WHEN d.DuyetGio = 0 THEN 1 ELSE 0 END) ChoDuyet,
                    SUM(CASE WHEN d.DuyetGio = 2 THEN 1 ELSE 0 END) TraLai,
                    ISNULL(n.TrangThai, CASE WHEN w.Tuan < @tuanNay AND COUNT(d.Gio) > 0 THEN 'TUDONG' END) TrangThai,
                    n.NgayNop, n.NguoiDuyet, n.NgayDuyet, n.LyDo, CASE WHEN w.Tuan = @tuanNay THEN 1 ELSE 0 END LaTuanNay
             FROM w LEFT JOIN d ON d.Tuan = w.Tuan
             LEFT JOIN dbo.CV_TUAN_NOP n ON n.TaiKhoanId = @me AND n.Tuan = w.Tuan
             GROUP BY w.Tuan, n.TrangThai, n.NgayNop, n.NguoiDuyet, n.NgayDuyet, n.LyDo
             ORDER BY w.Tuan DESC FOR JSON PATH, INCLUDE_NULL_VALUES) Tuans,
            (SELECT CT.Id, CAST(CT.NgayHoanThanh AS date) Ngay, CV.Id CongViecId, CV.TenCongViec, CT.TenCongViecCon, DA.MaDuAn,
                    CAST(ISNULL(CT.SoGioCong, 0) AS decimal(9, 2)) Gio, CAST(ISNULL(CT.IsOT, 0) AS bit) IsOT, ISNULL(CT.DuyetGio, 0) DuyetGio, CT.LyDoTraGio
             FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = CT.CongViecId AND ISNULL(CV.IsDeleted, 0) = 0
             LEFT JOIN dbo.DUAN_QUANLYDUAN DA ON DA.Id = CV.DuAnId
             WHERE CT.NguoiTao = @u AND ISNULL(CT.IsDeleted, 0) = 0 AND ISNULL(CT.SoGioCong, 0) > 0
               AND CT.NgayHoanThanh >= @tuan AND CT.NgayHoanThanh < DATEADD(DAY, 7, @tuan)
             ORDER BY CT.NgayHoanThanh, CV.TenCongViec FOR JSON PATH, INCLUDE_NULL_VALUES) Dong,
            @tuan Tuan, @tuanNay TuanNay
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES);
        SELECT @kq; RETURN;
    END

    /* ---------- nộp tuần ---------- */
    IF @iLenh = 'tn-nop'
    BEGIN
        IF @tuan IS NULL THROW 52703, N'Chọn tuần cần nộp.', 1;
        IF @tuan > @tuanNay THROW 52704, N'Chưa tới tuần này — chỉ nộp tuần hiện tại hoặc tuần đã qua.', 1;
        DECLARE @tt varchar(10) = (SELECT TrangThai FROM dbo.CV_TUAN_NOP WHERE TaiKhoanId = @me AND Tuan = @tuan);
        IF @tt = 'DUYET' THROW 52705, N'Tuần này đã được duyệt.', 1;
        DECLARE @sd int, @sg decimal(9, 2);
        SELECT @sd = COUNT(*), @sg = SUM(CAST(ISNULL(CT.SoGioCong, 0) AS decimal(9, 2)))
        FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = CT.CongViecId AND ISNULL(CV.IsDeleted, 0) = 0
        WHERE CT.NguoiTao = @u AND ISNULL(CT.IsDeleted, 0) = 0 AND ISNULL(CT.SoGioCong, 0) > 0 AND CT.NgayHoanThanh >= @tuan AND CT.NgayHoanThanh < DATEADD(DAY, 7, @tuan);
        IF ISNULL(@sd, 0) = 0 THROW 52706, N'Tuần này chưa có dòng giờ nào để nộp.', 1;
        BEGIN TRAN;
        /* nộp lại sau khi bị trả lại: dòng «trả lại» (DuyetGio 2) của chính mình trong tuần về chờ duyệt (0), lý do cũ giữ trong lịch sử */
        DECLARE @idsTl nvarchar(max) = (SELECT STRING_AGG(CAST(CT.Id AS nvarchar(max)), ',') FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT
            WHERE CT.NguoiTao = @u AND ISNULL(CT.IsDeleted, 0) = 0 AND CT.DuyetGio = 2 AND CT.NgayHoanThanh >= @tuan AND CT.NgayHoanThanh < DATEADD(DAY, 7, @tuan));
        IF @idsTl IS NOT NULL
            UPDATE dbo.DUAN_QUANLYCONGVIEC_CHITIET SET DuyetGio = 0, NguoiDuyetGio = NULL, NgayDuyetGio = NULL
            WHERE NguoiTao = @u AND ISNULL(IsDeleted, 0) = 0 AND DuyetGio = 2 AND NgayHoanThanh >= @tuan AND NgayHoanThanh < DATEADD(DAY, 7, @tuan);
        IF @tt IS NULL INSERT dbo.CV_TUAN_NOP (TaiKhoanId, Tuan, TrangThai, NgayNop, NguoiNop) VALUES (@me, @tuan, 'NOP', GETDATE(), @u);
        ELSE UPDATE dbo.CV_TUAN_NOP SET TrangThai = 'NOP', NgayNop = GETDATE(), NguoiNop = @u, LyDo = NULL WHERE TaiKhoanId = @me AND Tuan = @tuan;
        INSERT dbo.CV_TUAN_NOP_LS (TaiKhoanId, Tuan, ThaoTac, SoDong, SoGio, Ids, Nguoi) VALUES (@me, @tuan, 'NOP', @sd, @sg, @idsTl, @u);   -- Ids = dòng trả lại được đưa về chờ duyệt
        COMMIT;
        SELECT @kq = (SELECT @tuan Tuan, @sd SoDong, @sg Gio FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        SELECT @kq; RETURN;
    END

    /* ---------- người quản lý trực tiếp (như sp_DUAN_GIOCONG_Duyet) ---------- */
    DECLARE @QL TABLE (TaiKhoanId uniqueidentifier PRIMARY KEY);
    INSERT @QL SELECT DISTINCT TaiKhoanId FROM dbo.TAIKHOAN_NGUOIQUANLY WHERE NguoiQuanLyId = @me AND ISNULL(IsDeleted, 0) = 0 AND TaiKhoanId IS NOT NULL;

    /* dòng giờ trong 8 tuần + quyền duyệt từng dòng (cùng điều kiện màn Duyệt giờ công) */
    DECLARE @dong TABLE (Id uniqueidentifier PRIMARY KEY, TkId uniqueidentifier, Tuan date, Gio decimal(9, 2), DuyetGio tinyint, DuocDuyet bit, DotTT bit);
    DECLARE @tk uniqueidentifier = TRY_CAST(JSON_VALUE(@j, '$.TkId') AS uniqueidentifier);
    IF @iLenh IN ('tn-ct', 'tn-duyet', 'tn-tralai') AND (@tk IS NULL OR @tuan IS NULL) THROW 52707, N'Thiếu người hoặc tuần.', 1;
    IF @iLenh NOT IN ('tn-cho', 'tn-ct', 'tn-duyet', 'tn-tralai') THROW 52709, N'Lệnh nộp / duyệt tuần không hợp lệ.', 1;

    INSERT @dong
    SELECT CT.Id, NG.Id, DATEADD(DAY, -(DATEDIFF(DAY, '19000101', CAST(CT.NgayHoanThanh AS date)) % 7), CAST(CT.NgayHoanThanh AS date)),
           CAST(ISNULL(CT.SoGioCong, 0) AS decimal(9, 2)), ISNULL(CT.DuyetGio, 0),
           CASE WHEN @ceo = 1 OR (CT.NguoiTao <> @u AND (DA.NguoiChuTriId = @me OR CV.NguoiKiemTraId = @me OR NG.NguoiQuanLyId = @me
                     OR EXISTS (SELECT 1 FROM @QL q WHERE q.TaiKhoanId = NG.Id))) THEN 1 ELSE 0 END,
           CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN D WHERE D.Id = CT.DotThanhToanId AND D.IsDeleted = 0) THEN 1 ELSE 0 END
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT
    JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = CT.CongViecId AND ISNULL(CV.IsDeleted, 0) = 0
    JOIN dbo.TAIKHOAN NG ON NG.UserName = CT.NguoiTao AND ISNULL(NG.IsDeleted, 0) = 0
    LEFT JOIN dbo.DUAN_QUANLYDUAN DA ON DA.Id = CV.DuAnId
    WHERE ISNULL(CT.IsDeleted, 0) = 0 AND ISNULL(CT.SoGioCong, 0) > 0
      AND (CASE WHEN @iLenh = 'tn-cho' THEN 1 WHEN NG.Id = @tk THEN 1 ELSE 0 END) = 1
      AND CT.NgayHoanThanh >= CASE WHEN @iLenh = 'tn-cho' THEN @tu8 ELSE @tuan END
      AND CT.NgayHoanThanh < CASE WHEN @iLenh = 'tn-cho' THEN DATEADD(DAY, 7, @tuanNay) ELSE DATEADD(DAY, 7, @tuan) END
      AND (@iLenh <> 'tn-cho' OR CT.NguoiTao <> @u);

    IF @iLenh = 'tn-cho'
    BEGIN
        SELECT @kq = (SELECT g.TkId, LTRIM(RTRIM(ISNULL(t.HoLot, '') + ' ' + ISNULL(t.Ten, ''))) HoTen, t.UserName, g.Tuan,
                g.SoDong, g.Gio, g.ChoDuyet, g.GioCho, g.DuocDuyet, g.GioDuocDuyet, g.TraLai,
                ISNULL(n.TrangThai, CASE WHEN g.Tuan < @tuanNay THEN 'TUDONG' END) TrangThai, n.NgayNop
            FROM (SELECT TkId, Tuan, COUNT(*) SoDong, SUM(Gio) Gio,
                         SUM(CASE WHEN DuyetGio = 0 THEN 1 ELSE 0 END) ChoDuyet, SUM(CASE WHEN DuyetGio = 0 THEN Gio ELSE 0 END) GioCho,
                         SUM(CASE WHEN DuyetGio = 0 AND DuocDuyet = 1 AND DotTT = 0 THEN 1 ELSE 0 END) DuocDuyet,
                         SUM(CASE WHEN DuyetGio = 0 AND DuocDuyet = 1 AND DotTT = 0 THEN Gio ELSE 0 END) GioDuocDuyet,
                         SUM(CASE WHEN DuyetGio = 2 THEN 1 ELSE 0 END) TraLai
                  FROM @dong GROUP BY TkId, Tuan) g
            JOIN dbo.TAIKHOAN t ON t.Id = g.TkId
            LEFT JOIN dbo.CV_TUAN_NOP n ON n.TaiKhoanId = g.TkId AND n.Tuan = g.Tuan
            WHERE g.DuocDuyet > 0 AND (n.TrangThai = 'NOP' OR g.Tuan < @tuanNay)
            ORDER BY g.Tuan, HoTen FOR JSON PATH, INCLUDE_NULL_VALUES);
        SELECT ISNULL(@kq, N'[]'); RETURN;
    END

    IF @iLenh = 'tn-ct'
    BEGIN
        SELECT @kq = (SELECT CT.Id, CAST(CT.NgayHoanThanh AS date) Ngay, CV.TenCongViec, CT.TenCongViecCon, DA.MaDuAn,
                d.Gio, CAST(ISNULL(CT.IsOT, 0) AS bit) IsOT, d.DuyetGio, CT.LyDoTraGio, d.DuocDuyet, d.DotTT
            FROM @dong d JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET CT ON CT.Id = d.Id
            JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = CT.CongViecId LEFT JOIN dbo.DUAN_QUANLYDUAN DA ON DA.Id = CV.DuAnId
            WHERE d.DuocDuyet = 1 OR @tk = @me
            ORDER BY CT.NgayHoanThanh, CV.TenCongViec FOR JSON PATH, INCLUDE_NULL_VALUES);
        SELECT ISNULL(@kq, N'[]'); RETURN;
    END

    /* ---------- duyệt / trả lại cả tuần: chỉ các dòng chờ mình được duyệt, qua sp_DUAN_GIOCONG_Duyet ---------- */
    DECLARE @lyDo nvarchar(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.LyDo'))), N'');
    IF @iLenh = 'tn-tralai' AND @lyDo IS NULL THROW 52708, N'Trả lại cần ghi lý do.', 1;
    DECLARE @ids nvarchar(max) = (SELECT STRING_AGG(CAST(Id AS nvarchar(max)), ',') FROM @dong WHERE DuyetGio = 0 AND DuocDuyet = 1 AND DotTT = 0);
    IF @ids IS NULL THROW 52710, N'Không còn dòng giờ chờ duyệt mà bạn được duyệt trong tuần này.', 1;
    DECLARE @gio decimal(9, 2) = (SELECT SUM(Gio) FROM @dong WHERE DuyetGio = 0 AND DuocDuyet = 1 AND DotTT = 0);
    DECLARE @r TABLE (SoDong int, ThongBao nvarchar(500));
    DECLARE @d tinyint = CASE WHEN @iLenh = 'tn-duyet' THEN 1 ELSE 2 END;
    BEGIN TRAN;
    INSERT @r EXEC dbo.sp_DUAN_GIOCONG_Duyet @iUserNameId = @me, @iIds = @ids, @iDuyet = @d, @iLyDo = @lyDo;
    DECLARE @n int = (SELECT TOP 1 SoDong FROM @r);
    /* trạng thái tuần: DUYET khi không còn dòng chờ nào (kể cả dòng người khác duyệt), TRALAI khi trả lại */
    DECLARE @con int = (SELECT COUNT(*) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT JOIN @dong d ON d.Id = CT.Id WHERE ISNULL(CT.DuyetGio, 0) = 0);
    DECLARE @tt2 varchar(10) = CASE WHEN @d = 2 THEN 'TRALAI' WHEN @con = 0 THEN 'DUYET' ELSE NULL END;
    IF @tt2 IS NOT NULL
    BEGIN
        IF EXISTS (SELECT 1 FROM dbo.CV_TUAN_NOP WHERE TaiKhoanId = @tk AND Tuan = @tuan)
            UPDATE dbo.CV_TUAN_NOP SET TrangThai = @tt2, NgayDuyet = GETDATE(), NguoiDuyet = @u, LyDo = @lyDo WHERE TaiKhoanId = @tk AND Tuan = @tuan;
        ELSE INSERT dbo.CV_TUAN_NOP (TaiKhoanId, Tuan, TrangThai, NgayDuyet, NguoiDuyet, LyDo) VALUES (@tk, @tuan, @tt2, GETDATE(), @u, @lyDo);
    END
    INSERT dbo.CV_TUAN_NOP_LS (TaiKhoanId, Tuan, ThaoTac, SoDong, SoGio, LyDo, Ids, Nguoi) VALUES (@tk, @tuan, CASE WHEN @d = 1 THEN 'DUYET' ELSE 'TRALAI' END, @n, @gio, @lyDo, @ids, @u);
    COMMIT;
    /* bản 2: trả lại → chuông người khai, link mở thẳng tuần đó (kênh nhắc chung sp_HT_Nhac_Gui, chống trùng theo lần trả lại) */
    IF @d = 2 AND @n > 0
    BEGIN
        CREATE TABLE #NhacGui (UserId uniqueidentifier, TieuDe nvarchar(500), Nd nvarchar(3000), Url nvarchar(1000), MucDo varchar(10), Khoa nvarchar(200));
        INSERT #NhacGui VALUES (@tk, N'Giờ công tuần ' + FORMAT(@tuan, 'dd/MM') + N' – ' + FORMAT(DATEADD(DAY, 6, @tuan), 'dd/MM') + N' bị trả lại',
            CONCAT(@n, N' dòng (', FORMAT(@gio, '0.##'), N' giờ) bị ', ISNULL((SELECT LTRIM(RTRIM(ISNULL(HoLot, '') + ' ' + ISNULL(Ten, ''))) FROM dbo.TAIKHOAN WHERE Id = @me), @u),
                   N' trả lại. Lý do: ', @lyDo, N'. Sửa dòng rồi bấm «Nộp lại».'),
            N'/QuanLyCongViec/Index?sbtn=toi&tuan=' + CONVERT(varchar(10), @tuan, 23), 'warn',
            N'TNTL|' + CAST(@tk AS nvarchar(36)) + N'|' + CONVERT(varchar(10), @tuan, 23) + N'|' + CAST(SCOPE_IDENTITY() AS nvarchar(20)));
        DECLARE @sc TABLE (SoChuong int);
        INSERT @sc EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'tuannop', @iLoaiNhac = N'NHAC';
    END
    SELECT @kq = (SELECT @n SoDong, @gio Gio, @con ConCho, @tt2 TrangThai, (SELECT TOP 1 ThongBao FROM @r) ThongBao FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    SELECT @kq;
END
GO
/* ---------- bản 2: thứ Hai sau 8 giờ, một chuông / người duyệt / tuần — số người × tuần đang chờ mình duyệt (job NhacVanHanh) ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_CV_TuanNop_NhacTuan
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @bg datetime = GETDATE(), @homNay date = CAST(GETDATE() AS date);
    IF DATEDIFF(DAY, '19000101', @homNay) % 7 <> 0 OR DATEPART(HOUR, @bg) < 8 RETURN;   -- chỉ thứ Hai sau 8 giờ
    DECLARE @tuanNay date = @homNay, @tu8 date = DATEADD(WEEK, -7, @homNay);
    ;WITH d AS (   -- dòng chờ duyệt của các tuần đã qua / đã nộp, chưa vào đợt thanh toán
        SELECT NG.Id TkId, NG.UserName, NG.NguoiQuanLyId, DA.NguoiChuTriId, CV.NguoiKiemTraId,
               DATEADD(DAY, -(DATEDIFF(DAY, '19000101', CAST(CT.NgayHoanThanh AS date)) % 7), CAST(CT.NgayHoanThanh AS date)) Tuan
        FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT
        JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = CT.CongViecId AND ISNULL(CV.IsDeleted, 0) = 0
        JOIN dbo.TAIKHOAN NG ON NG.UserName = CT.NguoiTao AND ISNULL(NG.IsDeleted, 0) = 0
        LEFT JOIN dbo.DUAN_QUANLYDUAN DA ON DA.Id = CV.DuAnId
        WHERE ISNULL(CT.IsDeleted, 0) = 0 AND ISNULL(CT.SoGioCong, 0) > 0 AND ISNULL(CT.DuyetGio, 0) = 0
          AND CT.NgayHoanThanh >= @tu8 AND CT.NgayHoanThanh < @tuanNay
          AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN_DOTTHANHTOAN D WHERE D.Id = CT.DotThanhToanId AND D.IsDeleted = 0)
    ), a AS (   -- người được duyệt mỗi dòng (như sp_DUAN_GIOCONG_Duyet, không tính ceo để chuông không dồn cho ceo)
        SELECT DISTINCT x.NguoiDuyet, d.TkId, d.Tuan FROM d
        CROSS APPLY (SELECT d.NguoiQuanLyId UNION SELECT d.NguoiChuTriId UNION SELECT d.NguoiKiemTraId
                     UNION SELECT q.NguoiQuanLyId FROM dbo.TAIKHOAN_NGUOIQUANLY q WHERE q.TaiKhoanId = d.TkId AND ISNULL(q.IsDeleted, 0) = 0) x(NguoiDuyet)
        WHERE x.NguoiDuyet IS NOT NULL AND x.NguoiDuyet <> d.TkId
    ), g AS (SELECT NguoiDuyet, COUNT(*) SoTuan, COUNT(DISTINCT TkId) SoNguoi FROM a GROUP BY NguoiDuyet)
    SELECT g.NguoiDuyet UserId, CONCAT(g.SoTuan, N' tuần giờ công chờ bạn duyệt') TieuDe,
           CONCAT(g.SoNguoi, N' người, ', g.SoTuan, N' người × tuần trong 8 tuần qua. Duyệt cả tuần một lần bấm (duyệt từng dòng vẫn dùng được).') Nd,
           N'/QuanLyCongViec/Index?sbtn=duyet' Url, 'info' MucDo, N'TNCHO|' + CONVERT(varchar(10), @tuanNay, 23) Khoa
    INTO #NhacGui FROM g;
    DECLARE @sc TABLE (SoChuong int);
    INSERT @sc EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'tuannop', @iLoaiNhac = N'NHAC';
END
GO
