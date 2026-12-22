/* =====================================================================================================================
   12/12/2026 — CHUÔNG TỔNG HỢP CHO NGƯỜI THEO DÕI chấm công dự án (chủ dự án «Thêm chuông»: thaoltt88 / tramttb… giữ quyền quản lý
   chấm công ở nhiều dự án để NHẮC các quản lý khác — không phải người phụ trách chính nên không bị trừ, trước đây không nhận tin gì).
   - Ngày làm việc (lịch công ty), sau 8:00: mỗi người quản lý chấm công của dự án mà KHÔNG chịu trách nhiệm ngày đó (không phải người chính,
     không nhận uỷ quyền của người chính) nhận MỘT chuông: «Hôm qua chưa có chấm công: <dự án> (phụ trách chính: <tên>) …».
   - Chỉ nhắc, không trừ điểm ai. Ngày thiếu = dbo.fn_CL_ThieuCCDuAn_Ngay (cùng nguồn với trừ điểm), chỉ ngày làm việc liền trước.
   - Chống trùng: Khoa 'TDCC|<ngày thiếu yyyymmdd>' mỗi người; chuông theo dõi cũ chưa đọc của ngày trước tự ẩn khi có chuông mới.
   - Tắt: HT_CAUHINH_CHUNG CC_DUAN_TUANTHU "NhacTheoDoi": false (Cấu hình chung › Tuân thủ chấm công dự án). Thiếu khoá = bật.
   - Gọi từ CORE/REPONSITORY/DUAN/NhacVanHanh.cs (mỗi 30 phút, chờ deploy BE).
   Cần sau tuanthu_quanly_chamcong_12-12.sql. Phục hồi: DROP PROCEDURE dbo.sp_CL_TuanThuCC_NhacTheoDoi (không đổi đối tượng nào khác).
   Trạng thái: xem dòng cuối tệp.
   ===================================================================================================================== */
