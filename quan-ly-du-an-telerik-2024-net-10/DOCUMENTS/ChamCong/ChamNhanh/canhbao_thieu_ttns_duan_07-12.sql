/* =====================================================================================================================
   CẢNH BÁO NGƯỜI LAO ĐỘNG THIẾU THÔNG TIN HỒ SƠ CHO NGƯỜI QUẢN LÝ DỰ ÁN (07/12/2026)
   Chủ dự án 07/12: «nếu thiếu thông tin mà có trong dự án thì cảnh báo cho người quản lý dự án» + «hoặc cao hơn».
   - sp_CL_SAISOT_Quet: loại sai sót mới THIEU_TTNS (một mục / dự án): người thuộc nhân lực dự án (fn_CL_CHAMNHANH_NhanLuc) mà
     fn_CL_CHAMNHANH_ThieuTTNS <> '' (họ tên / CCCD / SĐT / ngày sinh / phòng ban). Đủ hết → «Tự hết»; thêm người thiếu → lịch sử TANG.
     Báo chuông (DUAN_THONGBAO_NHACVIEC, Url …&ttns=1, một nhắc / người / ngày): người chủ trì dự án (NguoiChuTriId) + quản lý chấm công
     dự án có quyền chấm hộ và có tài khoản — khi mới / tăng / mở lại. CAO HƠN: dự án không có ai trong hai nhóm đó, hoặc mục mở quá 3 ngày
     chưa bổ sung → báo THÊM ceo (người quản lý vẫn được nhắc; mỗi ngày tới khi đủ). Mục THIEU_TTNS không nằm trong nhắc «Sai sót chấm công – chi phí» (người theo dõi chi phí).
   - sp_CL_SAISOT: ss-ds trả ChiTiet từng người thiếu (≤100); không có «Khắc phục» (bổ sung tại chip «⚠ Thiếu» / hồ sơ) — chỉ giải trình.
   Quét chạy theo job hậu kiểm sẵn có (ChamNhanhHauKiemService.QuetSaiSot) — không đổi C#.
   Sao lưu bản trước: _saoluu_sp_CL_SAISOT_truoc_thieuttns_07-12.sql (md5 Quet 8C8EFC03…, sp D3FD5177… — DEV = PROD).
   Phục hồi: chạy tệp sao lưu; UPDATE dbo.CL_SAISOT SET TrangThai = 3 WHERE Loai = 'THIEU_TTNS';
   Đã chạy: DEV 07/12 ✓ (thử rollback: phát hiện, chi tiết, khắc phục bị chặn 51490, tự hết, nhắc chủ trì + quản lý, quá 3 ngày thêm ceo, quét lại không nhắc trùng) · PROD 07/12 ✓ (chủ dự án «Chạy PROD»; md5 DEV = PROD)
   ===================================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_CL_SAISOT_Quet
    @DuAnId UNIQUEIDENTIFIER = NULL,
    @Nguoi  NVARCHAR(100) = N'tu-dong',
    @Tu     DATE = '2026-01-01'
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Den DATE = DATEADD(DAY, 1, EOMONTH(GETDATE())), @Luc DATETIME = GETDATE();
    -- chấm công theo dự án·tháng
    SELECT cc.DuAnId, DATEFROMPARTS(YEAR(cc.NgayChamCong), MONTH(cc.NgayChamCong), 1) AS T,
           SUM(CAST(ISNULL(v.ThanhTien, 0) AS DECIMAL(18, 0))) AS Tien,
           SUM(CASE WHEN ISNULL(v.ThanhTien, 0) = 0 AND (ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0) + ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)) > 0 THEN 1 ELSE 0 END) AS ThieuTien
    INTO #cc
    FROM dbo.CHAMCONGNHANSUCHINHLY cc JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = cc.Id AND ISNULL(v.IsDeleted, 0) = 0
    WHERE ISNULL(cc.IsDeleted, 0) = 0 AND cc.DuAnId IS NOT NULL AND cc.NgayChamCong >= @Tu AND cc.NgayChamCong < @Den
      AND (@DuAnId IS NULL OR cc.DuAnId = @DuAnId)
    GROUP BY cc.DuAnId, DATEFROMPARTS(YEAR(cc.NgayChamCong), MONTH(cc.NgayChamCong), 1);
    -- chi trả thời vụ (cùng điều kiện «đã chi trả» của fn_DUAN_ChiPhiThucTe / sp_CL_CHAMNHANH_DongBoChiPhi)
    SELECT x.DuAnId, x.T, SUM(x.Tien) AS Tien, MAX(x.CoBang) AS CoBang
    INTO #ct
    FROM (SELECT h.DuAnId, DATEFROMPARTS(h.Nam, h.Thang, 1) AS T, CAST(ISNULL(h.ThanhTien, 0) AS DECIMAL(18, 0)) AS Tien, 1 AS CoBang
          FROM dbo.HR_THOIVU_CHITRA h WHERE ISNULL(h.IsDeleted, 0) = 0 AND h.DuAnId IS NOT NULL AND (@DuAnId IS NULL OR h.DuAnId = @DuAnId)
          UNION ALL
          SELECT t.DuAnId, DATEFROMPARTS(YEAR(t.NgayChi), MONTH(t.NgayChi), 1), 0, 0
          FROM dbo.DUAN_CHIPHI_TUCHI t WHERE ISNULL(t.IsDeleted, 0) = 0 AND t.GhiChu = 'thoivu-chitra' AND t.DuAnId IS NOT NULL AND (@DuAnId IS NULL OR t.DuAnId = @DuAnId)) x
    WHERE x.T >= @Tu AND x.T < @Den
    GROUP BY x.DuAnId, x.T;
    -- khoản [chamnhanh:yyyy-MM:…] ở «Ghi nhận chi phí thực tế»
    SELECT kh.DuAnId, CAST(SUBSTRING(k.GhiChu, 12, 7) + '-01' AS DATE) AS T,
           SUM(CASE WHEN k.GhiChu NOT LIKE N'%] ĐÃ BỎ (%' THEN CAST(ISNULL(k.ThanhTienThucTe, 0) AS DECIMAL(18, 0)) ELSE 0 END) AS Tien,
           SUM(CASE WHEN k.GhiChu NOT LIKE N'%] ĐÃ BỎ (%' AND ISNULL(k.ThanhTienThucTe, 0) <> 0 THEN 1 ELSE 0 END) AS SoKhoan,
           MAX(CASE WHEN k.GhiChu LIKE N'%] ĐÃ BỎ (%' THEN 1 ELSE 0 END) AS DaBo
    INTO #kc
    FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k JOIN dbo.DUAN_KEHOACH_CHIPHI kh ON kh.Id = k.KeHoachId AND ISNULL(kh.IsDeleted, 0) = 0
    WHERE k.GhiChu LIKE N'[[]chamnhanh:2[0-9][0-9][0-9]-[01][0-9]:%' AND (@DuAnId IS NULL OR kh.DuAnId = @DuAnId)
    GROUP BY kh.DuAnId, CAST(SUBSTRING(k.GhiChu, 12, 7) + '-01' AS DATE);
    DELETE #kc WHERE T < @Tu OR T >= @Den;

    CREATE TABLE #f (Khoa NVARCHAR(120) PRIMARY KEY, Loai VARCHAR(30), DuAnId UNIQUEIDENTIFIER, Thang DATE, MoTa NVARCHAR(1000), GT1 DECIMAL(18, 0), GT2 DECIMAL(18, 0), SoDong INT);
    -- 1. tính trùng: đã chi trả mà còn khoản ghi nhận theo chấm công
    INSERT #f SELECT 'TRUNG_CHITRA:' + LOWER(CAST(k.DuAnId AS VARCHAR(36))) + ':' + CONVERT(VARCHAR(7), k.T, 23), 'TRUNG_CHITRA', k.DuAnId, k.T,
           N'Tháng đã chi trả thời vụ nhưng «Ghi nhận chi phí thực tế» còn ' + CAST(k.SoKhoan AS NVARCHAR(10)) + N' khoản tạm tính theo chấm công ('
           + FORMAT(k.Tien, 'N0', 'vi-VN') + N' đ) → chi phí dự án bị tính 2 lần.', ISNULL(c.Tien, 0), k.Tien, k.SoKhoan
    FROM #kc k JOIN #ct c ON c.DuAnId = k.DuAnId AND c.T = k.T
    WHERE k.Tien <> 0;
    -- 2. ghi nhận lệch chấm công (tháng chưa chi trả, không bị bỏ, dự án có kế hoạch chi phí)
    INSERT #f SELECT 'LECH_GHINHAN:' + LOWER(CAST(x.DuAnId AS VARCHAR(36))) + ':' + CONVERT(VARCHAR(7), x.T, 23), 'LECH_GHINHAN', x.DuAnId, x.T,
           N'«Ghi nhận chi phí thực tế» theo chấm công ' + FORMAT(x.KC, 'N0', 'vi-VN') + N' đ khác thành tiền chấm công ' + FORMAT(x.CC, 'N0', 'vi-VN')
           + N' đ (lệch ' + FORMAT(x.KC - x.CC, '+#,0;-#,0', 'vi-VN') + N' đ) — chưa đồng bộ chi phí.', x.KC, x.CC, NULL
    -- chỉ tháng ĐÃ có khoản [chamnhanh:] (tháng chưa có khoản nào thì fn_DUAN_ChiPhiThucTe đã tạm tính đúng theo chấm công)
    FROM (SELECT k.DuAnId, k.T, k.Tien KC, ISNULL(c.Tien, 0) CC, k.DaBo
          FROM #kc k LEFT JOIN #cc c ON c.DuAnId = k.DuAnId AND c.T = k.T) x
    WHERE x.DaBo = 0 AND ABS(x.KC - x.CC) >= 1000
      AND NOT EXISTS (SELECT 1 FROM #ct t WHERE t.DuAnId = x.DuAnId AND t.T = x.T)
      AND EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI kh WHERE kh.DuAnId = x.DuAnId AND ISNULL(kh.IsDeleted, 0) = 0);
    -- 3. ô có giờ / khối lượng mà chưa có thành tiền
    INSERT #f SELECT 'THIEU_TIEN:' + LOWER(CAST(c.DuAnId AS VARCHAR(36))) + ':' + CONVERT(VARCHAR(7), c.T, 23), 'THIEU_TIEN', c.DuAnId, c.T,
           CAST(c.ThieuTien AS NVARCHAR(10)) + N' ô chấm công có giờ / khối lượng nhưng thành tiền = 0 (thiếu mức công, đơn vị hoặc chưa tính lại).', NULL, c.Tien, c.ThieuTien
    FROM #cc c WHERE c.ThieuTien > 0;
    -- 4. chi trả lệch chấm công
    INSERT #f SELECT 'LECH_CHITRA:' + LOWER(CAST(c.DuAnId AS VARCHAR(36))) + ':' + CONVERT(VARCHAR(7), c.T, 23), 'LECH_CHITRA', c.DuAnId, c.T,
           N'Đã chi trả thời vụ ' + FORMAT(t.Tien, 'N0', 'vi-VN') + N' đ nhưng thành tiền chấm công ' + FORMAT(c.Tien, 'N0', 'vi-VN') + N' đ (lệch '
           + FORMAT(t.Tien - c.Tien, '+#,0;-#,0', 'vi-VN') + N' đ) — thiếu chấm công, thiếu người hoặc chi khoản khác.', t.Tien, c.Tien, NULL
    FROM #cc c JOIN #ct t ON t.DuAnId = c.DuAnId AND t.T = c.T
    WHERE t.CoBang = 1 AND c.Tien > 0
      AND ABS(t.Tien - c.Tien) > CASE WHEN 1000000 > 0.1 * CASE WHEN t.Tien > c.Tien THEN t.Tien ELSE c.Tien END THEN 1000000
                                      ELSE 0.1 * CASE WHEN t.Tien > c.Tien THEN t.Tien ELSE c.Tien END END;

    -- 5. 07/12: người lao động thuộc nhân lực dự án thiếu thông tin hồ sơ (họ tên / CCCD / SĐT / ngày sinh / phòng ban — fn_CL_CHAMNHANH_ThieuTTNS)
    --    một mục / dự án (khoá không theo tháng); hết thiếu → «Tự hết»; báo người chủ trì + quản lý chấm công dự án, quá 3 ngày báo ceo
    DECLARE @HomNay DATE = CAST(GETDATE() AS DATE), @Thang0 DATE = DATEFROMPARTS(YEAR(GETDATE()), MONTH(GETDATE()), 1);
    SELECT da.Id AS DuAnId, COUNT(*) AS SoNguoi, SUM(CASE WHEN x.T <> N'' THEN 1 ELSE 0 END) AS Thieu,
           SUM(CASE WHEN x.T LIKE N'%CCCD%' THEN 1 ELSE 0 END) AS CCCD, SUM(CASE WHEN x.T LIKE N'%SĐT%' THEN 1 ELSE 0 END) AS SDT,
           SUM(CASE WHEN x.T LIKE N'%ngày sinh%' THEN 1 ELSE 0 END) AS NgaySinh,
           SUM(CASE WHEN x.T LIKE N'%họ tên%' OR x.T LIKE N'%phòng ban%' THEN 1 ELSE 0 END) AS Khac
    INTO #tt
    FROM dbo.DUAN_QUANLYDUAN da
    CROSS APPLY dbo.fn_CL_CHAMNHANH_NhanLuc(da.Id, @HomNay) l
    CROSS APPLY (SELECT dbo.fn_CL_CHAMNHANH_ThieuTTNS(l.NhanSuId) AS T) x
    WHERE ISNULL(da.IsDeleted, 0) = 0 AND (@DuAnId IS NULL OR da.Id = @DuAnId)
    GROUP BY da.Id;
    INSERT #f SELECT 'THIEU_TTNS:' + LOWER(CAST(t.DuAnId AS VARCHAR(36))), 'THIEU_TTNS', t.DuAnId, @Thang0,
           CAST(t.Thieu AS NVARCHAR(10)) + N'/' + CAST(t.SoNguoi AS NVARCHAR(10)) + N' người lao động của dự án thiếu thông tin hồ sơ ('
           + STUFF(CONCAT(CASE WHEN t.CCCD > 0 THEN N', CCCD ' + CAST(t.CCCD AS NVARCHAR(10)) END, CASE WHEN t.SDT > 0 THEN N', SĐT ' + CAST(t.SDT AS NVARCHAR(10)) END,
                          CASE WHEN t.NgaySinh > 0 THEN N', ngày sinh ' + CAST(t.NgaySinh AS NVARCHAR(10)) END, CASE WHEN t.Khac > 0 THEN N', khác ' + CAST(t.Khac AS NVARCHAR(10)) END), 1, 2, N'')
           + N') — bổ sung ngay ở danh sách (chip «⚠ Thiếu») hoặc hồ sơ nhân sự.', t.Thieu, t.SoNguoi, t.Thieu
    FROM #tt t WHERE t.Thieu > 0;

    -- ghi bảng: mới / mở lại / cập nhật / tự hết
    DECLARE @ls TABLE (Id BIGINT, HanhDong VARCHAR(20));
    UPDATE s SET MoTa = f.MoTa, GiaTri1 = f.GT1, GiaTri2 = f.GT2, SoDong = f.SoDong, LucKiem = @Luc,
           TrangThai = CASE WHEN s.TrangThai = 2 AND ISNULL(f.GT1, -1) = ISNULL(s.GT1_GiaiTrinh, -1) AND ISNULL(f.GT2, -1) = ISNULL(s.GT2_GiaiTrinh, -1) THEN 2 ELSE 0 END,
           LucPhatHien = CASE WHEN s.TrangThai IN (1, 3) THEN @Luc ELSE s.LucPhatHien END,
           SoLanGap = s.SoLanGap + CASE WHEN s.TrangThai IN (1, 3) THEN 1 ELSE 0 END
    OUTPUT inserted.Id, CASE WHEN deleted.TrangThai IN (1, 2, 3) AND inserted.TrangThai = 0 THEN 'MOLAI'
                              WHEN inserted.Loai = 'THIEU_TTNS' AND inserted.TrangThai = 0 AND inserted.SoDong > deleted.SoDong THEN 'TANG' END INTO @ls
    FROM dbo.CL_SAISOT s JOIN #f f ON f.Khoa = s.Khoa;
    INSERT dbo.CL_SAISOT (Khoa, Loai, DuAnId, Thang, MoTa, GiaTri1, GiaTri2, SoDong, TrangThai, LucPhatHien, LucKiem)
    OUTPUT inserted.Id, 'PHATHIEN' INTO @ls
    SELECT f.Khoa, f.Loai, f.DuAnId, f.Thang, f.MoTa, f.GT1, f.GT2, f.SoDong, 0, @Luc, @Luc FROM #f f
    WHERE NOT EXISTS (SELECT 1 FROM dbo.CL_SAISOT s WHERE s.Khoa = f.Khoa);
    UPDATE s SET TrangThai = 3, LucXuLy = @Luc, LucKiem = @Luc
    OUTPUT inserted.Id, 'TUHET' INTO @ls
    FROM dbo.CL_SAISOT s
    WHERE s.TrangThai IN (0, 2) AND (@DuAnId IS NULL OR s.DuAnId = @DuAnId) AND s.Thang >= @Tu AND s.Thang < @Den
      AND NOT EXISTS (SELECT 1 FROM #f f WHERE f.Khoa = s.Khoa);
    INSERT dbo.CL_SAISOT_LS (SaiSotId, HanhDong, NoiDung, Nguoi)
    SELECT l.Id, l.HanhDong, CASE l.HanhDong WHEN 'TUHET' THEN N'Lần quét sau không còn sai sót.' WHEN 'MOLAI' THEN N'Số liệu đổi / sai sót xuất hiện lại.' WHEN 'TANG' THEN N'Thêm người thiếu thông tin: ' + s.MoTa ELSE s.MoTa END, @Nguoi
    FROM @ls l JOIN dbo.CL_SAISOT s ON s.Id = l.Id WHERE l.HanhDong IS NOT NULL;

    -- báo người theo dõi chi phí (bit 16 phân công CEO; không có thì ceo): một nhắc việc / người / ngày, cộng dồn số mục mới
    DECLARE @Moi INT = (SELECT COUNT(*) FROM @ls l JOIN dbo.CL_SAISOT s ON s.Id = l.Id WHERE l.HanhDong IN ('PHATHIEN', 'MOLAI') AND s.Loai <> 'THIEU_TTNS');
    IF @Moi > 0
    BEGIN
        DECLARE @Den2 TABLE (UserId UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT @Den2 SELECT DISTINCT a.Id
        FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0
        WHERE q.TrangThai = 1 AND q.Quyen & 16 = 16
          AND (q.DuAnId IS NULL OR q.DuAnId IN (SELECT s.DuAnId FROM @ls l JOIN dbo.CL_SAISOT s ON s.Id = l.Id WHERE l.HanhDong IN ('PHATHIEN', 'MOLAI') AND s.Loai <> 'THIEU_TTNS'));
        IF NOT EXISTS (SELECT 1 FROM @Den2) INSERT @Den2 SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted, 0) = 0;
        DECLARE @Url NVARCHAR(200) = N'/ChamCongNhanSuChinhLy?slnhanh=1&saisot=1';
        DECLARE @TongMo INT = (SELECT COUNT(*) FROM dbo.CL_SAISOT WHERE TrangThai = 0 AND Loai <> 'THIEU_TTNS');
        DECLARE @TieuDe NVARCHAR(300) = N'Sai sót chấm công – chi phí: ' + CAST(@TongMo AS NVARCHAR(10)) + N' mục cần khắc phục / giải trình';
        DECLARE @Nd NVARCHAR(MAX) = (SELECT Nd = CAST(@Moi AS NVARCHAR(10)) + N' sai sót mới (tính trùng chi phí, lệch ghi nhận, thiếu thành tiền, chi trả lệch chấm công). Mở «Nhập nhanh sản lượng › Sai sót» để khắc phục hoặc giải trình.', Kieu = 'MOTLAN' FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
        UPDATE n SET TieuDe = @TieuDe, NoiDung = @Nd, NgayNhac = GETDATE(), MucDo = 'bad'
        FROM dbo.DUAN_THONGBAO_NHACVIEC n JOIN @Den2 d ON d.UserId = n.UserId
        WHERE n.LoaiNhac = 'NHAC' AND n.Url = @Url AND ISNULL(n.DaDoc, 0) = 0 AND n.NgayTao >= CAST(CAST(GETDATE() AS DATE) AS DATETIME);
        INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
        SELECT NEWID(), '00000000-0000-0000-0000-000000000000', d.UserId, 'NHAC', @TieuDe, @Nd, @Url, 'bad', 0, 0, GETDATE(), ISNULL(@Nguoi, N'tu-dong'), GETDATE()
        FROM @Den2 d WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC n WHERE n.UserId = d.UserId AND n.LoaiNhac = 'NHAC' AND n.Url = @Url
                                       AND ISNULL(n.DaDoc, 0) = 0 AND n.NgayTao >= CAST(CAST(GETDATE() AS DATE) AS DATETIME));
    END

    -- 07/12: THIẾU THÔNG TIN NGƯỜI LAO ĐỘNG → người quản lý dự án (chủ trì) + quản lý chấm công dự án (quyền chấm hộ, có tài khoản) khi mới / tăng / mở lại;
    --        dự án không có ai trong hai nhóm đó, hoặc mục mở quá 3 ngày chưa bổ sung → báo lên ceo. Một nhắc / người / ngày (cập nhật nội dung).
    DECLARE @Tt TABLE (UserId UNIQUEIDENTIFIER, DuAnId UNIQUEIDENTIFIER, PRIMARY KEY (UserId, DuAnId));
    DECLARE @TtDa TABLE (DuAnId UNIQUEIDENTIFIER PRIMARY KEY, LenCeo BIT);
    INSERT @TtDa SELECT s.DuAnId, MAX(CASE WHEN l.Id IS NULL THEN 1 ELSE 0 END)
    FROM dbo.CL_SAISOT s LEFT JOIN @ls l ON l.Id = s.Id AND l.HanhDong IN ('PHATHIEN', 'MOLAI', 'TANG')
    WHERE s.Loai = 'THIEU_TTNS' AND s.TrangThai = 0 AND (@DuAnId IS NULL OR s.DuAnId = @DuAnId)
      AND (l.Id IS NOT NULL OR s.LucPhatHien <= DATEADD(DAY, -3, @Luc))
    GROUP BY s.DuAnId;
    INSERT @Tt SELECT DISTINCT u.UserId, d.DuAnId
    FROM @TtDa d
    CROSS APPLY (SELECT p.NguoiChuTriId AS UserId FROM dbo.DUAN_QUANLYDUAN p JOIN dbo.TAIKHOAN a ON a.Id = p.NguoiChuTriId AND ISNULL(a.IsDeleted, 0) = 0
                 WHERE p.Id = d.DuAnId
                 UNION
                 SELECT a.Id FROM dbo.CL_CHAMNHANH_QUANLY q JOIN dbo.TAIKHOAN a ON a.NhanSuId = q.NhanSuId AND ISNULL(a.IsDeleted, 0) = 0
                 WHERE q.DuAnId = d.DuAnId AND q.TrangThai = 1 AND q.Quyen & 2 = 2
                   AND ((q.UyQuyenTuId IS NULL AND q.HieuLucTu IS NULL AND q.HetHan IS NULL) OR dbo.fn_CL_CHAMNHANH_QL_HopLe(q.Id, @HomNay) = 1)) u;
    INSERT @Tt SELECT a.Id, d.DuAnId FROM @TtDa d CROSS JOIN dbo.TAIKHOAN a
    WHERE a.UserName = 'ceo' AND ISNULL(a.IsDeleted, 0) = 0 AND (d.LenCeo = 1 OR NOT EXISTS (SELECT 1 FROM @Tt t WHERE t.DuAnId = d.DuAnId))
      AND NOT EXISTS (SELECT 1 FROM @Tt t WHERE t.DuAnId = d.DuAnId AND t.UserId = a.Id);
    IF EXISTS (SELECT 1 FROM @Tt)
    BEGIN
        DECLARE @UrlTt NVARCHAR(200) = N'/ChamCongNhanSuChinhLy?slnhanh=1&saisot=1&ttns=1';
        DECLARE @Gui TABLE (UserId UNIQUEIDENTIFIER PRIMARY KEY, TieuDe NVARCHAR(300), Nd NVARCHAR(MAX));
        INSERT @Gui SELECT g.UserId,
               N'Người lao động thiếu thông tin: ' + CAST(SUM(s.SoDong) AS NVARCHAR(10)) + N' người ở ' + CAST(COUNT(*) AS NVARCHAR(10)) + N' dự án',
               (SELECT Nd = STRING_AGG(CAST(p.MaDuAn + N': ' + s2.MoTa
                                + CASE WHEN s2.LucPhatHien <= DATEADD(DAY, -3, @Luc) THEN N' (quá ' + CAST(DATEDIFF(DAY, s2.LucPhatHien, @Luc) AS NVARCHAR(10)) + N' ngày chưa bổ sung)' ELSE N'' END AS NVARCHAR(MAX)), NCHAR(10))
                       + NCHAR(10) + N'Mở «Nhập nhanh sản lượng › Sai sót» hoặc danh sách Người lao động để bổ sung.', Kieu = 'MOTLAN'
                FROM @Tt t2 JOIN dbo.CL_SAISOT s2 ON s2.DuAnId = t2.DuAnId AND s2.Loai = 'THIEU_TTNS' AND s2.TrangThai = 0
                JOIN dbo.DUAN_QUANLYDUAN p ON p.Id = s2.DuAnId WHERE t2.UserId = g.UserId FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
        FROM @Tt g JOIN dbo.CL_SAISOT s ON s.DuAnId = g.DuAnId AND s.Loai = 'THIEU_TTNS' AND s.TrangThai = 0
        GROUP BY g.UserId;
        UPDATE n SET TieuDe = g.TieuDe, NoiDung = g.Nd, NgayNhac = GETDATE(), MucDo = 'warn'
        FROM dbo.DUAN_THONGBAO_NHACVIEC n JOIN @Gui g ON g.UserId = n.UserId
        WHERE n.LoaiNhac = 'NHAC' AND n.Url = @UrlTt AND n.NgayTao >= CAST(@HomNay AS DATETIME);
        INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
        SELECT NEWID(), '00000000-0000-0000-0000-000000000000', g.UserId, 'NHAC', g.TieuDe, g.Nd, @UrlTt, 'warn', 0, 0, GETDATE(), ISNULL(@Nguoi, N'tu-dong'), GETDATE()
        FROM @Gui g WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC n WHERE n.UserId = g.UserId AND n.LoaiNhac = 'NHAC' AND n.Url = @UrlTt
                                      AND n.NgayTao >= CAST(@HomNay AS DATETIME));
    END
    SELECT @Moi AS Moi, (SELECT COUNT(*) FROM #f) AS DangCo;
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_CL_SAISOT
    @iLenh  VARCHAR(20),
    @iJson  NVARCHAR(MAX) = N'{}',
    @iNguoi NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N'')));
    IF @u = N'' OR @u LIKE N'ns:%' THROW 51480, N'Vui lòng đăng nhập bằng tài khoản.', 1;
    DECLARE @DuAnId UNIQUEIDENTIFIER = TRY_CAST(JSON_VALUE(@iJson, '$.DuAnId') AS UNIQUEIDENTIFIER),
            @Id BIGINT = TRY_CAST(JSON_VALUE(@iJson, '$.Id') AS BIGINT),
            @LyDo NVARCHAR(1000) = LTRIM(RTRIM(ISNULL(JSON_VALUE(@iJson, '$.LyDo'), N''))),
            @Loc VARCHAR(10) = ISNULL(JSON_VALUE(@iJson, '$.Loc'), 'mo');
    IF @iLenh = 'ss-tong'   -- dự án (trong quyền xem) đang có sai sót — cho link từ chuông / chọn dự án trong hộp Sai sót
    BEGIN
        SELECT (SELECT JSON_QUERY(ISNULL((
                    SELECT x.DuAnId, d.MaDuAn, d.TenDuAn, x.SoMo, x.SoGiaiTrinh
                    FROM (SELECT s.DuAnId, SUM(CASE WHEN s.TrangThai = 0 THEN 1 ELSE 0 END) SoMo, SUM(CASE WHEN s.TrangThai = 2 THEN 1 ELSE 0 END) SoGiaiTrinh
                          FROM dbo.CL_SAISOT s WHERE s.TrangThai IN (0, 2) GROUP BY s.DuAnId) x
                    JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = x.DuAnId
                    WHERE dbo.fn_CL_CHAMNHANH_Quyen(@u, x.DuAnId) & 1 = 1
                    ORDER BY x.SoMo DESC, d.MaDuAn FOR JSON PATH), N'[]')) AS Ds
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS J;
        RETURN;
    END
    IF @Id IS NOT NULL SELECT @DuAnId = DuAnId FROM dbo.CL_SAISOT WHERE Id = @Id;
    IF @DuAnId IS NULL THROW 51481, N'Chưa chọn dự án.', 1;
    DECLARE @Q TINYINT = dbo.fn_CL_CHAMNHANH_Quyen(@u, @DuAnId);
    IF @Q & 1 = 0 THROW 51482, N'Bạn chưa được phân công chấm công dự án này.', 1;
    DECLARE @ThongBao NVARCHAR(500) = NULL;

    IF @iLenh = 'ss-kiem'
        EXEC dbo.sp_CL_SAISOT_Quet @DuAnId = @DuAnId, @Nguoi = @u;
    ELSE IF @iLenh IN ('ss-khacphuc', 'ss-giaitrinh', 'ss-molai')
    BEGIN
        DECLARE @Loai VARCHAR(30), @Thang DATE, @TT TINYINT;
        SELECT @Loai = Loai, @Thang = Thang, @TT = TrangThai FROM dbo.CL_SAISOT WHERE Id = @Id;
        IF @Loai IS NULL THROW 51483, N'Không tìm thấy sai sót.', 1;
        IF @iLenh = 'ss-giaitrinh'
        BEGIN
            IF @Q & 2 = 0 THROW 51484, N'Bạn không có quyền giải trình (cần quyền chấm công hộ / cập nhật dự án này).', 1;
            IF LEN(@LyDo) < 5 THROW 51485, N'Nhập lý do giải trình (ít nhất 5 ký tự).', 1;
            UPDATE dbo.CL_SAISOT SET TrangThai = 2, GiaiTrinh = @LyDo, GT1_GiaiTrinh = GiaTri1, GT2_GiaiTrinh = GiaTri2, NguoiXuLy = @u, LucXuLy = GETDATE() WHERE Id = @Id;
            INSERT dbo.CL_SAISOT_LS (SaiSotId, HanhDong, NoiDung, Nguoi) VALUES (@Id, 'GIAITRINH', @LyDo, @u);
            SET @ThongBao = N'Đã ghi giải trình.';
        END
        ELSE IF @iLenh = 'ss-molai'
        BEGIN
            IF @Q & 2 = 0 THROW 51484, N'Bạn không có quyền với sai sót của dự án này.', 1;
            IF @TT <> 2 THROW 51486, N'Chỉ bỏ được giải trình của sai sót đã giải trình.', 1;
            UPDATE dbo.CL_SAISOT SET TrangThai = 0, NguoiXuLy = @u, LucXuLy = GETDATE() WHERE Id = @Id;
            INSERT dbo.CL_SAISOT_LS (SaiSotId, HanhDong, NoiDung, Nguoi) VALUES (@Id, 'BOGIAITRINH', N'Bỏ giải trình, mở lại sai sót.', @u);
            SET @ThongBao = N'Đã mở lại sai sót.';
        END
        ELSE
        BEGIN
            IF @Loai = 'LECH_CHITRA' THROW 51487, N'Chi trả lệch chấm công không tự sửa được (không đổi số đã chi) — bổ sung chấm công ở lưới hoặc ghi giải trình.', 1;
            IF @Loai IN ('TRUNG_CHITRA', 'LECH_GHINHAN') AND @Q & 8 = 0
                THROW 51488, N'Khắc phục sai sót chi phí cần quyền DUYỆT CUỐI (ra chi phí) — nhờ ceo hoặc người được uỷ quyền, hoặc ghi giải trình.', 1;
            IF @Loai = 'THIEU_TTNS' THROW 51490, N'Thiếu thông tin người lao động: bổ sung CCCD / SĐT / ngày sinh ở danh sách (chip «⚠ Thiếu») hoặc hồ sơ nhân sự — sai sót tự hết ở lần kiểm sau; hoặc ghi giải trình.', 1;
            IF @Loai = 'THIEU_TIEN' AND @Q & 2 = 0 THROW 51484, N'Bạn không có quyền cập nhật chấm công dự án này.', 1;
            DECLARE @DuLieu NVARCHAR(MAX) = NULL, @Khoa NVARCHAR(30) = N'[[]chamnhanh:' + CONVERT(VARCHAR(7), @Thang, 23) + N':%';
            SET XACT_ABORT ON;
            BEGIN TRAN;
            IF @Loai = 'TRUNG_CHITRA'
            BEGIN
                SET @DuLieu = (SELECT k.* FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k JOIN dbo.DUAN_KEHOACH_CHIPHI kh ON kh.Id = k.KeHoachId
                               WHERE kh.DuAnId = @DuAnId AND k.GhiChu LIKE @Khoa AND k.GhiChu NOT LIKE N'%] ĐÃ BỎ (%' FOR JSON PATH);
                DELETE k FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k JOIN dbo.DUAN_KEHOACH_CHIPHI kh ON kh.Id = k.KeHoachId
                WHERE kh.DuAnId = @DuAnId AND k.GhiChu LIKE @Khoa AND k.GhiChu NOT LIKE N'%] ĐÃ BỎ (%';
                SET @ThongBao = N'Đã xoá ' + CAST(@@ROWCOUNT AS NVARCHAR(10)) + N' khoản ghi nhận trùng (bản sao lưu trong lịch sử sai sót).';
            END
            ELSE IF @Loai = 'LECH_GHINHAN'
            BEGIN
                SET @DuLieu = (SELECT k.Id, k.ThanhTienThucTe, k.GhiChu FROM dbo.DUAN_GHINHANCHIPHITHUCTEDUAN_KHOANCHI k JOIN dbo.DUAN_KEHOACH_CHIPHI kh ON kh.Id = k.KeHoachId
                               WHERE kh.DuAnId = @DuAnId AND k.GhiChu LIKE @Khoa FOR JSON PATH);
                EXEC dbo.sp_CL_CHAMNHANH_DongBoChiPhi @DuAnId = @DuAnId, @Ngay = @Thang, @Nguoi = @u;
                SET @ThongBao = N'Đã đồng bộ lại «Ghi nhận chi phí thực tế» theo chấm công.';
            END
            ELSE IF @Loai = 'THIEU_TIEN'
            BEGIN
                EXEC dbo.sp_CL_DongBoThanhTien @DuAnId = @DuAnId, @Thang = @Thang, @Nguoi = @u;   -- lịch sử ở CL_THANHTIEN_LS; tháng chốt tự bỏ qua
                SET @ThongBao = N'Đã tính lại thành tiền theo mức công hiện hành.';
            END
            INSERT dbo.CL_SAISOT_LS (SaiSotId, HanhDong, NoiDung, DuLieu, Nguoi) VALUES (@Id, 'KHACPHUC', @ThongBao, @DuLieu, @u);
            COMMIT;
            SET XACT_ABORT OFF;
            EXEC dbo.sp_CL_SAISOT_Quet @DuAnId = @DuAnId, @Nguoi = @u;
            IF EXISTS (SELECT 1 FROM dbo.CL_SAISOT WHERE Id = @Id AND TrangThai = 3)
                UPDATE dbo.CL_SAISOT SET TrangThai = 1, NguoiXuLy = @u, LucXuLy = GETDATE() WHERE Id = @Id;
            ELSE
                SET @ThongBao = @ThongBao + N' Sai sót vẫn còn: ' + ISNULL((SELECT MoTa FROM dbo.CL_SAISOT WHERE Id = @Id), N'')
                              + CASE WHEN @Loai = 'THIEU_TIEN' THEN N' → khai mức công cho người/việc (Nhân sự chỉnh lý) hoặc ghi giải trình; tháng đã chốt không tự tính lại.' ELSE N'' END;
        END
    END
    ELSE IF @iLenh <> 'ss-ds' THROW 51489, N'Chức năng không hợp lệ.', 1;

    SELECT (
        SELECT @ThongBao AS ThongBao, @Q AS Quyen,
               (SELECT COUNT(*) FROM dbo.CL_SAISOT WHERE DuAnId = @DuAnId AND TrangThai = 0) AS SoMo,
               (SELECT COUNT(*) FROM dbo.CL_SAISOT WHERE DuAnId = @DuAnId AND TrangThai = 2) AS SoGiaiTrinh,
               (SELECT MAX(LucKiem) FROM dbo.CL_SAISOT WHERE DuAnId = @DuAnId) AS LucKiem,
               JSON_QUERY(ISNULL((
                   SELECT s.Id, s.Loai, CONVERT(VARCHAR(7), s.Thang, 23) AS Thang, s.MoTa, s.GiaTri1, s.GiaTri2, s.SoDong, s.TrangThai, s.GiaiTrinh,
                          s.NguoiXuLy, CONVERT(VARCHAR(16), s.LucXuLy, 120) AS LucXuLy, CONVERT(VARCHAR(16), s.LucPhatHien, 120) AS LucPhatHien, s.SoLanGap,
                          CASE WHEN s.Loai IN ('LECH_CHITRA', 'THIEU_TTNS') THEN 0 WHEN s.Loai = 'THIEU_TIEN' THEN CASE WHEN @Q & 2 = 2 THEN 1 ELSE 0 END
                               ELSE CASE WHEN @Q & 8 = 8 THEN 1 ELSE 0 END END AS CoKhacPhuc,
                          -- 07/12: THIẾU THÀNH TIỀN → từng ô + lý do cụ thể (tối đa 50) để mở đúng ngày trên lưới sửa
                          CASE WHEN s.Loai = 'THIEU_TIEN' AND s.TrangThai IN (0, 2) THEN JSON_QUERY((
                              SELECT TOP 50 CONVERT(VARCHAR(10), cc.NgayChamCong, 23) AS Ngay, CAST(cc.NhanSuId AS VARCHAR(36)) AS NhanSuId, t.HoTen, t.MaNhanSu,
                                     cv.TenGoi AS CongViec, v.TGian, v.OT_TGian, v.KLuong, v.OT_KLuong,
                                     CASE WHEN ISNULL(cv.LoaiChamCongId, 1) <> 2 AND ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0) = 0
                                               THEN N'Việc tính theo GIỜ nhưng ô chỉ có khối lượng — nhập số giờ (hoặc đổi cách tính của việc ở danh mục)'
                                          WHEN cv.LoaiChamCongId = 2 AND ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0) = 0
                                               THEN N'Việc tính theo KHỐI LƯỢNG nhưng ô chỉ có giờ — nhập khối lượng'
                                          WHEN ISNULL(mc.MucCong, 0) = 0 THEN N'Chưa có mức công người × việc tại ngày này — khai ở «Đơn giá»'
                                          ELSE N'Chưa tính lại thành tiền — bấm «Khắc phục»' END
                                     + CASE WHEN ISNULL(v.IsDieuChinh, 1) = 0 THEN N' (dòng đã khoá)' ELSE N'' END AS LyDo
                              FROM dbo.CHAMCONGNHANSUCHINHLY cc
                              JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = cc.Id AND ISNULL(v.IsDeleted, 0) = 0
                              LEFT JOIN dbo.DM_CONGVIEC cv ON cv.Id = v.CongViecId
                              LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = cc.NhanSuId
                              OUTER APPLY (SELECT TOP 1 m.MucCong FROM dbo.fn_CL_MucCongNgay(cc.NhanSuId, cc.DuAnId, v.CongViecId, cc.NgayChamCong, v.MucCong) m) mc
                              WHERE cc.DuAnId = s.DuAnId AND ISNULL(cc.IsDeleted, 0) = 0 AND cc.NgayChamCong >= s.Thang AND cc.NgayChamCong < DATEADD(MONTH, 1, s.Thang)
                                AND ISNULL(v.ThanhTien, 0) = 0 AND ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0) + ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0) > 0
                              ORDER BY cc.NgayChamCong, t.HoTen FOR JSON PATH))
                          -- 07/12: CHI TRẢ LỆCH CHẤM CÔNG → so từng người (chi trả HR_THOIVU_CHITRA ↔ thành tiền chấm công), lệch lớn trước
                               WHEN s.Loai = 'LECH_CHITRA' AND s.TrangThai IN (0, 2) THEN JSON_QUERY((
                              SELECT TOP 50 CAST(n.NhanSuId AS VARCHAR(36)) AS NhanSuId, ISNULL(t.HoTen, n.HoTen) AS HoTen, t.MaNhanSu,
                                     n.ChiTra, n.ChamCong, n.ChiTra - n.ChamCong AS Lech, n.SoO, n.NoiDung,
                                     CASE WHEN n.ChamCong = 0 AND n.SoO = 0 THEN N'Có chi trả nhưng chưa có ô chấm công nào trong tháng — bổ sung chấm công'
                                          WHEN n.ChamCong = 0 THEN N'Có ô chấm công nhưng thành tiền = 0 — xem mục «Thiếu thành tiền»'
                                          WHEN n.ChiTra = 0 THEN N'Có chấm công nhưng không có trong bảng chi trả tháng này'
                                          WHEN n.ChiTra > n.ChamCong THEN N'Chi trả nhiều hơn chấm công — thiếu ngày / khối lượng, hoặc chi khoản khác (thưởng, phụ cấp…)'
                                          ELSE N'Chi trả ít hơn chấm công — kiểm đơn giá, ô chấm dư hoặc chi ở tháng khác' END AS LyDo
                              FROM (SELECT x.NhanSuId, MAX(x.HoTen) AS HoTen, SUM(x.ChiTra) AS ChiTra, SUM(x.ChamCong) AS ChamCong, SUM(x.SoO) AS SoO, MAX(x.NoiDung) AS NoiDung
                                    FROM (SELECT h.NhanSuId, h.HoTen, CAST(ISNULL(h.ThanhTien, 0) AS DECIMAL(18, 0)) AS ChiTra, CAST(0 AS DECIMAL(18, 0)) AS ChamCong, 0 AS SoO, h.NoiDung
                                          FROM dbo.HR_THOIVU_CHITRA h
                                          WHERE h.DuAnId = s.DuAnId AND ISNULL(h.IsDeleted, 0) = 0 AND h.Nam = YEAR(s.Thang) AND h.Thang = MONTH(s.Thang)
                                          UNION ALL
                                          SELECT cc.NhanSuId, NULL, 0, CAST(ISNULL(v.ThanhTien, 0) AS DECIMAL(18, 0)), 1, NULL
                                          FROM dbo.CHAMCONGNHANSUCHINHLY cc
                                          JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = cc.Id AND ISNULL(v.IsDeleted, 0) = 0
                                          WHERE cc.DuAnId = s.DuAnId AND ISNULL(cc.IsDeleted, 0) = 0 AND cc.NgayChamCong >= s.Thang AND cc.NgayChamCong < DATEADD(MONTH, 1, s.Thang)) x
                                    GROUP BY x.NhanSuId) n
                              LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = n.NhanSuId
                              WHERE ABS(n.ChiTra - n.ChamCong) >= 1000
                              ORDER BY ABS(n.ChiTra - n.ChamCong) DESC FOR JSON PATH))
                          -- 07/12: THIẾU THÔNG TIN NGƯỜI LAO ĐỘNG → từng người + mục thiếu (chip «⚠ Thiếu» bổ sung tại chỗ)
                               WHEN s.Loai = 'THIEU_TTNS' AND s.TrangThai IN (0, 2) THEN JSON_QUERY((
                              SELECT TOP 100 CAST(l.NhanSuId AS VARCHAR(36)) AS NhanSuId, t.HoTen, t.MaNhanSu, x.T AS Thieu, N'Thiếu ' + x.T AS LyDo
                              FROM dbo.fn_CL_CHAMNHANH_NhanLuc(s.DuAnId, CAST(GETDATE() AS DATE)) l
                              JOIN dbo.THONGTINNHANSU t ON t.Id = l.NhanSuId
                              CROSS APPLY (SELECT dbo.fn_CL_CHAMNHANH_ThieuTTNS(l.NhanSuId) AS T) x
                              WHERE x.T <> N''
                              ORDER BY t.HoTen FOR JSON PATH)) END AS ChiTiet
                   FROM dbo.CL_SAISOT s
                   WHERE s.DuAnId = @DuAnId AND (@Loc = 'tat' OR (@Loc = 'mo' AND s.TrangThai IN (0, 2)) OR (@Loc = 'xong' AND s.TrangThai IN (1, 3)))
                   ORDER BY CASE s.TrangThai WHEN 0 THEN 0 WHEN 2 THEN 1 ELSE 2 END, s.Thang DESC, s.Loai
                   FOR JSON PATH), N'[]')) AS Ds
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS J;
END
GO
