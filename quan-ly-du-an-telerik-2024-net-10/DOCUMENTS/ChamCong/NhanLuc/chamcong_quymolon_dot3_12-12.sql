/* =====================================================================================
   chamcong_quymolon_dot3_12-12.sql — «Chấm công dự án» quy mô lớn — ĐỢT 3 (12/12/2026), chủ dự án «Làm Đợt 3».
   Thay toàn bộ dbo.sp_CL_CHAMCONG_QUYMO (giữ nguyên tq-to / cxl / dd-to của Đợt 2) + thêm 2 lệnh CHỈ ĐỌC:
     coto  : dự án có chia tổ không + số người (màn chọn «Sản lượng theo tổ» làm mặc định khi có tổ)
     sl-to : sản lượng MỘT NGÀY, một tổ (hoặc «chưa có tổ» / tất cả), phân trang người (Co 10–300, mặc định 100), tìm không dấu:
             cột việc = việc đã giao cho những người này + việc đã có số trong ngày / ngày trước; ô hôm nay; số ngày gần nhất trước đó (≤14 ngày) cho «Chép ngày trước».
   Ghi KHÔNG ở đây: màn gửi /ChamCongNhanVien/SanLuongNhanhApi/ghi (sp_CL_SANLUONG_NHANH 'ghi' sẵn có — khoá tháng, BM12, phân công, lịch sử),
   tạm tính 'tinh' sẵn có. Chạy SAU chamcong_quymolon_dot2_12-12.sql.
   Idempotent. ĐÃ CHẠY: DEV ✓ 12/12 (thử 1.204 người: sl-to 0,2–0,33 s, ghi 50 ô 4,2 s; dữ liệu thử đã dọn) · PROD ✓ 12/12 (chủ dự án «Chạy PROD»; md5 DEV = PROD E8B74BC8)
   ===================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_CL_CHAMCONG_QUYMO
    @iLenh  VARCHAR(20),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    /* 12/12/2026 — Chấm công dự án quy mô lớn (Đợt 2 + Đợt 3). Xem đầu tệp chamcong_quymolon_dot2_12-12.sql / dot3. CHỈ ĐỌC. */
    SET NOCOUNT ON;
    DECLARE @j NVARCHAR(MAX) = ISNULL(NULLIF(@iJson, N''), N'{}'), @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @u NVARCHAR(100) = NULLIF(LTRIM(RTRIM(ISNULL(@iNguoi, N''))), N'');
    DECLARE @DuAnId UNIQUEIDENTIFIER = TRY_CONVERT(UNIQUEIDENTIFIER, JSON_VALUE(@j, '$.DuAnId'));
    DECLARE @Ngay DATE = ISNULL(TRY_CONVERT(DATE, JSON_VALUE(@j, '$.Ngay')), @HomNay);
    IF @u IS NULL THROW 52101, N'Vui lòng đăng nhập.', 1;
    IF @DuAnId IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @DuAnId) THROW 52102, N'Chọn dự án.', 1;
    IF dbo.fn_CL_CHAMNHANH_Quyen(@u, @DuAnId) & 1 = 0 THROW 52103, N'Bạn chưa được phân công chấm công dự án này.', 1;
    IF @Ngay > @HomNay SET @Ngay = @HomNay;
    DECLARE @NgaySau DATETIME = DATEADD(DAY, 1, CAST(@Ngay AS DATETIME));
    DECLARE @fTo NVARCHAR(50) = NULLIF(JSON_VALUE(@j, '$.ToId'), N'');

    /* người của dự án tại ngày + tổ (CL_DUAN_TO theo dòng NHANSUCHINHLY mới nhất) */
    CREATE TABLE #p (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, HoTen NVARCHAR(400), Ma NVARCHAR(200), ToId UNIQUEIDENTIFIER NULL, ThieuTT BIT);
    INSERT #p
    SELECT nl.NhanSuId, t.HoTen, t.MaNhanSu, tn.ToId,
           CASE WHEN LEN(dbo.fn_CL_NS_ChuanSo(t.CCCD, 'CCCD')) IN (9, 12) AND LEN(dbo.fn_CL_NS_ChuanSo(t.SoDienThoai, 'SDT')) BETWEEN 10 AND 11 THEN 0 ELSE 1 END
    FROM dbo.fn_CL_CHAMNHANH_NhanLuc(@DuAnId, @Ngay) nl
    JOIN dbo.THONGTINNHANSU t ON t.Id = nl.NhanSuId
    OUTER APPLY (SELECT TOP 1 n.Id FROM dbo.NHANSUCHINHLY n WHERE n.DuAnId = @DuAnId AND n.NhanSuId = nl.NhanSuId AND n.IsDeleted = 0 ORDER BY n.NgayTao DESC) n1
    OUTER APPLY (SELECT TOP 1 x.ToId FROM dbo.CL_DUAN_TO_NGUOI x JOIN dbo.CL_DUAN_TO o ON o.Id = x.ToId AND o.IsDeleted = 0 AND o.DuAnId = @DuAnId
                 WHERE x.NhanSuChinhLyId = n1.Id) tn;

    IF @iLenh = 'tq-to'
    BEGIN
        /* trạng thái từng người trong ngày */
        CREATE TABLE #s (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, TT CHAR(2) NULL, Gio FLOAT, GioOT FLOAT, SL FLOAT, Tien FLOAT, TkCho INT);
        INSERT #s
        SELECT p.NhanSuId, RTRIM(dd.TrangThai), c.Gio, c.GioOT, c.SL, c.Tien,
               (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = @DuAnId AND g.Ngay = @Ngay AND g.NhanSuId = p.NhanSuId AND g.TrangThai IN (0, 2))
        FROM #p p
        LEFT JOIN dbo.CL_CHAMNHANH_DIEMDANH dd ON dd.DuAnId = @DuAnId AND dd.Ngay = @Ngay AND dd.NhanSuId = p.NhanSuId
        OUTER APPLY (SELECT SUM(v.TGian) AS Gio, SUM(v.OT_TGian) AS GioOT, SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)) AS SL, SUM(v.ThanhTien) AS Tien
                     FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                     WHERE c.DuAnId = @DuAnId AND c.NhanSuId = p.NhanSuId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @Ngay AND c.NgayChamCong < @NgaySau) c;

        SELECT (SELECT CONVERT(VARCHAR(10), @Ngay, 23) AS Ngay,
                       COUNT(*) AS Tong,
                       SUM(CASE WHEN s.TT IN ('CM', 'M') THEN 1 ELSE 0 END) AS CoMat,
                       SUM(CASE WHEN s.TT = 'NN' THEN 1 ELSE 0 END) AS NuaNgay,
                       SUM(CASE WHEN s.TT = 'V' THEN 1 ELSE 0 END) AS Vang,
                       SUM(CASE WHEN s.TT = 'P' THEN 1 ELSE 0 END) AS Phep,
                       SUM(CASE WHEN s.TT IS NULL AND ISNULL(s.Gio, 0) + ISNULL(s.GioOT, 0) + ISNULL(s.SL, 0) = 0 THEN 1 ELSE 0 END) AS ChuaGhiNhan,
                       SUM(CASE WHEN ISNULL(s.Gio, 0) + ISNULL(s.GioOT, 0) + ISNULL(s.SL, 0) > 0 THEN 1 ELSE 0 END) AS CoCong,
                       ROUND(SUM(ISNULL(s.Gio, 0)), 2) AS Gio, ROUND(SUM(ISNULL(s.GioOT, 0)), 2) AS GioOT, ROUND(SUM(ISNULL(s.SL, 0)), 2) AS SL, ROUND(SUM(ISNULL(s.Tien, 0)), 0) AS Tien,
                       SUM(CAST(p.ThieuTT AS INT)) AS ThieuTT,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_NGAY g WHERE g.DuAnId = @DuAnId AND g.TrangThai IN (0, 2)) AS CxlTK,
                       (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_DANGKY k WHERE k.DuAnId = @DuAnId AND k.TrangThai = 0) AS CxlDK,
                       (SELECT COUNT(*) FROM dbo.CL_DEXUAT x WHERE x.DuAnId = @DuAnId AND x.TrangThai = 0) AS CxlDX,
                       (SELECT COUNT(*) FROM dbo.CL_SAISOT x WHERE x.DuAnId = @DuAnId AND x.TrangThai IN (0, 2)) AS CxlSS,
                       CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_DUAN_TO o WHERE o.DuAnId = @DuAnId AND o.IsDeleted = 0) THEN 1 ELSE 0 END AS CoTo,
                       JSON_QUERY(ISNULL((
                           SELECT CAST(g.ToId AS VARCHAR(36)) AS ToId, ISNULL(o.TenTo, N'Chưa có tổ') AS TenTo, g.SoNguoi, g.CoMat, g.NuaNgay, g.Vang, g.ChuaGhiNhan, g.CoCong,
                                  g.Gio, g.SL, g.Tien, g.ThieuTT, g.TkCho, tt.HoTen AS ToTruong
                           FROM (SELECT p2.ToId, COUNT(*) AS SoNguoi,
                                        SUM(CASE WHEN s2.TT IN ('CM', 'M') THEN 1 ELSE 0 END) AS CoMat, SUM(CASE WHEN s2.TT = 'NN' THEN 1 ELSE 0 END) AS NuaNgay,
                                        SUM(CASE WHEN s2.TT IN ('V', 'P') THEN 1 ELSE 0 END) AS Vang,
                                        SUM(CASE WHEN s2.TT IS NULL AND ISNULL(s2.Gio, 0) + ISNULL(s2.GioOT, 0) + ISNULL(s2.SL, 0) = 0 THEN 1 ELSE 0 END) AS ChuaGhiNhan,
                                        SUM(CASE WHEN ISNULL(s2.Gio, 0) + ISNULL(s2.GioOT, 0) + ISNULL(s2.SL, 0) > 0 THEN 1 ELSE 0 END) AS CoCong,
                                        ROUND(SUM(ISNULL(s2.Gio, 0) + ISNULL(s2.GioOT, 0)), 2) AS Gio, ROUND(SUM(ISNULL(s2.SL, 0)), 2) AS SL, ROUND(SUM(ISNULL(s2.Tien, 0)), 0) AS Tien,
                                        SUM(CAST(p2.ThieuTT AS INT)) AS ThieuTT, SUM(s2.TkCho) AS TkCho
                                 FROM #p p2 JOIN #s s2 ON s2.NhanSuId = p2.NhanSuId GROUP BY p2.ToId) g
                           LEFT JOIN dbo.CL_DUAN_TO o ON o.Id = g.ToId
                           LEFT JOIN dbo.THONGTINNHANSU tt ON tt.Id = o.ToTruongId
                           ORDER BY CASE WHEN g.ToId IS NULL THEN 1 ELSE 0 END, o.ThuTu, o.TenTo FOR JSON PATH), N'[]')) AS DsTo,
                       JSON_QUERY(ISNULL((
                           SELECT CAST(v.CongViecId AS VARCHAR(36)) AS CongViecId, MAX(cv.TenGoi) AS TenGoi, MAX(cv.DinhMuc) AS DonVi, COUNT(DISTINCT c.NhanSuId) AS SoNguoi,
                                  ROUND(SUM(ISNULL(v.TGian, 0) + ISNULL(v.OT_TGian, 0)), 2) AS Gio, ROUND(SUM(ISNULL(v.KLuong, 0) + ISNULL(v.OT_KLuong, 0)), 2) AS SL, ROUND(SUM(ISNULL(v.ThanhTien, 0)), 0) AS Tien
                           FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0
                           LEFT JOIN dbo.DM_CONGVIEC cv ON cv.Id = v.CongViecId
                           WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @Ngay AND c.NgayChamCong < @NgaySau
                           GROUP BY v.CongViecId ORDER BY SUM(ISNULL(v.ThanhTien, 0)) DESC FOR JSON PATH), N'[]')) AS DsViec
                FROM #p p JOIN #s s ON s.NhanSuId = p.NhanSuId
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- hàng đợi «Cần xử lý» gộp ---------- */
    IF @iLenh = 'cxl'
    BEGIN
        DECLARE @Loai VARCHAR(5) = NULLIF(JSON_VALUE(@j, '$.Loai'), '');
        CREATE TABLE #q (Loai VARCHAR(5), Id VARCHAR(36), NhanSuId UNIQUEIDENTIFIER NULL, HoTen NVARCHAR(400), Ngay DATE NULL, MoTa NVARCHAR(1000), ToId UNIQUEIDENTIFIER NULL, ThuTu INT);
        INSERT #q
        SELECT 'TK', CAST(g.Id AS VARCHAR(36)), g.NhanSuId, COALESCE(t.HoTen, k.HoTen), g.Ngay,
               CONCAT(N'Tự khai', N' · ', (SELECT COUNT(*) FROM dbo.CL_CHAMNHANH_TUKHAI x WHERE x.NgayId = g.Id), N' việc',
                      CASE WHEN g.TrangThai = 2 THEN N' · gắn cờ' ELSE N'' END, ISNULL(N' · ' + NULLIF(g.CanhBao, N''), N'')), p.ToId, 1
        FROM dbo.CL_CHAMNHANH_NGAY g LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = g.NhanSuId LEFT JOIN dbo.CL_CHAMNHANH_DANGKY k ON k.Id = g.DangKyId
        LEFT JOIN #p p ON p.NhanSuId = g.NhanSuId
        WHERE g.DuAnId = @DuAnId AND g.TrangThai IN (0, 2);
        INSERT #q
        SELECT 'DK', CAST(k.Id AS VARCHAR(36)), k.NhanSuId, k.HoTen, CAST(k.NgayTao AS DATE),
               CONCAT(N'Đăng ký qua QR', ISNULL(N' · SĐT ' + NULLIF(k.SDT, ''), N''), ISNULL(N' · CCCD ' + NULLIF(k.CCCD, ''), N''), ISNULL(N' · tổ trưởng ' + tt.HoTen, N'')), NULL, 2
        FROM dbo.CL_CHAMNHANH_DANGKY k LEFT JOIN dbo.THONGTINNHANSU tt ON tt.Id = k.ToTruongId
        WHERE k.DuAnId = @DuAnId AND k.TrangThai = 0;
        INSERT #q
        SELECT 'DX', CAST(x.Id AS VARCHAR(36)), x.NhanSuId, t.HoTen, x.TuNgay,
               CONCAT(CASE x.Loai WHEN 'CHUYENTO' THEN N'Đề xuất chuyển tổ' WHEN 'OT' THEN N'Đề xuất tăng ca' ELSE N'Đề xuất ' + LOWER(x.Loai) END,
                      CASE WHEN x.DenNgay IS NOT NULL AND x.DenNgay <> x.TuNgay THEN N' đến ' + CONVERT(VARCHAR(10), x.DenNgay, 103) ELSE N'' END,
                      CASE WHEN x.GioOT > 0 THEN N' · ' + CONVERT(VARCHAR(10), x.GioOT) + N' giờ' ELSE N'' END, ISNULL(N' · ' + NULLIF(x.LyDo, N''), N'')), p.ToId, 3
        FROM dbo.CL_DEXUAT x LEFT JOIN dbo.THONGTINNHANSU t ON t.Id = x.NhanSuId LEFT JOIN #p p ON p.NhanSuId = x.NhanSuId
        WHERE x.DuAnId = @DuAnId AND x.TrangThai = 0;
        INSERT #q
        SELECT 'SS', CAST(s.Id AS VARCHAR(36)), NULL, NULL, s.Thang, CONCAT(CASE WHEN s.TrangThai = 2 THEN N'[Đã giải trình] ' ELSE N'' END, s.MoTa), NULL, 4
        FROM dbo.CL_SAISOT s WHERE s.DuAnId = @DuAnId AND s.TrangThai IN (0, 2);
        INSERT #q
        SELECT 'TT', CAST(p.NhanSuId AS VARCHAR(36)), p.NhanSuId, p.HoTen, NULL, N'Thiếu / sai CCCD hoặc số điện thoại', p.ToId, 5
        FROM #p p WHERE p.ThieuTT = 1;

        SELECT (SELECT (SELECT COUNT(*) FROM #q WHERE Loai = 'TK') AS TK, (SELECT COUNT(*) FROM #q WHERE Loai = 'DK') AS DK, (SELECT COUNT(*) FROM #q WHERE Loai = 'DX') AS DX,
                       (SELECT COUNT(*) FROM #q WHERE Loai = 'SS') AS SS, (SELECT COUNT(*) FROM #q WHERE Loai = 'TT') AS TT,
                       JSON_QUERY(ISNULL((
                           SELECT TOP 1000 q.Loai, q.Id, CAST(q.NhanSuId AS VARCHAR(36)) AS NhanSuId, q.HoTen, CONVERT(VARCHAR(10), q.Ngay, 23) AS Ngay, q.MoTa,
                                  CAST(q.ToId AS VARCHAR(36)) AS ToId, o.TenTo
                           FROM #q q LEFT JOIN dbo.CL_DUAN_TO o ON o.Id = q.ToId
                           WHERE (@Loai IS NULL OR q.Loai = @Loai)
                             AND (@fTo IS NULL OR (@fTo = 'chua' AND q.ToId IS NULL) OR q.ToId = TRY_CONVERT(UNIQUEIDENTIFIER, @fTo))
                           ORDER BY q.ThuTu, q.Ngay DESC, q.HoTen FOR JSON PATH), N'[]')) AS Ds
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- người của một tổ + điểm danh hôm nay / lần gần nhất trước đó ---------- */
    IF @iLenh = 'dd-to'
    BEGIN
        DECLARE @NgayTruoc DATE = (SELECT MAX(d.Ngay) FROM dbo.CL_CHAMNHANH_DIEMDANH d WHERE d.DuAnId = @DuAnId AND d.Ngay < @Ngay AND d.Ngay >= DATEADD(DAY, -14, @Ngay));
        SELECT (SELECT CONVERT(VARCHAR(10), @Ngay, 23) AS Ngay, CONVERT(VARCHAR(10), @NgayTruoc, 23) AS NgayTruoc,
                       JSON_QUERY(ISNULL((
                           SELECT CAST(p.NhanSuId AS VARCHAR(36)) AS Id, p.HoTen, p.Ma, CAST(p.ToId AS VARCHAR(36)) AS ToId,
                                  RTRIM(d0.TrangThai) AS TT, CAST(ISNULL(d0.DiMuon, 0) AS INT) AS Muon, d0.GioOT AS OT,
                                  RTRIM(d1.TrangThai) AS TTTruoc, CAST(ISNULL(d1.DiMuon, 0) AS INT) AS MuonTruoc, d1.GioOT AS OTTruoc
                           FROM #p p
                           LEFT JOIN dbo.CL_CHAMNHANH_DIEMDANH d0 ON d0.DuAnId = @DuAnId AND d0.Ngay = @Ngay AND d0.NhanSuId = p.NhanSuId
                           LEFT JOIN dbo.CL_CHAMNHANH_DIEMDANH d1 ON d1.DuAnId = @DuAnId AND d1.Ngay = @NgayTruoc AND d1.NhanSuId = p.NhanSuId
                           WHERE (@fTo IS NULL OR (@fTo = 'chua' AND p.ToId IS NULL) OR p.ToId = TRY_CONVERT(UNIQUEIDENTIFIER, @fTo))
                           ORDER BY p.HoTen FOR JSON PATH), N'[]')) AS Ds
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END;
    /* ---------- ĐỢT 3: có tổ không (chọn màn mặc định) ---------- */
    IF @iLenh = 'coto'
    BEGIN
        SELECT (SELECT CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_DUAN_TO o WHERE o.DuAnId = @DuAnId AND o.IsDeleted = 0) THEN 1 ELSE 0 END AS CoTo,
                       (SELECT COUNT(*) FROM #p) AS Tong FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END

    /* ---------- ĐỢT 3: sản lượng MỘT NGÀY theo tổ — người × việc (ghi qua SanLuongNhanhApi 'ghi' sẵn có) ---------- */
    IF @iLenh = 'sl-to'
    BEGIN
        DECLARE @Trang INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@j, '$.Trang')), 1), @Co INT = ISNULL(TRY_CONVERT(INT, JSON_VALUE(@j, '$.Co')), 100);
        IF @Co NOT BETWEEN 10 AND 300 SET @Co = 100;
        IF @Trang < 1 SET @Trang = 1;
        DECLARE @fTim NVARCHAR(200) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.Tim'))), N'');
        CREATE TABLE #n (NhanSuId UNIQUEIDENTIFIER PRIMARY KEY, rn INT);
        INSERT #n
        SELECT p.NhanSuId, ROW_NUMBER() OVER (ORDER BY p.HoTen, p.NhanSuId) FROM #p p
        WHERE (@fTo IS NULL OR (@fTo = 'chua' AND p.ToId IS NULL) OR p.ToId = TRY_CONVERT(UNIQUEIDENTIFIER, @fTo))
          AND (@fTim IS NULL OR (ISNULL(p.HoTen, N'') + N' ' + ISNULL(p.Ma, N'')) LIKE N'%' + @fTim + N'%' COLLATE Latin1_General_CI_AI);
        DECLARE @TongNg INT = @@ROWCOUNT;
        DELETE FROM #n WHERE rn <= (@Trang - 1) * @Co OR rn > @Trang * @Co;

        CREATE TABLE #o (NhanSuId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, TGian FLOAT, OT_TGian FLOAT, KLuong FLOAT, OT_KLuong FLOAT, ThanhTien FLOAT, SoDong INT);
        INSERT #o
        SELECT c.NhanSuId, v.CongViecId, SUM(v.TGian), SUM(v.OT_TGian), SUM(v.KLuong), SUM(v.OT_KLuong), SUM(v.ThanhTien), COUNT(*)
        FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN #n n ON n.NhanSuId = c.NhanSuId
        JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0 AND v.CongViecId IS NOT NULL
        WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @Ngay AND c.NgayChamCong < @NgaySau
        GROUP BY c.NhanSuId, v.CongViecId;

        DECLARE @NgTruoc DATE = (SELECT MAX(CAST(c.NgayChamCong AS DATE)) FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN #n n ON n.NhanSuId = c.NhanSuId
                                 JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0 AND v.CongViecId IS NOT NULL
                                 WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong < @Ngay AND c.NgayChamCong >= DATEADD(DAY, -14, @Ngay)
                                   AND ISNULL(v.TGian, 0) + ISNULL(v.KLuong, 0) > 0);
        CREATE TABLE #t (NhanSuId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, TGian FLOAT, KLuong FLOAT);
        IF @NgTruoc IS NOT NULL
            INSERT #t
            SELECT c.NhanSuId, v.CongViecId, SUM(v.TGian), SUM(v.KLuong)
            FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN #n n ON n.NhanSuId = c.NhanSuId
            JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC v ON v.ChamCongId = c.Id AND ISNULL(v.IsDeleted, 0) = 0 AND v.CongViecId IS NOT NULL
            WHERE c.DuAnId = @DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND c.NgayChamCong >= @NgTruoc AND c.NgayChamCong < DATEADD(DAY, 1, CAST(@NgTruoc AS DATETIME))
            GROUP BY c.NhanSuId, v.CongViecId;

        CREATE TABLE #g (NhanSuId UNIQUEIDENTIFIER, CongViecId UNIQUEIDENTIFIER, PRIMARY KEY (NhanSuId, CongViecId));
        INSERT #g
        SELECT DISTINCT n.NhanSuId, v.CongViecId FROM dbo.NHANSUCHINHLY n JOIN #n x ON x.NhanSuId = n.NhanSuId
        JOIN dbo.NHANSUCHINHLY_CONGVIEC v ON v.NhanSuChinhLyId = n.Id AND v.IsDeleted = 0 AND v.CongViecId IS NOT NULL
        WHERE n.DuAnId = @DuAnId AND n.IsDeleted = 0 AND ISNULL(v.NgayApDung, '1900-01-01') < @NgaySau;

        CREATE TABLE #v (CongViecId UNIQUEIDENTIFIER PRIMARY KEY);
        INSERT #v SELECT CongViecId FROM #g UNION SELECT CongViecId FROM #o UNION SELECT CongViecId FROM #t;
        DELETE v FROM #v v WHERE EXISTS (SELECT 1 FROM dbo.DM_CONGVIEC_QUYDOI q WHERE q.CongViecId = v.CongViecId AND q.Cach = 'CHIPHI');   -- chi phí khác: nhập ở Nhập nhanh / Ghi nhận chi phí

        DECLARE @Th DATE = DATEFROMPARTS(YEAR(@Ngay), MONTH(@Ngay), 1);
        SELECT (SELECT CONVERT(VARCHAR(10), @Ngay, 23) AS Ngay, CONVERT(VARCHAR(10), @NgTruoc, 23) AS NgayTruoc, @TongNg AS TongNguoi, @Trang AS Trang, @Co AS Co,
                       dbo.fn_CL_CHAMNHANH_Quyen(@u, @DuAnId) AS Quyen,
                       CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_CHAMNHANH_CHOT h WHERE h.DuAnId = @DuAnId AND h.Thang = @Th AND h.TrangThai = 1) THEN 1 ELSE 0 END AS Chot,
                       CASE WHEN EXISTS (SELECT 1 FROM dbo.CL_BM12_SO s WHERE s.DuAnId = @DuAnId AND s.Thang = @Th AND s.TrangThai = 1 AND ISNULL(s.IsDeleted, 0) = 0) THEN 1 ELSE 0 END AS Bm12,
                       JSON_QUERY(ISNULL((
                           SELECT CAST(v.CongViecId AS VARCHAR(36)) AS Id, cv.TenGoi AS Ten, cv.DinhMuc AS DonVi, qd.Cach,
                                  CASE WHEN qd.Cach IN ('GIO', 'KY', 'KHOANDUAN') THEN 1 ELSE 0 END AS TheoGio,
                                  (SELECT COUNT(*) FROM #g g WHERE g.CongViecId = v.CongViecId) AS SoGan
                           FROM #v v JOIN dbo.DM_CONGVIEC cv ON cv.Id = v.CongViecId
                           OUTER APPLY (SELECT ISNULL((SELECT TOP 1 x.Cach FROM dbo.DM_CONGVIEC_QUYDOI x WHERE x.CongViecId = v.CongViecId),
                                                      CASE WHEN ISNULL(cv.LoaiChamCongId, 1) = 2 THEN 'SANLUONG' ELSE 'GIO' END) AS Cach) qd
                           ORDER BY (SELECT COUNT(*) FROM #g g WHERE g.CongViecId = v.CongViecId) DESC, cv.TenGoi FOR JSON PATH), N'[]')) AS Viec,
                       JSON_QUERY(ISNULL((
                           SELECT CAST(p.NhanSuId AS VARCHAR(36)) AS Id, p.HoTen, p.Ma, o.TenTo, RTRIM(d.TrangThai) AS TT
                           FROM #n n JOIN #p p ON p.NhanSuId = n.NhanSuId
                           LEFT JOIN dbo.CL_DUAN_TO o ON o.Id = p.ToId
                           LEFT JOIN dbo.CL_CHAMNHANH_DIEMDANH d ON d.DuAnId = @DuAnId AND d.Ngay = @Ngay AND d.NhanSuId = n.NhanSuId
                           ORDER BY n.rn FOR JSON PATH), N'[]')) AS Nguoi,
                       JSON_QUERY(ISNULL((SELECT CAST(NhanSuId AS VARCHAR(36)) AS N, CAST(CongViecId AS VARCHAR(36)) AS V FROM #g FOR JSON PATH), N'[]')) AS Gan,
                       JSON_QUERY(ISNULL((SELECT CAST(NhanSuId AS VARCHAR(36)) AS N, CAST(CongViecId AS VARCHAR(36)) AS V, TGian, OT_TGian, KLuong, OT_KLuong,
                                                 ROUND(ThanhTien, 0) AS Tien, SoDong FROM #o FOR JSON PATH), N'[]')) AS O,
                       JSON_QUERY(ISNULL((SELECT CAST(NhanSuId AS VARCHAR(36)) AS N, CAST(CongViecId AS VARCHAR(36)) AS V, TGian, KLuong FROM #t FOR JSON PATH), N'[]')) AS Truoc
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) AS Json;
        RETURN;
    END;
    THROW 52199, N'Lệnh không hợp lệ.', 1;
END
GO
