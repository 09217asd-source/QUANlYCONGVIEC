/* =====================================================================================
   14/12/2026 — WORKFORCE ĐỢT F (mốc WF-F-1412): TẢI VIỆC & SỨC KHOẺ DỰ ÁN CHO ĐIỀU PHỐI
   Tệp: DOCUMENTS/ChamCong/CongTy/cc_workforce_dotF_14-12.sql — idempotent (CREATE OR ALTER), CHỈ ĐỌC dữ liệu nghiệp vụ.
   Chủ dự án 14/12 «Làm tiếp Đợt F» (báo cáo DOCUMENTS/HeThong/RaSoat_Workforce_5TrucCot_14-12.md).
   1) sp_QCV_ConLai 'nhom' (Bảng tải việc): năng lực từng người trừ giờ nghỉ phép đã duyệt; {"TuanSau":1} tuần làm việc kế tiếp;
      mức NGHI; cột GioNghi / NangLucNguoi / PhanTramTai / KietSuc (fn_CC_KietSuc Đợt E — chỉ người quản lý thấy).
   2) sp_DUAN_QuanTriChiPhi lệnh CO_DS «Dự án có cờ»: đỏ (vượt kế hoạch / quỹ giờ) → vàng (≥ 80% / dự báo vượt) → chưa dự trù có giờ;
      Kế toán / tài chính đầy đủ mọi dự án, người khác dự án mình chủ trì. BE route chiphiduan/quantri-co-ds (quyền Xem Kế hoạch chi phí).
   Sinh từ định nghĩa sống PROD (scratchpad sinh_f1.py / sinh_f2.py). Sao lưu bản trước: _bk_sp_QCV_ConLai_truoc_wfF_20261214.sql,
   _bk_sp_DUAN_QuanTriChiPhi_truoc_wfF_20261214.sql (cùng thư mục) — PHỤC HỒI: chạy hai tệp sao lưu.
   Đã chạy: DEV + PROD 14/12/2026 ✓ (md5 khớp: sp_QCV_ConLai FBA2DF8B · sp_DUAN_QuanTriChiPhi 6A853EC7)
   ===================================================================================== */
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
   14/12/2026 WF-F-1412 (Workforce Đợt F, DOCUMENTS/ChamCong/CongTy/cc_workforce_dotF_14-12.sql): 'nhom' — năng lực từng người trừ giờ nghỉ phép đã duyệt
     (NS_NGHIPHEP TrangThaiDuyetId 2, ngày làm trong cửa sổ), mức NGHI khi nghỉ cả cửa sổ và không có tải; {"TuanSau":1} = tuần làm việc kế tiếp (tải = việc đến hạn trong tuần đó);
     cột mới GioNghi · NangLucNguoi · PhanTramTai · KietSuc / KietSucNd (fn_CC_KietSuc, không cho chính mình). Bản trước md5 AF324D9A → _bk_sp_QCV_ConLai_truoc_wfF_20261214.sql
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
        -- WF-F-1412: {"TuanSau":1} → tuần làm việc kế tiếp (Thứ Hai–Thứ Sáu sau cửa sổ hiện tại); bảng @NgL giữ ngày làm để trừ nghỉ phép từng người
        DECLARE @TuanSau BIT = ISNULL(TRY_CAST(JSON_VALUE(@j, '$.TuanSau') AS BIT), 0), @TuTai DATE = @HomNay, @VongLam INT = 0;
        IF @TuanSau = 1 BEGIN SET @TuTai = DATEADD(DAY, 3, @DenTai); SET @DenTai = DATEADD(DAY, 7, @DenTai); END
        DECLARE @NgL TABLE (Ngay DATE PRIMARY KEY);
        WHILE @NgayLam = 0 AND @VongLam < 3
        BEGIN
            SET @d = @TuTai;
            WHILE @d <= @DenTai
            BEGIN
                IF (DATEPART(WEEKDAY, @d) + @@DATEFIRST - 2) % 7 < 5
                   AND NOT EXISTS (SELECT 1 FROM dbo.HR_DM_NGAYNGHI_LE l WHERE l.Ngay = @d AND ISNULL(l.IsDeleted, 0) = 0 AND ISNULL(l.IsActived, 1) = 1)
                BEGIN SET @NgayLam += 1; INSERT @NgL VALUES (@d); END
                SET @d = DATEADD(DAY, 1, @d);
            END
            IF @NgayLam = 0 BEGIN SET @TuTai = DATEADD(DAY, 3, @DenTai); SET @DenTai = DATEADD(DAY, 7, @DenTai); END   -- cả tuần là lễ → tuần sau
            SET @VongLam += 1;
        END
        IF @NgayLam = 0 SET @NgayLam = 5;
        DECLARE @NangLuc FLOAT = @NgayLam * 8.0;
        -- WF-F-1412: giờ nghỉ phép đã duyệt trong cửa sổ (một ngày: số giờ của đơn nếu < 8, còn lại 8 giờ / ngày làm)
        CREATE TABLE #nghi (TkId UNIQUEIDENTIFIER PRIMARY KEY, GioNghi FLOAT);
        INSERT #nghi
        SELECT z.UserId, SUM(z.Gio) FROM (
            SELECT np.UserId, n.Ngay,
                   MAX(CASE WHEN CAST(np.TuNgay AS DATE) = CAST(np.DenNgay AS DATE) AND ISNULL(np.GioHuongLuong, 0) + ISNULL(np.GioKhongHuongLuong, 0) > 0
                                 AND ISNULL(np.GioHuongLuong, 0) + ISNULL(np.GioKhongHuongLuong, 0) < 8
                            THEN ISNULL(np.GioHuongLuong, 0) + ISNULL(np.GioKhongHuongLuong, 0) ELSE 8 END) AS Gio
            FROM dbo.NS_NGHIPHEP np JOIN @NgL n ON n.Ngay >= CAST(np.TuNgay AS DATE) AND n.Ngay <= CAST(np.DenNgay AS DATE)
            WHERE ISNULL(np.IsDeleted, 0) = 0 AND np.TrangThaiDuyetId = 2 AND np.UserId IN (SELECT Id FROM @Pv)
            GROUP BY np.UserId, n.Ngay) z
        GROUP BY z.UserId;
        -- WF-F-1412: dấu hiệu làm việc quá sức (chỉ người quản lý / toàn công ty thấy — không cho chính mình)
        DECLARE @KsF TABLE (TkId UNIQUEIDENTIFIER PRIMARY KEY, SoNgay INT, MoTa NVARCHAR(300));
        IF @PhamVi <> 'CANHAN' INSERT @KsF SELECT k.TkId, k.SoNgay, k.MoTa FROM dbo.fn_CC_KietSuc(DATEADD(DAY, -1, @HomNay)) k WHERE k.TkId IN (SELECT Id FROM @Pv) AND k.TkId <> @TkMe;
        CREATE TABLE #hd (UserName VARCHAR(256) PRIMARY KEY);   -- có ghi giờ 60 ngày gần đây (để thấy cả người đang rảnh)
        IF @TaiViec = 1
            INSERT #hd SELECT DISTINCT c.NguoiTao FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c
            WHERE ISNULL(c.IsDeleted, 0) = 0 AND c.NgayHoanThanh >= DATEADD(DAY, -60, @HomNay) AND c.NguoiTao IS NOT NULL
              AND c.NguoiTao IN (SELECT t.UserName FROM dbo.TAIKHOAN t WHERE t.Id IN (SELECT Id FROM @Pv));
        SELECT @PhamVi AS PhamVi, CONVERT(VARCHAR(10), @DauTuan, 23) AS DauTuan, @NgayDong AS NgayKhongDong,
               CONVERT(VARCHAR(10), @DenTai, 23) AS DenTai, @NgayLam AS NgayLam, @NangLuc AS NangLuc,
               CONVERT(VARCHAR(10), @TuTai, 23) AS TuTai, @TuanSau AS TuanSau,   -- WF-F-1412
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
               CAST(ISNULL(SUM(y.ConCs), 0) AS FLOAT) AS GioConTuan,
               SUM(CASE WHEN v.Id IS NOT NULL AND ISNULL(v.GioDuKien, 0) <= 0 THEN 1 ELSE 0 END) AS ChuaUocGio,
               -- WF-F-1412: năng lực từng người = năng lực cửa sổ − giờ nghỉ phép đã duyệt
               CAST(ISNULL(nl.GioNghi, 0) AS FLOAT) AS GioNghi,
               CAST(CASE WHEN (@NangLuc - ISNULL(nl.GioNghi, 0)) > 0 THEN (@NangLuc - ISNULL(nl.GioNghi, 0)) ELSE 0 END AS FLOAT) AS NangLucNguoi,
               CASE WHEN (@NangLuc - ISNULL(nl.GioNghi, 0)) > 0 THEN CAST(ROUND(ISNULL(SUM(y.ConCs), 0) * 100.0 / (@NangLuc - ISNULL(nl.GioNghi, 0)), 0) AS INT) END AS PhanTramTai,
               MAX(ks.SoNgay) AS KietSuc, MAX(ks.MoTa) AS KietSucNd,
               CASE WHEN (@NangLuc - ISNULL(nl.GioNghi, 0)) <= 0 AND ISNULL(SUM(y.ConCs), 0) = 0 THEN 'NGHI'
                    WHEN ISNULL(SUM(y.ConCs), 0) > (@NangLuc - ISNULL(nl.GioNghi, 0)) THEN 'DO'          -- mức tải chỉ theo giờ; quá hạn có cột riêng
                    WHEN ISNULL(SUM(y.ConCs), 0) >= (@NangLuc - ISNULL(nl.GioNghi, 0)) * 0.8 THEN 'VANG'
                    WHEN ISNULL(SUM(y.ConCs), 0) < (@NangLuc - ISNULL(nl.GioNghi, 0)) * 0.3
                         AND SUM(CASE WHEN v.DuKienDenNgay < @HomNay THEN 1 ELSE 0 END) = 0 THEN 'RANH'   -- «rảnh» khi tải < 30% và không quá hạn (14/12 chủ dự án: việc chưa ước giờ = 0 giờ, không chặn «rảnh»; số việc chưa ước giờ vẫn ở cột ChuaUocGio)
                    ELSE 'XANH' END AS MucTai
        FROM @Pv p
        JOIN dbo.TAIKHOAN t ON t.Id = p.Id AND ISNULL(t.IsActived, 1) = 1
        LEFT JOIN dbo.DM_PHONGBAN pb ON pb.Id = t.PhongBanId
        LEFT JOIN #vn vn ON vn.NguoiId = t.Id
        LEFT JOIN #v v ON v.Id = vn.Id
        OUTER APPLY (SELECT Con = CASE WHEN v.LanCuoi >= @MocDong AND ISNULL(v.GioDuKien, 0) > ISNULL(v.GioTreo, 0) THEN v.GioDuKien - ISNULL(v.GioTreo, 0) ELSE 0 END) x   -- việc không động > N ngày không tính vào tải (đã có cột «Không động» để dọn)
        OUTER APPLY (SELECT ConCs = CASE WHEN v.DuKienDenNgay <= @DenTai AND (@TuanSau = 0 OR v.DuKienDenNgay >= @TuTai) THEN x.Con END) y   -- WF-F-1412: tuần tới = việc đến hạn trong tuần đó
        LEFT JOIN #g g ON g.UserName = t.UserName
        LEFT JOIN #nghi nl ON nl.TkId = t.Id
        LEFT JOIN @KsF ks ON ks.TkId = t.Id
        GROUP BY t.Id, t.UserName, t.Ten, pb.TenGoi, nl.GioNghi
        HAVING COUNT(v.Id) > 0 OR ISNULL(MAX(g.GioTuan), 0) > 0 OR EXISTS (SELECT 1 FROM #hd WHERE #hd.UserName = t.UserName) OR nl.GioNghi > 0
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
/* 14/12/2026 WF-F-1412 (Workforce Đợt F): + lệnh CO_DS «Dự án có cờ» (đỏ → vàng → chưa dự trù) cho chủ trì / Ban Giám đốc / Kế toán. Bản trước md5 0C8F8B3B → DOCUMENTS/ChamCong/CongTy/_bk_sp_DUAN_QuanTriChiPhi_truoc_wfF_20261214.sql */

/* sp_DUAN_QuanTriChiPhi = bản Đợt 7 + Đợt 8 + 8b (PHANLOAI_TATCA mọi dự án, PHANLOAI_LUU không cần dự án; Đợt 8: PHANLOAI_DS / PHANLOAI_LUU; lợi nhuận triển khai trừ xúc tiến / vận hành thực tế). Đợt 7: COCAU_*. Đợt 6: mức xem 0 giờ / 1 PM (ngân sách triển khai, quỹ giờ, lợi nhuận cấp 1) / 2 tài chính đầy đủ (giá trị HĐ, thuế, đơn giá giờ, lợi nhuận ròng); việc con kế thừa gói */
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_QuanTriChiPhi
    @iLenh      VARCHAR(20),
    @iDuAnId    UNIQUEIDENTIFIER = NULL,
    @iUserName  NVARCHAR(256) = NULL,
    @iMucXem    INT = 0,          -- 0: chỉ giờ + %, >= 1: kèm số tiền
    @iSuaKT     BIT = 0,          -- quyền Sửa «Kế toán · Định mức chi phí dự án»
    @iDanhSach  NVARCHAR(MAX) = NULL,  -- NOIBO_LUU / CAPBAC_LUU / RNC_LUU / KIEM_GIO / LYDO_LUU / GIAITRINH_LUU / TIENDO_LUU / GOIKHOAN_*: JSON
    @iSuaGoi    BIT = 0            -- Đợt 5: BE — quyền Sửa chức năng 'duan_goikhoangiocontroller' «Dự án · Gói việc khoán giờ»
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @tien BIT = CASE WHEN @iMucXem >= 1 OR @iSuaKT = 1 THEN 1 ELSE 0 END,   -- PM trở lên: ngân sách triển khai, kế hoạch / thực tế, lợi nhuận triển khai
            @full BIT = CASE WHEN @iMucXem >= 2 OR @iSuaKT = 1 THEN 1 ELSE 0 END;   -- Đợt 6: «Dự án · Tài chính đầy đủ» — giá trị HĐ, thuế, đơn giá giờ vốn, lợi nhuận ròng

    -- bảng tạm sp_DUAN_KHCP_TheoDoi TATCA ghi vào (tạo một lần cho DUAN / NHAC / COCAU_* — một thủ tục không tạo trùng tên hai lần)
    IF @iLenh IN ('DUAN', 'NHAC', 'COCAU_DOC', 'COCAU_LUU', 'CO_DS')   -- WF-F-1412: + CO_DS
        CREATE TABLE #tatca (DuAnId VARCHAR(36), MaDuAn NVARCHAR(255), TenDuAn NVARCHAR(MAX), NguoiChuTriId UNIQUEIDENTIFIER, TinhTrang VARCHAR(20),
                             KeHoach FLOAT, TongThucTe FLOAT, TyLeDung FLOAT, LoiNhuanUoc FLOAT);

    IF @iLenh IN ('DUAN', 'NHAC')
    BEGIN
        IF @iDuAnId IS NULL THROW 52201, N'Chọn một dự án.', 1;
        -- số Kế hoạch chi phí của đúng dự án (cùng nguồn màn Kế hoạch chi phí / Chi phí dự án); quyền tiền xét ở @tien bên dưới
        EXEC dbo.sp_DUAN_KHCP_TheoDoi @iLenh = 'TATCA', @iDuAnId = @iDuAnId, @iMucXem = 2;
        SELECT s.*, k.TinhTrang TinhTrangKH, CAST(ISNULL(k.KeHoach, 0) AS DECIMAL(19, 0)) KeHoach, CAST(ISNULL(k.TongThucTe, 0) AS DECIMAL(19, 0)) ChiPhiThucTe,
               CAST(k.TyLeDung AS DECIMAL(9, 1)) PhanTramDung,
               TrangThai = CASE WHEN s.LaNoiBo = 1 THEN 'NOIBO' WHEN ISNULL(k.TinhTrang, 'CHUA_KH') IN ('CHUA_KH', 'PS_KHONG_KH') THEN 'CHUADUTRU' ELSE 'CODUTRU' END,
               Den = CASE WHEN s.LaNoiBo = 1 OR ISNULL(k.TinhTrang, 'CHUA_KH') IN ('CHUA_KH', 'PS_KHONG_KH') THEN NULL
                          WHEN k.TinhTrang = 'VUOT' THEN 'DO' WHEN k.TinhTrang IN ('SAP_VUOT', 'SE_VUOT') THEN 'VANG' ELSE 'XANH' END
        INTO #sk
        FROM dbo.fn_DUAN_SucKhoe(@iDuAnId) s LEFT JOIN #tatca k ON k.DuAnId = CAST(s.DuAnId AS VARCHAR(36));
        IF NOT EXISTS (SELECT 1 FROM #sk) THROW 52202, N'Không tìm thấy dự án.', 1;
        DECLARE @khoa NVARCHAR(200) = 'dutru|' + LOWER(CAST(@iDuAnId AS VARCHAR(36))) + '|' + CONVERT(VARCHAR(10), GETDATE(), 23);

        IF @iLenh = 'DUAN'
        BEGIN
            -- Đợt 2: quỹ giờ theo hạng mục + cả dự án (fn_DUAN_QuyGio — đơn giá cấp bậc chỉ cho kế hoạch)
            SELECT * INTO #qg FROM dbo.fn_DUAN_QuyGio(@iDuAnId, (SELECT KeHoach FROM #sk));
            DECLARE @quy DECIMAL(18, 1) = (SELECT QuyGio FROM #qg WHERE LaTong = 1), @daLam DECIMAL(18, 2) = (SELECT GioDaLam FROM #sk);
            -- Đợt 3: tiến độ (PM ghi đè > sản lượng / khối lượng kế hoạch > việc xong theo giờ dự kiến) → EAC; < 10% không dự báo
            SELECT * INTO #td FROM dbo.fn_DUAN_TienDoEAC(@iDuAnId);
            DECLARE @td DECIMAL(9, 2) = (SELECT TienDo FROM #td),
                    @suaTd BIT = CASE WHEN @iSuaKT = 1 OR dbo.fn_DUAN_LaChuTri(@iUserName, @iDuAnId) = 1 THEN 1 ELSE 0 END;
            DECLARE @eacGio DECIMAL(18, 1) = CASE WHEN @td >= 10 AND @daLam > 0 THEN ROUND(@daLam * 100.0 / @td, 1) END,
                    @eacTien DECIMAL(19, 0) = CASE WHEN @td >= 10 AND (SELECT ChiPhiThucTe FROM #sk) > 0 THEN ROUND((SELECT ChiPhiThucTe FROM #sk) * 100.0 / @td, 0) END;
            DECLARE @cdt DECIMAL(19, 0) = (SELECT COALESCE(NULLIF(TranDinhMuc, 0), NULLIF(KeHoach, 0)) FROM #sk),
                    @thue DECIMAL(9, 2) = COALESCE((SELECT TyLeDuPhongThue FROM dbo.DUAN_KHOAN WHERE DuAnId = @iDuAnId),
                                                   (SELECT TyLe FROM dbo.DUAN_KHOAN_TYLE WHERE LoaiDuAnId = '00000000-0000-0000-0000-000000000000'), 17);
            -- Đợt 8: xúc tiến / vận hành thực tế (khoản chi đã phân loại) không thuộc triển khai
            DECLARE @xtvh DECIMAL(19, 0) = 0;
            IF EXISTS (SELECT 1 FROM dbo.DUAN_CHIPHI_PHANLOAI WHERE DuAnId = @iDuAnId AND Khoan IN ('XT_A', 'XT_B', 'VH'))
                SELECT @xtvh = ISNULL(SUM(f.SoTien), 0) FROM dbo.fn_DUAN_ChiPhiThucTe('2000-01-01', CAST(GETDATE() AS DATE)) f
                JOIN dbo.DUAN_CHIPHI_PHANLOAI p ON p.Nguon = f.Nguon AND p.NguonId = f.NguonId AND p.Khoan IN ('XT_A', 'XT_B', 'VH')
                WHERE f.DuAnId = @iDuAnId AND f.TinhVao = 1 OPTION (MAXRECURSION 1000);
            DECLARE @vuotChua INT = (SELECT COUNT(*) FROM dbo.fn_DUAN_GioVuot(@iDuAnId, @quy) v WHERE v.GioVuot > 0 AND v.LyDoId IS NULL);
            IF @iMucXem < 0   -- ngoài phạm vi dự án: chỉ có / chưa dự trù
                SELECT (SELECT DuAnId, MaDuAn, TenDuAn, TrangThai, XemTien = CAST(0 AS BIT), ChiTrangThai = CAST(1 AS BIT) FROM #sk FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
            ELSE
                SELECT (SELECT s.DuAnId, s.MaDuAn, s.TenDuAn, s.TrangThai, s.TinhTrangKH, s.LaNoiBo, s.Den, s.PhanTramDung,   -- s.TienDo (cột dự án) thay bằng tiến độ EAC bên dưới
                               s.GioDaLam, s.Gio7Ngay, s.SoNguoi, s.SoHangMuc, s.HangMucChuaLoai, XemTien = @tien,
                               XemDayDu = @full,
                               GiaTri = CASE WHEN @full = 1 THEN s.GiaTri END, KeHoach = CASE WHEN @tien = 1 THEN s.KeHoach END,
                               Thue = CASE WHEN @full = 1 THEN @thue END,
                               -- Đợt 6: ngân sách triển khai C_DT = trần định mức theo hạng mục (có dòng hạng mục HĐ), chưa có thì kế hoạch chi phí đã lập
                               CDT = CASE WHEN @tien = 1 THEN @cdt END, NguonCDT = CASE WHEN s.TranDinhMuc > 0 THEN 'DINHMUC' WHEN s.KeHoach > 0 THEN 'KEHOACH' END,
                               LoiNhuanTrienKhai = CASE WHEN @tien = 1 AND @cdt > 0 THEN @cdt - (s.ChiPhiThucTe - @xtvh) END,
                               XucTienVanHanhThucTe = CASE WHEN @full = 1 AND @xtvh > 0 THEN @xtvh END,
                               LoiNhuanRong = CASE WHEN @full = 1 AND s.GiaTri > 0 THEN CAST(ROUND(s.GiaTri * (1 - @thue / 100.0), 0) AS DECIMAL(19, 0)) - s.ChiPhiThucTe END,
                               ChiPhiThucTe = CASE WHEN @tien = 1 THEN s.ChiPhiThucTe END,
                               ConLai = CASE WHEN @tien = 1 AND s.KeHoach > 0 THEN s.KeHoach - s.ChiPhiThucTe END,
                               TranDinhMuc = CASE WHEN @tien = 1 THEN s.TranDinhMuc END,
                               KeHoachVuotDinhMuc = CAST(CASE WHEN s.TranDinhMuc > 0 AND s.KeHoach > s.TranDinhMuc THEN 1 ELSE 0 END AS BIT),
                               QuyGio = @quy, GioConLai = CASE WHEN @quy > 0 THEN @quy - @daLam END,
                               PhanTramGio = CASE WHEN @quy > 0 THEN CAST(ROUND(@daLam * 100.0 / @quy, 1) AS DECIMAL(9, 1)) END,
                               DenGio = CASE WHEN ISNULL(@quy, 0) <= 0 THEN NULL WHEN @daLam > @quy THEN 'DO' WHEN @daLam >= @quy * 0.8 THEN 'VANG' ELSE 'XANH' END,
                               NguonQuy = (SELECT RNCTu FROM #qg WHERE LaTong = 1), PTBTu = (SELECT PTBTu FROM #qg WHERE LaTong = 1),
                               PTB = CASE WHEN @full = 1 THEN (SELECT PTB FROM #qg WHERE LaTong = 1) END,
                               RNCChung = (SELECT RNC FROM #qg WHERE LaTong = 1), SuaKT = @iSuaKT,
                               TienDo = @td, TienDoTu = (SELECT TienDoTu FROM #td), TienDoTuDong = (SELECT TienDoTuDong FROM #td), TienDoTuDongTu = (SELECT TuDongTu FROM #td),
                               TienDoGhiChu = (SELECT GhiChu FROM #td), SuaTienDo = @suaTd,
                               EACGio = @eacGio, DuBaoVuotGio = CASE WHEN @eacGio > @quy AND @quy > 0 THEN @eacGio - @quy END,
                               EACTien = CASE WHEN @tien = 1 THEN @eacTien END,
                               DuBaoVuotTien = CASE WHEN @tien = 1 AND @eacTien > s.KeHoach AND s.KeHoach > 0 THEN @eacTien - s.KeHoach END,
                               DenDuBao = CASE WHEN (@eacGio > @quy AND @quy > 0) OR (@eacTien > s.KeHoach AND s.KeHoach > 0) THEN 'VANG' END,
                               SoDongVuotChuaLyDo = @vuotChua,
                               HangMuc = (SELECT q.KhoanLoaiId, q.TenLoai, C = CASE WHEN @tien = 1 THEN q.C END, q.RNC, q.RNCTu, q.QuyGio,
                                                 GioGoi = g.Gio, SoViecGoi = g.SoViec   -- Đợt 5b: giờ đã dùng của các việc gắn gói khoán nhóm này
                                          FROM #qg q
                                          OUTER APPLY (SELECT SUM(ISNULL(x.Gio, 0)) Gio, COUNT(*) SoViec FROM dbo.vw_DUAN_GoiKhoan_Viec k
                                                       JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.Id = k.CongViecId AND ISNULL(v.IsDeleted, 0) = 0
                                                       OUTER APPLY (SELECT SUM(CAST(ISNULL(c.SoGioCong, 0) AS DECIMAL(18, 2))) Gio FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c
                                                                    WHERE c.CongViecId = v.Id AND ISNULL(c.IsDeleted, 0) = 0) x
                                                       WHERE k.KhoanLoaiId = q.KhoanLoaiId HAVING COUNT(*) > 0) g
                                          WHERE q.LaTong = 0 ORDER BY q.ThuTu, q.TenLoai FOR JSON PATH),
                               DaNhacHomNay = CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC n WHERE n.NguoiTao = N'he-thong:nhacbs-dutru'
                                                 AND n.NgayNhac >= CAST(GETDATE() AS DATE) AND ISJSON(n.NoiDung) = 1 AND JSON_VALUE(n.NoiDung, '$.Khoa') = @khoa) THEN 1 ELSE 0 END AS BIT)
                        FROM #sk s FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
            RETURN;
        END

        -- NHAC
        DECLARE @ma NVARCHAR(255), @ten NVARCHAR(MAX), @ct UNIQUEIDENTIFIER, @tt VARCHAR(20), @gio DECIMAL(18, 2), @cp DECIMAL(19, 0), @nguoiTen NVARCHAR(256);
        SELECT @ma = MaDuAn, @ten = TenDuAn, @ct = NguoiChuTriId, @tt = TrangThai, @gio = GioDaLam, @cp = ChiPhiThucTe FROM #sk;
        IF @tt <> 'CHUADUTRU' THROW 52203, N'Dự án đã có kế hoạch chi phí (hoặc là dự án nội bộ) — không cần nhắc.', 1;
        SELECT @nguoiTen = ISNULL(NULLIF(Ten, N''), UserName) FROM dbo.TAIKHOAN WHERE UserName = @iUserName;
        CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(3000), Url NVARCHAR(1000), MucDo VARCHAR(20), Khoa NVARCHAR(200));
        INSERT #NhacGui (UserId, TieuDe, Nd, Url, MucDo, Khoa)
        SELECT DISTINCT u.Id,
               N'Dự án «' + ISNULL(@ma, N'') + N'» chưa lập kế hoạch chi phí (dự trù)',
               ISNULL(@nguoiTen, @iUserName) + N' nhắc: dự án «' + LEFT(ISNULL(@ten, N''), 300) + N'» chưa có kế hoạch chi phí. Đã ghi '
                 + FORMAT(@gio, 'N1', 'vi-VN') + N' giờ công' + CASE WHEN @cp > 0 THEN N', đã phát sinh chi phí' ELSE N'' END
                 + N' — sẽ tự vào so sánh kế hoạch / thực tế ngay khi lập kế hoạch.',
               N'/KeHoachChiPhi/Index?lap=' + LOWER(CAST(@iDuAnId AS VARCHAR(36))), 'warn', @khoa
        FROM (SELECT @ct Id WHERE @ct IS NOT NULL
              UNION SELECT q.TaiKhoanId FROM dbo.fn_HT_QuyenHieuLuc_Bang(NULL) q
                    WHERE q.ControllerName = 'ketoan_dinhmucchiphicontroller' AND q.Ma & 4 = 4 AND LOWER(q.UserName) <> 'admin') u
        JOIN dbo.TAIKHOAN a ON a.Id = u.Id
        WHERE a.UserName <> ISNULL(@iUserName, N'');
        IF NOT EXISTS (SELECT 1 FROM #NhacGui) THROW 52204, N'Dự án chưa có người chủ trì và chưa ai được giao «Kế toán · Định mức chi phí dự án» — báo admin phân công.', 1;
        DECLARE @kq TABLE (SoChuong INT);
        INSERT @kq EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'dutru', @iLoaiNhac = N'NHAC';
        SELECT (SELECT SoChuong = (SELECT TOP 1 SoChuong FROM @kq), SoNguoiNhan = (SELECT COUNT(DISTINCT UserId) FROM #NhacGui)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    IF @iLenh = 'CO_DS'   -- WF-F-1412 «Dự án có cờ»: chỉ đọc, cùng số Kế hoạch chi phí (sp_DUAN_KHCP_TheoDoi TATCA) + quỹ giờ / tiến độ / dự báo khi xong như thanh sức khoẻ.
    BEGIN                 -- phạm vi: mức ≥ 1 (Kế toán / tài chính đầy đủ) mọi dự án; còn lại chỉ dự án mình chủ trì (thấy tiền như thanh sức khoẻ). Ứng viên: đang vượt / sắp vượt
                          -- kế hoạch HOẶC có ghi giờ 60 ngày gần đây (chưa kết thúc). Mức: DO vượt kế hoạch / vượt quỹ giờ · VANG ≥ 80% / dự báo vượt · CHUA chưa dự trù mà đang có giờ.
        DECLARE @coTk UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
        DECLARE @coTat BIT = CASE WHEN @iMucXem >= 1 OR @iSuaKT = 1 THEN 1 ELSE 0 END;
        DECLARE @coTien BIT = CASE WHEN @tien = 1 OR @coTat = 0 THEN 1 ELSE 0 END;   -- chỉ dự án mình chủ trì → mức PM
        EXEC dbo.sp_DUAN_KHCP_TheoDoi @iLenh = 'TATCA', @iMucXem = 2;
        CREATE TABLE #coU (Id UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT #coU SELECT d.Id FROM dbo.DUAN_QUANLYDUAN d
        WHERE ISNULL(d.IsDeleted, 0) = 0 AND ISNULL(d.TrangThaiDuAnId, 0) <> 6
          AND (@coTat = 1 OR (@coTk IS NOT NULL AND d.NguoiChuTriId = @coTk))
          AND (EXISTS (SELECT 1 FROM #tatca k WHERE k.DuAnId = CAST(d.Id AS VARCHAR(36)) AND k.TinhTrang IN ('VUOT', 'SAP_VUOT', 'SE_VUOT'))
               OR EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC v JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET ct ON ct.CongViecId = v.Id AND ISNULL(ct.IsDeleted, 0) = 0
                          WHERE v.DuAnId = d.Id AND ISNULL(v.IsDeleted, 0) = 0 AND ct.NgayHoanThanh >= DATEADD(DAY, -60, CAST(GETDATE() AS DATE))));
        SELECT u.Id, s.MaDuAn, s.TenDuAn, s.NguoiChuTriId, s.LaNoiBo, s.GioDaLam, s.Gio7Ngay, k.TinhTrang,
               CAST(ISNULL(k.KeHoach, 0) AS DECIMAL(19, 0)) KeHoach, CAST(ISNULL(k.TongThucTe, 0) AS DECIMAL(19, 0)) ThucTe, CAST(k.TyLeDung AS DECIMAL(9, 1)) PhanTramDung,
               CAST(q.QuyGio AS DECIMAL(18, 1)) QuyGio, td.TienDo
        INTO #co
        FROM #coU u CROSS APPLY dbo.fn_DUAN_SucKhoe(u.Id) s
        LEFT JOIN #tatca k ON k.DuAnId = CAST(u.Id AS VARCHAR(36))
        OUTER APPLY (SELECT QuyGio FROM dbo.fn_DUAN_QuyGio(u.Id, k.KeHoach) WHERE LaTong = 1) q
        OUTER APPLY (SELECT TienDo FROM dbo.fn_DUAN_TienDoEAC(u.Id)) td;
        ;WITH x AS (
            SELECT c.*, ISNULL(NULLIF(t.Ten, N''), t.UserName) ChuTri,
                   DenTien = CASE WHEN c.LaNoiBo = 1 THEN NULL WHEN ISNULL(c.TinhTrang, 'CHUA_KH') IN ('CHUA_KH', 'PS_KHONG_KH') THEN 'CHUA'
                                  WHEN c.TinhTrang = 'VUOT' THEN 'DO' WHEN c.TinhTrang IN ('SAP_VUOT', 'SE_VUOT') THEN 'VANG' END,
                   DenGio = CASE WHEN ISNULL(c.QuyGio, 0) <= 0 THEN NULL WHEN c.GioDaLam > c.QuyGio THEN 'DO' WHEN c.GioDaLam >= c.QuyGio * 0.8 THEN 'VANG' END,
                   EACGio = CASE WHEN c.TienDo >= 10 AND c.GioDaLam > 0 THEN CAST(ROUND(c.GioDaLam * 100.0 / c.TienDo, 1) AS DECIMAL(18, 1)) END,
                   EACTien = CASE WHEN c.TienDo >= 10 AND c.ThucTe > 0 THEN CAST(ROUND(c.ThucTe * 100.0 / c.TienDo, 0) AS DECIMAL(19, 0)) END
            FROM #co c LEFT JOIN dbo.TAIKHOAN t ON t.Id = c.NguoiChuTriId),
        y AS (
            SELECT x.*,
                   DuBao = CASE WHEN (x.EACGio > x.QuyGio AND x.QuyGio > 0) OR (x.EACTien > x.KeHoach AND x.KeHoach > 0) THEN 1 ELSE 0 END,
                   Muc = CASE WHEN x.DenTien = 'DO' OR x.DenGio = 'DO' THEN 'DO'
                              WHEN x.DenTien = 'VANG' OR x.DenGio = 'VANG' OR (x.EACGio > x.QuyGio AND x.QuyGio > 0) OR (x.EACTien > x.KeHoach AND x.KeHoach > 0) THEN 'VANG'
                              WHEN x.DenTien = 'CHUA' AND x.GioDaLam > 0 THEN 'CHUA' END
            FROM x)
        SELECT (SELECT XemTien = @coTien, TatCa = @coTat,
                       SoDo = (SELECT COUNT(*) FROM y WHERE Muc = 'DO'), SoVang = (SELECT COUNT(*) FROM y WHERE Muc = 'VANG'), SoChua = (SELECT COUNT(*) FROM y WHERE Muc = 'CHUA'),
                       Ds = (SELECT DuAnId = CAST(y.Id AS VARCHAR(36)), y.MaDuAn, y.TenDuAn, y.ChuTri, y.Muc, y.DenTien, y.DenGio, y.DuBao,
                                    y.PhanTramDung, y.GioDaLam, y.Gio7Ngay, y.QuyGio,
                                    PhanTramGio = CASE WHEN y.QuyGio > 0 THEN CAST(ROUND(y.GioDaLam * 100.0 / y.QuyGio, 1) AS DECIMAL(9, 1)) END,
                                    y.TienDo, y.EACGio,
                                    KeHoach = CASE WHEN @coTien = 1 THEN y.KeHoach END, ThucTe = CASE WHEN @coTien = 1 THEN y.ThucTe END,
                                    EACTien = CASE WHEN @coTien = 1 THEN y.EACTien END
                             FROM y WHERE y.Muc IS NOT NULL
                             ORDER BY CASE y.Muc WHEN 'DO' THEN 0 WHEN 'VANG' THEN 1 ELSE 2 END, ISNULL(y.PhanTramDung, 0) DESC, y.Gio7Ngay DESC
                             FOR JSON PATH)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    IF @iLenh = 'NOIBO_DS'
    BEGIN
        IF @iSuaKT = 0 AND @iMucXem < 1 THROW 52205, N'Cần quyền «Kế toán · Định mức chi phí dự án».', 1;
        ;WITH g AS (SELECT v.DuAnId, SUM(CAST(ISNULL(c.SoGioCong, 0) AS DECIMAL(18, 2))) Gio, MAX(c.NgayHoanThanh) GioCuoi
                    FROM dbo.DUAN_QUANLYCONGVIEC v
                    JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET c ON c.CongViecId = v.Id AND ISNULL(c.IsDeleted, 0) = 0
                    WHERE ISNULL(v.IsDeleted, 0) = 0 AND v.DuAnId IS NOT NULL GROUP BY v.DuAnId)
        SELECT (SELECT d.Id DuAnId, d.MaDuAn, d.TenDuAn, CAST(ISNULL(q.LaNoiBo, 0) AS BIT) LaNoiBo, q.GhiChu, q.NguoiSua, q.NgaySua,
                       -- «có dự trù» = đã lập kế hoạch chi phí (cùng tiêu chí CHUA_KH / PS_KHONG_KH của sp_DUAN_KHCP_TheoDoi)
                       CAST(CASE WHEN EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI k WHERE k.DuAnId = d.Id AND ISNULL(k.IsDeleted, 0) = 0) THEN 1 ELSE 0 END AS BIT) CoDuTru,
                       ISNULL(g.Gio, 0) GioDaLam, g.GioCuoi
                FROM dbo.DUAN_QUANLYDUAN d
                LEFT JOIN g ON g.DuAnId = d.Id
                LEFT JOIN dbo.DUAN_QUANTRI_CO q ON q.DuAnId = d.Id
                WHERE ISNULL(d.IsDeleted, 0) = 0
                ORDER BY CASE WHEN ISNULL(q.LaNoiBo, 0) = 1 THEN 0 ELSE 1 END, ISNULL(g.Gio, 0) DESC, d.MaDuAn
                FOR JSON PATH) Json;
        RETURN;
    END

    IF @iLenh = 'NOIBO_LUU'
    BEGIN
        IF @iSuaKT = 0 THROW 52205, N'Cần quyền Sửa «Kế toán · Định mức chi phí dự án».', 1;
        IF ISJSON(@iDanhSach) = 0 THROW 52206, N'Danh sách không hợp lệ.', 1;
        DECLARE @ds TABLE (DuAnId UNIQUEIDENTIFIER PRIMARY KEY, LaNoiBo BIT, GhiChu NVARCHAR(500));
        INSERT @ds SELECT DISTINCT j.DuAnId, ISNULL(j.LaNoiBo, 0), NULLIF(LTRIM(RTRIM(j.GhiChu)), N'')
        FROM OPENJSON(@iDanhSach) WITH (DuAnId UNIQUEIDENTIFIER, LaNoiBo BIT, GhiChu NVARCHAR(500)) j
        JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = j.DuAnId;
        BEGIN TRAN;
            INSERT dbo.DUAN_QUANTRI_CO_LS (DuAnId, Truong, GiaTriCu, GiaTriMoi, NguoiSua)
            SELECT s.DuAnId, 'LaNoiBo', CAST(ISNULL(q.LaNoiBo, 0) AS NVARCHAR(5)), CAST(s.LaNoiBo AS NVARCHAR(5)), @iUserName
            FROM @ds s LEFT JOIN dbo.DUAN_QUANTRI_CO q ON q.DuAnId = s.DuAnId
            WHERE ISNULL(q.LaNoiBo, 0) <> s.LaNoiBo OR ISNULL(q.GhiChu, N'') <> ISNULL(s.GhiChu, N'');
            MERGE dbo.DUAN_QUANTRI_CO t USING @ds s ON t.DuAnId = s.DuAnId
            WHEN MATCHED AND (t.LaNoiBo <> s.LaNoiBo OR ISNULL(t.GhiChu, N'') <> ISNULL(s.GhiChu, N''))
                THEN UPDATE SET LaNoiBo = s.LaNoiBo, GhiChu = s.GhiChu, NguoiSua = @iUserName, NgaySua = GETDATE()
            WHEN NOT MATCHED THEN INSERT (DuAnId, LaNoiBo, GhiChu, NguoiSua) VALUES (s.DuAnId, s.LaNoiBo, s.GhiChu, @iUserName);
        COMMIT;
        SELECT (SELECT SoDong = (SELECT COUNT(*) FROM @ds) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    /* ---------- Đợt 2: bảng đơn giá giờ nội bộ theo cấp bậc (chỉ kế hoạch / dự báo) ---------- */
    IF @iLenh = 'CAPBAC_DS'
    BEGIN
        IF @full = 0 THROW 52205, N'Cần quyền «Dự án · Tài chính đầy đủ» (admin cấp ở Phân quyền).', 1;
        SELECT (SELECT CapBac = (SELECT d.CapBacId Id, d.Ma, d.Ten, d.Nguon, d.MacDinh, d.ThuTu, d.DonGiaNhap, d.DonGiaBangLuong, d.SoNguoiBangLuong,
                                        d.DonGia, d.DonGiaTu, d.SoChucVu, d.BinhQuanCongTy
                                 FROM dbo.fn_DUAN_DonGiaCapBac() d ORDER BY d.ThuTu, d.Ten FOR JSON PATH),
                       ChucVu = (SELECT c.Id, c.TenChucVu Ten, m.CapBacId,
                                        SoNguoi = (SELECT COUNT(*) FROM dbo.THONGTINNHANSU n WHERE n.ChucVuId = c.Id AND ISNULL(n.IsDeleted, 0) = 0)
                                 FROM dbo.DM_CHUCVU c LEFT JOIN dbo.DUAN_DONGIA_CAPBAC_CV m ON m.ChucVuId = c.Id
                                 WHERE ISNULL(c.IsDeleted, 0) = 0
                                 ORDER BY (SELECT COUNT(*) FROM dbo.THONGTINNHANSU n WHERE n.ChucVuId = c.Id AND ISNULL(n.IsDeleted, 0) = 0) DESC, c.TenChucVu FOR JSON PATH),
                       SuaKT = @iSuaKT
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    IF @iLenh = 'CAPBAC_LUU'
    BEGIN
        IF @iSuaKT = 0 THROW 52205, N'Cần quyền Sửa «Kế toán · Định mức chi phí dự án».', 1;
        IF ISJSON(@iDanhSach) = 0 THROW 52206, N'Dữ liệu không hợp lệ.', 1;
        DECLARE @cb TABLE (Id UNIQUEIDENTIFIER, Ma VARCHAR(30), Ten NVARCHAR(200), Nguon VARCHAR(20), DonGiaGio DECIMAL(18, 0), MacDinh BIT, ThuTu INT, Xoa BIT);
        INSERT @cb SELECT ISNULL(j.Id, NEWID()), UPPER(LTRIM(RTRIM(j.Ma))), LTRIM(RTRIM(j.Ten)), ISNULL(NULLIF(j.Nguon, ''), 'BANGLUONG'),
                          CASE WHEN j.DonGiaGio > 0 THEN j.DonGiaGio END, ISNULL(j.MacDinh, 0), ISNULL(j.ThuTu, 0), ISNULL(j.Xoa, 0)
        FROM OPENJSON(@iDanhSach, '$.CapBac') WITH (Id UNIQUEIDENTIFIER, Ma VARCHAR(30), Ten NVARCHAR(200), Nguon VARCHAR(20), DonGiaGio DECIMAL(18, 0), MacDinh BIT, ThuTu INT, Xoa BIT) j;
        IF EXISTS (SELECT 1 FROM @cb WHERE Xoa = 0 AND (ISNULL(Ma, '') = '' OR ISNULL(Ten, N'') = N'')) THROW 52207, N'Mỗi cấp bậc cần mã và tên.', 1;
        IF EXISTS (SELECT 1 FROM @cb WHERE Xoa = 0 AND Nguon NOT IN ('NHAP', 'BANGLUONG')) THROW 52207, N'Nguồn đơn giá không hợp lệ.', 1;
        IF EXISTS (SELECT 1 FROM @cb WHERE Xoa = 0 AND Nguon = 'NHAP' AND DonGiaGio IS NULL) THROW 52207, N'Cấp bậc «nhập tay» cần đơn giá giờ.', 1;
        IF EXISTS (SELECT Ma FROM (SELECT Ma FROM @cb WHERE Xoa = 0 UNION ALL SELECT c.Ma FROM dbo.DUAN_DONGIA_CAPBAC c WHERE c.IsDeleted = 0 AND NOT EXISTS (SELECT 1 FROM @cb x WHERE x.Id = c.Id)) m GROUP BY Ma HAVING COUNT(*) > 1)
            THROW 52207, N'Mã cấp bậc bị trùng.', 1;
        DECLARE @cv TABLE (ChucVuId UNIQUEIDENTIFIER PRIMARY KEY, CapBacId UNIQUEIDENTIFIER);
        INSERT @cv SELECT DISTINCT j.ChucVuId, j.CapBacId FROM OPENJSON(@iDanhSach, '$.ChucVu') WITH (ChucVuId UNIQUEIDENTIFIER, CapBacId UNIQUEIDENTIFIER) j
        JOIN dbo.DM_CHUCVU c ON c.Id = j.ChucVuId;
        BEGIN TRAN;
            INSERT dbo.DUAN_DONGIA_CAPBAC_LS (Loai, DoiTuongId, Truong, GiaTriCu, GiaTriMoi, NguoiSua)
            SELECT 'CAPBAC', s.Id, 'CapBac',
                   (SELECT c.Ma, c.Ten, c.Nguon, c.DonGiaGio, c.MacDinh, c.IsDeleted FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
                   (SELECT s.Ma, s.Ten, s.Nguon, s.DonGiaGio, s.MacDinh, IsDeleted = s.Xoa FOR JSON PATH, WITHOUT_ARRAY_WRAPPER), @iUserName
            FROM @cb s LEFT JOIN dbo.DUAN_DONGIA_CAPBAC c ON c.Id = s.Id
            WHERE c.Id IS NULL OR c.Ma <> s.Ma OR c.Ten <> s.Ten OR c.Nguon <> s.Nguon OR ISNULL(c.DonGiaGio, -1) <> ISNULL(s.DonGiaGio, -1) OR c.MacDinh <> s.MacDinh OR c.IsDeleted <> s.Xoa;
            MERGE dbo.DUAN_DONGIA_CAPBAC t USING @cb s ON t.Id = s.Id
            WHEN MATCHED THEN UPDATE SET Ma = s.Ma, Ten = s.Ten, Nguon = s.Nguon, DonGiaGio = s.DonGiaGio, MacDinh = s.MacDinh, ThuTu = s.ThuTu,
                                         IsDeleted = s.Xoa, NguoiSua = @iUserName, NgaySua = GETDATE()
            WHEN NOT MATCHED AND s.Xoa = 0 THEN INSERT (Id, Ma, Ten, Nguon, DonGiaGio, MacDinh, ThuTu, NguoiSua) VALUES (s.Id, s.Ma, s.Ten, s.Nguon, s.DonGiaGio, s.MacDinh, s.ThuTu, @iUserName);
            -- một cấp mặc định
            IF (SELECT COUNT(*) FROM dbo.DUAN_DONGIA_CAPBAC WHERE IsDeleted = 0 AND MacDinh = 1) > 1
                UPDATE dbo.DUAN_DONGIA_CAPBAC SET MacDinh = 0
                WHERE IsDeleted = 0 AND MacDinh = 1 AND Id <> (SELECT TOP 1 Id FROM dbo.DUAN_DONGIA_CAPBAC WHERE IsDeleted = 0 AND MacDinh = 1 ORDER BY NgaySua DESC, ThuTu);
            INSERT dbo.DUAN_DONGIA_CAPBAC_LS (Loai, DoiTuongId, Truong, GiaTriCu, GiaTriMoi, NguoiSua)
            SELECT 'CHUCVU', s.ChucVuId, 'CapBacId', CAST(m.CapBacId AS NVARCHAR(36)), CAST(s.CapBacId AS NVARCHAR(36)), @iUserName
            FROM @cv s LEFT JOIN dbo.DUAN_DONGIA_CAPBAC_CV m ON m.ChucVuId = s.ChucVuId
            WHERE ISNULL(CAST(m.CapBacId AS VARCHAR(36)), '') <> ISNULL(CAST(s.CapBacId AS VARCHAR(36)), '');
            DELETE m FROM dbo.DUAN_DONGIA_CAPBAC_CV m JOIN @cv s ON s.ChucVuId = m.ChucVuId WHERE s.CapBacId IS NULL;
            MERGE dbo.DUAN_DONGIA_CAPBAC_CV t USING (SELECT * FROM @cv WHERE CapBacId IS NOT NULL) s ON t.ChucVuId = s.ChucVuId
            WHEN MATCHED AND t.CapBacId <> s.CapBacId THEN UPDATE SET CapBacId = s.CapBacId, NguoiSua = @iUserName, NgaySua = GETDATE()
            WHEN NOT MATCHED THEN INSERT (ChucVuId, CapBacId, NguoiSua) VALUES (s.ChucVuId, s.CapBacId, @iUserName);
            DELETE m FROM dbo.DUAN_DONGIA_CAPBAC_CV m JOIN dbo.DUAN_DONGIA_CAPBAC c ON c.Id = m.CapBacId WHERE c.IsDeleted = 1;
        COMMIT;
        SELECT (SELECT SoCapBac = (SELECT COUNT(*) FROM @cb), SoChucVu = (SELECT COUNT(*) FROM @cv) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    /* ---------- Đợt 2: tỷ trọng nhân công trực tiếp R_NC (tầng 1 theo loại dự án · tầng 2 theo hạng mục dự án) ---------- */
    IF @iLenh = 'RNC_DS'
    BEGIN
        IF @full = 0 THROW 52205, N'Cần quyền «Dự án · Tài chính đầy đủ» (admin cấp ở Phân quyền).', 1;
        SELECT (SELECT Loai = (SELECT x.LoaiDuAnId, x.Ma, x.Ten, x.TyLeDinhMuc, n.TyLeNhanCong
                               FROM (SELECT CAST('00000000-0000-0000-0000-000000000000' AS UNIQUEIDENTIFIER) LoaiDuAnId, '' Ma, N'Mặc định chung (khi loại chưa đặt)' Ten,
                                            CAST(NULL AS FLOAT) TyLeDinhMuc, 0 Th
                                     UNION ALL
                                     SELECT d.Id, d.Ma, d.TenGoi, y.TyLe, 1 FROM dbo.DM_LOAIDUAN d LEFT JOIN dbo.DUAN_KHOAN_TYLE y ON y.LoaiDuAnId = d.Id
                                     WHERE ISNULL(d.IsDeleted, 0) = 0) x
                               LEFT JOIN dbo.DUAN_KHOAN_TYLE_NC n ON n.LoaiDuAnId = x.LoaiDuAnId
                               ORDER BY x.Th, x.Ma FOR JSON PATH, INCLUDE_NULL_VALUES),
                       SuaKT = @iSuaKT
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    IF @iLenh = 'RNC_LUU'
    BEGIN
        IF @iSuaKT = 0 THROW 52205, N'Cần quyền Sửa «Kế toán · Định mức chi phí dự án».', 1;
        IF ISJSON(@iDanhSach) = 0 THROW 52206, N'Dữ liệu không hợp lệ.', 1;
        DECLARE @rl TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY, TyLe DECIMAL(5, 2), LaHangMuc BIT, DuAnId UNIQUEIDENTIFIER);
        INSERT @rl SELECT j.LoaiDuAnId, j.TyLeNhanCong, 0, NULL FROM OPENJSON(@iDanhSach, '$.Loai') WITH (LoaiDuAnId UNIQUEIDENTIFIER, TyLeNhanCong DECIMAL(5, 2)) j
        WHERE j.LoaiDuAnId = '00000000-0000-0000-0000-000000000000' OR EXISTS (SELECT 1 FROM dbo.DM_LOAIDUAN d WHERE d.Id = j.LoaiDuAnId);
        INSERT @rl SELECT j.KhoanLoaiId, j.TyLeNhanCong, 1, l.DuAnId FROM OPENJSON(@iDanhSach, '$.HangMuc') WITH (KhoanLoaiId UNIQUEIDENTIFIER, TyLeNhanCong DECIMAL(5, 2)) j
        JOIN dbo.DUAN_KHOAN_LOAI l ON l.Id = j.KhoanLoaiId AND l.IsDeleted = 0;
        IF EXISTS (SELECT 1 FROM @rl WHERE TyLe < 0 OR TyLe > 100) THROW 52207, N'Tỷ trọng nhân công phải từ 0 đến 100%.', 1;
        BEGIN TRAN;
            INSERT dbo.DUAN_DONGIA_CAPBAC_LS (Loai, DoiTuongId, DuAnId, Truong, GiaTriCu, GiaTriMoi, NguoiSua)
            SELECT CASE r.LaHangMuc WHEN 1 THEN 'RNC_HANGMUC' ELSE 'RNC_LOAI' END, r.Id, r.DuAnId, 'TyLeNhanCong',
                   CAST(COALESCE(a.TyLeNhanCong, b.TyLeNhanCong) AS NVARCHAR(20)), CAST(r.TyLe AS NVARCHAR(20)), @iUserName
            FROM @rl r
            LEFT JOIN dbo.DUAN_KHOAN_TYLE_NC a ON r.LaHangMuc = 0 AND a.LoaiDuAnId = r.Id
            LEFT JOIN dbo.DUAN_KHOAN_LOAI_NC b ON r.LaHangMuc = 1 AND b.KhoanLoaiId = r.Id
            WHERE ISNULL(COALESCE(a.TyLeNhanCong, b.TyLeNhanCong), -1) <> ISNULL(r.TyLe, -1);
            DELETE a FROM dbo.DUAN_KHOAN_TYLE_NC a JOIN @rl r ON r.LaHangMuc = 0 AND r.Id = a.LoaiDuAnId WHERE r.TyLe IS NULL;
            DELETE b FROM dbo.DUAN_KHOAN_LOAI_NC b JOIN @rl r ON r.LaHangMuc = 1 AND r.Id = b.KhoanLoaiId WHERE r.TyLe IS NULL;
            MERGE dbo.DUAN_KHOAN_TYLE_NC t USING (SELECT * FROM @rl WHERE LaHangMuc = 0 AND TyLe IS NOT NULL) s ON t.LoaiDuAnId = s.Id
            WHEN MATCHED AND t.TyLeNhanCong <> s.TyLe THEN UPDATE SET TyLeNhanCong = s.TyLe, NguoiSua = @iUserName, NgaySua = GETDATE()
            WHEN NOT MATCHED THEN INSERT (LoaiDuAnId, TyLeNhanCong, NguoiSua) VALUES (s.Id, s.TyLe, @iUserName);
            MERGE dbo.DUAN_KHOAN_LOAI_NC t USING (SELECT * FROM @rl WHERE LaHangMuc = 1 AND TyLe IS NOT NULL) s ON t.KhoanLoaiId = s.Id
            WHEN MATCHED AND t.TyLeNhanCong <> s.TyLe THEN UPDATE SET TyLeNhanCong = s.TyLe, NguoiSua = @iUserName, NgaySua = GETDATE()
            WHEN NOT MATCHED THEN INSERT (KhoanLoaiId, TyLeNhanCong, NguoiSua) VALUES (s.Id, s.TyLe, @iUserName);
        COMMIT;
        SELECT (SELECT SoDong = (SELECT COUNT(*) FROM @rl) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    /* ================= Đợt 3: cảnh báo mềm khi ghi giờ + mã nguyên nhân vượt + tiến độ / EAC ================= */
    IF @iLenh IN ('KIEM_GIO', 'LYDO_LUU') AND @iDuAnId IS NULL AND ISJSON(@iDanhSach) = 1   -- đường ghi giờ chỉ biết công việc
        SELECT @iDuAnId = v.DuAnId FROM dbo.DUAN_QUANLYCONGVIEC v WHERE v.Id = TRY_CAST(JSON_VALUE(@iDanhSach, '$.CongViecId') AS UNIQUEIDENTIFIER);

    IF @iLenh = 'KIEM_GIO'   -- trước khi lưu giờ: {SoGio, CongViecId?} → mức XANH / VANG / DO, giờ vượt, danh sách lý do (chỉ đọc, không chặn; tiền theo @tien)
    BEGIN
        IF @iDuAnId IS NULL BEGIN SELECT (SELECT Muc = 'XANH' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json; RETURN; END
        DECLARE @kgSo DECIMAL(18, 2) = ISNULL(TRY_CAST(JSON_VALUE(@iDanhSach, '$.SoGio') AS DECIMAL(18, 2)), 0),
                @kgTong DECIMAL(18, 2) = TRY_CAST(JSON_VALUE(@iDanhSach, '$.TongMoi') AS DECIMAL(18, 2)),   -- popup gửi cả bảng chi tiết: tổng mới − tổng đang lưu
                @kgCv UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iDanhSach, '$.CongViecId') AS UNIQUEIDENTIFIER);
        IF @kgTong IS NOT NULL
            SET @kgSo = @kgTong - ISNULL((SELECT SUM(CAST(ISNULL(c.SoGioCong, 0) AS DECIMAL(18, 2))) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c
                                         WHERE @kgCv IS NOT NULL AND c.CongViecId = @kgCv AND ISNULL(c.IsDeleted, 0) = 0), 0);
        IF @kgSo <= 0 BEGIN SELECT (SELECT Muc = 'XANH', SoGio = 0 FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json; RETURN; END
        DECLARE @kgKH DECIMAL(19, 0) = (SELECT TOP 1 k.KeHoach FROM (SELECT SUM(ISNULL(TongChiPhiKeHoach, 0)) KeHoach FROM dbo.DUAN_KEHOACH_CHIPHI WHERE DuAnId = @iDuAnId AND ISNULL(IsDeleted, 0) = 0) k);
        IF EXISTS (SELECT 1 FROM dbo.DUAN_QUANTRI_CO WHERE DuAnId = @iDuAnId AND LaNoiBo = 1) BEGIN SELECT (SELECT Muc = 'XANH' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json; RETURN; END
        SELECT * INTO #kq FROM dbo.fn_DUAN_QuyGio(@iDuAnId, @kgKH) WHERE LaTong = 1;
        DECLARE @kgQuy DECIMAL(18, 1) = (SELECT QuyGio FROM #kq), @kgPtb DECIMAL(18, 0) = (SELECT PTB FROM #kq),
                @kgDa DECIMAL(18, 2) = (SELECT GioDaLam FROM dbo.fn_DUAN_SucKhoe(@iDuAnId));
        DECLARE @kgSau DECIMAL(18, 2) = ISNULL(@kgDa, 0) + @kgSo, @kgLoai VARCHAR(10) = 'DUAN', @kgGoi NVARCHAR(500) = NULL;
        -- Đợt 5: việc thuộc gói khoán giờ → xét quỹ gói (chặt hơn quỹ dự án); gói chưa ra quỹ thì xét quỹ dự án như cũ
        IF @kgCv IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.vw_DUAN_GoiKhoan_Viec WHERE CongViecId = @kgCv)
        BEGIN
            DECLARE @kgG TABLE (QuyGio DECIMAL(18, 1), GioDaDung DECIMAL(18, 2), TenLoai NVARCHAR(500), PTB DECIMAL(18, 0));
            INSERT @kgG SELECT g.QuyGio, g.GioDaDung, g.TenLoai, g.PTB FROM dbo.fn_DUAN_GoiKhoan(@iDuAnId) g
            JOIN dbo.vw_DUAN_GoiKhoan_Viec k ON k.KhoanLoaiId = g.KhoanLoaiId WHERE k.CongViecId = @kgCv;
            IF EXISTS (SELECT 1 FROM @kgG WHERE QuyGio > 0)
            BEGIN
                DECLARE @kgSauG DECIMAL(18, 2) = (SELECT GioDaDung FROM @kgG) + @kgSo, @kgQuyG DECIMAL(18, 1) = (SELECT QuyGio FROM @kgG);
                -- gói vượt trước dự án (hoặc dự án chưa có quỹ) → báo theo gói
                IF ISNULL(@kgQuy, 0) <= 0 OR @kgSauG / @kgQuyG >= @kgSau / @kgQuy
                    SELECT @kgLoai = 'GOI', @kgGoi = TenLoai, @kgQuy = @kgQuyG, @kgDa = GioDaDung, @kgSau = @kgSauG, @kgPtb = ISNULL(PTB, @kgPtb) FROM @kgG;
            END
        END
        DECLARE @kgVuot DECIMAL(18, 2) = CASE WHEN @kgQuy > 0 AND @kgSau > @kgQuy THEN CASE WHEN @kgSau - @kgQuy > @kgSo THEN @kgSo ELSE @kgSau - @kgQuy END ELSE 0 END;
        SELECT (SELECT SoGio = @kgSo, LoaiQuy = @kgLoai, GoiTen = @kgGoi, Muc = CASE WHEN ISNULL(@kgQuy, 0) <= 0 THEN 'XANH' WHEN @kgSau > @kgQuy THEN 'DO' WHEN @kgSau >= @kgQuy * 0.8 THEN 'VANG' ELSE 'XANH' END,
                       QuyGio = @kgQuy, GioDaLam = @kgDa, GioSauKhi = @kgSau, GioConLai = CASE WHEN @kgQuy > 0 THEN @kgQuy - @kgSau END, GioVuot = @kgVuot,
                       TienVuot = CASE WHEN @full = 1 AND @kgVuot > 0 THEN CAST(ROUND(@kgVuot * @kgPtb, 0) AS DECIMAL(19, 0)) END,
                       LyDo = JSON_QUERY(CASE WHEN @kgQuy > 0 AND @kgSau > @kgQuy THEN (SELECT l.Id, l.Ma, l.TenGoi FROM dbo.DM_LYDO_VUOTGIO l WHERE l.IsDeleted = 0 AND l.IsActived = 1 ORDER BY l.ThuTu, l.TenGoi FOR JSON PATH) END)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    IF @iLenh IN ('LYDO_LUU', 'GIAITRINH_LUU')   -- nhân viên ghi lý do ngay khi lưu giờ vượt / chủ trì – Kế toán giải trình dòng chưa có lý do
    BEGIN
        IF @iDuAnId IS NULL THROW 52201, N'Chọn một dự án.', 1;
        IF ISJSON(@iDanhSach) = 0 THROW 52206, N'Dữ liệu không hợp lệ.', 1;
        DECLARE @lyId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iDanhSach, '$.LyDoId') AS UNIQUEIDENTIFIER),
                @lyGc NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iDanhSach, '$.GhiChu'))), N''),
                @lyCv UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iDanhSach, '$.CongViecId') AS UNIQUEIDENTIFIER),
                @lyCt UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iDanhSach, '$.ChiTietId') AS UNIQUEIDENTIFIER),
                @lySo DECIMAL(18, 2) = TRY_CAST(JSON_VALUE(@iDanhSach, '$.SoGio') AS DECIMAL(18, 2));
        IF NOT EXISTS (SELECT 1 FROM dbo.DM_LYDO_VUOTGIO WHERE Id = @lyId AND IsDeleted = 0 AND IsActived = 1) THROW 52208, N'Chọn mã nguyên nhân vượt giờ.', 1;
        IF @lyGc IS NULL THROW 52208, N'Ghi rõ nguyên nhân (ghi chú bắt buộc).', 1;
        IF @iLenh = 'GIAITRINH_LUU'
        BEGIN
            IF @iSuaKT = 0 AND dbo.fn_DUAN_LaChuTri(@iUserName, @iDuAnId) = 0 THROW 52205, N'Chỉ người chủ trì dự án hoặc Kế toán giải trình.', 1;
            IF @lyCt IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.Id = c.CongViecId
                                            WHERE c.Id = @lyCt AND v.DuAnId = @iDuAnId) THROW 52206, N'Dòng giờ không thuộc dự án.', 1;
            SELECT @lyCv = c.CongViecId, @lySo = c.SoGioCong FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c WHERE c.Id = @lyCt;
        END
        ELSE IF @lyCt IS NULL AND @lyCv IS NOT NULL   -- gắn dòng giờ vừa lưu (cùng người, cùng số giờ, trong 30 phút)
            SELECT TOP 1 @lyCt = c.Id FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c
            WHERE c.CongViecId = @lyCv AND ISNULL(c.IsDeleted, 0) = 0 AND c.NguoiTao = @iUserName AND c.NgayTao >= DATEADD(MINUTE, -30, GETDATE())
              AND (@lySo IS NULL OR ABS(ISNULL(c.SoGioCong, 0) - @lySo) < 0.01)
              AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_GIO_VUOT g WHERE g.ChiTietId = c.Id)
            ORDER BY c.NgayTao DESC;
        DECLARE @lyKH DECIMAL(19, 0) = (SELECT SUM(ISNULL(TongChiPhiKeHoach, 0)) FROM dbo.DUAN_KEHOACH_CHIPHI WHERE DuAnId = @iDuAnId AND ISNULL(IsDeleted, 0) = 0);
        SELECT * INTO #lq FROM dbo.fn_DUAN_QuyGio(@iDuAnId, @lyKH) WHERE LaTong = 1;
        DECLARE @lyQuy DECIMAL(18, 1) = (SELECT QuyGio FROM #lq), @lyPtb DECIMAL(18, 0) = (SELECT PTB FROM #lq), @lyVuot DECIMAL(18, 2);
        IF @lyCt IS NOT NULL SELECT @lyVuot = GioVuot FROM dbo.fn_DUAN_GioVuot(@iDuAnId, @lyQuy) WHERE ChiTietId = @lyCt;
        IF @lyVuot IS NULL SET @lyVuot = CASE WHEN @lyQuy > 0 THEN (SELECT CASE WHEN x.Da - @lyQuy > ISNULL(@lySo, 0) THEN ISNULL(@lySo, 0) WHEN x.Da > @lyQuy THEN x.Da - @lyQuy ELSE 0 END
                                                                     FROM (SELECT GioDaLam Da FROM dbo.fn_DUAN_SucKhoe(@iDuAnId)) x) END;
        BEGIN TRAN;
            IF @lyCt IS NOT NULL DELETE dbo.DUAN_GIO_VUOT WHERE ChiTietId = @lyCt AND @iLenh = 'GIAITRINH_LUU';
            INSERT dbo.DUAN_GIO_VUOT (DuAnId, CongViecId, ChiTietId, SoGio, GioVuot, TienVuot, QuyGioLuc, LyDoId, GhiChu, Nguon, NguoiTao)
            VALUES (@iDuAnId, @lyCv, @lyCt, @lySo, ISNULL(@lyVuot, 0), CAST(ROUND(ISNULL(@lyVuot, 0) * ISNULL(@lyPtb, 0), 0) AS DECIMAL(19, 0)), @lyQuy,
                    @lyId, @lyGc, CASE @iLenh WHEN 'LYDO_LUU' THEN 'NHANVIEN' ELSE 'GIAITRINH' END, @iUserName);
        COMMIT;
        SELECT (SELECT Id = SCOPE_IDENTITY(), GanDong = CAST(CASE WHEN @lyCt IS NULL THEN 0 ELSE 1 END AS BIT) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    IF @iLenh = 'GIAITRINH_DS'   -- dòng giờ ghi sau khi đã vượt quỹ giờ của một dự án (+ lý do nếu có)
    BEGIN
        IF @iDuAnId IS NULL THROW 52201, N'Chọn một dự án.', 1;
        IF @iMucXem < 0 THROW 52205, N'Không có quyền xem dự án này.', 1;
        DECLARE @gtKH DECIMAL(19, 0) = (SELECT SUM(ISNULL(TongChiPhiKeHoach, 0)) FROM dbo.DUAN_KEHOACH_CHIPHI WHERE DuAnId = @iDuAnId AND ISNULL(IsDeleted, 0) = 0);
        SELECT * INTO #gq FROM dbo.fn_DUAN_QuyGio(@iDuAnId, @gtKH) WHERE LaTong = 1;
        DECLARE @gtQuy DECIMAL(18, 1) = (SELECT QuyGio FROM #gq), @gtPtb DECIMAL(18, 0) = (SELECT PTB FROM #gq);
        SELECT (SELECT QuyGio = @gtQuy, SuaGiaiTrinh = CAST(CASE WHEN @iSuaKT = 1 OR dbo.fn_DUAN_LaChuTri(@iUserName, @iDuAnId) = 1 THEN 1 ELSE 0 END AS BIT), XemTien = @full,
                       LyDo = (SELECT l.Id, l.Ma, l.TenGoi FROM dbo.DM_LYDO_VUOTGIO l WHERE l.IsDeleted = 0 AND l.IsActived = 1 ORDER BY l.ThuTu, l.TenGoi FOR JSON PATH),
                       Dong = (SELECT TOP 300 v.ChiTietId, v.Ngay, v.NguoiTao, NguoiTen = ISNULL(NULLIF(t.Ten, N''), v.NguoiTao), v.TenViec, v.TenChiTiet, v.SoGio, v.GioVuot,
                                      TienVuot = CASE WHEN @full = 1 THEN CAST(ROUND(v.GioVuot * ISNULL(@gtPtb, 0), 0) AS DECIMAL(19, 0)) END,
                                      v.LyDoId, LyDo = l.TenGoi, v.LyDoGhiChu, v.LyDoNguon
                               FROM dbo.fn_DUAN_GioVuot(@iDuAnId, @gtQuy) v
                               LEFT JOIN dbo.TAIKHOAN t ON t.UserName = v.NguoiTao
                               LEFT JOIN dbo.DM_LYDO_VUOTGIO l ON l.Id = v.LyDoId
                               WHERE v.GioVuot > 0 ORDER BY CASE WHEN v.LyDoId IS NULL THEN 0 ELSE 1 END, v.Ngay DESC FOR JSON PATH)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    IF @iLenh = 'LYDO_BAOCAO'   -- Kế toán: nguyên nhân vượt giờ theo dự án × mã (đã ghi)
    BEGIN
        IF @full = 0 THROW 52205, N'Cần quyền «Dự án · Tài chính đầy đủ» (admin cấp ở Phân quyền).', 1;
        DECLARE @bcTu DATE = TRY_CAST(JSON_VALUE(@iDanhSach, '$.TuNgay') AS DATE), @bcDen DATE = TRY_CAST(JSON_VALUE(@iDanhSach, '$.DenNgay') AS DATE);
        SELECT (SELECT Ma = (SELECT l.Id, l.Ma, l.TenGoi, SoLan = COUNT(g.Id), GioVuot = SUM(ISNULL(g.GioVuot, 0)), TienVuot = SUM(ISNULL(g.TienVuot, 0))
                             FROM dbo.DM_LYDO_VUOTGIO l LEFT JOIN dbo.DUAN_GIO_VUOT g ON g.LyDoId = l.Id
                                  AND (@bcTu IS NULL OR g.NgayTao >= @bcTu) AND (@bcDen IS NULL OR g.NgayTao < DATEADD(DAY, 1, @bcDen))
                             WHERE l.IsDeleted = 0 GROUP BY l.Id, l.Ma, l.TenGoi, l.ThuTu ORDER BY l.ThuTu FOR JSON PATH),
                       DuAn = (SELECT TOP 200 g.DuAnId, d.MaDuAn, d.TenDuAn, SoLan = COUNT(*), GioVuot = SUM(ISNULL(g.GioVuot, 0)), TienVuot = SUM(ISNULL(g.TienVuot, 0)),
                                      ChiTiet = (SELECT l2.TenGoi, SoLan = COUNT(*), GioVuot = SUM(ISNULL(g2.GioVuot, 0)) FROM dbo.DUAN_GIO_VUOT g2 JOIN dbo.DM_LYDO_VUOTGIO l2 ON l2.Id = g2.LyDoId
                                                 WHERE g2.DuAnId = g.DuAnId AND (@bcTu IS NULL OR g2.NgayTao >= @bcTu) AND (@bcDen IS NULL OR g2.NgayTao < DATEADD(DAY, 1, @bcDen))
                                                 GROUP BY l2.TenGoi, l2.ThuTu ORDER BY l2.ThuTu FOR JSON PATH)
                               FROM dbo.DUAN_GIO_VUOT g JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = g.DuAnId
                               WHERE (@bcTu IS NULL OR g.NgayTao >= @bcTu) AND (@bcDen IS NULL OR g.NgayTao < DATEADD(DAY, 1, @bcDen))
                               GROUP BY g.DuAnId, d.MaDuAn, d.TenDuAn ORDER BY SUM(ISNULL(g.GioVuot, 0)) DESC FOR JSON PATH)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    IF @iLenh = 'LOILO_BAOCAO'   -- Kế toán (Đợt 3b): lời / lỗ theo dự án → hạng mục → nguyên nhân vượt giờ (thủ tục phụ — cần bảng tạm #tatca riêng)
    BEGIN
        IF @full = 0 THROW 52205, N'Cần quyền «Dự án · Tài chính đầy đủ» (admin cấp ở Phân quyền).', 1;
        EXEC dbo.sp_DUAN_QuanTriChiPhi_LoiLo @iDanhSach = @iDanhSach;
        RETURN;
    END

    /* ---------- Đợt 7: cơ cấu tài chính dự án đủ 5 khoản — thuế · ngân sách triển khai (nhân công / thuê ngoài / vật tư) · xúc tiến (a)(b) · vận hành ---------- */
    IF @iLenh = 'COCAU_CHUAN_LUU'   -- Kế toán: % chuẩn xúc tiến / vận hành (tầng 1) {Khac:[{Khoan, TyLe}]}
    BEGIN
        IF @iSuaKT = 0 THROW 52205, N'Cần quyền Sửa «Kế toán · Định mức chi phí dự án».', 1;
        IF ISJSON(@iDanhSach) = 0 THROW 52206, N'Dữ liệu không hợp lệ.', 1;
        DECLARE @ccChuan TABLE (Khoan VARCHAR(10) PRIMARY KEY, TyLe DECIMAL(6, 2));
        INSERT @ccChuan SELECT j.Khoan, ISNULL(TRY_CAST(j.TyLe AS DECIMAL(6, 2)), 0)
        FROM OPENJSON(@iDanhSach, '$.Khac') WITH (Khoan VARCHAR(10) '$.Khoan', TyLe NVARCHAR(30) '$.TyLe') j
        WHERE EXISTS (SELECT 1 FROM dbo.DUAN_COCAU_CHUAN c WHERE c.Khoan = j.Khoan);
        IF EXISTS (SELECT 1 FROM @ccChuan WHERE TyLe < 0 OR TyLe > 100) THROW 52206, N'Tỷ lệ phải từ 0 đến 100%.', 1;
        BEGIN TRAN;
            INSERT dbo.DUAN_COCAU_LS (DuAnId, DoiTuong, Truong, GiaTriCu, GiaTriMoi, NguoiSua)
            SELECT NULL, c.TenKhoan, 'TyLeChuan', CAST(c.TyLe AS NVARCHAR(30)), CAST(n.TyLe AS NVARCHAR(30)), @iUserName
            FROM @ccChuan n JOIN dbo.DUAN_COCAU_CHUAN c ON c.Khoan = n.Khoan WHERE c.TyLe <> n.TyLe;
            UPDATE c SET TyLe = n.TyLe, NguoiSua = @iUserName, NgaySua = GETDATE() FROM dbo.DUAN_COCAU_CHUAN c JOIN @ccChuan n ON n.Khoan = c.Khoan WHERE c.TyLe <> n.TyLe;
        COMMIT;
    END
    IF @iLenh IN ('COCAU_CHUAN_DOC', 'COCAU_CHUAN_LUU')
    BEGIN
        IF @full = 0 THROW 52205, N'Cần quyền «Dự án · Tài chính đầy đủ» (admin cấp ở Phân quyền).', 1;
        SELECT (SELECT SuaKT = @iSuaKT,
                       Khac = (SELECT Khoan, TenKhoan, TyLe, NguoiSua, NgaySua FROM dbo.DUAN_COCAU_CHUAN ORDER BY ThuTu FOR JSON PATH),
                       LichSu = (SELECT TOP 20 DoiTuong, Truong, GiaTriCu, GiaTriMoi, NguoiSua, NgaySua FROM dbo.DUAN_COCAU_LS WHERE DuAnId IS NULL ORDER BY Id DESC FOR JSON PATH)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    IF @iLenh IN ('COCAU_DOC', 'COCAU_LUU')   -- một dự án: {Khac:[{Khoan, TyLe, SoTienKhoan, GhiChu}], HangMuc:[{KhoanLoaiId, ThueNgoai, VatTu, GhiChu}]}
    BEGIN
        IF @iDuAnId IS NULL THROW 52201, N'Chọn một dự án.', 1;
        IF @tien = 0 THROW 52205, N'Không có quyền xem cơ cấu tài chính dự án.', 1;
        DECLARE @ccRong UNIQUEIDENTIFIER = '00000000-0000-0000-0000-000000000000',
                @ccSuaTK BIT = CASE WHEN @iSuaKT = 1 OR dbo.fn_DUAN_LaChuTri(@iUserName, @iDuAnId) = 1 THEN 1 ELSE 0 END;
        IF @iLenh = 'COCAU_LUU'
        BEGIN
            IF ISJSON(@iDanhSach) = 0 THROW 52206, N'Dữ liệu không hợp lệ.', 1;
            DECLARE @ccK TABLE (Khoan VARCHAR(10) PRIMARY KEY, TyLe DECIMAL(6, 2), SoTien DECIMAL(19, 0), GhiChu NVARCHAR(500));
            DECLARE @ccH TABLE (KhoanLoaiId UNIQUEIDENTIFIER PRIMARY KEY, TN DECIMAL(19, 0), VT DECIMAL(19, 0), GhiChu NVARCHAR(500));
            IF JSON_QUERY(@iDanhSach, '$.Khac') IS NOT NULL
            BEGIN
                IF @iSuaKT = 0 OR @full = 0 THROW 52205, N'Chỉ Kế toán (có quyền «Dự án · Tài chính đầy đủ») sửa chi phí xúc tiến / vận hành.', 1;
                INSERT @ccK SELECT j.Khoan, TRY_CAST(NULLIF(j.TyLe, '') AS DECIMAL(6, 2)), TRY_CAST(NULLIF(j.SoTien, '') AS DECIMAL(19, 0)), NULLIF(LTRIM(RTRIM(j.GhiChu)), N'')
                FROM OPENJSON(@iDanhSach, '$.Khac') WITH (Khoan VARCHAR(10) '$.Khoan', TyLe NVARCHAR(30) '$.TyLe', SoTien NVARCHAR(30) '$.SoTienKhoan', GhiChu NVARCHAR(500) '$.GhiChu') j
                WHERE EXISTS (SELECT 1 FROM dbo.DUAN_COCAU_CHUAN c WHERE c.Khoan = j.Khoan);
                IF EXISTS (SELECT 1 FROM @ccK WHERE TyLe < 0 OR TyLe > 100 OR SoTien < 0) THROW 52206, N'Tỷ lệ từ 0 đến 100%, số tiền khoán không âm.', 1;
            END
            IF JSON_QUERY(@iDanhSach, '$.HangMuc') IS NOT NULL
            BEGIN
                IF @ccSuaTK = 0 THROW 52205, N'Chỉ người chủ trì dự án hoặc Kế toán sửa kế hoạch thuê ngoài / vật tư.', 1;
                INSERT @ccH SELECT TRY_CAST(j.KhoanLoaiId AS UNIQUEIDENTIFIER), TRY_CAST(NULLIF(j.TN, '') AS DECIMAL(19, 0)), TRY_CAST(NULLIF(j.VT, '') AS DECIMAL(19, 0)), NULLIF(LTRIM(RTRIM(j.GhiChu)), N'')
                FROM OPENJSON(@iDanhSach, '$.HangMuc') WITH (KhoanLoaiId VARCHAR(36) '$.KhoanLoaiId', TN NVARCHAR(30) '$.ThueNgoai', VT NVARCHAR(30) '$.VatTu', GhiChu NVARCHAR(500) '$.GhiChu') j
                WHERE TRY_CAST(j.KhoanLoaiId AS UNIQUEIDENTIFIER) IS NOT NULL;
                IF EXISTS (SELECT 1 FROM @ccH WHERE TN < 0 OR VT < 0) THROW 52206, N'Thuê ngoài / vật tư không âm.', 1;
                IF EXISTS (SELECT 1 FROM @ccH h WHERE h.KhoanLoaiId <> @ccRong AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_KHOAN_LOAI l WHERE l.Id = h.KhoanLoaiId AND l.DuAnId = @iDuAnId))
                    THROW 52209, N'Nhóm công việc không thuộc dự án.', 1;
            END
            BEGIN TRAN;
                -- nhật ký từng ô đổi
                INSERT dbo.DUAN_COCAU_LS (DuAnId, DoiTuong, Truong, GiaTriCu, GiaTriMoi, NguoiSua)
                SELECT @iDuAnId, c.TenKhoan, f.Truong, f.Cu, f.Moi, @iUserName
                FROM @ccK n JOIN dbo.DUAN_COCAU_CHUAN c ON c.Khoan = n.Khoan LEFT JOIN dbo.DUAN_COCAU o ON o.DuAnId = @iDuAnId AND o.Khoan = n.Khoan
                CROSS APPLY (VALUES ('TyLe', CAST(o.TyLe AS NVARCHAR(100)), CAST(n.TyLe AS NVARCHAR(100))),
                                    ('SoTienKhoan', CAST(o.SoTienKhoan AS NVARCHAR(100)), CAST(n.SoTien AS NVARCHAR(100))),
                                    ('GhiChu', o.GhiChu, n.GhiChu)) f(Truong, Cu, Moi)
                WHERE ISNULL(f.Cu, N'~') <> ISNULL(f.Moi, N'~');
                INSERT dbo.DUAN_COCAU_LS (DuAnId, DoiTuong, Truong, GiaTriCu, GiaTriMoi, NguoiSua)
                SELECT @iDuAnId, ISNULL(l.TenLoai, N'Cả dự án'), f.Truong, f.Cu, f.Moi, @iUserName
                FROM @ccH n LEFT JOIN dbo.DUAN_KHOAN_LOAI l ON l.Id = n.KhoanLoaiId LEFT JOIN dbo.DUAN_COCAU_TK o ON o.DuAnId = @iDuAnId AND o.KhoanLoaiId = n.KhoanLoaiId
                CROSS APPLY (VALUES ('ThueNgoai', CAST(o.ThueNgoai AS NVARCHAR(100)), CAST(n.TN AS NVARCHAR(100))),
                                    ('VatTu', CAST(o.VatTu AS NVARCHAR(100)), CAST(n.VT AS NVARCHAR(100))),
                                    ('GhiChu', o.GhiChu, n.GhiChu)) f(Truong, Cu, Moi)
                WHERE ISNULL(f.Cu, N'~') <> ISNULL(f.Moi, N'~');
                -- ghi (cả ô trống = theo chuẩn / không bóc tách → xoá dòng)
                DELETE o FROM dbo.DUAN_COCAU o JOIN @ccK n ON n.Khoan = o.Khoan WHERE o.DuAnId = @iDuAnId AND n.TyLe IS NULL AND n.SoTien IS NULL AND n.GhiChu IS NULL;
                UPDATE o SET TyLe = n.TyLe, SoTienKhoan = n.SoTien, GhiChu = n.GhiChu, NguoiSua = @iUserName, NgaySua = GETDATE()
                FROM dbo.DUAN_COCAU o JOIN @ccK n ON n.Khoan = o.Khoan WHERE o.DuAnId = @iDuAnId;
                INSERT dbo.DUAN_COCAU (DuAnId, Khoan, TyLe, SoTienKhoan, GhiChu, NguoiSua)
                SELECT @iDuAnId, n.Khoan, n.TyLe, n.SoTien, n.GhiChu, @iUserName FROM @ccK n
                WHERE (n.TyLe IS NOT NULL OR n.SoTien IS NOT NULL OR n.GhiChu IS NOT NULL) AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_COCAU o WHERE o.DuAnId = @iDuAnId AND o.Khoan = n.Khoan);
                DELETE o FROM dbo.DUAN_COCAU_TK o JOIN @ccH n ON n.KhoanLoaiId = o.KhoanLoaiId WHERE o.DuAnId = @iDuAnId AND n.TN IS NULL AND n.VT IS NULL AND n.GhiChu IS NULL;
                UPDATE o SET ThueNgoai = n.TN, VatTu = n.VT, GhiChu = n.GhiChu, NguoiSua = @iUserName, NgaySua = GETDATE()
                FROM dbo.DUAN_COCAU_TK o JOIN @ccH n ON n.KhoanLoaiId = o.KhoanLoaiId WHERE o.DuAnId = @iDuAnId;
                INSERT dbo.DUAN_COCAU_TK (DuAnId, KhoanLoaiId, ThueNgoai, VatTu, GhiChu, NguoiSua)
                SELECT @iDuAnId, n.KhoanLoaiId, n.TN, n.VT, n.GhiChu, @iUserName FROM @ccH n
                WHERE (n.TN IS NOT NULL OR n.VT IS NOT NULL OR n.GhiChu IS NOT NULL) AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_COCAU_TK o WHERE o.DuAnId = @iDuAnId AND o.KhoanLoaiId = n.KhoanLoaiId);
            COMMIT;
        END
        -- đọc (cả sau khi lưu)
        EXEC dbo.sp_DUAN_KHCP_TheoDoi @iLenh = 'TATCA', @iDuAnId = @iDuAnId, @iMucXem = 2;
        DECLARE @ccKh DECIMAL(19, 0) = (SELECT CAST(ISNULL(KeHoach, 0) AS DECIMAL(19, 0)) FROM #tatca),
                @ccTt DECIMAL(19, 0) = (SELECT CAST(ISNULL(TongThucTe, 0) AS DECIMAL(19, 0)) FROM #tatca),
                @ccGt DECIMAL(19, 0) = (SELECT GiaTri FROM dbo.fn_DUAN_SucKhoe(@iDuAnId)),
                @ccThue DECIMAL(9, 2) = COALESCE((SELECT TyLeDuPhongThue FROM dbo.DUAN_KHOAN WHERE DuAnId = @iDuAnId),
                                                 (SELECT TyLe FROM dbo.DUAN_KHOAN_TYLE WHERE LoaiDuAnId = '00000000-0000-0000-0000-000000000000'), 17);
        DECLARE @ccGcs DECIMAL(19, 0) = CASE WHEN @ccGt > 0 THEN ROUND(@ccGt * (1 - @ccThue / 100.0), 0) END;
        SELECT * INTO #ccq FROM dbo.fn_DUAN_QuyGio(@iDuAnId, @ccKh);
        CREATE TABLE #cch (KhoanLoaiId UNIQUEIDENTIFIER, TenLoai NVARCHAR(500), ThuTu INT, V DECIMAL(19, 0), C DECIMAL(19, 0), TN DECIMAL(19, 0), VT DECIMAL(19, 0),
                           GhiChu NVARCHAR(500), BocTach BIT, NC DECIMAL(19, 0), RNC DECIMAL(5, 2), RNCTu VARCHAR(20), QuyGio DECIMAL(18, 1));
        IF EXISTS (SELECT 1 FROM #ccq WHERE LaTong = 0 AND C > 0)
            INSERT #cch (KhoanLoaiId, TenLoai, ThuTu, V, C, RNC, RNCTu, QuyGio)
            SELECT q.KhoanLoaiId, q.TenLoai, q.ThuTu, (SELECT SUM(h.V) FROM dbo.fn_DUAN_DuTruTrienKhai(@iDuAnId) h WHERE h.KhoanLoaiId = q.KhoanLoaiId), q.C, q.RNC, q.RNCTu, q.QuyGio
            FROM #ccq q WHERE q.LaTong = 0 AND (q.C > 0 OR EXISTS (SELECT 1 FROM dbo.DUAN_COCAU_TK b WHERE b.DuAnId = @iDuAnId AND b.KhoanLoaiId = q.KhoanLoaiId));
        ELSE
            INSERT #cch (KhoanLoaiId, TenLoai, ThuTu, V, C, RNC, RNCTu, QuyGio)
            SELECT @ccRong, N'Cả dự án (theo kế hoạch chi phí)', 0, NULL, NULLIF(@ccKh, 0), q.RNC, q.RNCTu, q.QuyGio FROM #ccq q WHERE q.LaTong = 1;
        UPDATE h SET TN = b.ThueNgoai, VT = b.VatTu, GhiChu = b.GhiChu,
                     BocTach = CASE WHEN b.ThueNgoai IS NOT NULL OR b.VatTu IS NOT NULL THEN 1 ELSE 0 END
        FROM #cch h LEFT JOIN dbo.DUAN_COCAU_TK b ON b.DuAnId = @iDuAnId AND b.KhoanLoaiId = h.KhoanLoaiId;
        UPDATE #cch SET NC = CASE WHEN BocTach = 1 THEN C - ISNULL(TN, 0) - ISNULL(VT, 0) WHEN C > 0 AND RNC IS NOT NULL THEN ROUND(C * RNC / 100.0, 0) END;
        DECLARE @ccCdt DECIMAL(19, 0) = (SELECT SUM(C) FROM #cch);
        SELECT k.Khoan, k.TenKhoan, k.ThuTu, TyLeChuan = k.TyLe, TyLeDuAn = p.TyLe, p.SoTienKhoan, p.GhiChu,
               TyLe = COALESCE(p.TyLe, k.TyLe), Tu = CASE WHEN p.SoTienKhoan IS NOT NULL THEN 'KHOAN' WHEN p.TyLe IS NOT NULL THEN 'DUAN' ELSE 'CHUAN' END,
               ThanhTien = COALESCE(p.SoTienKhoan, CASE WHEN @ccGcs > 0 THEN CAST(ROUND(@ccGcs * COALESCE(p.TyLe, k.TyLe) / 100.0, 0) AS DECIMAL(19, 0)) END)
        INTO #cck FROM dbo.DUAN_COCAU_CHUAN k LEFT JOIN dbo.DUAN_COCAU p ON p.DuAnId = @iDuAnId AND p.Khoan = k.Khoan;
        DECLARE @ccKhac DECIMAL(19, 0) = (SELECT SUM(ISNULL(ThanhTien, 0)) FROM #cck);
        -- Đợt 8: chi phí thực tế theo khoản (dòng chi đã phân loại; nhân công chấm công / thời vụ cố định; phần còn lại — lương phân bổ, phải trả NCC… — thuộc triển khai)
        SELECT * INTO #ccpl FROM dbo.fn_DUAN_ChiPhiPhanLoai_Dong(@iDuAnId) OPTION (MAXRECURSION 1000);
        DECLARE @ccXT DECIMAL(19, 0) = (SELECT SUM(SoTien) FROM #ccpl WHERE Khoan IN ('XT_A', 'XT_B')),
                @ccVH DECIMAL(19, 0) = (SELECT SUM(SoTien) FROM #ccpl WHERE Khoan = 'VH');
        SELECT (SELECT DuAnId = @iDuAnId, XemDayDu = @full, SuaKT = @iSuaKT, SuaTK = @ccSuaTK,
                       NguonCDT = CASE WHEN EXISTS (SELECT 1 FROM #cch WHERE KhoanLoaiId <> @ccRong) THEN 'DINHMUC' WHEN @ccKh > 0 THEN 'KEHOACH' END,
                       GiaTri = CASE WHEN @full = 1 THEN @ccGt END, Thue = CASE WHEN @full = 1 THEN @ccThue END, GiaTriSauThue = CASE WHEN @full = 1 THEN @ccGcs END,
                       HangMucChuaLoai = (SELECT COUNT(*) FROM dbo.fn_DUAN_DuTruTrienKhai(@iDuAnId) WHERE KhoanLoaiId IS NULL),
                       HangMuc = (SELECT h.KhoanLoaiId, h.TenLoai, V = CASE WHEN @full = 1 THEN h.V END, h.C, ThueNgoai = h.TN, VatTu = h.VT, h.GhiChu, h.BocTach,
                                         NhanCong = h.NC, h.RNC, h.RNCTu, h.QuyGio, VuotNganSach = CAST(CASE WHEN h.NC < 0 THEN 1 ELSE 0 END AS BIT)
                                  FROM #cch h ORDER BY h.ThuTu, h.TenLoai FOR JSON PATH),
                       TongCDT = @ccCdt, TongThueNgoai = (SELECT SUM(TN) FROM #cch), TongVatTu = (SELECT SUM(VT) FROM #cch), TongNhanCong = (SELECT SUM(NC) FROM #cch),
                       QuyGio = (SELECT SUM(QuyGio) FROM #cch), PTB = CASE WHEN @full = 1 THEN (SELECT PTB FROM #ccq WHERE LaTong = 1) END,
                       Khac = JSON_QUERY(CASE WHEN @full = 1 THEN (SELECT Khoan, TenKhoan, TyLeChuan, TyLeDuAn, SoTienKhoan, GhiChu, TyLe, Tu, ThanhTien FROM #cck ORDER BY ThuTu FOR JSON PATH) END),
                       TongKhac = CASE WHEN @full = 1 THEN @ccKhac END,
                       LoiNhuanDuKien = CASE WHEN @full = 1 AND @ccGcs > 0 THEN @ccGcs - ISNULL(@ccCdt, 0) - ISNULL(@ccKhac, 0) END,
                       ChiPhiThucTe = @ccTt,
                       LoiNhuanTrienKhai = CASE WHEN @ccCdt > 0 THEN @ccCdt - (@ccTt - ISNULL(@ccXT, 0) - ISNULL(@ccVH, 0)) END,
                       ThucTe = JSON_QUERY((SELECT TrienKhai = @ccTt - ISNULL(@ccXT, 0) - ISNULL(@ccVH, 0),
                                                   ThueNgoai = (SELECT SUM(SoTien) FROM #ccpl WHERE Khoan = 'THUENGOAI'), VatTu = (SELECT SUM(SoTien) FROM #ccpl WHERE Khoan = 'VATTU'),
                                                   XT_A = CASE WHEN @full = 1 THEN (SELECT SUM(SoTien) FROM #ccpl WHERE Khoan = 'XT_A') END,
                                                   XT_B = CASE WHEN @full = 1 THEN (SELECT SUM(SoTien) FROM #ccpl WHERE Khoan = 'XT_B') END,
                                                   VH = CASE WHEN @full = 1 THEN @ccVH END,
                                                   ChuaPhanLoai = CASE WHEN @full = 1 THEN (SELECT SUM(SoTien) FROM #ccpl WHERE Khoan IS NULL) END,
                                                   SoChuaPhanLoai = CASE WHEN @full = 1 THEN (SELECT COUNT(*) FROM #ccpl WHERE Khoan IS NULL) END,
                                                   SoThieuChungTu = CASE WHEN @full = 1 THEN (SELECT COUNT(*) FROM #ccpl WHERE ThieuChungTu = 1) END
                                            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
                       LoiNhuanRong = CASE WHEN @full = 1 AND @ccGcs > 0 THEN @ccGcs - @ccTt END,
                       LichSu = (SELECT TOP 30 l.DoiTuong, l.Truong, l.GiaTriCu, l.GiaTriMoi, l.NguoiSua, l.NgaySua FROM dbo.DUAN_COCAU_LS l
                                 WHERE l.DuAnId = @iDuAnId AND (@full = 1 OR l.Truong IN ('ThueNgoai', 'VatTu') OR (l.Truong = 'GhiChu' AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_COCAU_CHUAN c WHERE c.TenKhoan = l.DoiTuong)))
                                 ORDER BY l.Id DESC FOR JSON PATH)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    /* ---------- Đợt 8: phân loại chi phí thực tế + chứng từ xúc tiến ---------- */
    IF @iLenh IN ('PHANLOAI_DS', 'PHANLOAI_LUU', 'PHANLOAI_TATCA')   -- một dự án / mọi dự án (8b: @iDuAnId NULL); chỉ «Dự án · Tài chính đầy đủ»; lưu: Sửa định mức
    BEGIN
        IF @iDuAnId IS NULL AND @iLenh = 'PHANLOAI_DS' THROW 52201, N'Chọn một dự án.', 1;
        IF @full = 0 THROW 52205, N'Cần quyền «Dự án · Tài chính đầy đủ» (admin cấp ở Phân quyền).', 1;
        IF @iLenh = 'PHANLOAI_LUU'
        BEGIN
            IF @iSuaKT = 0 THROW 52205, N'Cần quyền Sửa «Kế toán · Định mức chi phí dự án».', 1;
            IF ISJSON(@iDanhSach) = 0 THROW 52206, N'Dữ liệu không hợp lệ.', 1;
            DECLARE @plD TABLE (Nguon VARCHAR(20), NguonId VARCHAR(64), Khoan VARCHAR(10), SoHopDong NVARCHAR(100), BienBan NVARCHAR(100), HinhThuc VARCHAR(10),
                                SoHoaDon NVARCHAR(100), TienTNCN DECIMAL(19, 0), GhiChu NVARCHAR(500), PRIMARY KEY (Nguon, NguonId));
            INSERT @plD
            SELECT j.Nguon, j.NguonId, NULLIF(j.Khoan, ''), NULLIF(LTRIM(RTRIM(j.SoHopDong)), N''), NULLIF(LTRIM(RTRIM(j.BienBan)), N''), NULLIF(j.HinhThuc, ''),
                   NULLIF(LTRIM(RTRIM(j.SoHoaDon)), N''), TRY_CAST(NULLIF(j.TienTNCN, '') AS DECIMAL(19, 0)), NULLIF(LTRIM(RTRIM(j.GhiChu)), N'')
            FROM OPENJSON(@iDanhSach, '$.Dong') WITH (Nguon VARCHAR(20), NguonId VARCHAR(64), Khoan VARCHAR(10), SoHopDong NVARCHAR(100), BienBan NVARCHAR(100),
                                                      HinhThuc VARCHAR(10), SoHoaDon NVARCHAR(100), TienTNCN NVARCHAR(30), GhiChu NVARCHAR(500)) j
            WHERE j.Nguon IS NOT NULL AND j.NguonId IS NOT NULL;
            IF EXISTS (SELECT 1 FROM @plD WHERE Khoan IS NOT NULL AND Khoan NOT IN ('THUENGOAI', 'VATTU', 'NHANCONG', 'KHAC_TK', 'XT_A', 'XT_B', 'VH'))
                THROW 52206, N'Khoản không hợp lệ.', 1;
            IF EXISTS (SELECT 1 FROM @plD WHERE HinhThuc IS NOT NULL AND HinhThuc NOT IN ('TNCN10', 'GTGT')) OR EXISTS (SELECT 1 FROM @plD WHERE TienTNCN < 0)
                THROW 52206, N'Chứng từ không hợp lệ.', 1;
            -- chỉ dòng chi thật của đúng dự án này
            SELECT f.DuAnId, f.Nguon, f.NguonId, f.NoiDung INTO #plThat FROM dbo.fn_DUAN_ChiPhiThucTe('2000-01-01', CAST(GETDATE() AS DATE)) f
            WHERE (@iDuAnId IS NULL OR f.DuAnId = @iDuAnId) AND f.TinhVao = 1
              AND EXISTS (SELECT 1 FROM @plD d WHERE d.Nguon = f.Nguon AND d.NguonId = f.NguonId) OPTION (MAXRECURSION 1000);
            IF EXISTS (SELECT 1 FROM @plD d WHERE NOT EXISTS (SELECT 1 FROM #plThat t WHERE t.Nguon = d.Nguon AND t.NguonId = d.NguonId))
                THROW 52209, N'Có khoản chi không thuộc dự án — tải lại danh sách.', 1;
            BEGIN TRAN;
                INSERT dbo.DUAN_COCAU_LS (DuAnId, DoiTuong, Truong, GiaTriCu, GiaTriMoi, NguoiSua)
                SELECT t.DuAnId, LEFT(CONCAT(d.Nguon, N' · ', t.NoiDung), 500), f.Truong, f.Cu, f.Moi, @iUserName
                FROM @plD d JOIN #plThat t ON t.Nguon = d.Nguon AND t.NguonId = d.NguonId
                LEFT JOIN dbo.DUAN_CHIPHI_PHANLOAI o ON o.Nguon = d.Nguon AND o.NguonId = d.NguonId
                CROSS APPLY (VALUES ('PhanLoai', o.Khoan, d.Khoan),
                                    ('ChungTu', CONCAT_WS(N' | ', o.SoHopDong, o.BienBan, o.HinhThuc, o.SoHoaDon, CAST(o.TienTNCN AS NVARCHAR(30))),
                                                CONCAT_WS(N' | ', d.SoHopDong, d.BienBan, d.HinhThuc, d.SoHoaDon, CAST(d.TienTNCN AS NVARCHAR(30)))),
                                    ('GhiChu', o.GhiChu, d.GhiChu)) f(Truong, Cu, Moi)
                WHERE ISNULL(NULLIF(f.Cu, N''), N'~') <> ISNULL(NULLIF(f.Moi, N''), N'~');
                DELETE o FROM dbo.DUAN_CHIPHI_PHANLOAI o JOIN @plD d ON d.Nguon = o.Nguon AND d.NguonId = o.NguonId
                WHERE d.Khoan IS NULL AND d.SoHopDong IS NULL AND d.BienBan IS NULL AND d.HinhThuc IS NULL AND d.SoHoaDon IS NULL AND d.TienTNCN IS NULL AND d.GhiChu IS NULL;
                UPDATE o SET Khoan = d.Khoan, SoHopDong = d.SoHopDong, BienBan = d.BienBan, HinhThuc = d.HinhThuc, SoHoaDon = d.SoHoaDon, TienTNCN = d.TienTNCN,
                             GhiChu = d.GhiChu, NguoiSua = @iUserName, NgaySua = GETDATE()
                FROM dbo.DUAN_CHIPHI_PHANLOAI o JOIN @plD d ON d.Nguon = o.Nguon AND d.NguonId = o.NguonId;
                INSERT dbo.DUAN_CHIPHI_PHANLOAI (Nguon, NguonId, DuAnId, Khoan, SoHopDong, BienBan, HinhThuc, SoHoaDon, TienTNCN, GhiChu, NguoiSua)
                SELECT d.Nguon, d.NguonId, t.DuAnId, d.Khoan, d.SoHopDong, d.BienBan, d.HinhThuc, d.SoHoaDon, d.TienTNCN, d.GhiChu, @iUserName FROM @plD d
                JOIN #plThat t ON t.Nguon = d.Nguon AND t.NguonId = d.NguonId
                WHERE (d.Khoan IS NOT NULL OR d.SoHopDong IS NOT NULL OR d.BienBan IS NOT NULL OR d.HinhThuc IS NOT NULL OR d.SoHoaDon IS NOT NULL OR d.TienTNCN IS NOT NULL OR d.GhiChu IS NOT NULL)
                  AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_CHIPHI_PHANLOAI o WHERE o.Nguon = d.Nguon AND o.NguonId = d.NguonId);
            COMMIT;
        END
        IF @iDuAnId IS NULL   -- 8b: mọi dự án — lọc ở máy chủ (Loc CHUA / THIEU / TAT, Tim không dấu), tối đa 300 dòng
        BEGIN
            DECLARE @plLoc VARCHAR(10) = ISNULL(NULLIF(JSON_VALUE(CASE WHEN ISJSON(@iDanhSach) = 1 THEN @iDanhSach END, '$.Loc'), ''), 'CHUA'),
                    @plTim NVARCHAR(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(CASE WHEN ISJSON(@iDanhSach) = 1 THEN @iDanhSach END, '$.Tim'))), N'');
            SELECT p.*, d.MaDuAn, ISNULL(d.TenDuAn, N'(dự án không còn)') TenDuAn INTO #pla FROM dbo.fn_DUAN_ChiPhiPhanLoai_Dong(NULL) p
            LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = p.DuAnId OPTION (MAXRECURSION 1000);
            SELECT (SELECT SuaKT = @iSuaKT, Loc = @plLoc,
                           Khoan = JSON_QUERY(N'[{"Ma":"THUENGOAI","Ten":"Thuê ngoài","Nhom":"TK"},{"Ma":"VATTU","Ten":"Vật tư / thiết bị","Nhom":"TK"},{"Ma":"NHANCONG","Ten":"Nhân công","Nhom":"TK"},{"Ma":"KHAC_TK","Ten":"Triển khai khác","Nhom":"TK"},{"Ma":"XT_A","Ten":"Xúc tiến · tư vấn / môi giới","Nhom":"XT"},{"Ma":"XT_B","Ten":"Xúc tiến · kênh / đại lý / thưởng doanh số","Nhom":"XT"},{"Ma":"VH","Ten":"Vận hành, công tác & quản lý","Nhom":"VH"}]'),
                           Dem = JSON_QUERY((SELECT CHUA = SUM(CASE WHEN Khoan IS NULL AND CoDinh = 0 THEN 1 ELSE 0 END), TienChua = SUM(CASE WHEN Khoan IS NULL AND CoDinh = 0 THEN SoTien ELSE 0 END),
                                                    THIEU = SUM(CASE WHEN ThieuChungTu = 1 THEN 1 ELSE 0 END), TAT = COUNT(*),
                                                    GoiY = SUM(CASE WHEN Khoan IS NULL AND GoiY IS NOT NULL THEN 1 ELSE 0 END) FROM #pla FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
                           Dong = (SELECT TOP 300 CAST(p.DuAnId AS VARCHAR(36)) DuAnId, p.MaDuAn, p.TenDuAn, p.Nguon, p.NguonId, p.Ngay, p.SoTien, p.NoiDung, p.TrangThai, p.Url, p.CoDinh, p.Khoan, p.GoiY,
                                          p.SoHopDong, p.BienBan, p.HinhThuc, p.SoHoaDon, p.TienTNCN, p.GhiChu, p.ThieuChungTu
                                   FROM #pla p
                                   WHERE (@plLoc = 'TAT' OR (@plLoc = 'CHUA' AND p.Khoan IS NULL AND p.CoDinh = 0) OR (@plLoc = 'THIEU' AND p.ThieuChungTu = 1))
                                     AND (@plTim IS NULL OR CONCAT(p.NoiDung, N' ', p.MaDuAn, N' ', p.TenDuAn) COLLATE Latin1_General_CI_AI LIKE N'%' + @plTim + N'%')
                                   ORDER BY p.Ngay DESC, p.SoTien DESC FOR JSON PATH)
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
            RETURN;
        END
        SELECT * INTO #pl FROM dbo.fn_DUAN_ChiPhiPhanLoai_Dong(@iDuAnId) OPTION (MAXRECURSION 1000);
        SELECT (SELECT DuAnId = @iDuAnId, SuaKT = @iSuaKT,
                       Khoan = JSON_QUERY(N'[{"Ma":"THUENGOAI","Ten":"Thuê ngoài","Nhom":"TK"},{"Ma":"VATTU","Ten":"Vật tư / thiết bị","Nhom":"TK"},{"Ma":"NHANCONG","Ten":"Nhân công","Nhom":"TK"},{"Ma":"KHAC_TK","Ten":"Triển khai khác","Nhom":"TK"},{"Ma":"XT_A","Ten":"Xúc tiến · tư vấn / môi giới","Nhom":"XT"},{"Ma":"XT_B","Ten":"Xúc tiến · kênh / đại lý / thưởng doanh số","Nhom":"XT"},{"Ma":"VH","Ten":"Vận hành, công tác & quản lý","Nhom":"VH"}]'),
                       Dong = (SELECT p.Nguon, p.NguonId, p.Ngay, p.SoTien, p.NoiDung, p.TrangThai, p.Url, p.CoDinh, p.Khoan, p.GoiY, p.SoHopDong, p.BienBan, p.HinhThuc,
                                      p.SoHoaDon, p.TienTNCN, p.GhiChu, p.ThieuChungTu
                               FROM #pl p ORDER BY CASE WHEN p.Khoan IS NULL AND p.CoDinh = 0 THEN 0 ELSE 1 END, p.Ngay DESC FOR JSON PATH)
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    IF @iLenh IN ('GOIKHOAN_DOC', 'GOIKHOAN_LUU')   -- Đợt 5: gói việc khoán giờ của một công việc {CongViecId[, LoaiDuAnId, GhiChu]}
    BEGIN
        IF ISJSON(@iDanhSach) = 0 THROW 52206, N'Dữ liệu không hợp lệ.', 1;
        DECLARE @gkCv UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iDanhSach, '$.CongViecId') AS UNIQUEIDENTIFIER), @gkDa UNIQUEIDENTIFIER;
        SELECT @gkDa = DuAnId FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @gkCv AND ISNULL(IsDeleted, 0) = 0;
        IF @gkDa IS NULL THROW 52209, N'Công việc chưa gắn dự án — không đặt gói khoán giờ được.', 1;
        IF @iLenh = 'GOIKHOAN_LUU'
        BEGIN
            IF @iSuaGoi = 0 THROW 52205, N'Cần quyền «Dự án · Gói việc khoán giờ» (admin cấp ở Phân quyền).', 1;
            DECLARE @gkLoai UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iDanhSach, '$.LoaiDuAnId') AS UNIQUEIDENTIFIER),
                    @gkGc NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iDanhSach, '$.GhiChu'))), N''), @gkKl UNIQUEIDENTIFIER, @gkCu UNIQUEIDENTIFIER;
            SELECT @gkCu = KhoanLoaiId FROM dbo.DUAN_CONGVIEC_GOIKHOAN WHERE CongViecId = @gkCv;
            IF @gkLoai IS NOT NULL
            BEGIN
                EXEC dbo.sp_DUAN_DinhMuc_KhoiTao @DuAnId = @gkDa, @u = @iUserName;   -- dự án chưa có định mức riêng → chép bộ chuẩn (idempotent)
                SELECT TOP 1 @gkKl = Id FROM dbo.DUAN_KHOAN_LOAI WHERE DuAnId = @gkDa AND LoaiDuAnId = @gkLoai AND IsDeleted = 0 ORDER BY ThuTu;
                IF @gkKl IS NULL THROW 52209, N'Nhóm công việc không có trong định mức của dự án.', 1;
            END
            BEGIN TRAN;
                IF @gkKl IS NULL DELETE dbo.DUAN_CONGVIEC_GOIKHOAN WHERE CongViecId = @gkCv;
                ELSE IF @gkCu IS NULL INSERT dbo.DUAN_CONGVIEC_GOIKHOAN (CongViecId, DuAnId, KhoanLoaiId, GhiChu, NguoiTao) VALUES (@gkCv, @gkDa, @gkKl, @gkGc, @iUserName);
                ELSE UPDATE dbo.DUAN_CONGVIEC_GOIKHOAN SET KhoanLoaiId = @gkKl, GhiChu = @gkGc, NguoiSua = @iUserName, NgaySua = GETDATE() WHERE CongViecId = @gkCv;
                IF ISNULL(CAST(@gkCu AS VARCHAR(36)), '') <> ISNULL(CAST(@gkKl AS VARCHAR(36)), '')
                    INSERT dbo.DUAN_CONGVIEC_GOIKHOAN_LS (CongViecId, KhoanLoaiIdCu, KhoanLoaiIdMoi, GhiChu, Nguoi) VALUES (@gkCv, @gkCu, @gkKl, @gkGc, @iUserName);
            COMMIT;
        END
        -- đọc (cả sau khi lưu)
        SELECT * INTO #gk FROM dbo.fn_DUAN_GoiKhoan(@gkDa);
        DECLARE @gkCua UNIQUEIDENTIFIER, @gkKeThua BIT = 0;
        SELECT @gkCua = KhoanLoaiId, @gkKeThua = KeThua FROM dbo.vw_DUAN_GoiKhoan_Viec WHERE CongViecId = @gkCv;   -- Đợt 6: việc con kế thừa gói việc cha
        SELECT (SELECT CongViecId = @gkCv, DuAnId = @gkDa, SuaGoi = @iSuaGoi, XemTien = @tien, KeThua = @gkKeThua,
                       Goi = JSON_QUERY((SELECT g.KhoanLoaiId, g.LoaiDuAnId, g.TenLoai, g.TyLe, g.TyLeChuan, g.Thue, g.QuyTu,
                                                V = CASE WHEN @full = 1 THEN g.V END, QuyTien = CASE WHEN @tien = 1 THEN g.QuyTien END,
                                                g.RNC, g.QuyGio, g.GioDaDung, GioConLai = CASE WHEN g.QuyGio > 0 THEN g.QuyGio - g.GioDaDung END,
                                                PhanTram = CASE WHEN g.QuyGio > 0 THEN CAST(ROUND(g.GioDaDung * 100.0 / g.QuyGio, 1) AS DECIMAL(9, 1)) END,
                                                g.SoViec, GhiChu = (SELECT GhiChu FROM dbo.DUAN_CONGVIEC_GOIKHOAN WHERE CongViecId = @gkCv),
                                                Nguoi = JSON_QUERY((SELECT TOP 20 Ten = ISNULL(NULLIF(t.Ten, N''), t.UserName), Gio = SUM(CAST(ISNULL(c.SoGioCong, 0) AS DECIMAL(18, 2)))
                                                         FROM dbo.vw_DUAN_GoiKhoan_Viec k JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.Id = k.CongViecId AND ISNULL(v.IsDeleted, 0) = 0
                                                         JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET c ON c.CongViecId = v.Id AND ISNULL(c.IsDeleted, 0) = 0
                                                         LEFT JOIN dbo.TAIKHOAN t ON t.Id = v.NguoiThucHienId
                                                         WHERE k.KhoanLoaiId = g.KhoanLoaiId GROUP BY t.Ten, t.UserName ORDER BY SUM(c.SoGioCong) DESC FOR JSON PATH)),
                                                Viec = JSON_QUERY((SELECT TOP 20 v.Id, v.TenCongViec, Gio = (SELECT SUM(CAST(ISNULL(c.SoGioCong, 0) AS DECIMAL(18, 2))) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c WHERE c.CongViecId = v.Id AND ISNULL(c.IsDeleted, 0) = 0)
                                                         FROM dbo.vw_DUAN_GoiKhoan_Viec k JOIN dbo.DUAN_QUANLYCONGVIEC v ON v.Id = k.CongViecId AND ISNULL(v.IsDeleted, 0) = 0
                                                         WHERE k.KhoanLoaiId = g.KhoanLoaiId ORDER BY v.NgayTao FOR JSON PATH))
                                         FROM #gk g WHERE g.KhoanLoaiId = @gkCua FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
                       Nhom = JSON_QUERY((SELECT g.LoaiDuAnId, g.TenLoai, g.TyLe, g.TyLeChuan, g.QuyGio, g.GioDaDung, g.SoViec, Chon = CAST(CASE WHEN g.KhoanLoaiId = @gkCua THEN 1 ELSE 0 END AS BIT)
                                          FROM #gk g ORDER BY g.ThuTu, g.TenLoai FOR JSON PATH)),
                       LichSu = JSON_QUERY((SELECT TOP 10 l.Ngay, l.Nguoi, Cu = a.TenLoai, Moi = b.TenLoai, l.GhiChu FROM dbo.DUAN_CONGVIEC_GOIKHOAN_LS l
                                            LEFT JOIN dbo.DUAN_KHOAN_LOAI a ON a.Id = l.KhoanLoaiIdCu LEFT JOIN dbo.DUAN_KHOAN_LOAI b ON b.Id = l.KhoanLoaiIdMoi
                                            WHERE l.CongViecId = @gkCv ORDER BY l.Id DESC FOR JSON PATH))
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    IF @iLenh = 'TIENDO_LUU'   -- chủ trì / Kế toán ghi đè % tiến độ (để trống = tự tính)
    BEGIN
        IF @iDuAnId IS NULL THROW 52201, N'Chọn một dự án.', 1;
        IF @iSuaKT = 0 AND dbo.fn_DUAN_LaChuTri(@iUserName, @iDuAnId) = 0 THROW 52205, N'Chỉ người chủ trì dự án hoặc Kế toán sửa tiến độ.', 1;
        DECLARE @tdMoi DECIMAL(9, 2) = TRY_CAST(JSON_VALUE(@iDanhSach, '$.TienDo') AS DECIMAL(9, 2)),
                @tdGc NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@iDanhSach, '$.GhiChu'))), N'');
        IF @tdMoi < 0 OR @tdMoi > 100 THROW 52207, N'Tiến độ phải từ 0 đến 100%.', 1;
        BEGIN TRAN;
            INSERT dbo.DUAN_QUANTRI_CO_LS (DuAnId, Truong, GiaTriCu, GiaTriMoi, NguoiSua)
            SELECT @iDuAnId, 'TienDo', CAST((SELECT TienDo FROM dbo.DUAN_QUANTRI_TIENDO WHERE DuAnId = @iDuAnId) AS NVARCHAR(20)), CAST(@tdMoi AS NVARCHAR(20)), @iUserName;
            IF @tdMoi IS NULL DELETE dbo.DUAN_QUANTRI_TIENDO WHERE DuAnId = @iDuAnId;
            ELSE MERGE dbo.DUAN_QUANTRI_TIENDO t USING (SELECT @iDuAnId DuAnId) s ON t.DuAnId = s.DuAnId
                 WHEN MATCHED THEN UPDATE SET TienDo = @tdMoi, GhiChu = @tdGc, NguoiSua = @iUserName, NgaySua = GETDATE()
                 WHEN NOT MATCHED THEN INSERT (DuAnId, TienDo, GhiChu, NguoiSua) VALUES (@iDuAnId, @tdMoi, @tdGc, @iUserName);
        COMMIT;
        SELECT (SELECT TienDo = @tdMoi FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Json;
        RETURN;
    END

    ;THROW 52200, N'Lệnh không hợp lệ.', 1;
END

GO
