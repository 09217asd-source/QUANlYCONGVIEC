/* =====================================================================================================================
   12/12/2026 — TUÂN THỦ CHẤM CÔNG DỰ ÁN · ĐỢT 2: NHẮC LEO THANG (bản tư vấn DOCUMENTS/ChamCong/TuVan_NhacNho_DongVien_QuanLyChamCong_12-12.md mục 5)
   Chỉ THÊM chuông mới — không đổi chuông nhắc người phụ trách (sp_CL_ThieuCCDuAn_GuiNhac), không đổi trừ điểm.
   - Bậc 0 (đã có): người phụ trách chính nhận chuông «ngày làm việc trước chưa chấm công».
   - Bậc 1: dự án thiếu chấm công ≥ Bac1Ngay (mặc định 2) NGÀY LÀM VIỆC LIÊN TIẾP tính đến ngày làm việc liền trước
            → QUẢN LÝ TRỰC TIẾP của người phụ trách (dbo.fn_QCV_NguoiDuyetMacDinh) một chuông tổng hợp / ngày.
   - Bậc 2: thiếu ≥ Bac2Ngay (mặc định 5) ngày liên tiếp, HOẶC hôm nay nằm trong CuoiThangNgay (mặc định 3) ngày làm việc cuối tháng
            mà tháng này còn ≥ Bac1Ngay ngày thiếu → CEO (dbo.fn_HT_LaCeo) một chuông tổng hợp / ngày.
   - Ngày thiếu = dbo.fn_CL_ThieuCCDuAn_Ngay (cùng nguồn trừ điểm: đã tính từ ngày giao, người chính, uỷ quyền, ngày nghỉ dự án, lễ).
   - Chỉ chạy ngày làm việc sau 8:00. Chống trùng Khoa 'LTCC1|yyyymmdd' / 'LTCC2|yyyymmdd' mỗi người nhận; chuông leo thang cũ chưa đọc tự ẩn.
   - Tắt / chỉnh: HT_CAUHINH_CHUNG CC_DUAN_TUANTHU "Nhac": {"LeoThang": false, "Bac1Ngay": 2, "Bac2Ngay": 5, "CuoiThangNgay": 3}
     (Cấu hình chung › Tuân thủ chấm công dự án). Thiếu khoá = bật với mặc định trên.
   - Gọi từ CORE/REPONSITORY/DUAN/NhacVanHanh.cs (mỗi 30 phút, chờ deploy BE). Chỉ nhắc, không trừ điểm ai.
   Cần sau tuanthu_quanly_chamcong_12-12.sql. Phục hồi: DROP PROCEDURE dbo.sp_CL_TuanThuCC_NhacLeoThang (không đổi đối tượng nào khác).
   Trạng thái: xem dòng cuối tệp.
   ===================================================================================================================== */
