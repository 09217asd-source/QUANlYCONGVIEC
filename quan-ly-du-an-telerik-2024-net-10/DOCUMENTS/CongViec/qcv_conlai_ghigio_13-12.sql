/* =====================================================================================
   13/12/2026 — «Còn bao nhiêu việc» + «Chép hôm qua» (Đề xuất nâng cấp QLCV P0-A + P0-B)
   Tệp: DOCUMENTS/CongViec/qcv_conlai_ghigio_13-12.sql — idempotent (CREATE OR ALTER), CHỈ ĐỌC dữ liệu
   Đã chạy: DEV + PROD 13/12/2026 (chủ dự án «Chạy PROD»; md5 OBJECT_DEFINITION khớp)
   Bản 2 (13/12 chiều, cột CoTrinh trong 'ds'): DEV 13/12 · PROD 13/12 (md5 6ED1255E; FE vẫn chạy được với bản 1 — thiếu cột thì không hiện nút)

   dbo.sp_QCV_ConLai @iUserName, @iLenh, @iDuLieu (JSON)
     'toi'    — số việc của tôi (NguoiThucHienId hoặc AssignTo = tôi, chưa hoàn thành):
                Mo · QuaHan · HomNay · TuanNay (đến hạn đến hết Chủ nhật) · KhongDong (không động > N ngày, mặc định 30)
                · ChuaXacNhan · GioTreo (giờ đã khai ở việc chưa hoàn thành = chưa vào KPI / thiếu giờ)
                · GioHomNay · GioTuan (giờ đã khai tuần này, theo ngày làm) + PhamVi (CANHAN / CAPDUOI / TOANCTY)
     'nhom'   — như 'toi' theo từng người trong phạm vi (cấp dưới tối đa 6 cấp; ceo đơn vị / Duyệt-Xoá Quản lý chấm công
                / Xem Lương = toàn công ty — CÙNG quy tắc phạm vi sp_CV_BangGioTuan), chỉ người có việc mở hoặc có giờ tuần này
     'ds'     — danh sách việc theo thẻ: {"Loai":"mo|quahan|homnay|tuannay|khongdong|chuaxacnhan|giotreo","Nguoi":"<UserName>"}
                (Nguoi bỏ trống = tôi; người khác phải trong phạm vi) — tối đa 300 dòng, quá hạn lâu nhất lên đầu
     'homqua' — các dòng giờ của NGÀY LÀM GẦN NHẤT trước hôm nay (của tôi) mà việc còn mở → FE «Chép hôm qua»
                tick chọn rồi ghi qua sp_QCV_XL_GhiGio sẵn có (máy chủ kiểm quyền ghi giờ như cũ)
   Không ghi gì. Không đổi quy tắc ghi giờ (ghi vẫn qua sp_QCV_XL_GhiGio → DUAN_QUANLYCONGVIEC_CHITIET).
   Lưu ý: DUAN_QUANLYCONGVIEC_CHITIET.IsDeleted phần lớn NULL → luôn ISNULL(IsDeleted,0)=0.
   ===================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_ConLai
    @iUserName VARCHAR(256), @iLenh VARCHAR(20) = 'toi', @iDuLieu NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @u VARCHAR(256) = LTRIM(RTRIM(ISNULL(@iUserName, '')));
    DECLARE @j NVARCHAR(MAX) = CASE WHEN ISJSON(@iDuLieu) = 1 THEN @iDuLieu ELSE N'{}' END;
    DECLARE @TkMe UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    IF @TkMe IS NULL THROW 50801, N'Không xác định được tài khoản.', 1;

    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @DauTuan DATE = DATEADD(DAY, -((DATEPART(WEEKDAY, @HomNay) + @@DATEFIRST - 2) % 7), @HomNay);   -- Thứ Hai
    DECLARE @CuoiTuan DATE = DATEADD(DAY, 6, @DauTuan);
    DECLARE @NgayDong INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@j, '$.NgayKhongDong')), 30);
    IF @NgayDong < 7 SET @NgayDong = 7;
    DECLARE @MocDong DATE = DATEADD(DAY, -@NgayDong, @HomNay);

    /* ---------- phạm vi (giống sp_CV_BangGioTuan) ---------- */
    DECLARE @ToanCty BIT = CASE WHEN dbo.fn_HT_LaCeoDonVi(@u) = 1 OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'quanlychamcongcontroller') & 20 <> 0
                                     OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'payrollcontroller') & 1 = 1 THEN 1 ELSE 0 END;
    DECLARE @Pv TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    IF @iLenh IN ('nhom', 'ds')
    BEGIN
        IF @ToanCty = 1
            INSERT @Pv SELECT Id FROM dbo.TAIKHOAN WHERE ISNULL(IsDeleted, 0) = 0;
        ELSE
        BEGIN
            ;WITH cap AS (SELECT a.Id, 1 AS Lv FROM dbo.TAIKHOAN a WHERE a.NguoiQuanLyId = @TkMe AND ISNULL(a.IsDeleted, 0) = 0
                          UNION ALL SELECT a.Id, c.Lv + 1 FROM dbo.TAIKHOAN a JOIN cap c ON a.NguoiQuanLyId = c.Id WHERE ISNULL(a.IsDeleted, 0) = 0 AND c.Lv < 6)
            INSERT @Pv SELECT DISTINCT Id FROM cap WHERE Id <> @TkMe OPTION (MAXRECURSION 10);
            INSERT @Pv VALUES (@TkMe);
        END
    END
    ELSE INSERT @Pv VALUES (@TkMe);
    DECLARE @PhamVi VARCHAR(10) = CASE WHEN @ToanCty = 1 THEN 'TOANCTY'
                                       WHEN EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE NguoiQuanLyId = @TkMe AND Id <> @TkMe AND ISNULL(IsDeleted, 0) = 0) THEN 'CAPDUOI'
                                       ELSE 'CANHAN' END;

    /* ---------- 'homqua' ---------- */
    IF @iLenh = 'homqua'
    BEGIN
        DECLARE @NgayGan DATE = (SELECT MAX(CAST(c.NgayHoanThanh AS DATE)) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c
                                 JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.Id = c.CongViecId AND ISNULL(v.IsDeleted, 0) = 0
                                 WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NguoiTao = @u AND c.NgayHoanThanh < @HomNay
                                   AND c.NgayHoanThanh >= DATEADD(DAY, -45, @HomNay));
        SELECT CONVERT(VARCHAR(10), @NgayGan, 23) AS Ngay;
        SELECT CAST(c.CongViecId AS VARCHAR(36)) AS CongViecId, v.TenCongViec, ISNULL(d.MaDuAn, d.TenDuAn) AS DuAn,
               c.TenCongViecCon AS NoiDung, CAST(c.SoGioCong AS FLOAT) AS SoGio, CAST(ISNULL(c.IsOT, 0) AS BIT) AS IsOT, v.TrangThaiId,
               CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET x WHERE x.CongViecId = c.CongViecId AND ISNULL(x.IsDeleted, 0) = 0
                                      AND x.NguoiTao = @u AND CAST(x.NgayHoanThanh AS DATE) = @HomNay) THEN 1 ELSE 0 END AS BIT) AS DaGhiHomNay
        FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c
        JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.Id = c.CongViecId AND ISNULL(v.IsDeleted, 0) = 0
        LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = v.DuAnId
        WHERE @NgayGan IS NOT NULL AND ISNULL(c.IsDeleted, 0) = 0 AND c.NguoiTao = @u AND CAST(c.NgayHoanThanh AS DATE) = @NgayGan
          AND ISNULL(v.TrangThaiId, 0) NOT IN (4, 5, 6)
        ORDER BY c.NgayTao;
        RETURN;
    END

    /* ---------- việc mở trong phạm vi ---------- */
    CREATE TABLE #v (Id UNIQUEIDENTIFIER PRIMARY KEY, NguoiId UNIQUEIDENTIFIER, TenCongViec NVARCHAR(MAX), DuAnId UNIQUEIDENTIFIER, TrangThaiId INT,
                     IsXacNhan BIT, DuKienDenNgay DATE, LanCuoi DATETIME, GioTreo FLOAT);
    INSERT #v (Id, NguoiId, TenCongViec, DuAnId, TrangThaiId, IsXacNhan, DuKienDenNgay, LanCuoi)
    SELECT v.Id, CASE WHEN @iLenh = 'toi' THEN @TkMe ELSE v.NguoiThucHienId END, v.TenCongViec, v.DuAnId, v.TrangThaiId, ISNULL(v.IsXacNhan, 0),
           CAST(v.DuKienDenNgay AS DATE), CASE WHEN ISNULL(v.NgaySua, v.NgayTao) > v.NgayTao THEN v.NgaySua ELSE v.NgayTao END
    FROM dbo.DUAN_QUANLYCONGVIEC v
    WHERE ISNULL(v.IsDeleted, 0) = 0 AND ISNULL(v.TrangThaiId, 0) <> 6
      AND ( (@iLenh = 'toi' AND (v.NguoiThucHienId = @TkMe OR v.AssignTo = @TkMe))
         OR (@iLenh <> 'toi' AND v.NguoiThucHienId IN (SELECT Id FROM @Pv)) );

    ;WITH g AS (SELECT c.CongViecId, SUM(CAST(ISNULL(c.SoGioCong, 0) AS FLOAT)) Gio, MAX(c.NgayTao) Lc
                FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c JOIN #v ON #v.Id = c.CongViecId
                WHERE ISNULL(c.IsDeleted, 0) = 0 GROUP BY c.CongViecId)
    UPDATE #v SET GioTreo = g.Gio, LanCuoi = CASE WHEN g.Lc > #v.LanCuoi THEN g.Lc ELSE #v.LanCuoi END FROM g WHERE g.CongViecId = #v.Id;

    /* giờ đã khai (theo ngày làm, mọi việc) */
    CREATE TABLE #g (UserName VARCHAR(256), GioHomNay FLOAT, GioTuan FLOAT);
    INSERT #g
    SELECT c.NguoiTao, SUM(CASE WHEN CAST(c.NgayHoanThanh AS DATE) = @HomNay THEN CAST(c.SoGioCong AS FLOAT) ELSE 0 END),
           SUM(CAST(c.SoGioCong AS FLOAT))
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c
    WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NgayHoanThanh >= @DauTuan AND c.NgayHoanThanh < DATEADD(DAY, 1, @CuoiTuan)
      AND c.NguoiTao IN (SELECT t.UserName FROM dbo.TAIKHOAN t WHERE t.Id IN (SELECT Id FROM @Pv))
    GROUP BY c.NguoiTao;

    IF @iLenh = 'toi'
    BEGIN
        SELECT @PhamVi AS PhamVi, CONVERT(VARCHAR(10), @DauTuan, 23) AS DauTuan, @NgayDong AS NgayKhongDong,
               COUNT(v.Id) AS Mo,
               SUM(CASE WHEN v.DuKienDenNgay < @HomNay THEN 1 ELSE 0 END) AS QuaHan,
               SUM(CASE WHEN v.DuKienDenNgay = @HomNay THEN 1 ELSE 0 END) AS HomNay,
               SUM(CASE WHEN v.DuKienDenNgay >= @HomNay AND v.DuKienDenNgay <= @CuoiTuan THEN 1 ELSE 0 END) AS TuanNay,
               SUM(CASE WHEN v.LanCuoi < @MocDong THEN 1 ELSE 0 END) AS KhongDong,
               SUM(CASE WHEN v.IsXacNhan = 0 THEN 1 ELSE 0 END) AS ChuaXacNhan,
               SUM(CASE WHEN ISNULL(v.GioTreo, 0) > 0 THEN 1 ELSE 0 END) AS ViecGioTreo,
               CAST(ISNULL(SUM(v.GioTreo), 0) AS FLOAT) AS GioTreo,
               CAST(ISNULL((SELECT GioHomNay FROM #g WHERE UserName = @u), 0) AS FLOAT) AS GioHomNay,
               CAST(ISNULL((SELECT GioTuan FROM #g WHERE UserName = @u), 0) AS FLOAT) AS GioTuan
        FROM (SELECT 1 x) a LEFT JOIN #v v ON 1 = 1;
        RETURN;
    END

    IF @iLenh = 'nhom'
    BEGIN
        SELECT @PhamVi AS PhamVi, CONVERT(VARCHAR(10), @DauTuan, 23) AS DauTuan, @NgayDong AS NgayKhongDong;
        SELECT t.UserName, ISNULL(NULLIF(t.Ten, ''), t.UserName) AS Ten, ISNULL(pb.TenGoi, N'(Chưa có phòng)') AS PhongBan,
               CAST(CASE WHEN t.Id = @TkMe THEN 1 ELSE 0 END AS BIT) AS LaToi,
               COUNT(v.Id) AS Mo,
               SUM(CASE WHEN v.DuKienDenNgay < @HomNay THEN 1 ELSE 0 END) AS QuaHan,
               SUM(CASE WHEN v.DuKienDenNgay >= @HomNay AND v.DuKienDenNgay <= @CuoiTuan THEN 1 ELSE 0 END) AS TuanNay,
               SUM(CASE WHEN v.LanCuoi < @MocDong THEN 1 ELSE 0 END) AS KhongDong,
               SUM(CASE WHEN v.IsXacNhan = 0 THEN 1 ELSE 0 END) AS ChuaXacNhan,
               CAST(ISNULL(SUM(v.GioTreo), 0) AS FLOAT) AS GioTreo,
               CAST(ISNULL(MAX(g.GioTuan), 0) AS FLOAT) AS GioTuan
        FROM @Pv p
        JOIN dbo.TAIKHOAN t ON t.Id = p.Id AND ISNULL(t.IsActived, 1) = 1
        LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = t.PhongBanId
        LEFT JOIN #v v ON v.NguoiId = t.Id
        LEFT JOIN #g g ON g.UserName = t.UserName
        GROUP BY t.Id, t.UserName, t.Ten, pb.TenGoi
        HAVING COUNT(v.Id) > 0 OR ISNULL(MAX(g.GioTuan), 0) > 0
        ORDER BY SUM(CASE WHEN v.DuKienDenNgay < @HomNay THEN 1 ELSE 0 END) DESC, COUNT(v.Id) DESC, t.UserName;
        RETURN;
    END

    IF @iLenh = 'ds'
    BEGIN
        DECLARE @Loai VARCHAR(20) = ISNULL(JSON_VALUE(@j, '$.Loai'), 'mo');
        DECLARE @Nguoi VARCHAR(256) = NULLIF(LTRIM(RTRIM(ISNULL(JSON_VALUE(@j, '$.Nguoi'), ''))), '');
        DECLARE @TkXem UNIQUEIDENTIFIER = CASE WHEN @Nguoi IS NULL OR @Nguoi = @u THEN @TkMe
                                               ELSE (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @Nguoi AND ISNULL(IsDeleted, 0) = 0) END;
        IF @TkXem IS NULL OR NOT EXISTS (SELECT 1 FROM @Pv WHERE Id = @TkXem)
            THROW 50802, N'Bạn chỉ xem được việc của mình hoặc của người mình quản lý.', 1;
        IF @TkXem = @TkMe   -- của tôi: tính cả việc được chuyển đến (AssignTo)
            DELETE FROM #v WHERE Id NOT IN (SELECT Id FROM dbo.DUAN_QUANLYCONGVIEC WHERE NguoiThucHienId = @TkMe OR AssignTo = @TkMe);
        ELSE
            DELETE FROM #v WHERE NguoiId <> @TkXem OR NguoiId IS NULL;
        IF @TkXem = @TkMe   -- #v của 'ds' lấy theo NguoiThucHienId trong phạm vi → bổ sung việc được chuyển đến tôi
            INSERT #v (Id, NguoiId, TenCongViec, DuAnId, TrangThaiId, IsXacNhan, DuKienDenNgay, LanCuoi)
            SELECT v.Id, @TkMe, v.TenCongViec, v.DuAnId, v.TrangThaiId, ISNULL(v.IsXacNhan, 0), CAST(v.DuKienDenNgay AS DATE),
                   CASE WHEN ISNULL(v.NgaySua, v.NgayTao) > v.NgayTao THEN v.NgaySua ELSE v.NgayTao END
            FROM dbo.DUAN_QUANLYCONGVIEC v
            WHERE ISNULL(v.IsDeleted, 0) = 0 AND ISNULL(v.TrangThaiId, 0) <> 6 AND v.AssignTo = @TkMe AND NOT EXISTS (SELECT 1 FROM #v WHERE #v.Id = v.Id);
        ;WITH g AS (SELECT c.CongViecId, SUM(CAST(ISNULL(c.SoGioCong, 0) AS FLOAT)) Gio, MAX(c.NgayTao) Lc
                    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c JOIN #v ON #v.Id = c.CongViecId
                    WHERE ISNULL(c.IsDeleted, 0) = 0 AND #v.GioTreo IS NULL GROUP BY c.CongViecId)
        UPDATE #v SET GioTreo = g.Gio, LanCuoi = CASE WHEN g.Lc > #v.LanCuoi THEN g.Lc ELSE #v.LanCuoi END FROM g WHERE g.CongViecId = #v.Id;

        SELECT TOP 300 CAST(v.Id AS VARCHAR(36)) AS Id, v.TenCongViec, ISNULL(d.MaDuAn, d.TenDuAn) AS DuAn, v.TrangThaiId, v.IsXacNhan,
               CONVERT(VARCHAR(10), v.DuKienDenNgay, 23) AS Han,
               CASE WHEN v.DuKienDenNgay < @HomNay THEN DATEDIFF(DAY, v.DuKienDenNgay, @HomNay) ELSE 0 END AS TreNgay,
               CONVERT(VARCHAR(10), v.LanCuoi, 23) AS LanCuoi, DATEDIFF(DAY, v.LanCuoi, GETDATE()) AS SoNgayKhongDong,
               CAST(ISNULL(v.GioTreo, 0) AS FLOAT) AS GioDaKhai,
               CAST(CASE WHEN @TkXem = @TkMe AND c.AssignTo = @TkMe AND c.NguoiThucHienId = @TkMe AND ISNULL(c.IsXacNhan, 0) = 1
                          AND ISNULL(c.TrangThaiId, 0) NOT IN (4, 5, 6) THEN 1 ELSE 0 END AS BIT) AS CoTrinh   -- bản 2: nút «Trình duyệt» chỉ khi sp_QCV_XL_TrinhDuyet cho phép
        FROM #v v LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = v.DuAnId
        LEFT JOIN dbo.DUAN_QUANLYCONGVIEC c ON c.Id = v.Id
        WHERE (@Loai = 'mo')
           OR (@Loai = 'quahan' AND v.DuKienDenNgay < @HomNay)
           OR (@Loai = 'homnay' AND v.DuKienDenNgay = @HomNay)
           OR (@Loai = 'tuannay' AND v.DuKienDenNgay >= @HomNay AND v.DuKienDenNgay <= @CuoiTuan)
           OR (@Loai = 'khongdong' AND v.LanCuoi < @MocDong)
           OR (@Loai = 'chuaxacnhan' AND v.IsXacNhan = 0)
           OR (@Loai = 'giotreo' AND ISNULL(v.GioTreo, 0) > 0)
        ORDER BY CASE WHEN v.DuKienDenNgay < @HomNay THEN 0 WHEN v.DuKienDenNgay = @HomNay THEN 1 ELSE 2 END,
                 CASE WHEN @Loai = 'khongdong' THEN v.LanCuoi END, v.DuKienDenNgay, v.TenCongViec;
        RETURN;
    END

    ;THROW 50803, N'Lệnh không hợp lệ.', 1;
END
GO
