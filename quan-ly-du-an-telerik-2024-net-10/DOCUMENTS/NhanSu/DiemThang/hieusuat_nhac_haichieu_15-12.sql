/* =====================================================================================================================
   hieusuat_nhac_haichieu_15-12.sql — nhắc kết quả & hiệu suất HAI CHIỀU (chủ dự án 15/12 «thường xuyên có sự nhắc nhở hai chiều: nhân viên, lãnh đạo»). Mốc HS-NHAC-1512.
   Chạy SAU hieusuat_theothoigian_15-12.sql (dùng sp_HR_HieuSuat @iLenh = 'bang' làm nguồn quyền).
   dbo.sp_HR_HieuSuat_GuiNhac (job NhacVanHanh 30′): mỗi tuần một lần, từ «Thứ» cấu hình (mặc định thứ Tư) sau GioGui, ngày làm việc:
     · NHÂN VIÊN  — một chuông: 7 ngày qua xong bao nhiêu việc, bao nhiêu giờ; việc quá hạn; điểm tháng trọn gần nhất so với bình quân 3 tháng trước đó.
     · LÃNH ĐẠO   — một chuông: trong những người mình được xem, ai có việc quá hạn, ai giảm / tăng điểm từ GiamDiem điểm. Danh sách lấy đúng bằng «bảng tổng hợp»
                    của chính người đó (đặt SESSION_CONTEXT UserId khi gọi) nên không lộ người đơn vị khác / ngoài phạm vi.
   Kênh chung sp_HT_Nhac_Gui (chống trùng theo tuần). Bật / tắt + thông số: Cấu hình chung › «Nhắc bổ sung» (NHAC_BOSUNG.HieuSuat: Bat, Thu 2–6, GiamDiem).
   Nhắc trực tiếp từng người dùng cửa sổ «Nhắc việc» sẵn có (người nhận trả lời ngay trên chuông), không có bảng mới.
   CHỈ ghi chuông DUAN_THONGBAO_NHACVIEC. ĐÃ CHẠY: DEV ✓ 15/12/2026 · PROD ✓ 15/12/2026
   PHỤC HỒI: DROP PROCEDURE dbo.sp_HR_HieuSuat_GuiNhac; DELETE dbo.DUAN_THONGBAO_NHACVIEC WHERE NguoiTao = N'he-thong:nhacbs-hieusuat';
   ===================================================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_HR_HieuSuat_GuiNhac
    @iBayGio datetime = NULL
AS
/* HS-NHAC-1512 (15/12/2026) — nhắc kết quả & hiệu suất hai chiều, xem đầu tệp hieusuat_nhac_haichieu_15-12.sql */
BEGIN
    SET NOCOUNT ON;
    IF dbo.fn_HT_NhacBoSung_So('$.HieuSuat.Bat', 1) = 0 OR OBJECT_ID('dbo.sp_HR_HieuSuat') IS NULL RETURN;
    DECLARE @bg datetime = ISNULL(@iBayGio, GETDATE());
    DECLARE @thu int = (DATEPART(WEEKDAY, @bg) + @@DATEFIRST - 2) % 7 + 2;   -- 2 = thứ Hai … 8 = Chủ nhật
    IF DATEPART(HOUR, @bg) < dbo.fn_HT_NhacBoSung_So('$.GioGui', 8) OR @thu > 6 OR @thu < dbo.fn_HT_NhacBoSung_So('$.HieuSuat.Thu', 4) RETURN;
    DECLARE @ngay date = CAST(@bg AS date), @giam int = dbo.fn_HT_NhacBoSung_So('$.HieuSuat.GiamDiem', 10);
    DECLARE @tuan varchar(10) = CONCAT(YEAR(DATEADD(DAY, 5 - @thu, @ngay)), '-W', DATEPART(ISO_WEEK, @bg)), @dauNay date = DATEFROMPARTS(YEAR(@ngay), MONTH(@ngay), 1);
    IF EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC WHERE NguoiTao = N'he-thong:nhacbs-hieusuat' AND NgayNhac >= DATEADD(DAY, -7, @bg) AND ISJSON(NoiDung) = 1 AND JSON_VALUE(NoiDung, '$.Khoa') LIKE N'%|' + @tuan) RETURN;
    DECLARE @url nvarchar(200) = N'/ThongTinNhanSu/DiemDanhGia?tab=tg', @gan date = DATEADD(MONTH, -1, @dauNay);

    SELECT a.Id, a.UserName, g.Diem, g.XepLoai, tb.Tb, ISNULL(q.QuaHan, 0) QuaHan, ISNULL(v.Viec7, 0) Viec7, ISNULL(h.Gio7, 0) Gio7
    INTO #ng
    FROM dbo.TAIKHOAN a
    JOIN dbo.HR_DIEMTHANG g ON g.TaiKhoanId = a.Id AND g.Nam = YEAR(@gan) AND g.Thang = MONTH(@gan)
    OUTER APPLY (SELECT CASE WHEN COUNT(*) = 3 THEN AVG(d.Diem) END Tb FROM dbo.HR_DIEMTHANG d
                 WHERE d.TaiKhoanId = a.Id AND DATEFROMPARTS(d.Nam, d.Thang, 1) >= DATEADD(MONTH, -3, @gan) AND DATEFROMPARTS(d.Nam, d.Thang, 1) < @gan) tb
    LEFT JOIN (SELECT c.NguoiThucHienId, COUNT(*) QuaHan FROM dbo.DUAN_QUANLYCONGVIEC c
               WHERE ISNULL(c.IsDeleted, 0) = 0 AND ISNULL(c.TrangThaiId, 0) <> 6 AND c.DuKienDenNgay IS NOT NULL
                 AND CASE WHEN CAST(c.NgayTao AS date) > CAST(c.DuKienDenNgay AS date) THEN CAST(c.NgayTao AS date) ELSE CAST(c.DuKienDenNgay AS date) END < @ngay
                 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k WHERE k.ParentId = c.Id AND ISNULL(k.IsDeleted, 0) = 0)
               GROUP BY c.NguoiThucHienId) q ON q.NguoiThucHienId = a.Id
    LEFT JOIN (SELECT x.NguoiThucHienId, COUNT(*) Viec7 FROM dbo.DUAN_QUANLYCONGVIEC x
               WHERE ISNULL(x.IsDeleted, 0) = 0 AND x.TrangThaiId = 6 AND ISNULL(x.ThucTeDenNgay, x.NgayHoanThanh) >= DATEADD(DAY, -7, @ngay) AND ISNULL(x.ThucTeDenNgay, x.NgayHoanThanh) < @ngay
               GROUP BY x.NguoiThucHienId) v ON v.NguoiThucHienId = a.Id
    LEFT JOIN (SELECT ct.NguoiTao, SUM(CAST(ct.SoGioCong AS decimal(12, 2))) Gio7 FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET ct
               WHERE ct.NgayHoanThanh >= DATEADD(DAY, -7, @ngay) AND ct.NgayHoanThanh < @ngay AND ISNULL(ct.IsDeleted, 0) = 0 AND ct.SoGioCong > 0 AND ISNULL(ct.DuyetGio, 0) <> 2
                 AND NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYCONGVIEC k WHERE k.ParentId = ct.CongViecId AND ISNULL(k.IsDeleted, 0) = 0)
               GROUP BY ct.NguoiTao) h ON h.NguoiTao = a.UserName
    WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 0) = 1;
    IF NOT EXISTS (SELECT 1 FROM #ng) RETURN;

    CREATE TABLE #NhacGui (UserId uniqueidentifier, TieuDe nvarchar(500), Nd nvarchar(max), Url nvarchar(1000), MucDo nvarchar(20), Khoa nvarchar(200));

    /* ---------- nhân viên ---------- */
    INSERT #NhacGui
    SELECT n.Id,
           CONCAT(N'Kết quả của bạn 7 ngày qua: ', n.Viec7, N' việc xong · ', FORMAT(n.Gio7, '0.#', 'vi-VN'), N' giờ', CASE WHEN n.QuaHan > 0 THEN CONCAT(N' · ', n.QuaHan, N' việc quá hạn') END),
           CONCAT(N'Điểm tháng ', MONTH(@gan), N': ', FORMAT(n.Diem, '0.#', 'vi-VN'), N' (loại ', n.XepLoai, N')',
                  CASE WHEN n.Tb IS NULL THEN N'' WHEN n.Diem - n.Tb >= 1 THEN CONCAT(N', cao hơn bình quân 3 tháng trước ', FORMAT(n.Diem - n.Tb, '0.#', 'vi-VN'), N' điểm')
                       WHEN n.Tb - n.Diem >= 1 THEN CONCAT(N', thấp hơn bình quân 3 tháng trước ', FORMAT(n.Tb - n.Diem, '0.#', 'vi-VN'), N' điểm') ELSE N', ngang bình quân 3 tháng trước' END, N'. ',
                  CASE WHEN n.QuaHan > 0 THEN N'Việc quá hạn: hãy cập nhật kết quả, xin lùi hạn hoặc báo quản lý nếu đang vướng. ' ELSE N'' END, N'Bấm để xem xu hướng và nhận xét.'),
           @url, CASE WHEN n.QuaHan > 0 OR n.Tb - n.Diem >= @giam THEN 'warn' ELSE 'info' END, CONCAT(N'HIEUSUAT-NV|', @tuan)
    FROM #ng n WHERE dbo.fn_QCV_LaBanGiamDoc(n.UserName) = 0 AND (n.Viec7 > 0 OR n.Gio7 > 0 OR n.QuaHan > 0 OR n.Tb - n.Diem >= @giam);

    /* ---------- lãnh đạo: đúng những người trong bảng tổng hợp của chính họ ---------- */
    CREATE TABLE #bang (TaiKhoanId uniqueidentifier, UserName varchar(256), HoTen nvarchar(500), PhongBan nvarchar(500), DangDung bit, Minh int, SoThang int, Diem decimal(18, 4), TichLuy decimal(18, 4), TichLuyNay decimal(18, 4),
        SoThangTruoc int, TichLuyTruoc decimal(18, 4), SoViec int, SoCoHan int, DungHan int, SoXetKL int, KhongLoi int, QuaHan int, Thuong decimal(19, 2));
    DECLARE @id uniqueidentifier, @u varchar(256);
    DECLARE ld CURSOR LOCAL STATIC FOR
        SELECT a.Id, a.UserName FROM dbo.TAIKHOAN a WHERE ISNULL(a.IsDeleted, 0) = 0 AND ISNULL(a.IsActived, 0) = 1
          AND a.NhanSuId IS NOT NULL AND (dbo.fn_QCV_LaBanGiamDoc(a.UserName) = 1 OR EXISTS (SELECT 1 FROM dbo.fn_DG_CapDuoi(a.Id) c JOIN #ng n ON n.Id = c.TaiKhoanId WHERE c.TaiKhoanId <> a.Id));
    OPEN ld; FETCH NEXT FROM ld INTO @id, @u;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        DELETE #bang;
        BEGIN TRY
            EXEC sys.sp_set_session_context N'UserId', @id;
            INSERT #bang EXEC dbo.sp_HR_HieuSuat @iNguoi = @u, @iLenh = 'bang', @iSoThang = 3;
        END TRY
        BEGIN CATCH
            DELETE #bang;   -- một người lỗi không chặn người khác
        END CATCH
        EXEC sys.sp_set_session_context N'UserId', NULL;

        INSERT #NhacGui
        SELECT @id, CONCAT(N'Hiệu suất ', s.SoNguoi, N' người bạn theo dõi: ', CONCAT_WS(N' · ', CASE WHEN s.CoQuaHan > 0 THEN CONCAT(s.CoQuaHan, N' người có việc quá hạn') END, CASE WHEN s.Giam > 0 THEN CONCAT(s.Giam, N' người giảm điểm') END, CASE WHEN s.Tang > 0 THEN CONCAT(s.Tang, N' người tiến bộ') END)),
               CONCAT(CASE WHEN s.CoQuaHan > 0 THEN CONCAT(N'Quá hạn (', s.ViecQuaHan, N' việc): ', (SELECT STRING_AGG(x.t, N', ') WITHIN GROUP (ORDER BY x.q DESC) FROM (SELECT TOP 5 CONCAT(b.HoTen, N' ', n.QuaHan) t, n.QuaHan q FROM #bang b JOIN #ng n ON n.Id = b.TaiKhoanId WHERE b.Minh = 0 AND n.QuaHan > 0 ORDER BY n.QuaHan DESC) x), CASE WHEN s.CoQuaHan > 5 THEN N'…' END, N'. ') END,
                      CASE WHEN s.Giam > 0 THEN CONCAT(N'Giảm từ ', @giam, N' điểm ở tháng ', MONTH(@gan), N': ', (SELECT STRING_AGG(x.t, N', ') FROM (SELECT TOP 5 CAST(b.HoTen AS nvarchar(max)) t FROM #bang b JOIN #ng n ON n.Id = b.TaiKhoanId WHERE b.Minh = 0 AND n.Tb - n.Diem >= @giam ORDER BY n.Tb - n.Diem DESC) x), N'. Nên trao đổi để tìm nguyên nhân. ') END,
                      CASE WHEN s.Tang > 0 THEN CONCAT(N'Tiến bộ: ', (SELECT STRING_AGG(x.t, N', ') FROM (SELECT TOP 5 CAST(b.HoTen AS nvarchar(max)) t FROM #bang b JOIN #ng n ON n.Id = b.TaiKhoanId WHERE b.Minh = 0 AND n.Diem - n.Tb >= @giam ORDER BY n.Diem - n.Tb DESC) x), N'. ') END,
                      N'Bấm để xem bảng tổng hợp, khen hoặc nhắc từng người.'),
               @url, CASE WHEN s.CoQuaHan + s.Giam > 0 THEN 'warn' ELSE 'info' END, CONCAT(N'HIEUSUAT-QL|', @tuan)
        FROM (SELECT COUNT(*) SoNguoi, SUM(CASE WHEN n.QuaHan > 0 THEN 1 ELSE 0 END) CoQuaHan, SUM(n.QuaHan) ViecQuaHan, SUM(CASE WHEN n.Tb - n.Diem >= @giam THEN 1 ELSE 0 END) Giam, SUM(CASE WHEN n.Diem - n.Tb >= @giam THEN 1 ELSE 0 END) Tang
              FROM #bang b JOIN #ng n ON n.Id = b.TaiKhoanId WHERE b.Minh = 0) s WHERE s.CoQuaHan + s.Giam + s.Tang > 0;
        FETCH NEXT FROM ld INTO @id, @u;
    END
    CLOSE ld; DEALLOCATE ld;
    EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'hieusuat';
END
GO
