SET NOCOUNT ON;
GO

/* =====================================================================================================================
   diem_tichluy_dacta_10-12.sql — đặc tả «Điểm tích luỹ nhân sự» (chủ dự án, tệp new-cach tinh gio cong cho nhan vien.md, 10/12/2026)
   Chạy: DEV ✓ 10/12 (2 lần, T1–T12 DEV không lệch) · PROD ✓ 10/12 20:20 («Chạy PROD»; fn2 + sp_CV_ThieuGioCong md5 DEV = PROD E21F58E6 / 7B4ADF45; sp_DIEMTHANG_Tinh từng bên khớp bản vá; sao lưu _bk_HR_DIEMTHANG*_dacta_20261210, _bk_HR_DIEMCHUYENCAN_NGAY_dacta_20261210, _bk_HR_DANHGIA_CAUHINH_dacta_20261210). Idempotent: vá theo neo trên định nghĩa sống từng bên (sp_DIEMTHANG_Tinh DEV ≠ PROD), có bản vá rồi thì bỏ qua.
   Áp dụng qua PHIÊN BẢN THANG ĐIỂM MỚI hiệu lực 01/01/2026 (chủ dự án 10/12: «chỉ tính việc con» từ 1/1/2026) — điểm T1–T12 tạm tính sẽ tính lại; lương đã chi không đọc điểm nên không đổi.
   1. Miễn trừ: ceo + ngoài diện trả lương (như cũ) + loại nhân viên 6 «không lương» ($.mienTru.loaiNhanVien). KHÔNG miễn CTV / khoán / thời vụ (chủ dự án 10/12);
      người miễn vẫn được đếm trong số người duyệt.
   3. Chỉ tính cấp lá ($.laOnly): việc chính CÓ việc con không tính giờ công / điểm cộng trừ (DUNGHAN, TRE, LOI, TRAVE, QUAHAN, KHONGLOI, OT, sao, tích luỹ);
      duyệt hoàn thành ở việc chính → chia giờ các việc con chưa có người duyệt riêng cho người duyệt việc chính.
   4. Giờ duyệt ($.gioDuyetDacTa, dbo.fn_CV_GioDuyetBQNgay2): Σ (giờ việc con được duyệt − giờ người duyệt tự làm trong việc đó) ÷ số người trực tiếp duyệt;
      tự duyệt không nhận phần duyệt. Ngưỡng giờ chuẩn ngày chỉ duyệt việc: Cấu hình chung NHAC_THIEUGIO.GioNgayQuanLy (mặc định = GioNgay = 8 → như cũ).
   KHÔNG đổi: dbo.fn_CV_GioDuyetBQNgay, dbo.fn_CV_GioCongNgay, sp_ThongKe_SoGioCongNhanVien (Thống kê giờ công / Sổ lương), tích luỹ chỉ tính giờ tự làm.
   Phục hồi: xoá mềm phiên bản (UPDATE HR_DANHGIA_CAUHINH SET IsDeleted = 1 WHERE NguoiTao = 'claude:dacta-diem-1012') → mọi tháng về số cũ;
   mã SP cũ: _bk_sp_DIEMTHANG_Tinh_{DEV|PROD}_truoc_dacta_20261210.sql, _bk_sp_CV_ThieuGioCong_truoc_dacta_20261210.sql.
   ===================================================================================================================== */
CREATE OR ALTER FUNCTION dbo.fn_CV_GioDuyetBQNgay2 (@Tu DATE, @Den DATE)
RETURNS TABLE
AS
/* 10/12/2026 — giờ duyệt theo đặc tả «Điểm tích luỹ» mục 3–4 (bản 2 của dbo.fn_CV_GioDuyetBQNgay; bản 1 giữ nguyên cho phiên bản cũ):
   · chỉ dòng giờ (không OT) của việc CẤP LÁ (việc không có việc con);
   · người duyệt trực tiếp = người duyệt giờ chi tiết (DuyetGio = 1) ∪ người duyệt hoàn thành chính việc đó;
     việc con CHƯA có người duyệt riêng mà việc chính được duyệt hoàn thành → người duyệt việc chính (duyệt gộp; việc con đã duyệt lẻ thì bỏ qua);
   · mỗi người duyệt nhận giờ dòng ÷ số người duyệt dòng đó, TRỪ dòng do chính họ làm (người thực hiện việc / người ghi dòng giờ);
   · người miễn tính điểm (ceo…) vẫn được đếm trong số người duyệt. Quy vào ngày của giờ công. */