GO
CREATE OR ALTER PROCEDURE dbo.sp_CL_TuanThuCC_NhacTheoDoi
    @iBayGio DATETIME = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @js NVARCHAR(MAX) = (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'CC_DUAN_TUANTHU');
    IF ISNULL(TRY_CAST(JSON_VALUE(CASE WHEN ISJSON(@js) = 1 THEN @js END, '$.NhacTheoDoi') AS BIT), 1) = 0 BEGIN SELECT 0 AS SoNhac; RETURN; END
    DECLARE @bg DATETIME = ISNULL(@iBayGio, GETDATE());
    DECLARE @homNay DATE = CAST(@bg AS DATE);
    IF DATEPART(HOUR, @bg) < 8 OR EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(@homNay) WHERE HeSo = 0) BEGIN SELECT 0 AS SoNhac; RETURN; END
    -- ngày làm việc liền trước (tối đa lùi 10 ngày)
    DECLARE @ngay DATE = DATEADD(DAY, -1, @homNay), @i INT = 0;
    WHILE @i < 10 AND EXISTS (SELECT 1 FROM dbo.fn_CC_CongTy_LichNgay(@ngay) WHERE HeSo = 0) SELECT @ngay = DATEADD(DAY, -1, @ngay), @i += 1;
    DECLARE @Khoa NVARCHAR(40) = N'TDCC|' + CONVERT(VARCHAR(8), @ngay, 112);

    -- dự án thiếu chấm công ngày đó + người chịu trách nhiệm
    SELECT f.DuAnId, f.TaiKhoanId INTO #t FROM dbo.fn_CL_ThieuCCDuAn_Ngay(@ngay, @ngay) f;
    IF NOT EXISTS (SELECT 1 FROM #t) BEGIN SELECT 0 AS SoNhac; RETURN; END
    -- người theo dõi = người quản lý chấm công khác của dự án đó (không chịu trách nhiệm ngày đó), tài khoản còn hoạt động
    SELECT DISTINCT q.TaiKhoanId AS Nhan, q.DuAnId INTO #n
    FROM dbo.fn_CL_ThieuCCDuAn_QuanLy() q
    JOIN dbo.TAIKHOAN a ON a.Id = q.TaiKhoanId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1
    WHERE q.DuAnId IN (SELECT DuAnId FROM #t)
      AND NOT EXISTS (SELECT 1 FROM #t t WHERE t.DuAnId = q.DuAnId AND t.TaiKhoanId = q.TaiKhoanId)
      AND (q.HieuLucTu IS NULL OR @ngay >= q.HieuLucTu) AND (q.HetHan IS NULL OR @ngay <= q.HetHan);
    -- đã gửi cho ngày thiếu này
    DELETE n FROM #n n WHERE EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC b WHERE b.UserId = n.Nhan AND b.LoaiNhac = 'NHAC'
                          AND b.NguoiTao = N'he-thong:theodoi-cc' AND b.NgayNhac >= DATEADD(DAY, -14, @homNay) AND JSON_VALUE(b.NoiDung, '$.Khoa') = @Khoa);
    IF NOT EXISTS (SELECT 1 FROM #n) BEGIN SELECT 0 AS SoNhac; RETURN; END

    SELECT n.Nhan, COUNT(*) SoDA,
           STRING_AGG(CAST(d.MaDuAn AS NVARCHAR(MAX)) + N' (phụ trách chính: ' + ISNULL(c.Ten, N'?') + N')', N'; ') WITHIN GROUP (ORDER BY d.MaDuAn) Ds
    INTO #g
    FROM #n n JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = n.DuAnId
    OUTER APPLY (SELECT STRING_AGG(LTRIM(RTRIM(ISNULL(a.HoLot, N'') + N' ' + ISNULL(a.Ten, N''))), N', ') Ten
                 FROM #t t JOIN dbo.TAIKHOAN a ON a.Id = t.TaiKhoanId WHERE t.DuAnId = n.DuAnId) c
    GROUP BY n.Nhan;

    BEGIN TRAN;
    -- chuông theo dõi cũ chưa đọc → ẩn (mỗi người chỉ một chuông theo dõi còn hiện)
    UPDATE b SET DaAn = 1 FROM dbo.DUAN_THONGBAO_NHACVIEC b JOIN #g g ON g.Nhan = b.UserId
    WHERE b.LoaiNhac = 'NHAC' AND b.NguoiTao = N'he-thong:theodoi-cc' AND ISNULL(b.DaAn, 0) = 0 AND ISNULL(b.DaDoc, 0) = 0;
    INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
    SELECT NEWID(), '00000000-0000-0000-0000-000000000000', g.Nhan, 'NHAC',
           LEFT(N'Theo dõi chấm công: ' + CAST(g.SoDA AS NVARCHAR(10)) + N' dự án chưa chấm công ngày ' + CONVERT(VARCHAR(5), @ngay, 103), 300),
           (SELECT Nd = N'Ngày ' + CONVERT(VARCHAR(10), @ngay, 103) + N' các dự án sau chưa có chấm công: ' + g.Ds
                        + N'. Bạn đang theo dõi chấm công các dự án này — nhắc người phụ trách chính bổ sung (điểm danh / ghi công bù, hoặc khai «Ngày nghỉ dự án» nếu dự án nghỉ). '
                        + N'Chuông này chỉ để nhắc, không trừ điểm của bạn.',
                   Kieu = 'THEODOI', Khoa = @Khoa, Ngay = CONVERT(VARCHAR(10), @ngay, 23) FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
           N'/ThongTinNhanSu/DiemDanhGia?tab=ccda', 'warn', 0, 0, @bg, N'he-thong:theodoi-cc', GETDATE()
    FROM #g g;
    DECLARE @so INT = @@ROWCOUNT;
    COMMIT;
    SELECT @so AS SoNhac;
END
GO

/* Đã chạy DEV 12/12/2026 (md5 770DB2D2); thử trong giao dịch huỷ: trước 8h / thứ 7 / tắt cờ → 0, thiếu 10/12 → 1 chuông người theo dõi, chạy lại cùng ngày không trùng. Xem trước PROD (chỉ đọc) ngày 11/12: 2 dự án thiếu (26.clsh.bhh, 26.clshubtg, chính caotvt) → kimnta, sontc, thaoltt88, tramttb mỗi người 1 chuông.
   PROD QUANLYDUAN_2024 ✓ 12/12/2026 (chủ dự án «Chạy PROD»), md5 770DB2D2 = DEV. */
