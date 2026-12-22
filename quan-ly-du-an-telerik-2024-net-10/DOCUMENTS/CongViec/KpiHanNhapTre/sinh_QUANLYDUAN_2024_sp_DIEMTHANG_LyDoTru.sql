/* HAN_NHAPTRE_1112 (11/12/2026): việc nhập trễ tính hạn = ngày tạo (không trừ); từ 12/2026 bỏ trừ QUAHAN — chỉ tính trễ khi xác nhận hoàn thành, quá hạn chỉ cảnh báo. kpi_han_nhaptre_khongtru_11-12.py */
/* =====================================================================================================================
   LÝ DO TỪNG KHOẢN TRỪ ĐIỂM THÁNG (11/12/2026)
   Chủ dự án 11/12: «tất cả điểm trừ đều nêu lý do cho mọi người» — mỗi tiêu chí trừ của mỗi người mỗi tháng liệt kê ĐÚNG việc / ngày / dự án gây ra
   (cùng điều kiện với dbo.sp_DIEMTHANG_Tinh), để người bị trừ và người quản lý thấy vì sao.
   - dbo.sp_DIEMTHANG_LyDoTru @iNguoi, @iNam, @iThang, @iTaiKhoanId → một dòng Json {Nam, Thang, TaiKhoanId, Ds:[{Ma, LyDo:[chuỗi…]}]}
     TRE13 / TRE3 (việc xong trễ) · LOI (lỗi thật ghi trong tháng) · TRAVE (bị trả về làm lại) · QUAHAN (quá hạn không báo cáo) · NOIQUY (bảng chấm công tháng)
     · LOI_CUOITHANG (việc chốt cuối tháng trễ, tính lỗi) · THIEU_CHAMCONG (ngày thiếu chấm công tại công ty + ai xác nhận)
     · THIEU_CC_DUAN (dự án + ngày thiếu chấm công, ⚠ đang dùng mốc dự án, lần đầu chỉ nhắc) · CHUYENCAN (ngày thiếu giờ, nếu thang điểm còn trừ)
     · chấm tay (người chấm + ghi chú) · điều chỉnh của lãnh đạo phòng (người sửa + lý do).
   - Ai xem: chính mình, cấp trên (TAIKHOAN.NguoiQuanLyId nhiều cấp), ceo / quản trị, quyền Sửa hoặc Duyệt «Điểm đánh giá & KPI».
   BE: api/diemthang/ly-do-tru (DiemThangService.LyDoTru). Chỉ đọc, không đổi điểm.
   Cần trước: thieu_cc_duan_tru_diem_11-12.sql (fn_CL_ThieuCCDuAn_*). Chạy được nhiều lần. Trạng thái: DEV ✓ 11/12 (md5 0BB89A5C). PROD: CHƯA — chờ «Chạy PROD» (đã thử thân SP chỉ đọc trên PROD, khớp số lần trừ đã tính).
   ===================================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_DIEMTHANG_LyDoTru
    @iNguoi NVARCHAR(100), @iNam INT, @iThang INT, @iTaiKhoanId UNIQUEIDENTIFIER = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @u NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@iNguoi, N'')));
    DECLARE @Tk UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @u AND ISNULL(IsDeleted, 0) = 0);
    IF @Tk IS NULL THROW 51970, N'Cần đăng nhập tài khoản.', 1;
    SET @iTaiKhoanId = ISNULL(@iTaiKhoanId, @Tk);
    DECLARE @Cap TABLE (Id UNIQUEIDENTIFIER PRIMARY KEY);
    ;WITH cap AS (SELECT a.Id, 1 AS Lv FROM dbo.TAIKHOAN a WHERE a.NguoiQuanLyId = @Tk AND ISNULL(a.IsDeleted, 0) = 0
                  UNION ALL SELECT a.Id, c.Lv + 1 FROM dbo.TAIKHOAN a JOIN cap c ON a.NguoiQuanLyId = c.Id WHERE ISNULL(a.IsDeleted, 0) = 0 AND c.Lv < 6)
    INSERT @Cap SELECT DISTINCT Id FROM cap OPTION (MAXRECURSION 10);
    IF NOT (@iTaiKhoanId = @Tk OR EXISTS (SELECT 1 FROM @Cap WHERE Id = @iTaiKhoanId) OR dbo.fn_HT_LaCeo(@u) = 1
            OR EXISTS (SELECT 1 FROM dbo.TAIKHOAN WHERE Id = @Tk AND VaiTroId = 'F8ED5B61-4E04-4AE5-B84D-B21C42D4F7B3')
            OR dbo.fn_HT_QuyenHieuLuc_Ma(@u, 'thongtinnhansu_diemdanhgiacontroller') & 20 <> 0)
        THROW 51971, N'Không có quyền xem lý do trừ điểm của người này.', 1;

    DECLARE @tu DATE = DATEFROMPARTS(@iNam, @iThang, 1);
    DECLARE @den DATE = EOMONTH(@tu), @denEx DATETIME = DATEADD(DAY, 1, CAST(EOMONTH(@tu) AS DATETIME)), @homNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @js NVARCHAR(MAX) = (SELECT TOP 1 ThamSoJson FROM dbo.fn_DIEMTHANG_CauHinh(@den));
    DECLARE @laOnly BIT = CASE WHEN JSON_VALUE(@js, '$.laOnly') = 'true' THEN 1 ELSE 0 END,
            @loiThat BIT = CASE WHEN JSON_VALUE(@js, '$.loiChiTinhLoiThat') = 'true' THEN 1 ELSE 0 END,
            @tvTachLoi BIT = CASE WHEN JSON_VALUE(@js, '$.traVeTachLoi') = 'true' THEN 1 ELSE 0 END;
    DECLARE @ns UNIQUEIDENTIFIER = (SELECT NhanSuId FROM dbo.TAIKHOAN WHERE Id = @iTaiKhoanId);

    CREATE TABLE #l (Ma VARCHAR(40), Stt INT IDENTITY, T NVARCHAR(1000));

    -- việc (không tính việc cha khi chỉ tính việc lá; không tính việc «Nhập liệu» tự sinh)
    ;WITH cv AS (
        SELECT c.Id, c.TenCongViec, c.DuKienDenNgay, (CASE WHEN CAST(c.NgayTao AS date) > CAST(c.DuKienDenNgay AS date) THEN CAST(c.NgayTao AS date) ELSE CAST(c.DuKienDenNgay AS date) END) AS HanTinh, c.NgayTao, ISNULL(c.ThucTeDenNgay, c.NgayHoanThanh) AS Xong, c.TrangThaiId, da.MaDuAn
        FROM dbo.DUAN_QUANLYCONGVIEC c LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = c.DuAnId
        WHERE c.NguoiThucHienId = @iTaiKhoanId AND ISNULL(c.IsDeleted, 0) = 0
          AND (@laOnly = 0 OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k2 WHERE k2.ParentId = c.Id AND ISNULL(k2.IsDeleted, 0) = 0)))
    INSERT #l (Ma, T)
    SELECT CASE WHEN v.Tre BETWEEN 1 AND 3 THEN 'TRE13' ELSE 'TRE3' END,
           N'«' + cv.TenCongViec + N'»' + ISNULL(N' (' + cv.MaDuAn + N')', N'') + N': hạn ' + CONVERT(VARCHAR(10), cv.DuKienDenNgay, 103)
           + N', xong ' + CONVERT(VARCHAR(10), cv.Xong, 103) + N' — trễ ' + CAST(v.Tre AS NVARCHAR(10)) + N' ngày'
    FROM cv CROSS APPLY (SELECT DATEDIFF(DAY, cv.HanTinh, CAST(cv.Xong AS DATE)) AS Tre) v
    WHERE cv.TrangThaiId = 6 AND cv.DuKienDenNgay IS NOT NULL AND cv.Xong >= @tu AND cv.Xong < @denEx AND v.Tre >= 1
      AND NOT EXISTS (SELECT 1 FROM dbo.HT_GIOCONG_TUDONG_NHATKY k WHERE k.CongViecId = cv.Id)
    UNION ALL
    SELECT 'NHAPTRE', N'«' + cv.TenCongViec + N'»' + ISNULL(N' (' + cv.MaDuAn + N')', N'') + N': nhập trễ — hạn ' + CONVERT(VARCHAR(10), cv.DuKienDenNgay, 103)
           + N', tạo việc ' + CONVERT(VARCHAR(10), cv.NgayTao, 103) + N', xong ' + CONVERT(VARCHAR(10), cv.Xong, 103) + N' — chỉ cảnh báo, không trừ điểm'
    FROM cv WHERE cv.TrangThaiId = 6 AND cv.DuKienDenNgay IS NOT NULL AND cv.Xong >= @tu AND cv.Xong < @denEx
      AND CAST(cv.DuKienDenNgay AS DATE) < CAST(cv.NgayTao AS DATE) AND CAST(cv.Xong AS DATE) > CAST(cv.DuKienDenNgay AS DATE)
      AND NOT EXISTS (SELECT 1 FROM dbo.HT_GIOCONG_TUDONG_NHATKY k WHERE k.CongViecId = cv.Id)
    UNION ALL
    SELECT 'LOI', N'«' + cv.TenCongViec + N'»' + ISNULL(N' (' + cv.MaDuAn + N')', N'') + N': lỗi ' + ISNULL(N'«' + l.TenGoi + N'» ', N'')
           + N'(' + CASE l.MucDoId WHEN 1 THEN N'nghiêm trọng' WHEN 3 THEN N'không nghiêm trọng' ELSE N'bình thường' END + N') ngày ' + CONVERT(VARCHAR(10), l.NgayTao, 103)
    FROM cv JOIN dbo.DUAN_QUANLYCONGVIEC_LOI l ON l.CongViecId = cv.Id
    WHERE ISNULL(l.IsDeleted, 0) = 0 AND l.NgayTao >= @tu AND l.NgayTao < @denEx AND (@loiThat = 0 OR l.IsCoLoi = 1)
    UNION ALL
    SELECT 'TRAVE', N'«' + cv.TenCongViec + N'»' + ISNULL(N' (' + cv.MaDuAn + N')', N'') + N': bị trả về làm lại ngày ' + CONVERT(VARCHAR(10), h.CreatedDate, 103)
           + ISNULL(N' — ' + NULLIF(LTRIM(RTRIM(h.NoiDung)), N''), N'')
    FROM cv JOIN dbo.DUAN_QUANLYCONGVIEC_LICHSU h ON h.CongViecId = cv.Id
    WHERE h.TrangThaiCu = 4 AND h.TrangThaiMoi IN (2, 3, 5) AND h.CreatedDate >= @tu AND h.CreatedDate < @denEx
      AND (@tvTachLoi = 0 OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_LOI l WHERE l.CongViecId = cv.Id AND ISNULL(l.IsDeleted, 0) = 0 AND l.IsCoLoi = 1
                                                 AND l.NgayTao >= CAST(h.CreatedDate AS DATE) AND l.NgayTao < DATEADD(DAY, 1, CAST(h.CreatedDate AS DATE))))
    UNION ALL
    SELECT 'QUAHAN', N'«' + cv.TenCongViec + N'»' + ISNULL(N' (' + cv.MaDuAn + N')', N'') + N': hạn ' + CONVERT(VARCHAR(10), cv.DuKienDenNgay, 103)
           + N', chưa hoàn thành và không báo cáo tiến độ từ ngày hạn' + CASE WHEN @tu >= '20261201' THEN N' — chỉ cảnh báo, không trừ điểm (trễ hạn tính khi xác nhận hoàn thành)' ELSE N'' END
    FROM cv
    WHERE cv.TrangThaiId NOT IN (6) AND cv.DuKienDenNgay IS NOT NULL
      AND cv.HanTinh BETWEEN @tu AND CASE WHEN @den < @homNay THEN @den ELSE DATEADD(DAY, -1, @homNay) END
      AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET d WHERE d.CongViecId = cv.Id AND ISNULL(d.IsDeleted, 0) = 0 AND d.NgayTao >= cv.HanTinh);

    -- nội quy: bảng chấm công tháng
    INSERT #l (Ma, T)
    SELECT 'NOIQUY', N'Bảng chấm công tháng ' + CAST(@iThang AS NVARCHAR(2)) + N'/' + CAST(@iNam AS NVARCHAR(4)) + N' ghi vi phạm nội quy chấm công (đi trễ / nghỉ không phép)'
    FROM dbo.HR_BANGCHAMCONG_THANG b WHERE @ns IS NOT NULL AND b.NhanSuId = @ns AND b.Nam = @iNam AND b.Thang = @iThang AND ISNULL(b.IsDeleted, 0) = 0 AND b.CoViPhamNoiQuy = 1;

    -- việc chốt cuối tháng trễ, tính lỗi (cùng điều kiện fn_CV_CUOITHANG_LoiThang)
    INSERT #l (Ma, T)
    SELECT 'LOI_CUOITHANG', N'«' + ISNULL(NULLIF(k.NoiDung, N''), m.NoiDung) + N'»: hạn chốt ' + CONVERT(VARCHAR(10), k.HanChot, 103)
           + CASE WHEN k.TrangThai = 1 THEN N', xong ' + CONVERT(VARCHAR(10), k.NgayXong, 103) ELSE N', chưa xong' END
    FROM dbo.CV_CUOITHANG_KQ k JOIN dbo.CV_CUOITHANG_MAU m ON m.Id = k.MauId
    WHERE k.Ky = CONVERT(CHAR(7), @tu, 126) AND ISNULL(k.NguoiId, m.NguoiId) = @iTaiKhoanId
      AND k.LoaiTre = 'LOI' AND k.BoLoi = 0 AND k.TrangThai <> 3
      AND ((k.TrangThai = 0 AND k.HanChot < @homNay) OR (k.TrangThai = 1 AND CAST(k.NgayXong AS DATE) > k.HanChot));

    -- thiếu chấm công tại công ty (đã xác nhận)
    INSERT #l (Ma, T)
    SELECT 'THIEU_CHAMCONG', N'Ngày ' + STRING_AGG(CONVERT(VARCHAR(5), f.Ngay, 103) + CASE WHEN f.Ma = 'TR' THEN N' (thiếu giờ ra)' ELSE N' (không chấm công)' END, N', ') WITHIN GROUP (ORDER BY f.Ngay)
           + N' — xác nhận: ' + CASE WHEN MAX(f.XacNhan) = 'TP' THEN N'trưởng phòng đã duyệt bảng công tháng' ELSE N'tự xác nhận theo dữ liệu chấm công' END
    FROM dbo.fn_HR_ThieuChamCong_Ngay(@iNam, @iThang) f WHERE f.TaiKhoanId = @iTaiKhoanId AND f.Tinh = 1
    HAVING COUNT(*) > 0;

    -- quản lý chấm công dự án: dự án + ngày thiếu
    IF OBJECT_ID('dbo.fn_CL_ThieuCCDuAn_Ngay') IS NOT NULL
    BEGIN
        INSERT #l (Ma, T)
        SELECT 'THIEU_CC_DUAN', N'Dự án ' + d.MaDuAn + N': không có chấm công ngày ' + STRING_AGG(CAST(DAY(f.Ngay) AS NVARCHAR(2)), N', ') WITHIN GROUP (ORDER BY f.Ngay)
               + N'/' + CAST(@iThang AS NVARCHAR(2))
               + CASE WHEN MAX(CAST(f.DungMocDA AS INT)) = 1 THEN N' ⚠ chưa khai mốc chấm công — đang dùng mốc dự án '
                      + ISNULL(CONVERT(VARCHAR(10), d.ThoiGianBatDau, 103), N'?') + N'–' + ISNULL(CONVERT(VARCHAR(10), d.ThoiGianKetThuc, 103), N'?') ELSE N'' END
        FROM dbo.fn_CL_ThieuCCDuAn_Ngay(@tu, @den) f JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = f.DuAnId
        WHERE f.TaiKhoanId = @iTaiKhoanId
        GROUP BY d.MaDuAn, d.ThoiGianBatDau, d.ThoiGianKetThuc;
        INSERT #l (Ma, T)
        SELECT 'THIEU_CC_DUAN', N'Lần đầu trong năm thiếu chấm công dự án — chỉ nhắc, chưa trừ điểm'
        FROM dbo.fn_CL_ThieuCCDuAn_Thang(@iNam, @iThang) x WHERE x.TaiKhoanId = @iTaiKhoanId AND x.LanDau = 1;
    END

    -- chuyên cần ngày thiếu giờ (chỉ khi thang điểm còn trừ)
    IF OBJECT_ID('dbo.HR_DIEMCHUYENCAN_NGAY') IS NOT NULL
        INSERT #l (Ma, T)
        SELECT 'CHUYENCAN', N'Ngày ' + STRING_AGG(CONVERT(VARCHAR(5), c.Ngay, 103) + N' (' + FORMAT(ISNULL(c.Gio, 0), N'0.#') + N'/' + FORMAT(ISNULL(c.Chuan, 0), N'0.#') + N' giờ)', N', ') WITHIN GROUP (ORDER BY c.Ngay)
        FROM dbo.HR_DIEMCHUYENCAN_NGAY c WHERE c.TaiKhoanId = @iTaiKhoanId AND c.Ngay BETWEEN @tu AND @den AND c.Diem < 0
        HAVING COUNT(*) > 0;

    -- chấm tay (trừ / điểm liệt) + điều chỉnh của lãnh đạo phòng
    INSERT #l (Ma, T)
    SELECT CASE WHEN m.Loai = 'LIET' THEN 'DIEMLIET' ELSE m.TieuChi END,
           N'Chấm tay bởi ' + ISNULL(m.NguoiCham, N'?') + N' ngày ' + CONVERT(VARCHAR(10), m.NgayTao, 103)
           + CASE WHEN m.SoLan > 1 THEN N' (× ' + FORMAT(m.SoLan, N'0.#') + N')' ELSE N'' END + N': ' + ISNULL(NULLIF(LTRIM(RTRIM(m.GhiChu)), N''), N'(không ghi lý do)')
    FROM dbo.HR_DIEMTHANG_CHAMTAY m
    WHERE m.TaiKhoanId = @iTaiKhoanId AND m.Nam = @iNam AND m.Thang = @iThang AND m.IsDeleted = 0 AND m.Loai IN ('TRU', 'LIET');
    INSERT #l (Ma, T)
    SELECT PARSENAME(REPLACE(c.Truong, ':', '.'), 1),
           N'Điều chỉnh bởi ' + ISNULL(c.NguoiSua, N'?') + N' ngày ' + CONVERT(VARCHAR(10), c.NgaySua, 103) + N': ' + FORMAT(ISNULL(c.GiaTriCu, 0), N'0.##') + N' → '
           + FORMAT(ISNULL(c.GiaTriMoi, 0), N'0.##') + N' — ' + ISNULL(NULLIF(LTRIM(RTRIM(c.LyDo)), N''), N'(không ghi lý do)')
    FROM dbo.HR_DIEMTHANG_DIEUCHINH c
    WHERE c.TaiKhoanId = @iTaiKhoanId AND c.Nam = @iNam AND c.Thang = @iThang AND c.TrangThai = 1 AND c.Truong LIKE 'TC:TRU:%';

    SELECT (SELECT @iNam AS Nam, @iThang AS Thang, CAST(@iTaiKhoanId AS VARCHAR(36)) AS TaiKhoanId,
                   JSON_QUERY(ISNULL((SELECT g.Ma, JSON_QUERY(N'[' + STRING_AGG(N'"' + STRING_ESCAPE(g.T, 'json') + N'"', N',') WITHIN GROUP (ORDER BY g.Stt) + N']') AS LyDo
                                      FROM #l g GROUP BY g.Ma FOR JSON PATH), N'[]')) AS Ds
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
END
