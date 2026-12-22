/* =====================================================================================================================
   CHUÔNG NHẮC NGƯỜI QUẢN LÝ CHẤM CÔNG DỰ ÁN THIẾU CHẤM CÔNG (11/12/2026) — bản 2 «nhắc thông minh» (11/12 khuya)
   Bổ sung cho thieu_cc_duan_tru_diem_11-12.sql (cần chạy trước).
   Chủ dự án: «thông báo cho người quản lý những dự án bị trừ điểm kpi hàng ngày cho đến khi cập nhật đầy đủ» → «chọn cách thông báo thông minh,
   không nhất thiết hàng ngày, tránh nhận nhiều thông báo». Cách làm:
   - MỘT chuông / người: chuông mới thay chuông cũ chưa đọc (cũ → DaAn = 1), không bao giờ chồng nhiều chuông.
   - Nội dung là BẢN TỔNG HỢP còn thiếu (tháng này + tháng trước đến hết ngày «ThangTruocDenNgay»): từng dự án — số ngày thiếu, ngày gần nhất, ⚠ chưa khai mốc;
     điểm tạm trừ tháng (dbo.fn_CL_ThieuCCDuAn_Thang, đã áp trần) hoặc «lần đầu trong năm — chỉ nhắc».
   - Nhịp gửi (T2–T6 không lễ, sau 8:00; NhacVanHanh.cs gọi mỗi 30 phút, mỗi ngày tối đa 1 chuông nhờ Khoa):
       * lần đầu có thiếu (chưa có chuông nào trong 30 ngày) → gửi ngay;
       * còn thiếu → nhắc lại cách «CachNgay» ngày làm việc (mặc định 3; tháng «chỉ nhắc» cách 5);
       * «NgayCuoiThang» ngày làm việc cuối tháng (mặc định 3) → nhắc mỗi ngày vì sắp tính điểm tháng;
       * số ngày thiếu TĂNG so với chuông trước KHÔNG tự gửi thêm (gộp vào lần nhắc kế tiếp).
   - Bổ sung đủ (không còn ngày thiếu) → chuông chưa đọc tự ẩn, không gửi gì thêm.
   - Chống trùng: Khoa 'TCDA|<TaiKhoanId>|<yyyymmdd hôm nay>' (LoaiNhac NHAC, NguoiTao he-thong:nhac-tcda).
   - Cấu hình: HT_CAUHINH_CHUNG Khoa 'CL_NHAC_THIEUCC_DUAN' GiaTri '{"Bat":true,"CachNgay":3,"CachNgayChiNhac":5,"NgayCuoiThang":3,"ThangTruocDenNgay":5}'.
   Gọi bởi CORE/REPONSITORY/DUAN/NhacVanHanh.cs (mỗi 30 phút; SP chưa có thì bỏ qua). Chạy được nhiều lần.
   Thử: giả lập 11–31/12 trên dữ liệu PROD (bảng tạm, không ghi): 8 người, mỗi người 6–7 chuông/3 tuần, luôn chỉ 1 chuông hiện; hoadt (chỉ thiếu T11) không nhận sau ngày 05.
   Trạng thái: bản 1 DEV + PROD ✓ 11/12. Bản 2: DEV + PROD ✓ 11/12 khuya (md5 81F902DA khớp; sao lưu bản 1 PROD: _saoluu_sp_CL_ThieuCCDuAn_GuiNhac_QUANLYDUAN_2024_truoc_thongminh_11-12.sql). (Khối chú thích tách GO riêng → sửa dòng này không đổi md5.)
   ===================================================================================================================== */