RETURN
WITH ct AS (
    SELECT CT.Id, CAST(CT.NgayHoanThanh AS DATE) AS Ngay, CAST(ISNULL(CT.SoGioCong, 0) AS FLOAT) AS Gio, CT.DuyetGio, CT.NguoiDuyetGio, CT.NguoiTao,
           CV.Id AS CongViecId, CV.ParentId, CV.NguoiThucHienId
    FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT
    JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = CT.CongViecId
    WHERE ISNULL(CT.IsDeleted, 0) = 0 AND ISNULL(CV.IsDeleted, 0) = 0 AND CT.IsOT = 0 AND ISNULL(CT.SoGioCong, 0) > 0 AND CV.NguoiThucHienId IS NOT NULL
      AND CT.NgayHoanThanh >= @Tu AND CT.NgayHoanThanh < DATEADD(DAY, 1, @Den)
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k WHERE k.ParentId = CV.Id AND ISNULL(k.IsDeleted, 0) = 0)
), a AS (
    SELECT ct.Id AS CtId, A.Id AS NguoiDuyetId
    FROM ct JOIN dbo.TAIKHOAN A ON A.UserName = ct.NguoiDuyetGio AND A.IsDeleted = 0
    WHERE ct.DuyetGio = 1
    UNION
    SELECT ct.Id, H.NguoiDuyetThucTeId
    FROM ct JOIN dbo.DUAN_QUANLYCONGVIEC_DUYETHT H ON H.CongViecId = ct.CongViecId
    WHERE H.NgayDuyet IS NOT NULL AND H.NguoiDuyetThucTeId IS NOT NULL
    UNION
    SELECT ct.Id, H.NguoiDuyetThucTeId
    FROM ct JOIN dbo.DUAN_QUANLYCONGVIEC_DUYETHT H ON H.CongViecId = ct.ParentId
    WHERE ct.ParentId IS NOT NULL AND H.NgayDuyet IS NOT NULL AND H.NguoiDuyetThucTeId IS NOT NULL AND ISNULL(ct.DuyetGio, 0) = 0
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_DUYETHT H2 WHERE H2.CongViecId = ct.CongViecId AND H2.NgayDuyet IS NOT NULL AND H2.NguoiDuyetThucTeId IS NOT NULL)
), n AS (SELECT CtId, COUNT(*) AS SoNguoi FROM a GROUP BY CtId)
SELECT a.NguoiDuyetId AS TaiKhoanId, ct.Ngay, CAST(SUM(ct.Gio / n.SoNguoi) AS FLOAT) AS GioBQ, COUNT(DISTINCT ct.CongViecId) AS SoViec
FROM ct JOIN a ON a.CtId = ct.Id JOIN n ON n.CtId = ct.Id
WHERE a.NguoiDuyetId <> ct.NguoiThucHienId
  AND NOT EXISTS (SELECT 1 FROM dbo.TAIKHOAN t WHERE t.Id = a.NguoiDuyetId AND t.UserName = ct.NguoiTao)
GROUP BY a.NguoiDuyetId, ct.Ngay;
GO

