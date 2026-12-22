/* 14/12/2026 — sp_QCV_ConLai: Bảng tải việc ('nhom') + danh sách người khác ('ds') tính cả việc được chuyển đến (AssignTo), khớp dải «Việc của tôi còn» của chính người đó;
   tổng đầu bảng (TongMo / TongQuaHan / TongKhongDong / TongChuaUocGio) đếm không trùng. Sinh từ định nghĩa sống của CSDL trong tên tệp (scratchpad vaa_conlai.py).
   Phục hồi: DOCUMENTS/CongViec/_bk/sp_QCV_ConLai_truoc_assignto_PROD_14-12.sql */
GO
/* =====================================================================================
   13/12/2026 — Đề xuất QLCV P1-E: BẢNG TẢI VIỆC + BẢN TIN SÁNG «Việc của bạn»
   Tệp: DOCUMENTS/CongViec/qcv_taiviec_bantin_13-12.sql — idempotent (CREATE OR ALTER), CHỈ ĐỌC dữ liệu công việc
   Chủ dự án 13/12: làm P1-E; bản tin là kênh MỚI, giữ các nhắc cũ (admin tắt dần ở Cấu hình chung nếu thấy trùng).
   · sp_QCV_ConLai bản 3 (thay bản 2 trong qcv_conlai_ghigio_13-12.sql): lệnh 'nhom' thêm năng lực tuần (8 giờ × ngày làm còn lại,
     trừ Thứ 7 / Chủ nhật / ngày lễ), GioConTuan (giờ dự kiến còn lại của việc đến hạn trong tuần, kể cả quá hạn), GioConLai, ChuaUocGio,
     MucTai DO / VANG / XANH / RANH theo giờ (việc không động > 30 ngày không tính tải); {"TaiViec":1} → thêm người có ghi giờ 60 ngày gần đây dù không còn việc (thấy người rảnh).
     'ds' thêm cột GioDuKien. Các cột cũ giữ nguyên → FE cũ vẫn chạy.
   · sp_QCV_BanTin_Sang (job NhacVanHanh): ngày làm việc, sau 7 giờ, MỘT chuông info / người / ngày — đến hạn hôm nay · quá hạn ·
     chờ bạn duyệt · giờ đã khai tuần này so với giờ chuẩn đến hôm qua; không có gì thì không gửi. Tắt: HT_CAUHINH_CHUNG QCV_BANTIN {"Bat":0}.
   Đã chạy: DEV + PROD 13/12/2026 (chủ dự án «Chạy PROD»; md5 OBJECT_DEFINITION khớp — chú thích này nằm trong định nghĩa, sửa thì chạy lại cả hai bên)
   14/12/2026 (chủ dự án «Đổi thành Còn rảnh»): mức RANH bỏ điều kiện «mọi việc đã ước giờ» — người có việc mở chưa ước giờ, tải < 30%, không quá hạn hiện «Còn rảnh» (trước hiện «Vừa»). Bản trước: md5 17226F3D (DEV = PROD). Đã chạy DEV + PROD 14/12/2026 (chủ dự án «Chạy DEV + PROD»).
   PHỤC HỒI: chạy lại qcv_conlai_ghigio_13-12.sql (bản 2); DROP PROCEDURE dbo.sp_QCV_BanTin_Sang (+ bỏ dòng NhacVanHanh.cs);
             DELETE dbo.DUAN_THONGBAO_NHACVIEC WHERE NguoiTao = N'he-thong:nhacbs-qcv-bantin';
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
                     IsXacNhan BIT, DuKienDenNgay DATE, LanCuoi DATETIME, GioTreo FLOAT, GioDuKien FLOAT);
    INSERT #v (Id, NguoiId, TenCongViec, DuAnId, TrangThaiId, IsXacNhan, DuKienDenNgay, LanCuoi, GioDuKien)
    SELECT v.Id, CASE WHEN @iLenh = 'toi' THEN @TkMe ELSE v.NguoiThucHienId END, v.TenCongViec, v.DuAnId, v.TrangThaiId, ISNULL(v.IsXacNhan, 0),
           CAST(v.DuKienDenNgay AS DATE), CASE WHEN ISNULL(v.NgaySua, v.NgayTao) > v.NgayTao THEN v.NgaySua ELSE v.NgayTao END, CAST(v.GioCongDuKien AS FLOAT)
    FROM dbo.DUAN_QUANLYCONGVIEC v
    WHERE ISNULL(v.IsDeleted, 0) = 0 AND ISNULL(v.TrangThaiId, 0) <> 6
      AND ( (@iLenh = 'toi' AND (v.NguoiThucHienId = @TkMe OR v.AssignTo = @TkMe))
         OR (@iLenh <> 'toi' AND v.NguoiThucHienId IN (SELECT Id FROM @Pv)) );
    -- 14/12 AssignTo nhom: «việc của một người» = người thực hiện HOẶC được chuyển đến (AssignTo) — như 'toi'; nhom / ds thêm việc chuyển đến người trong phạm vi
    IF @iLenh <> 'toi'
        INSERT #v (Id, NguoiId, TenCongViec, DuAnId, TrangThaiId, IsXacNhan, DuKienDenNgay, LanCuoi, GioDuKien)
        SELECT v.Id, v.NguoiThucHienId, v.TenCongViec, v.DuAnId, v.TrangThaiId, ISNULL(v.IsXacNhan, 0),
               CAST(v.DuKienDenNgay AS DATE), CASE WHEN ISNULL(v.NgaySua, v.NgayTao) > v.NgayTao THEN v.NgaySua ELSE v.NgayTao END, CAST(v.GioCongDuKien AS FLOAT)
        FROM dbo.DUAN_QUANLYCONGVIEC v
        WHERE ISNULL(v.IsDeleted, 0) = 0 AND ISNULL(v.TrangThaiId, 0) <> 6 AND v.AssignTo IN (SELECT Id FROM @Pv)
          AND NOT EXISTS (SELECT 1 FROM #v WHERE #v.Id = v.Id);
    -- cặp (việc, người): một việc có thể thuộc 2 người (thực hiện + được chuyển đến)
    CREATE TABLE #vn (Id UNIQUEIDENTIFIER, NguoiId UNIQUEIDENTIFIER, PRIMARY KEY (Id, NguoiId));
    IF @iLenh <> 'toi'
        INSERT #vn SELECT DISTINCT x.Id, x.NguoiId FROM (
            SELECT v.Id, v.NguoiId FROM #v v WHERE v.NguoiId IN (SELECT Id FROM @Pv)
            UNION SELECT v.Id, d.AssignTo FROM #v v JOIN dbo.DUAN_QUANLYCONGVIEC d ON d.Id = v.Id WHERE d.AssignTo IN (SELECT Id FROM @Pv)) x;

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
        /* bản 3 (P1-E bảng tải việc): năng lực = 8 giờ × ngày làm còn lại trong tuần (Thứ Hai–Thứ Sáu, trừ ngày lễ HR_DM_NGAYNGHI_LE);
           cuối tuần / hết ngày làm thì xét tuần sau. Tải = giờ dự kiến còn lại (dự kiến − đã khai, không âm) của việc mở đến hạn trong cửa sổ đó (kể cả quá hạn), BỎ việc không động > N ngày;
           mức tải DO > năng lực · VANG ≥ 80% · RANH < 30% (và không quá hạn; việc chưa ước giờ tính 0 giờ — 14/12) · XANH (chỉ theo giờ; quá hạn / không động là cột riêng). */
        DECLARE @TaiViec BIT = ISNULL(TRY_CAST(JSON_VALUE(@j, '$.TaiViec') AS BIT), 0);
        DECLARE @DenTai DATE = DATEADD(DAY, 4, @DauTuan), @NgayLam INT = 0, @d DATE;
        IF @HomNay > @DenTai SET @DenTai = DATEADD(DAY, 7, @DenTai);
        SET @d = @HomNay;
        WHILE @d <= @DenTai
        BEGIN
            IF (DATEPART(WEEKDAY, @d) + @@DATEFIRST - 2) % 7 < 5
               AND NOT EXISTS (SELECT 1 FROM dbo.HR_DM_NGAYNGHI_LE l WHERE l.Ngay = @d AND ISNULL(l.IsDeleted, 0) = 0 AND ISNULL(l.IsActived, 1) = 1)
                SET @NgayLam += 1;
            SET @d = DATEADD(DAY, 1, @d);
        END
        IF @NgayLam = 0 BEGIN SET @DenTai = DATEADD(DAY, 7, @DenTai); SET @NgayLam = 5; END   -- cả tuần còn lại là lễ
        DECLARE @NangLuc FLOAT = @NgayLam * 8.0;
        CREATE TABLE #hd (UserName VARCHAR(256) PRIMARY KEY);   -- có ghi giờ 60 ngày gần đây (để thấy cả người đang rảnh)
        IF @TaiViec = 1
            INSERT #hd SELECT DISTINCT c.NguoiTao FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c
            WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NgayHoanThanh >= DATEADD(DAY, -60, @HomNay) AND c.NguoiTao IS NOT NULL
              AND c.NguoiTao IN (SELECT t.UserName FROM dbo.TAIKHOAN t WHERE t.Id IN (SELECT Id FROM @Pv));
        SELECT @PhamVi AS PhamVi, CONVERT(VARCHAR(10), @DauTuan, 23) AS DauTuan, @NgayDong AS NgayKhongDong,
               CONVERT(VARCHAR(10), @DenTai, 23) AS DenTai, @NgayLam AS NgayLam, @NangLuc AS NangLuc,
               -- 14/12: tổng KHÔNG TRÙNG (một việc có thể ở 2 dòng người)
               (SELECT COUNT(*) FROM #v WHERE Id IN (SELECT vn.Id FROM #vn vn JOIN dbo.TAIKHOAN tk ON tk.Id = vn.NguoiId AND ISNULL(tk.IsActived, 1) = 1)) AS TongMo,
               (SELECT COUNT(*) FROM #v WHERE Id IN (SELECT vn.Id FROM #vn vn JOIN dbo.TAIKHOAN tk ON tk.Id = vn.NguoiId AND ISNULL(tk.IsActived, 1) = 1) AND DuKienDenNgay < @HomNay) AS TongQuaHan,
               (SELECT COUNT(*) FROM #v WHERE Id IN (SELECT vn.Id FROM #vn vn JOIN dbo.TAIKHOAN tk ON tk.Id = vn.NguoiId AND ISNULL(tk.IsActived, 1) = 1) AND LanCuoi < @MocDong) AS TongKhongDong,
               (SELECT COUNT(*) FROM #v WHERE Id IN (SELECT vn.Id FROM #vn vn JOIN dbo.TAIKHOAN tk ON tk.Id = vn.NguoiId AND ISNULL(tk.IsActived, 1) = 1) AND ISNULL(GioDuKien, 0) <= 0) AS TongChuaUocGio;
        SELECT t.UserName, ISNULL(NULLIF(t.Ten, ''), t.UserName) AS Ten, ISNULL(pb.TenGoi, N'(Chưa có phòng)') AS PhongBan,
               CAST(CASE WHEN t.Id = @TkMe THEN 1 ELSE 0 END AS BIT) AS LaToi,
               COUNT(v.Id) AS Mo,
               SUM(CASE WHEN v.DuKienDenNgay < @HomNay THEN 1 ELSE 0 END) AS QuaHan,
               SUM(CASE WHEN v.DuKienDenNgay >= @HomNay AND v.DuKienDenNgay <= @CuoiTuan THEN 1 ELSE 0 END) AS TuanNay,
               SUM(CASE WHEN v.LanCuoi < @MocDong THEN 1 ELSE 0 END) AS KhongDong,
               SUM(CASE WHEN v.IsXacNhan = 0 THEN 1 ELSE 0 END) AS ChuaXacNhan,
               CAST(ISNULL(SUM(v.GioTreo), 0) AS FLOAT) AS GioTreo,
               CAST(ISNULL(MAX(g.GioTuan), 0) AS FLOAT) AS GioTuan,
               -- bản 3: tải việc
               CAST(ISNULL(SUM(x.Con), 0) AS FLOAT) AS GioConLai,
               CAST(ISNULL(SUM(CASE WHEN v.DuKienDenNgay <= @DenTai THEN x.Con END), 0) AS FLOAT) AS GioConTuan,
               SUM(CASE WHEN v.Id IS NOT NULL AND ISNULL(v.GioDuKien, 0) <= 0 THEN 1 ELSE 0 END) AS ChuaUocGio,
               CASE WHEN ISNULL(SUM(CASE WHEN v.DuKienDenNgay <= @DenTai THEN x.Con END), 0) > @NangLuc THEN 'DO'          -- mức tải chỉ theo giờ; quá hạn có cột riêng
                    WHEN ISNULL(SUM(CASE WHEN v.DuKienDenNgay <= @DenTai THEN x.Con END), 0) >= @NangLuc * 0.8 THEN 'VANG'
                    WHEN ISNULL(SUM(CASE WHEN v.DuKienDenNgay <= @DenTai THEN x.Con END), 0) < @NangLuc * 0.3
                         AND SUM(CASE WHEN v.DuKienDenNgay < @HomNay THEN 1 ELSE 0 END) = 0 THEN 'RANH'   -- «rảnh» khi tải < 30% và không quá hạn (14/12 chủ dự án: việc chưa ước giờ = 0 giờ, không chặn «rảnh»; số việc chưa ước giờ vẫn ở cột ChuaUocGio)
                    ELSE 'XANH' END AS MucTai
        FROM @Pv p
        JOIN dbo.TAIKHOAN t ON t.Id = p.Id AND ISNULL(t.IsActived, 1) = 1
        LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = t.PhongBanId
        LEFT JOIN #vn vn ON vn.NguoiId = t.Id
        LEFT JOIN #v v ON v.Id = vn.Id
        OUTER APPLY (SELECT Con = CASE WHEN v.LanCuoi >= @MocDong AND ISNULL(v.GioDuKien, 0) > ISNULL(v.GioTreo, 0) THEN v.GioDuKien - ISNULL(v.GioTreo, 0) ELSE 0 END) x   -- việc không động > N ngày không tính vào tải (đã có cột «Không động» để dọn)
        LEFT JOIN #g g ON g.UserName = t.UserName
        GROUP BY t.Id, t.UserName, t.Ten, pb.TenGoi
        HAVING COUNT(v.Id) > 0 OR ISNULL(MAX(g.GioTuan), 0) > 0 OR EXISTS (SELECT 1 FROM #hd WHERE #hd.UserName = t.UserName)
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
        -- 14/12 AssignTo nhom: người được xem (mình hoặc người mình quản lý) đều tính cả việc được chuyển đến — khớp số trên Bảng tải việc
        DELETE FROM #v WHERE Id NOT IN (SELECT Id FROM dbo.DUAN_QUANLYCONGVIEC WHERE NguoiThucHienId = @TkXem OR AssignTo = @TkXem);
        IF 1 = 1   -- #v của 'ds' lấy theo NguoiThucHienId trong phạm vi → bổ sung việc được chuyển đến tôi
            INSERT #v (Id, NguoiId, TenCongViec, DuAnId, TrangThaiId, IsXacNhan, DuKienDenNgay, LanCuoi)
            SELECT v.Id, @TkXem, v.TenCongViec, v.DuAnId, v.TrangThaiId, ISNULL(v.IsXacNhan, 0), CAST(v.DuKienDenNgay AS DATE),
                   CASE WHEN ISNULL(v.NgaySua, v.NgayTao) > v.NgayTao THEN v.NgaySua ELSE v.NgayTao END
            FROM dbo.DUAN_QUANLYCONGVIEC v
            WHERE ISNULL(v.IsDeleted, 0) = 0 AND ISNULL(v.TrangThaiId, 0) <> 6 AND v.AssignTo = @TkXem AND NOT EXISTS (SELECT 1 FROM #v WHERE #v.Id = v.Id);
        ;WITH g AS (SELECT c.CongViecId, SUM(CAST(ISNULL(c.SoGioCong, 0) AS FLOAT)) Gio, MAX(c.NgayTao) Lc
                    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c JOIN #v ON #v.Id = c.CongViecId
                    WHERE ISNULL(c.IsDeleted, 0) = 0 AND #v.GioTreo IS NULL GROUP BY c.CongViecId)
        UPDATE #v SET GioTreo = g.Gio, LanCuoi = CASE WHEN g.Lc > #v.LanCuoi THEN g.Lc ELSE #v.LanCuoi END FROM g WHERE g.CongViecId = #v.Id;

        SELECT TOP 300 CAST(v.Id AS VARCHAR(36)) AS Id, v.TenCongViec, ISNULL(d.MaDuAn, d.TenDuAn) AS DuAn, v.TrangThaiId, v.IsXacNhan,
               CONVERT(VARCHAR(10), v.DuKienDenNgay, 23) AS Han,
               CASE WHEN v.DuKienDenNgay < @HomNay THEN DATEDIFF(DAY, v.DuKienDenNgay, @HomNay) ELSE 0 END AS TreNgay,
               CONVERT(VARCHAR(10), v.LanCuoi, 23) AS LanCuoi, DATEDIFF(DAY, v.LanCuoi, GETDATE()) AS SoNgayKhongDong,
               CAST(ISNULL(v.GioTreo, 0) AS FLOAT) AS GioDaKhai, CAST(c.GioCongDuKien AS FLOAT) AS GioDuKien,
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