GO
CREATE OR ALTER PROCEDURE dbo.sp_CL_TuanThuCC_NhacLeoThang
    @iBayGio DATETIME = NULL,
    @iXemTruoc BIT = 0          -- 1 = chỉ trả danh sách sẽ gửi, không ghi
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @js NVARCHAR(MAX) = (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'CC_DUAN_TUANTHU');
    IF ISJSON(@js) = 0 SET @js = N'{}';
    IF ISNULL(TRY_CAST(JSON_VALUE(@js, '$.Nhac.LeoThang') AS BIT), 1) = 0 BEGIN SELECT 0 AS SoNhac; RETURN; END
    DECLARE @b1 INT = ISNULL(TRY_CAST(JSON_VALUE(@js, '$.Nhac.Bac1Ngay') AS INT), 2),
            @b2 INT = ISNULL(TRY_CAST(JSON_VALUE(@js, '$.Nhac.Bac2Ngay') AS INT), 5),
            @ct INT = ISNULL(TRY_CAST(JSON_VALUE(@js, '$.Nhac.CuoiThangNgay') AS INT), 3);
    IF @b1 < 1 SET @b1 = 1; IF @b2 < @b1 SET @b2 = @b1;
    DECLARE @bg DATETIME = ISNULL(@iBayGio, GETDATE());
    DECLARE @homNay DATE = CAST(@bg AS DATE);
    IF DATEPART(HOUR, @bg) < 8 OR EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(@homNay) WHERE HeSo = 0) BEGIN SELECT 0 AS SoNhac; RETURN; END

    -- ngày làm việc (lịch công ty) 40 ngày trước hôm nay, rn = 1 là ngày làm việc liền trước
    DECLARE @tu DATE = DATEADD(DAY, -40, @homNay), @d DATE;
    CREATE TABLE #lv (Ngay DATE PRIMARY KEY, rn INT);
    SET @d = DATEADD(DAY, -1, @homNay);
    WHILE @d >= @tu
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(@d) WHERE HeSo = 0) INSERT INTO #lv (Ngay) VALUES (@d);
        SET @d = DATEADD(DAY, -1, @d);
    END
    ;WITH x AS (SELECT Ngay, ROW_NUMBER() OVER (ORDER BY Ngay DESC) r FROM #lv) UPDATE l SET rn = x.r FROM #lv l JOIN x ON x.Ngay = l.Ngay;
    DECLARE @ngay DATE = (SELECT Ngay FROM #lv WHERE rn = 1);
    IF @ngay IS NULL BEGIN SELECT 0 AS SoNhac; RETURN; END
    -- hôm nay thuộc @ct ngày làm việc cuối tháng?
    DECLARE @cuoiThang BIT = 0, @soCon INT = 0;
    SET @d = @homNay;
    WHILE @d <= EOMONTH(@homNay)
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(@d) WHERE HeSo = 0) SET @soCon += 1;
        SET @d = DATEADD(DAY, 1, @d);
    END
    IF @soCon <= @ct SET @cuoiThang = 1;

    SELECT DISTINCT f.DuAnId, f.TaiKhoanId, f.Ngay INTO #t FROM dbo.fn_CL_ThieuCCDuAn_Ngay(@tu, @ngay) f;
    IF NOT EXISTS (SELECT 1 FROM #t WHERE Ngay = @ngay) AND @cuoiThang = 0 BEGIN SELECT 0 AS SoNhac; RETURN; END
    -- chuỗi liên tiếp đến @ngay (ngày làm việc), số ngày thiếu trong tháng của @ngay
    SELECT p.DuAnId, p.TaiKhoanId,
           ISNULL((SELECT MIN(l.rn) FROM #lv l WHERE NOT EXISTS (SELECT 1 FROM #t t WHERE t.DuAnId = p.DuAnId AND t.TaiKhoanId = p.TaiKhoanId AND t.Ngay = l.Ngay)),
                  (SELECT MAX(rn) + 1 FROM #lv)) - 1 AS Chuoi,
           (SELECT COUNT(*) FROM #t t WHERE t.DuAnId = p.DuAnId AND t.TaiKhoanId = p.TaiKhoanId AND t.Ngay >= DATEFROMPARTS(YEAR(@homNay), MONTH(@homNay), 1)) AS ThieuThang
    INTO #c
    FROM (SELECT DISTINCT DuAnId, TaiKhoanId FROM #t) p;
    -- bậc: 1 = quản lý trực tiếp, 2 = ceo
    SELECT c.*, CASE WHEN c.Chuoi >= @b2 OR (@cuoiThang = 1 AND c.ThieuThang >= @b1) THEN 2 WHEN c.Chuoi >= @b1 THEN 1 ELSE 0 END AS Bac,
           dbo.fn_QCV_NguoiDuyetMacDinh(c.TaiKhoanId) AS QL
    INTO #b FROM #c c;
    DELETE FROM #b WHERE Bac = 0;
    IF NOT EXISTS (SELECT 1 FROM #b) BEGIN SELECT 0 AS SoNhac; RETURN; END

    -- người nhận: bậc ≥ 1 → quản lý trực tiếp (khác chính người đó); bậc 2 → mọi tài khoản ceo
    CREATE TABLE #n (Nhan UNIQUEIDENTIFIER, Cap TINYINT, DuAnId UNIQUEIDENTIFIER, TaiKhoanId UNIQUEIDENTIFIER, Chuoi INT, ThieuThang INT);
    INSERT INTO #n SELECT b.QL, 1, b.DuAnId, b.TaiKhoanId, b.Chuoi, b.ThieuThang FROM #b b WHERE b.QL IS NOT NULL AND b.QL <> b.TaiKhoanId;
    INSERT INTO #n SELECT a.Id, 2, b.DuAnId, b.TaiKhoanId, b.Chuoi, b.ThieuThang FROM #b b
        CROSS JOIN dbo.TAIKHOAN a WHERE b.Bac = 2 AND ISNULL(a.IsDeleted, 0) = 0 AND dbo.fn_HT_LaCeo(a.UserName) = 1 AND a.Id <> b.TaiKhoanId;
    DELETE n FROM #n n JOIN dbo.TAIKHOAN a ON a.Id = n.Nhan WHERE ISNULL(a.IsDeleted, 0) = 1 OR ISNULL(a.IsActived, 1) = 0;
    -- đã gửi hôm nay (theo cấp)
    DELETE n FROM #n n WHERE EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC x WHERE x.UserId = n.Nhan AND x.LoaiNhac = 'NHAC'
        AND x.NguoiTao = N'he-thong:leothang-cc' AND x.NgayNhac >= DATEADD(DAY, -3, @homNay)
        AND JSON_VALUE(x.NoiDung, '$.Khoa') = N'LTCC' + CAST(n.Cap AS NVARCHAR(1)) + N'|' + CONVERT(VARCHAR(8), @homNay, 112));

    SELECT n.Nhan, n.Cap, COUNT(*) SoDA, MAX(n.Chuoi) ChuoiMax,
           STRING_AGG(CAST(LTRIM(RTRIM(ISNULL(a.HoLot, N'') + N' ' + ISNULL(a.Ten, N''))) + N' — ' + d.MaDuAn
                      + N' (' + CASE WHEN n.Chuoi > 0 THEN CAST(n.Chuoi AS NVARCHAR(10)) + N' ngày liên tiếp' ELSE CAST(n.ThieuThang AS NVARCHAR(10)) + N' ngày trong tháng' END + N')' AS NVARCHAR(MAX)), N'; ')
               WITHIN GROUP (ORDER BY n.Chuoi DESC, d.MaDuAn) Ds
    INTO #g
    FROM #n n JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = n.DuAnId JOIN dbo.TAIKHOAN a ON a.Id = n.TaiKhoanId
    GROUP BY n.Nhan, n.Cap;

    IF @iXemTruoc = 1
    BEGIN
        SELECT a.UserName AS NguoiNhan, g.Cap, g.SoDA, g.ChuoiMax, g.Ds FROM #g g JOIN dbo.TAIKHOAN a ON a.Id = g.Nhan ORDER BY g.Cap DESC, a.UserName;
        RETURN;
    END
    IF NOT EXISTS (SELECT 1 FROM #g) BEGIN SELECT 0 AS SoNhac; RETURN; END

    BEGIN TRAN;
    UPDATE x SET DaAn = 1 FROM dbo.DUAN_THONGBAO_NHACVIEC x JOIN #g g ON g.Nhan = x.UserId
    WHERE x.LoaiNhac = 'NHAC' AND x.NguoiTao = N'he-thong:leothang-cc' AND ISNULL(x.DaAn, 0) = 0 AND ISNULL(x.DaDoc, 0) = 0
      AND JSON_VALUE(x.NoiDung, '$.Kieu') = 'LEOTHANG' + CAST(g.Cap AS VARCHAR(1));
    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
    SELECT NEWID(), '00000000-0000-0000-0000-000000000000', g.Nhan, 'NHAC',
           LEFT(CASE WHEN g.Cap = 2 THEN N'Chấm công dự án thiếu kéo dài: ' ELSE N'Cấp dưới chưa chấm công dự án: ' END
                + CAST(g.SoDA AS NVARCHAR(10)) + N' dự án', 300),
           (SELECT Nd = CASE WHEN g.Cap = 2
                        THEN N'Các dự án sau thiếu chấm công kéo dài' + CASE WHEN @cuoiThang = 1 THEN N' / còn thiếu cuối tháng' ELSE N'' END + N': ' + g.Ds
                             + N'. Người phụ trách chính và quản lý trực tiếp đã được nhắc.'
                        ELSE N'Người bạn quản lý chưa chấm công dự án nhiều ngày: ' + g.Ds
                             + N'. Nhắc họ điểm danh / ghi công bù, hoặc khai «Ngày nghỉ dự án» nếu dự án nghỉ.' END
                        + N' Chuông này chỉ để nhắc, không trừ điểm của bạn.',
                   Kieu = 'LEOTHANG' + CAST(g.Cap AS VARCHAR(1)), Khoa = N'LTCC' + CAST(g.Cap AS NVARCHAR(1)) + N'|' + CONVERT(VARCHAR(8), @homNay, 112),
                   Ngay = CONVERT(VARCHAR(10), @ngay, 23) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
           N'/ThongTinNhanSu/DiemDanhGia?tab=ccda', CASE WHEN g.Cap = 2 THEN 'bad' ELSE 'warn' END, 0, 0, @bg, N'he-thong:leothang-cc', GETDATE()
    FROM #g g;
    DECLARE @so INT = @@ROWCOUNT;
    COMMIT;
    SELECT @so AS SoNhac;
END
GO

/* Đã chạy DEV 12/12/2026 (md5 B48B36F7; DEV không có người quản lý thật → 0 chuông). Xem trước PROD CHỈ ĐỌC (thủ tục tạm #lt, @iXemTruoc=1): 14/12 → hienltt (quản lý trực tiếp caotvt) 1 chuông bậc 1 (26.clsh.bhh, 26.clshubtg 2 ngày liên tiếp); 29/12 cuối tháng → thêm ceo bậc 2; 25/11, 28/11, 03/12 → 0.
   PROD QUANLYDUAN_2024 ✓ 12/12/2026 (chủ dự án «Chạy PROD»), md5 B48B36F7 = DEV; xem trước 14/12 trên SP thật = như trên. */
