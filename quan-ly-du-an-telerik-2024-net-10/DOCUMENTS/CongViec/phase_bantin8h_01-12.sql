/* ĐÃ CHẠY DEV + PROD 01/12/2026 — BẢN TIN VIỆC 8H SÁNG (daily digest kiểu Base Wework / MISA AMIS / ClickUp "Daily summary")
   Mỗi sáng (job BE BanTinViecScheduler, từ 8:00 giờ VN) mỗi tài khoản đang hoạt động nhận 1 thông báo trong chuông "Cần xem" của SmartBee:
     • Quá hạn      : việc chưa hoàn thành, tôi thực hiện hoặc được chuyển đến (AssignTo), hạn dự kiến < hôm nay
     • Hôm nay      : như trên, hạn dự kiến = hôm nay
     • Chờ xác nhận : việc chưa xác nhận, chưa xong — của nhân viên tôi / tôi kiểm tra / chuyển đến tôi (cùng quy tắc tab "Chờ xác nhận" của _Paging_V3; CEO = mọi người)
   Bấm thông báo → /XuLyCongViec/Index (danh sách "Hôm nay & quá hạn"). Người không có việc nào → không gửi.
   Thông báo: HETHONG_THONGBAO (Type = 3 "bản tin việc") + THONGBAO_NGUOIDUNG (chưa đọc) — kênh sẵn có của chuông.
   HT_BANTIN_VIEC   : nhật ký (Ngay, TaiKhoanId) KHOÁ CHÍNH → mỗi người tối đa 1 bản tin/ngày, nhiều máy chủ cùng chạy cũng không gửi trùng.
   HT_BANTIN_VIEC_TAT: người đã TẮT nhận bản tin (bật / tắt ở màn Xử lý công việc — sp_QCV_BanTin8h_DatNhan).
   sp_QCV_BanTin8h @iNgay (mặc định hôm nay), @iUserName (chỉ 1 người — để thử), @iXemThu = 1 (chỉ trả danh sách, KHÔNG ghi gì).
   Chỉ THÊM bảng / thủ tục; CREATE OR ALTER, chạy lại được. Tạo y hệt trên PROD và DEV. */
IF OBJECT_ID('dbo.HT_BANTIN_VIEC') IS NULL
    CREATE TABLE dbo.HT_BANTIN_VIEC (
        Ngay date NOT NULL,
        TaiKhoanId uniqueidentifier NOT NULL,
        ThongBaoId uniqueidentifier NULL,
        SoQuaHan int NOT NULL DEFAULT 0,
        SoHomNay int NOT NULL DEFAULT 0,
        SoChoXacNhan int NOT NULL DEFAULT 0,
        NgayTao datetime NOT NULL DEFAULT GETDATE(),
        CONSTRAINT PK_HT_BANTIN_VIEC PRIMARY KEY (Ngay, TaiKhoanId)
    );
GO
IF OBJECT_ID('dbo.HT_BANTIN_VIEC_TAT') IS NULL
    CREATE TABLE dbo.HT_BANTIN_VIEC_TAT (
        TaiKhoanId uniqueidentifier NOT NULL CONSTRAINT PK_HT_BANTIN_VIEC_TAT PRIMARY KEY,
        NgayTao datetime NOT NULL DEFAULT GETDATE()
    );