-- ===== sp_DIEMTHANG_Tinh =====
DECLARE @d NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID('dbo.sp_DIEMTHANG_Tinh')), @n NVARCHAR(MAX), @dem INT;
IF @d IS NULL THROW 52990, N'Thiếu dbo.sp_DIEMTHANG_Tinh', 1;
IF CHARINDEX(N'@laOnly bit', @d) = 0
BEGIN
    SET @dem = (LEN(@d) - LEN(REPLACE(@d, N'@otUuTien int = TRY_CAST(JSON_VALUE(@js,''$.otUuTienTu'') AS int);', N''))) / LEN(N'@otUuTien int = TRY_CAST(JSON_VALUE(@js,''$.otUuTienTu'') AS int);');
    IF @dem <> 1 BEGIN SET @n = N'sp_DIEMTHANG_Tinh: neo 1 xuất hiện ' + CAST(@dem AS NVARCHAR(10)) + N' lần (cần 1) — định nghĩa đã đổi, không vá.'; THROW 52991, @n, 1; END
    SET @d = REPLACE(@d, N'@otUuTien int = TRY_CAST(JSON_VALUE(@js,''$.otUuTienTu'') AS int);', N'@otUuTien int = TRY_CAST(JSON_VALUE(@js,''$.otUuTienTu'') AS int);
    -- 10/12/2026 (đặc tả «Điểm tích luỹ», mục 1 + 3): $.laOnly = chỉ tính việc CẤP LÁ (việc chính có việc con không tính giờ / điểm cộng trừ);
    -- $.mienTru.loaiNhanVien = loại nhân viên miễn tính điểm (CTV khoán, không lương…). Thiếu khoá → số y như cũ.
    DECLARE @laOnly bit = CASE WHEN JSON_VALUE(@js,''$.laOnly'') = ''true'' THEN 1 ELSE 0 END;');
    SET @dem = (LEN(@d) - LEN(REPLACE(@d, N'OR (@mienLuong = 1 AND NOT EXISTS (SELECT 1 FROM dbo.fn_HR_DienTraLuongThang(@iNam, @iThang) x WHERE x.TaiKhoanId = n.TaiKhoanId));', N''))) / LEN(N'OR (@mienLuong = 1 AND NOT EXISTS (SELECT 1 FROM dbo.fn_HR_DienTraLuongThang(@iNam, @iThang) x WHERE x.TaiKhoanId = n.TaiKhoanId));');
    IF @dem <> 1 BEGIN SET @n = N'sp_DIEMTHANG_Tinh: neo 2 xuất hiện ' + CAST(@dem AS NVARCHAR(10)) + N' lần (cần 1) — định nghĩa đã đổi, không vá.'; THROW 52991, @n, 1; END
    SET @d = REPLACE(@d, N'OR (@mienLuong = 1 AND NOT EXISTS (SELECT 1 FROM dbo.fn_HR_DienTraLuongThang(@iNam, @iThang) x WHERE x.TaiKhoanId = n.TaiKhoanId));', N'OR (@mienLuong = 1 AND NOT EXISTS (SELECT 1 FROM dbo.fn_HR_DienTraLuongThang(@iNam, @iThang) x WHERE x.TaiKhoanId = n.TaiKhoanId))
       -- 10/12/2026: miễn theo loại nhân viên của hồ sơ ($.mienTru.loaiNhanVien)
       OR EXISTS (SELECT 1 FROM OPENJSON(@js,''$.mienTru.loaiNhanVien'') j
                  JOIN dbo.THONGTINNHANSU t ON t.Id = ISNULL(n.NhanSuId, (SELECT TOP 1 x.Id FROM dbo.THONGTINNHANSU x WHERE x.MaNhanSu = n.UserName AND ISNULL(x.IsDeleted,0) = 0))
                  WHERE TRY_CAST(j.value AS int) = t.LoaiNhanVienId);');
    SET @dem = (LEN(@d) - LEN(REPLACE(@d, N'AND NOT EXISTS (SELECT 1 FROM dbo.HT_GIOCONG_TUDONG_NHATKY k WHERE k.CongViecId = c.Id);', N''))) / LEN(N'AND NOT EXISTS (SELECT 1 FROM dbo.HT_GIOCONG_TUDONG_NHATKY k WHERE k.CongViecId = c.Id);');
    IF @dem <> 1 BEGIN SET @n = N'sp_DIEMTHANG_Tinh: neo 3 xuất hiện ' + CAST(@dem AS NVARCHAR(10)) + N' lần (cần 1) — định nghĩa đã đổi, không vá.'; THROW 52991, @n, 1; END
    SET @d = REPLACE(@d, N'AND NOT EXISTS (SELECT 1 FROM dbo.HT_GIOCONG_TUDONG_NHATKY k WHERE k.CongViecId = c.Id);', N'AND NOT EXISTS (SELECT 1 FROM dbo.HT_GIOCONG_TUDONG_NHATKY k WHERE k.CongViecId = c.Id)
      AND (@laOnly = 0 OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k2 WHERE k2.ParentId = c.Id AND ISNULL(k2.IsDeleted,0) = 0));');
    SET @dem = (LEN(@d) - LEN(REPLACE(@d, N'WHERE c.NguoiThucHienId = n.TaiKhoanId', N''))) / LEN(N'WHERE c.NguoiThucHienId = n.TaiKhoanId');
    IF @dem <> 5 BEGIN SET @n = N'sp_DIEMTHANG_Tinh: neo 4 xuất hiện ' + CAST(@dem AS NVARCHAR(10)) + N' lần (cần 5) — định nghĩa đã đổi, không vá.'; THROW 52991, @n, 1; END
    SET @d = REPLACE(@d, N'WHERE c.NguoiThucHienId = n.TaiKhoanId', N'WHERE c.NguoiThucHienId = n.TaiKhoanId AND (@laOnly = 0 OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k2 WHERE k2.ParentId = c.Id AND ISNULL(k2.IsDeleted,0) = 0))');
    SET @dem = (LEN(@d) - LEN(REPLACE(@d, N'AND (@chiDuyet = 0 OR d.DuyetGio = 1)', N''))) / LEN(N'AND (@chiDuyet = 0 OR d.DuyetGio = 1)');
    IF @dem <> 1 BEGIN SET @n = N'sp_DIEMTHANG_Tinh: neo 5 xuất hiện ' + CAST(@dem AS NVARCHAR(10)) + N' lần (cần 1) — định nghĩa đã đổi, không vá.'; THROW 52991, @n, 1; END
    SET @d = REPLACE(@d, N'AND (@chiDuyet = 0 OR d.DuyetGio = 1)', N'AND (@chiDuyet = 0 OR d.DuyetGio = 1)
      AND (@laOnly = 0 OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k2 WHERE k2.ParentId = c.Id AND ISNULL(k2.IsDeleted,0) = 0))');
    SET @n = STUFF(@d, PATINDEX(N'%CREATE%PROCEDURE%', @d), CHARINDEX(N'PROCEDURE', @d) + 9 - PATINDEX(N'%CREATE%PROCEDURE%', @d), N'CREATE OR ALTER PROCEDURE');
    EXEC sp_executesql @n;
    PRINT N'sp_DIEMTHANG_Tinh: đã vá';
END
ELSE PRINT N'sp_DIEMTHANG_Tinh: đã có bản vá, bỏ qua';
GO
-- ===== sp_CV_ThieuGioCong =====
DECLARE @d NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID('dbo.sp_CV_ThieuGioCong')), @n NVARCHAR(MAX), @dem INT;
IF @d IS NULL THROW 52990, N'Thiếu dbo.sp_CV_ThieuGioCong', 1;
IF CHARINDEX(N'@GioNgayQL', @d) = 0
BEGIN
    SET @dem = (LEN(@d) - LEN(REPLACE(@d, N'@SoNgayCuoiThang INT = ISNULL(TRY_CAST(JSON_VALUE(@cfg, ''$.SoNgayCuoiThang'') AS INT), 3);', N''))) / LEN(N'@SoNgayCuoiThang INT = ISNULL(TRY_CAST(JSON_VALUE(@cfg, ''$.SoNgayCuoiThang'') AS INT), 3);');
    IF @dem <> 1 BEGIN SET @n = N'sp_CV_ThieuGioCong: neo 1 xuất hiện ' + CAST(@dem AS NVARCHAR(10)) + N' lần (cần 1) — định nghĩa đã đổi, không vá.'; THROW 52991, @n, 1; END
    SET @d = REPLACE(@d, N'@SoNgayCuoiThang INT = ISNULL(TRY_CAST(JSON_VALUE(@cfg, ''$.SoNgayCuoiThang'') AS INT), 3);', N'@SoNgayCuoiThang INT = ISNULL(TRY_CAST(JSON_VALUE(@cfg, ''$.SoNgayCuoiThang'') AS INT), 3);
    -- 10/12/2026 (đặc tả «Điểm tích luỹ», mục 4.2): giờ chuẩn riêng cho ngày CHỈ DUYỆT việc (không tự làm) — NHAC_THIEUGIO.GioNgayQuanLy; thiếu / ≥ GioNgay → như cũ
    DECLARE @GioNgayQL FLOAT = ISNULL(NULLIF(TRY_CAST(JSON_VALUE(@cfg, ''$.GioNgayQuanLy'') AS FLOAT), 0), @GioNgay);
    IF @GioNgayQL > @GioNgay SET @GioNgayQL = @GioNgay;');
    SET @dem = (LEN(@d) - LEN(REPLACE(@d, N'FROM #g g JOIN dbo.fn_CV_GioDuyetBQNgay(@Lich0, @hn) b ON b.TaiKhoanId = g.TaiKhoanId AND b.Ngay = g.Ngay;', N''))) / LEN(N'FROM #g g JOIN dbo.fn_CV_GioDuyetBQNgay(@Lich0, @hn) b ON b.TaiKhoanId = g.TaiKhoanId AND b.Ngay = g.Ngay;');
    IF @dem <> 1 BEGIN SET @n = N'sp_CV_ThieuGioCong: neo 2 xuất hiện ' + CAST(@dem AS NVARCHAR(10)) + N' lần (cần 1) — định nghĩa đã đổi, không vá.'; THROW 52991, @n, 1; END
    SET @d = REPLACE(@d, N'FROM #g g JOIN dbo.fn_CV_GioDuyetBQNgay(@Lich0, @hn) b ON b.TaiKhoanId = g.TaiKhoanId AND b.Ngay = g.Ngay;', N'FROM #g g JOIN dbo.fn_CV_GioDuyetBQNgay(@Lich0, @hn) b ON b.TaiKhoanId = g.TaiKhoanId AND b.Ngay = g.Ngay;
    -- 10/12/2026: ngày chỉ duyệt (giờ tự làm = 0, có giờ duyệt) → chuẩn theo ngưỡng quản lý
    IF @GioNgayQL < @GioNgay
        UPDATE #g SET Chuan = CASE WHEN @GioNgayQL - Phep < 0 THEN 0 ELSE @GioNgayQL - Phep END
        WHERE Chuan > 0 AND Duyet > 0 AND ROUND(Tinh + Cho - Duyet, 2) <= 0;');
    SET @dem = (LEN(@d) - LEN(REPLACE(@d, N'WHERE d.Ngay BETWEEN @Tu AND @Den;', N''))) / LEN(N'WHERE d.Ngay BETWEEN @Tu AND @Den;');
    IF @dem <> 1 BEGIN SET @n = N'sp_CV_ThieuGioCong: neo 3 xuất hiện ' + CAST(@dem AS NVARCHAR(10)) + N' lần (cần 1) — định nghĩa đã đổi, không vá.'; THROW 52991, @n, 1; END
    SET @d = REPLACE(@d, N'WHERE d.Ngay BETWEEN @Tu AND @Den;', N'WHERE d.Ngay BETWEEN @Tu AND @Den;
        -- 10/12/2026 (đặc tả «Điểm tích luỹ», mục 3 + 4): ngày thuộc phiên bản có $.laOnly → bỏ giờ ghi ở việc chính có việc con;
        -- $.gioDuyetDacTa → giờ duyệt theo dbo.fn_CV_GioDuyetBQNgay2 (cấp lá, duyệt gộp ở việc chính, trừ giờ người duyệt tự làm). Thiếu khoá → như cũ.
        ALTER TABLE #cc ADD LaOnly BIT NOT NULL DEFAULT 0, GdMoi BIT NOT NULL DEFAULT 0;
        UPDATE c SET LaOnly = CASE WHEN JSON_VALUE(h.ThamSoJson, ''$.laOnly'') = ''true'' THEN 1 ELSE 0 END,
                     GdMoi = CASE WHEN JSON_VALUE(h.ThamSoJson, ''$.gioDuyetDacTa'') = ''true'' THEN 1 ELSE 0 END
        FROM #cc c CROSS APPLY dbo.fn_DIEMTHANG_CauHinh(c.Ngay) h;
        IF EXISTS (SELECT 1 FROM #cc WHERE LaOnly = 1 OR GdMoi = 1)
        BEGIN
            UPDATE g SET Tinh = g.Tinh - ISNULL(x.T, 0), Cho = g.Cho - ISNULL(x.C, 0)
            FROM #g g JOIN #cc c ON c.Ngay = g.Ngay AND c.LaOnly = 1
            CROSS APPLY (SELECT SUM(CASE WHEN ISNULL(CV.TrangThaiId, 0) = 6 THEN CAST(ISNULL(CT.SoGioCong, 0) AS FLOAT) ELSE 0 END) T,
                                SUM(CASE WHEN ISNULL(CV.TrangThaiId, 0) = 6 THEN 0 ELSE CAST(ISNULL(CT.SoGioCong, 0) AS FLOAT) END) C
                         FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET CT JOIN dbo.DUAN_QUANLYCONGVIEC CV ON CV.Id = CT.CongViecId
                         WHERE CV.NguoiThucHienId = g.TaiKhoanId AND ISNULL(CT.IsDeleted, 0) = 0 AND ISNULL(CV.IsDeleted, 0) = 0 AND CT.IsOT = 0
                           AND CT.NgayHoanThanh >= g.Ngay AND CT.NgayHoanThanh < DATEADD(DAY, 1, g.Ngay)
                           AND EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k WHERE k.ParentId = CV.Id AND ISNULL(k.IsDeleted, 0) = 0)) x
            WHERE x.T IS NOT NULL OR x.C IS NOT NULL;
            UPDATE g SET Tinh = g.Tinh - g.Duyet, Duyet = 0, SoViecDuyet = NULL FROM #g g JOIN #cc c ON c.Ngay = g.Ngay AND c.GdMoi = 1;
            UPDATE g SET Duyet = ROUND(b.GioBQ, 2), SoViecDuyet = b.SoViec, Tinh = g.Tinh + ROUND(b.GioBQ, 2)
            FROM #g g JOIN #cc c ON c.Ngay = g.Ngay AND c.GdMoi = 1
            JOIN dbo.fn_CV_GioDuyetBQNgay2(@Tu, @Den) b ON b.TaiKhoanId = g.TaiKhoanId AND b.Ngay = g.Ngay;
            -- chuẩn ngày tính lại (giờ đã đổi) rồi áp ngưỡng quản lý
            UPDATE #g SET Chuan = CASE WHEN NgayLam = 0 OR DangKy IS NOT NULL THEN 0 WHEN @GioNgay - Phep < 0 THEN 0 ELSE @GioNgay - Phep END;
            IF @GioNgayQL < @GioNgay
                UPDATE #g SET Chuan = CASE WHEN @GioNgayQL - Phep < 0 THEN 0 ELSE @GioNgayQL - Phep END
        WHERE Chuan > 0 AND Duyet > 0 AND ROUND(Tinh + Cho - Duyet, 2) <= 0;
        END');
    SET @dem = (LEN(@d) - LEN(REPLACE(@d, N'AND CT.NgayTao >= DATEADD(HOUR, 24 + c.AnHan, CAST(g.Ngay AS DATETIME))) x', N''))) / LEN(N'AND CT.NgayTao >= DATEADD(HOUR, 24 + c.AnHan, CAST(g.Ngay AS DATETIME))) x');
    IF @dem <> 1 BEGIN SET @n = N'sp_CV_ThieuGioCong: neo 4 xuất hiện ' + CAST(@dem AS NVARCHAR(10)) + N' lần (cần 1) — định nghĩa đã đổi, không vá.'; THROW 52991, @n, 1; END
    SET @d = REPLACE(@d, N'AND CT.NgayTao >= DATEADD(HOUR, 24 + c.AnHan, CAST(g.Ngay AS DATETIME))) x', N'AND CT.NgayTao >= DATEADD(HOUR, 24 + c.AnHan, CAST(g.Ngay AS DATETIME))
                       AND (c.LaOnly = 0 OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k WHERE k.ParentId = CV.Id AND ISNULL(k.IsDeleted, 0) = 0))) x');
    SET @n = STUFF(@d, PATINDEX(N'%CREATE%PROCEDURE%', @d), CHARINDEX(N'PROCEDURE', @d) + 9 - PATINDEX(N'%CREATE%PROCEDURE%', @d), N'CREATE OR ALTER PROCEDURE');
    EXEC sp_executesql @n;
    PRINT N'sp_CV_ThieuGioCong: đã vá';
END
ELSE PRINT N'sp_CV_ThieuGioCong: đã có bản vá, bỏ qua';
GO
-- ===== Phiên bản thang điểm theo đặc tả (chủ dự án 10/12: «chỉ tính việc con» áp từ 01/01/2026; KHÔNG miễn CTV) =====
--   bản A: chép phiên bản hiệu lực 01/01/2026 + khoá đặc tả, hiệu lực 01/01/2026 (PhienBan cao hơn → thắng các tháng dùng bản đó)
--   bản B (chỉ khi có phiên bản hiệu lực muộn hơn, vd DEV bản 4 từ 01/12/2026): chép bản đó + khoá đặc tả, cùng ngày hiệu lực, PhienBan cao hơn nữa
DECLARE @k NVARCHAR(MAX) = N'{"laOnly": true, "gioDuyetDacTa": true}';
DECLARE @lan INT = 0, @tag VARCHAR(60), @ngay DATE, @srcId UNIQUEIDENTIFIER, @hl DATE, @js NVARCHAR(MAX), @pb INT;
WHILE @lan < 2
BEGIN
    SET @lan += 1;
    SET @tag = CASE @lan WHEN 1 THEN 'claude:dacta-diem-1012' ELSE 'claude:dacta-diem-1012-b' END;
    SET @ngay = CASE @lan WHEN 1 THEN '20260101' ELSE '20261231' END;
    SELECT @srcId = NULL, @hl = NULL, @js = NULL;
    SELECT @srcId = Id, @hl = HieuLucTu, @js = ThamSoJson FROM dbo.fn_DIEMTHANG_CauHinh(@ngay);
    IF @js IS NULL BEGIN PRINT N'Không có thang điểm hiệu lực ' + CONVERT(VARCHAR(10), @ngay, 103); CONTINUE; END
    IF JSON_VALUE(@js, '$.laOnly') = 'true' BEGIN PRINT N'Bản hiệu lực ' + CONVERT(VARCHAR(10), @ngay, 103) + N' đã có khoá đặc tả, bỏ qua'; CONTINUE; END
    IF EXISTS (SELECT 1 FROM dbo.HR_DANHGIA_CAUHINH WHERE Ma = 'DIEMTHANG' AND NguoiTao = @tag AND ISNULL(IsDeleted, 0) = 0) CONTINUE;
    SET @pb = (SELECT MAX(PhienBan) + 1 FROM dbo.HR_DANHGIA_CAUHINH WHERE Ma = 'DIEMTHANG');
    SET @js = JSON_MODIFY(@js, '$.laOnly', CAST(1 AS BIT));
    SET @js = JSON_MODIFY(@js, '$.gioDuyetDacTa', CAST(1 AS BIT));
    IF JSON_QUERY(@js, '$.mienTru') IS NULL SET @js = JSON_MODIFY(@js, '$.mienTru', JSON_QUERY(N'{"ceo": true, "ngoaiDienLuong": true}'));
    SET @js = JSON_MODIFY(@js, '$.mienTru.loaiNhanVien', JSON_QUERY(N'[6]'));   -- chỉ loại «không lương»; CTV / khoán / thời vụ vẫn tính điểm (chủ dự án 10/12)
    INSERT dbo.HR_DANHGIA_CAUHINH (Id, Ma, Ten, PhienBan, HieuLucTu, ThamSoJson, GhiChu, IsActived, IsDeleted, NgayTao, NguoiTao)
    SELECT NEWID(), Ma, Ten, @pb, @hl, @js,
           N'10/12/2026 — đặc tả «Điểm tích luỹ»: chỉ tính việc cấp lá (từ 01/01/2026), duyệt gộp ở việc chính, giờ duyệt trừ giờ người duyệt tự làm, miễn loại không lương. Chép từ phiên bản ' + CAST(PhienBan AS NVARCHAR(10)) + N'.',
           1, 0, GETDATE(), @tag
    FROM dbo.HR_DANHGIA_CAUHINH WHERE Id = @srcId;
    PRINT N'Đã thêm thang điểm phiên bản ' + CAST(@pb AS NVARCHAR(10)) + N' hiệu lực ' + CONVERT(VARCHAR(10), @hl, 103);
END
GO
