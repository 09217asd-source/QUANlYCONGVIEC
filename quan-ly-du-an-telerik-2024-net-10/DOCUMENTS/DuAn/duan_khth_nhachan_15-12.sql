/* duan_khth_nhachan_15-12.sql — Cập nhật dự án › 03. Kế hoạch thực hiện: NHẮC HẠN CÔNG VIỆC CHO NGƯỜI PHỤ TRÁCH
   Chủ dự án 15/12 «làm tiếp tab Kế hoạch» (nguyên tắc «quan trọng thì nhắc»; như Asana / MS Project «due date reminder»).
   - sp_DUAN_KHTH_NhacHan (job NhacVanHanh 30′, ngày T2–T6 từ GioGui giờ của «Nhắc bổ sung»):
       * người phụ trách (DUAN_KHTH_PHUTRACH) — MỘT chuông / người / ngày gộp mọi dự án: việc bắt đầu ngày mai, còn ≤ TruocNgay ngày đến hạn,
         đã quá hạn (mỗi ngày đến khi xong / dời ngày);
       * chủ trì dự án — MỘT chuông / người / ngày: việc của người khác quá hạn ≥ LenChuTriNgay ngày.
     «Xong» = % tự khai mới nhất ≥ 100 (DUAN_KHTH_TIENDO) hoặc sản lượng chấm công ≥ khối lượng (cùng cách tab Kế hoạch tính).
     Bỏ dự án đã xoá / kết thúc (TrangThaiDuAnId 6). Link /QuanLyDuAn/Index?sua=<dự án>&kh=1 (mở tab Kế hoạch, lọc việc của mình).
   - Cấu hình: Cấu hình chung › «Nhắc bổ sung» › dòng «Hạn công việc trong kế hoạch dự án» = khoá NHAC_BOSUNG.HanViecKH {Bat, TruocNgay 2, LenChuTriNgay 3}
     (thiếu khoá = bật, số mặc định; đọc bằng fn_HT_NhacBoSung_So sẵn có).
   Idempotent. Đã chạy: DEV ✓ 15/12 (md5 3A6EEC16…, thử ngày giả lập + đã dọn) · PROD ✓ 15/12 (chủ dự án «Chạy PROD», md5 khớp DEV). Không đổi dữ liệu nghiệp vụ (chỉ thêm chuông, chống trùng theo Khoa / ngày).
   Phục hồi: DROP PROCEDURE dbo.sp_DUAN_KHTH_NhacHan; xoá chuông: DELETE DUAN_THONGBAO_NHACVIEC WHERE NguoiTao = N'he-thong:nhacbs-khth-hanviec'.
*/
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_KHTH_NhacHan
    @iBayGio DATETIME = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF dbo.fn_HT_NhacBoSung_So('$.HanViecKH.Bat', 1) = 0 RETURN;
    DECLARE @bg DATETIME = ISNULL(@iBayGio, GETDATE());
    IF DATEPART(HOUR, @bg) < dbo.fn_HT_NhacBoSung_So('$.GioGui', 8) RETURN;
    IF (DATEPART(WEEKDAY, @bg) + @@DATEFIRST - 2) % 7 >= 5 RETURN;   -- T7, CN không nhắc
    DECLARE @ngay DATE = CAST(@bg AS DATE), @d8 CHAR(8) = CONVERT(CHAR(8), @bg, 112),
            @truoc INT = dbo.fn_HT_NhacBoSung_So('$.HanViecKH.TruocNgay', 2),
            @lenCt INT = dbo.fn_HT_NhacBoSung_So('$.HanViecKH.LenChuTriNgay', 3);

    -- việc có người phụ trách, cửa sổ thời gian đáng nhắc
    -- ngày kết thúc trống thì tính như màn hình: bắt đầu + ⌈khối lượng ÷ (năng suất × nhân sự)⌉ − 1 (ngày lịch; màn hình theo lịch làm việc nên có thể lệch vài ngày)
    SELECT p.DuAnId, p.DongId, p.TaiKhoanId, k.TenGoi, k.CongViecId, k.KhoiLuong,
           TuNgay = CAST(k.TuNgay AS DATE),
           DenNgay = COALESCE(CAST(k.DenNgay AS DATE),
                     CASE WHEN k.TuNgay IS NOT NULL AND k.KhoiLuong > 0 AND k.NangSuat > 0 AND k.NhanSu > 0
                          THEN DATEADD(DAY, CAST(CEILING(k.KhoiLuong / (k.NangSuat * k.NhanSu)) AS INT) - 1, CAST(k.TuNgay AS DATE)) END),
           da.MaDuAn, da.TenDuAn, da.NguoiChuTriId
    INTO #v0
    FROM dbo.DUAN_KHTH_PHUTRACH p
    JOIN dbo.DUAN_KEHOACH_THUCHIEN k ON k.Id = p.DongId AND k.DuAnId = p.DuAnId AND k.ChaId IS NOT NULL
    JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = p.DuAnId AND ISNULL(da.IsDeleted, 0) = 0 AND ISNULL(da.TrangThaiDuAnId, 0) <> 6
    JOIN dbo.TAIKHOAN a ON a.Id = p.TaiKhoanId AND ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 1) = 1;
    SELECT * INTO #v FROM #v0
    WHERE DenNgay IS NOT NULL
      AND (DenNgay <= DATEADD(DAY, @truoc, @ngay) OR TuNgay = DATEADD(DAY, 1, @ngay))
      AND DenNgay >= DATEADD(DAY, -90, @ngay);   -- quá 90 ngày coi như bỏ quên — không nhắc mãi
    IF NOT EXISTS (SELECT 1 FROM #v) RETURN;

    -- bỏ việc đã xong: % tự khai ≥ 100 hoặc sản lượng chấm công ≥ khối lượng
    DELETE v FROM #v v
    WHERE ISNULL((SELECT TOP 1 t.PhanTram FROM dbo.DUAN_KHTH_TIENDO t WHERE t.DuAnId = v.DuAnId AND t.DongId = v.DongId ORDER BY t.Ngay DESC), 0) >= 100
       OR (ISNULL(v.KhoiLuong, 0) > 0 AND v.CongViecId IS NOT NULL AND
           (SELECT SUM(ISNULL(cv.KLuong, 0) + ISNULL(cv.OT_KLuong, 0))
            FROM dbo.CHAMCONGNHANSUCHINHLY c JOIN dbo.CHAMCONGNHANSUCHINHLY_CONGVIEC cv ON cv.ChamCongId = c.Id AND ISNULL(cv.IsDeleted, 0) = 0
            WHERE c.DuAnId = v.DuAnId AND ISNULL(c.IsDeleted, 0) = 0 AND cv.CongViecId = v.CongViecId) >= v.KhoiLuong);
    IF NOT EXISTS (SELECT 1 FROM #v) RETURN;

    ALTER TABLE #v ADD Loai TINYINT NULL, SoNgay INT NULL;   -- 1 quá hạn · 2 sắp đến hạn · 3 bắt đầu ngày mai
    UPDATE #v SET Loai = CASE WHEN DenNgay < @ngay THEN 1 WHEN DenNgay <= DATEADD(DAY, @truoc, @ngay) THEN 2 ELSE 3 END,
                  SoNgay = CASE WHEN DenNgay < @ngay THEN DATEDIFF(DAY, DenNgay, @ngay) ELSE DATEDIFF(DAY, @ngay, DenNgay) END;

    CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(MAX), Url NVARCHAR(1000), MucDo VARCHAR(20), Khoa NVARCHAR(300));

    -- 1) người phụ trách: một chuông / ngày; link về dự án có việc gấp nhất
    INSERT #NhacGui (UserId, TieuDe, Nd, Url, MucDo, Khoa)
    SELECT g.TaiKhoanId,
           CONCAT(N'Việc kế hoạch của bạn: ',
                  NULLIF(CONCAT(SUM(CASE WHEN g.Loai = 1 THEN 1 ELSE 0 END), N' quá hạn'), N'0 quá hạn'),
                  CASE WHEN SUM(CASE WHEN g.Loai = 1 THEN 1 ELSE 0 END) > 0 AND SUM(CASE WHEN g.Loai = 2 THEN 1 ELSE 0 END) > 0 THEN N' · ' ELSE N'' END,
                  NULLIF(CONCAT(SUM(CASE WHEN g.Loai = 2 THEN 1 ELSE 0 END), N' sắp đến hạn'), N'0 sắp đến hạn'),
                  CASE WHEN SUM(CASE WHEN g.Loai IN (1, 2) THEN 1 ELSE 0 END) > 0 AND SUM(CASE WHEN g.Loai = 3 THEN 1 ELSE 0 END) > 0 THEN N' · ' ELSE N'' END,
                  NULLIF(CONCAT(SUM(CASE WHEN g.Loai = 3 THEN 1 ELSE 0 END), N' bắt đầu ngày mai'), N'0 bắt đầu ngày mai')),
           STRING_AGG(CAST(CONCAT(
                  CASE g.Loai WHEN 1 THEN N'⚠ Quá hạn ' + CAST(g.SoNgay AS NVARCHAR(10)) + N' ngày' WHEN 2 THEN CASE WHEN g.SoNgay = 0 THEN N'Hạn hôm nay' ELSE N'Còn ' + CAST(g.SoNgay AS NVARCHAR(10)) + N' ngày' END ELSE N'Bắt đầu ngày mai' END,
                  N': «', g.TenGoi, N'» (', ISNULL(g.MaDuAn, N''), N', ', FORMAT(g.TuNgay, 'dd/MM'), N' – ', FORMAT(g.DenNgay, 'dd/MM/yyyy'), N')') AS NVARCHAR(MAX)), N'; ')
               WITHIN GROUP (ORDER BY g.Loai, g.DenNgay)
             + N'. Cập nhật % tiến độ hoặc dời ngày trong tab Kế hoạch thực hiện.',
           N'/QuanLyDuAn/Index?sua=' + LOWER(CAST(MIN(CASE WHEN g.UuTien = 1 THEN CAST(g.DuAnId AS VARCHAR(36)) END) AS VARCHAR(36))) + N'&kh=1',
           CASE WHEN SUM(CASE WHEN g.Loai = 1 THEN 1 ELSE 0 END) > 0 THEN 'bad' WHEN SUM(CASE WHEN g.Loai = 2 THEN 1 ELSE 0 END) > 0 THEN 'warn' ELSE 'info' END,
           N'KHTH_HAN|' + LOWER(CAST(g.TaiKhoanId AS VARCHAR(36))) + N'|' + @d8
    FROM (SELECT v.*, UuTien = ROW_NUMBER() OVER (PARTITION BY v.TaiKhoanId ORDER BY v.Loai, v.DenNgay)
          FROM #v v) g
    GROUP BY g.TaiKhoanId;

    -- 2) chủ trì: việc của người khác quá hạn ≥ @lenCt ngày, một chuông / dự án / ngày
    INSERT #NhacGui (UserId, TieuDe, Nd, Url, MucDo, Khoa)
    SELECT v.NguoiChuTriId,
           CONCAT(COUNT(*), N' việc trong kế hoạch quá hạn ≥ ', @lenCt, N' ngày — ', ISNULL(MAX(v.MaDuAn), N'dự án')),
           CONCAT(N'Dự án «', MAX(v.TenDuAn), N'»: ',
                  STRING_AGG(CAST(CONCAT(N'«', v.TenGoi, N'» — ', ISNULL(NULLIF(t.Ten, N''), t.UserName), N', quá ', v.SoNgay, N' ngày') AS NVARCHAR(MAX)), N'; ') WITHIN GROUP (ORDER BY v.SoNgay DESC),
                  N'. Người phụ trách đã được nhắc mỗi ngày.'),
           N'/QuanLyDuAn/Index?sua=' + LOWER(CAST(v.DuAnId AS VARCHAR(36))), 'bad',
           N'KHTH_HAN_CT|' + LOWER(CAST(v.DuAnId AS VARCHAR(36))) + N'|' + @d8
    FROM #v v JOIN dbo.TAIKHOAN t ON t.Id = v.TaiKhoanId
    JOIN dbo.TAIKHOAN ct ON ct.Id = v.NguoiChuTriId AND ISNULL(ct.IsDeleted, 0) = 0 AND ISNULL(ct.IsActived, 1) = 1
    WHERE v.Loai = 1 AND v.SoNgay >= @lenCt AND v.NguoiChuTriId IS NOT NULL AND v.NguoiChuTriId <> v.TaiKhoanId
    GROUP BY v.DuAnId, v.NguoiChuTriId;

    DECLARE @sc TABLE (n INT);
    INSERT @sc EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'khth-hanviec';
    DROP TABLE #NhacGui;
END
GO