GO
CREATE OR ALTER PROCEDURE dbo.sp_QCV_BanTin8h
    @iNgay date = NULL, @iUserName varchar(256) = NULL, @iXemThu bit = 0
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @nay date = ISNULL(@iNgay, CAST(GETDATE() AS date));

    -- người nhận: tài khoản đang hoạt động, chưa tắt bản tin (khi thử 1 người thì vẫn tính dù đã tắt)
    CREATE TABLE #NG (Id uniqueidentifier PRIMARY KEY, UserName varchar(256), IsCEO bit);
    INSERT #NG (Id, UserName, IsCEO)
    SELECT t.Id, t.UserName, CASE WHEN LOWER(LTRIM(RTRIM(t.UserName))) = 'ceo' THEN 1 ELSE 0 END
    FROM dbo.TAIKHOAN t
    WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 AND ISNULL(t.UserName, '') <> ''
      AND (@iUserName IS NULL OR t.UserName = @iUserName)
      AND (@iUserName IS NOT NULL OR NOT EXISTS (SELECT 1 FROM dbo.HT_BANTIN_VIEC_TAT x WHERE x.TaiKhoanId = t.Id))
      AND (@iUserName IS NOT NULL OR @iXemThu = 1 OR NOT EXISTS (SELECT 1 FROM dbo.HT_BANTIN_VIEC b WHERE b.Ngay = @nay AND b.TaiKhoanId = t.Id));

    -- ① việc của tôi (thực hiện hoặc được chuyển đến), chưa xong, hạn ≤ hôm nay
    CREATE TABLE #VIEC (TaiKhoanId uniqueidentifier, CongViecId uniqueidentifier, TenCongViec nvarchar(1000), Han date, Loai char(1));
    INSERT #VIEC (TaiKhoanId, CongViecId, TenCongViec, Han, Loai)
    SELECT DISTINCT n.Id, cv.Id, cv.TenCongViec, CAST(cv.DuKienDenNgay AS date), CASE WHEN CAST(cv.DuKienDenNgay AS date) < @nay THEN 'Q' ELSE 'H' END
    FROM #NG n
    JOIN dbo.DUAN_QUANLYCONGVIEC cv ON (cv.NguoiThucHienId = n.Id OR cv.AssignTo = n.Id)
    WHERE ISNULL(cv.IsDeleted, 0) = 0 AND ISNULL(cv.TrangThaiId, 0) <> 6 AND cv.DuKienDenNgay IS NOT NULL AND CAST(cv.DuKienDenNgay AS date) <= @nay;

    -- ② chờ tôi xác nhận (cùng quy tắc tab "Chờ xác nhận")
    CREATE TABLE #XN (TaiKhoanId uniqueidentifier PRIMARY KEY, So int);
    INSERT #XN (TaiKhoanId, So)
    SELECT n.Id, COUNT(DISTINCT cv.Id)
    FROM #NG n
    JOIN dbo.DUAN_QUANLYCONGVIEC cv ON ISNULL(cv.IsDeleted, 0) = 0 AND ISNULL(cv.IsXacNhan, 0) = 0 AND ISNULL(cv.TrangThaiId, 0) <> 6
    LEFT JOIN dbo.TAIKHOAN nth ON nth.Id = cv.NguoiThucHienId
    WHERE cv.NguoiKiemTraId = n.Id OR cv.AssignTo = n.Id
       OR (cv.NguoiThucHienId IS NOT NULL AND (n.IsCEO = 1 OR nth.NguoiQuanLyId = n.Id
           OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN_NGUOIQUANLY q WHERE q.NguoiQuanLyId = n.Id AND q.TaiKhoanId = cv.NguoiThucHienId AND ISNULL(q.IsDeleted, 0) = 0)))
    GROUP BY n.Id;

    CREATE TABLE #KQ (TaiKhoanId uniqueidentifier PRIMARY KEY, UserName varchar(256), SoQuaHan int, SoHomNay int, SoChoXacNhan int, TieuDe nvarchar(400), NoiDung nvarchar(max));
    INSERT #KQ (TaiKhoanId, UserName, SoQuaHan, SoHomNay, SoChoXacNhan)
    SELECT n.Id, n.UserName,
           (SELECT COUNT(*) FROM #VIEC v WHERE v.TaiKhoanId = n.Id AND v.Loai = 'Q'),
           (SELECT COUNT(*) FROM #VIEC v WHERE v.TaiKhoanId = n.Id AND v.Loai = 'H'),
           ISNULL((SELECT So FROM #XN x WHERE x.TaiKhoanId = n.Id), 0)
    FROM #NG n;
    DELETE #KQ WHERE SoQuaHan + SoHomNay + SoChoXacNhan = 0;   -- không có việc → không gửi

    UPDATE k SET
        TieuDe = LEFT(N'Việc hôm nay ' + CONVERT(varchar(5), @nay, 103) + N': '
            + STUFF(CONCAT(CASE WHEN k.SoQuaHan > 0 THEN N' · ' + CAST(k.SoQuaHan AS nvarchar(10)) + N' quá hạn' END,
                           CASE WHEN k.SoHomNay > 0 THEN N' · ' + CAST(k.SoHomNay AS nvarchar(10)) + N' đến hạn hôm nay' END,
                           CASE WHEN k.SoChoXacNhan > 0 THEN N' · ' + CAST(k.SoChoXacNhan AS nvarchar(10)) + N' chờ bạn xác nhận' END), 1, 3, N''), 400),
        NoiDung = ISNULL((SELECT STRING_AGG(CAST(N'• ' + CASE WHEN v.Loai = 'Q' THEN N'[Quá hạn ' + CAST(DATEDIFF(DAY, v.Han, @nay) AS nvarchar(10)) + N' ngày] ' ELSE N'[Hôm nay] ' END
                                  + LEFT(v.TenCongViec, 150) AS nvarchar(max)), NCHAR(10)) WITHIN GROUP (ORDER BY v.Loai DESC, v.Han)
                         FROM (SELECT TOP (8) * FROM #VIEC v2 WHERE v2.TaiKhoanId = k.TaiKhoanId ORDER BY CASE v2.Loai WHEN 'Q' THEN 0 ELSE 1 END, v2.Han) v), N'')
                + CASE WHEN k.SoQuaHan + k.SoHomNay > 8 THEN NCHAR(10) + N'… và ' + CAST(k.SoQuaHan + k.SoHomNay - 8 AS nvarchar(10)) + N' việc khác' ELSE N'' END
                + CASE WHEN k.SoChoXacNhan > 0 THEN NCHAR(10) + N'• ' + CAST(k.SoChoXacNhan AS nvarchar(10)) + N' việc chờ bạn xác nhận' ELSE N'' END
                + NCHAR(10) + N'Mở «Xử lý công việc» để xử lý ngay.'
    FROM #KQ k;

    IF @iXemThu = 1
    BEGIN
        SELECT TaiKhoanId, UserName, SoQuaHan, SoHomNay, SoChoXacNhan, TieuDe, NoiDung FROM #KQ ORDER BY UserName;
        RETURN;
    END

    -- Ghi: nhật ký trước (khoá chính chặn gửi trùng giữa nhiều máy chủ), rồi thông báo + người nhận
    DECLARE @gui TABLE (TaiKhoanId uniqueidentifier PRIMARY KEY, ThongBaoId uniqueidentifier);
    BEGIN TRY
        BEGIN TRAN;
        INSERT dbo.HT_BANTIN_VIEC (Ngay, TaiKhoanId, ThongBaoId, SoQuaHan, SoHomNay, SoChoXacNhan)
        OUTPUT inserted.TaiKhoanId, inserted.ThongBaoId INTO @gui (TaiKhoanId, ThongBaoId)
        SELECT @nay, k.TaiKhoanId, NEWID(), k.SoQuaHan, k.SoHomNay, k.SoChoXacNhan
        FROM #KQ k
        WHERE NOT EXISTS (SELECT 1 FROM dbo.HT_BANTIN_VIEC b WITH (UPDLOCK, HOLDLOCK) WHERE b.Ngay = @nay AND b.TaiKhoanId = k.TaiKhoanId);

        INSERT dbo.HETHONG_THONGBAO (Id, TieuDe, NoiDung, Type, NgayTao, NguoiTao, IsActived, IsDeleted)
        SELECT g.ThongBaoId, k.TieuDe, k.NoiDung, 3, GETDATE(), 'bantin8h', 1, 0
        FROM @gui g JOIN #KQ k ON k.TaiKhoanId = g.TaiKhoanId;

        INSERT dbo.THONGBAO_NGUOIDUNG (Id, TaiKhoanId, ThongBaoId, Is_Read, Delivered_At)
        SELECT NEWID(), g.TaiKhoanId, g.ThongBaoId, 0, GETDATE() FROM @gui g;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH

    SELECT COUNT(*) SoNguoiNhan FROM @gui;
END
GO
-- Bật / tắt nhận bản tin 8h của chính mình; @iNhan = NULL chỉ đọc trạng thái
CREATE OR ALTER PROCEDURE dbo.sp_QCV_BanTin8h_DatNhan @iUserName varchar(256), @iNhan bit = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @me uniqueidentifier = (SELECT Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    IF @me IS NULL THROW 50321, N'Không xác định được tài khoản.', 1;
    IF @iNhan = 1 DELETE dbo.HT_BANTIN_VIEC_TAT WHERE TaiKhoanId = @me;
    IF @iNhan = 0 AND NOT EXISTS (SELECT 1 FROM dbo.HT_BANTIN_VIEC_TAT WHERE TaiKhoanId = @me) INSERT dbo.HT_BANTIN_VIEC_TAT (TaiKhoanId) VALUES (@me);
    SELECT CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.HT_BANTIN_VIEC_TAT WHERE TaiKhoanId = @me) THEN 0 ELSE 1 END AS bit) Nhan;
END
GO