GO
CREATE OR ALTER PROCEDURE dbo.sp_CL_ThieuCCDuAn_GuiNhac
    @iBayGio DATETIME = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ch NVARCHAR(MAX) = (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'CL_NHAC_THIEUCC_DUAN');
    IF ISNULL(TRY_CAST(JSON_VALUE(@ch, '$.Bat') AS BIT), 1) = 0 RETURN;
    DECLARE @cach INT = ISNULL(TRY_CAST(JSON_VALUE(@ch, '$.CachNgay') AS INT), 3),
            @cachNhac INT = ISNULL(TRY_CAST(JSON_VALUE(@ch, '$.CachNgayChiNhac') AS INT), 5),
            @cuoiTh INT = ISNULL(TRY_CAST(JSON_VALUE(@ch, '$.NgayCuoiThang') AS INT), 3),
            @thTruoc INT = ISNULL(TRY_CAST(JSON_VALUE(@ch, '$.ThangTruocDenNgay') AS INT), 5);
    DECLARE @bg DATETIME = ISNULL(@iBayGio, GETDATE());
    DECLARE @homNay DATE = CAST(@bg AS DATE);
    IF DATEPART(HOUR, @bg) < 8 OR EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(@homNay) WHERE HeSo = 0) RETURN;   -- T7 / CN / lễ: không nhắc

    -- ngày làm việc trong khoảng (theo lịch công ty)
    DECLARE @lich TABLE (Ngay DATE PRIMARY KEY);
    DECLARE @dTu DATE = DATEADD(DAY, -45, @homNay), @dDen DATE = EOMONTH(@homNay), @d DATE;
    SET @d = @dTu;
    WHILE @d <= @dDen
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(@d) WHERE HeSo = 0) INSERT @lich VALUES (@d);
        SET @d = DATEADD(DAY, 1, @d);
    END
    DECLARE @ngayTruoc DATE = (SELECT MAX(Ngay) FROM @lich WHERE Ngay < @homNay);
    DECLARE @conLai INT = (SELECT COUNT(*) FROM @lich WHERE Ngay >= @homNay);              -- kể cả hôm nay
    DECLARE @cuoiThang BIT = CASE WHEN @conLai <= @cuoiTh THEN 1 ELSE 0 END;
    DECLARE @dauThang DATE = DATEFROMPARTS(YEAR(@homNay), MONTH(@homNay), 1);
    DECLARE @tu DATE = CASE WHEN DAY(@homNay) <= @thTruoc THEN DATEADD(MONTH, -1, @dauThang) ELSE @dauThang END;
    DECLARE @tuQC DATE = (SELECT TOP 1 TuNgay FROM dbo.fn_CL_ThieuCCDuAn_MucTru(@homNay));
    IF @tu < ISNULL(@tuQC, '20260101') SET @tu = ISNULL(@tuQC, '20260101');
    IF @ngayTruoc IS NULL OR @ngayTruoc < @tu RETURN;

    -- ngày còn thiếu
    SELECT f.TaiKhoanId, f.DuAnId, f.Ngay, f.DungMocDA, d.MaDuAn
    INTO #t
    FROM dbo.fn_CL_ThieuCCDuAn_Ngay(@tu, @ngayTruoc) f JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = f.DuAnId
    JOIN dbo.TAIKHOAN a ON a.Id = f.TaiKhoanId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1;

    -- chuông cũ còn hiện của loại này
    SELECT b.Id, b.UserId, b.NgayNhac, b.DaDoc INTO #cu FROM dbo.DUAN_THONGBAO_NHACVIEC b
    WHERE b.LoaiNhac = 'NHAC' AND b.NguoiTao = N'he-thong:nhac-tcda' AND ISNULL(b.DaAn, 0) = 0;

    -- đã đủ → ẩn chuông cũ chưa đọc
    UPDATE b SET DaAn = 1 FROM dbo.DUAN_THONGBAO_NHACVIEC b JOIN #cu c ON c.Id = b.Id
    WHERE ISNULL(c.DaDoc, 0) = 0 AND NOT EXISTS (SELECT 1 FROM #t t WHERE t.TaiKhoanId = c.UserId);
    IF NOT EXISTS (SELECT 1 FROM #t) BEGIN SELECT 0 AS SoNhac; RETURN; END

    -- theo người × dự án
    SELECT t.TaiKhoanId, t.MaDuAn, COUNT(*) SoNgay, MAX(t.Ngay) GanNhat, MAX(CAST(t.DungMocDA AS INT)) MocDA
    INTO #da FROM #t t GROUP BY t.TaiKhoanId, t.MaDuAn;
    -- tạm trừ tháng này / tháng trước (đã áp trần, «lần đầu» = chỉ nhắc)
    SELECT TaiKhoanId, SUM(CASE WHEN Th = 0 THEN DiemTru END) TruNay, SUM(CASE WHEN Th = 1 THEN DiemTru END) TruTruoc,
           MAX(CASE WHEN Th = 0 THEN CAST(LanDau AS INT) END) LanDauNay
    INTO #tru FROM (
        SELECT TaiKhoanId, DiemTru, LanDau, 0 Th FROM dbo.fn_CL_ThieuCCDuAn_Thang(YEAR(@homNay), MONTH(@homNay))
        UNION ALL
        SELECT TaiKhoanId, DiemTru, LanDau, 1 FROM dbo.fn_CL_ThieuCCDuAn_Thang(YEAR(DATEADD(MONTH, -1, @homNay)), MONTH(DATEADD(MONTH, -1, @homNay))) WHERE @tu < @dauThang) x
    GROUP BY TaiKhoanId;

    SELECT n.TaiKhoanId, n.SoNgay, n.SoDA, n.MocDA, n.Ds, ISNULL(r.TruNay, 0) TruNay, ISNULL(r.TruTruoc, 0) TruTruoc, ISNULL(r.LanDauNay, 0) LanDau,
           Khoa = N'TCDA|' + CAST(n.TaiKhoanId AS VARCHAR(36)) + N'|' + CONVERT(VARCHAR(8), @homNay, 112),
           Lan = (SELECT MAX(c.NgayNhac) FROM #cu c WHERE c.UserId = n.TaiKhoanId),
           LanBatKy = (SELECT MAX(b.NgayNhac) FROM dbo.DUAN_THONGBAO_NHACVIEC b WHERE b.UserId = n.TaiKhoanId AND b.LoaiNhac = 'NHAC'
                       AND b.NguoiTao = N'he-thong:nhac-tcda' AND b.NgayNhac >= DATEADD(DAY, -30, @homNay))
    INTO #nd FROM (
        SELECT TaiKhoanId, SUM(SoNgay) SoNgay, COUNT(*) SoDA, MAX(MocDA) MocDA,
               STRING_AGG(CAST(MaDuAn AS NVARCHAR(MAX)) + N' ' + CAST(SoNgay AS NVARCHAR(10)) + N' ngày (gần nhất ' + CONVERT(VARCHAR(5), GanNhat, 103) + N')'
                          + CASE WHEN MocDA = 1 THEN N' ⚠' ELSE N'' END, N'; ') WITHIN GROUP (ORDER BY SoNgay DESC, MaDuAn) Ds
        FROM #da GROUP BY TaiKhoanId) n
    LEFT JOIN #tru r ON r.TaiKhoanId = n.TaiKhoanId;

    -- nhịp gửi: lần đầu · cuối tháng mỗi ngày · còn lại cách N ngày làm việc kể từ chuông trước
    DELETE n FROM #nd n
    WHERE n.LanBatKy IS NOT NULL AND @cuoiThang = 0
      AND (SELECT COUNT(*) FROM @lich l WHERE l.Ngay > CAST(n.LanBatKy AS DATE) AND l.Ngay <= @homNay)
          < CASE WHEN n.LanDau = 1 AND n.TruTruoc = 0 THEN @cachNhac ELSE @cach END;
    DELETE n FROM #nd n WHERE EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC b WHERE b.UserId = n.TaiKhoanId AND b.LoaiNhac = 'NHAC'
                      AND b.NguoiTao = N'he-thong:nhac-tcda' AND b.NgayNhac >= @homNay AND JSON_VALUE(b.NoiDung, '$.Khoa') = n.Khoa);
    IF NOT EXISTS (SELECT 1 FROM #nd) BEGIN SELECT 0 AS SoNhac; RETURN; END

    BEGIN TRAN;
    -- một chuông / người: ẩn chuông cũ còn hiện
    UPDATE b SET DaAn = 1 FROM dbo.DUAN_THONGBAO_NHACVIEC b JOIN #cu c ON c.Id = b.Id JOIN #nd n ON n.TaiKhoanId = c.UserId;
    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
    SELECT NEWID(), '00000000-0000-0000-0000-000000000000', n.TaiKhoanId, 'NHAC',
           LEFT(N'Còn ' + CAST(n.SoNgay AS NVARCHAR(10)) + N' ngày thiếu chấm công · ' + CAST(n.SoDA AS NVARCHAR(10)) + N' dự án'
                + CASE WHEN n.TruNay > 0 THEN N' · tạm trừ ' + FORMAT(n.TruNay, N'0.##') + N' điểm T' + CAST(MONTH(@homNay) AS NVARCHAR(2))
                       WHEN n.LanDau = 1 THEN N' · chỉ nhắc' ELSE N'' END
                + CASE WHEN @cuoiThang = 1 THEN N' · sắp hết tháng' ELSE N'' END, 300),
           (SELECT Nd = N'Dự án bạn quản lý chấm công còn ngày không có chấm công (đến ' + CONVERT(VARCHAR(10), @ngayTruoc, 103) + N'): ' + n.Ds + N'. '
                        + CASE WHEN n.TruNay > 0 THEN N'Đang tạm trừ ' + FORMAT(n.TruNay, N'0.##') + N' điểm tháng ' + CAST(MONTH(@homNay) AS NVARCHAR(2)) + N'. '
                               WHEN n.LanDau = 1 THEN N'Tháng đầu tiên trong năm có ngày thiếu — chỉ nhắc, chưa trừ điểm. ' ELSE N'' END
                        + CASE WHEN n.TruTruoc > 0 THEN N'Tháng trước đang tạm trừ ' + FORMAT(n.TruTruoc, N'0.##') + N' điểm — bổ sung trước ngày ' + CAST(@thTruoc AS NVARCHAR(2)) + N' để được tính lại. ' ELSE N'' END
                        + N'Có người đi làm: điểm danh / ghi công bù; dự án nghỉ: khai «Ngày nghỉ dự án»'
                        + CASE WHEN n.MocDA = 1 THEN N'; ⚠ chưa khai mốc chấm công — khai ở «Mốc chấm công».' ELSE N'.' END
                        + N' Bổ sung đủ thì thông báo tự tắt; còn thiếu sẽ nhắc lại sau ' + CAST(@cach AS NVARCHAR(3)) + N' ngày làm việc (mỗi ngày trong '
                        + CAST(@cuoiTh AS NVARCHAR(3)) + N' ngày làm việc cuối tháng).',
                   Kieu = 'TONGHOP', Khoa = n.Khoa, SoNgay = n.SoNgay, Gui = CONVERT(VARCHAR(19), @bg, 120)
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
           N'/ThongTinNhanSu/DiemDanhGia?tab=ccda',
           CASE WHEN n.TruNay > 0 OR n.TruTruoc > 0 OR @cuoiThang = 1 THEN 'bad' ELSE 'warn' END, 0, 0, @bg, N'he-thong:nhac-tcda', GETDATE()
    FROM #nd n;
    DECLARE @so INT = @@ROWCOUNT;
    COMMIT;
    SELECT @so AS SoNhac;
END
GO
