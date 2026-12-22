/* =====================================================================================================================
   KẾ HOẠCH CHI PHÍ — LUỒNG DUYỆT NHANH CÓ THÔNG BÁO + NHẮC LẬP KẾ HOẠCH (12/12/2026)
   Chủ dự án: «Làm theo đề xuất» · «nếu đã lập gửi duyệt thì thông báo đến người duyệt» · «Thẩm quyền duyệt được admin cấu hình» ·
   «Mặc định là người được phân quyền tài chính, kế toán có quyền duyệt kế hoạch chi phí» ·
   «Dự án nếu có ghi nhận chi phí thì có thông báo đến người liên quan để lập kế hoạch chi phí».
   · Người duyệt = có quyền DUYỆT màn «Kế hoạch chi phí» (admin tick ở /VaiTro/Index — mặc định nhóm Tài chính – Kế toán, CEO…)
     trong phạm vi dự án («Chi phí dự án · Xem mọi dự án» hoặc dự án mình). Người chủ trì KHÔNG tự duyệt theo lệ chủ trì.
   · dbo.fn_DUAN_KHCP_NguoiDuyet(@DuAnId) — danh sách tài khoản duyệt được kế hoạch dự án (BE dùng để quyết «Lưu = duyệt luôn»).
   · dbo.sp_DUAN_KHCP_Duyet_ThongBao @iKeHoachId, @iLoai CHO|DUYET|TRALAI, @iNguoi, @iNguoiNhan — chuông:
       CHO → mọi người duyệt (trừ người gửi), link /KeHoachChiPhi?xem=<kế hoạch>; DUYET/TRALAI → người lập (kèm lý do).
   · dbo.sp_DUAN_KHCP_NhacLapKeHoach — dự án phát sinh chi phí chưa có kế hoạch (cùng định nghĩa PS_KHONG_KH của
     sp_DUAN_KHCP_TheoDoi) → nhắc riêng chủ trì + quản lý chấm công có quyền lập (Quyen & 2), 1 nhắc / người / dự án / ngày (quá 3 dự án → 1 nhắc tổng hợp / người / ngày), từ 8 giờ,
     link /KeHoachChiPhi?lap=<dự án>; job ChuaChiScheduler (30 phút) gọi; tắt bằng KhcpNhacLap:Bat=false.
   Không đổi dữ liệu, không đổi quyền. Idempotent. Phục hồi: DROP 3 đối tượng.
   ĐÃ CHẠY: DEV 12/12 ✓ (thử API 7/7) · PROD 12/12 ✓ (md5 3/3 khớp: 1753A1F5 / AAD93CD8 / 36388D24) — trước đó demo ROLLBACK (người duyệt mặc định ceo, hienltt, hieutc, thaoltt88; nhắc lập 11 chuông / 8 người / 86 dự án)
   ===================================================================================================================== */
SET NOCOUNT ON;
GO
CREATE OR ALTER FUNCTION dbo.fn_DUAN_KHCP_NguoiDuyet (@DuAnId UNIQUEIDENTIFIER)
RETURNS TABLE
AS
RETURN
    SELECT t.Id AS UserId, t.UserName
    FROM dbo.TAIKHOAN t
    WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 AND LOWER(t.UserName) <> N'admin'
      AND dbo.fn_HT_QuyenHieuLuc_Ma(t.UserName, 'kehoachchiphicontroller') & 16 = 16
      AND (dbo.fn_DUAN_CHIPHI_MoiDuAn(t.UserName) = 1
           OR EXISTS (SELECT 1 FROM dbo.fn_DUAN_CHIPHI_DsCuaToi(t.UserName) p WHERE p.DuAnId = @DuAnId));
GO
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_KHCP_Duyet_ThongBao
    @iKeHoachId UNIQUEIDENTIFIER,
    @iLoai VARCHAR(10),                 -- CHO | DUYET | TRALAI
    @iNguoi NVARCHAR(100) = NULL,       -- người thao tác (không tự báo cho mình)
    @iNguoiNhan NVARCHAR(100) = NULL    -- DUYET / TRALAI: người lập / gửi (BE đọc trước khi duyệt)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @da UNIQUEIDENTIFIER, @ma NVARCHAR(255), @ten NVARCHAR(MAX), @pb INT, @tong FLOAT, @lyDo NVARCHAR(MAX);
    SELECT @da = kh.DuAnId, @pb = kh.PhienBan, @tong = kh.TongChiPhiKeHoach, @lyDo = kh.LyDoKhongDuyet, @ma = d.MaDuAn, @ten = d.TenDuAn
    FROM dbo.DUAN_KEHOACH_CHIPHI kh LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = kh.DuAnId
    WHERE kh.Id = @iKeHoachId AND ISNULL(kh.IsDeleted, 0) = 0;
    IF @da IS NULL BEGIN SELECT 0 SoChuong; RETURN; END
    DECLARE @hoTen NVARCHAR(300) = ISNULL((SELECT TOP 1 LTRIM(RTRIM(CONCAT(HoLot, N' ', Ten))) FROM dbo.TAIKHOAN WHERE UserName = @iNguoi), @iNguoi);
    DECLARE @tien NVARCHAR(50) = REPLACE(FORMAT(ISNULL(@tong, 0), N'#,0'), N',', N'.') + N' đ';
    DECLARE @url NVARCHAR(500) = N'/KeHoachChiPhi?xem=' + CAST(@iKeHoachId AS NVARCHAR(36));
    DECLARE @khoa NVARCHAR(200) = N'KHCP_' + @iLoai + N'|' + CAST(@iKeHoachId AS NVARCHAR(36)) + N'|' + CONVERT(VARCHAR(19), GETDATE(), 126);

    CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(3000), Url NVARCHAR(1000), MucDo VARCHAR(10), Khoa NVARCHAR(200));
    IF @iLoai = 'CHO'
        INSERT #NhacGui
        SELECT n.UserId, N'Kế hoạch chi phí chờ bạn duyệt: ' + ISNULL(@ma, N''),
               ISNULL(@hoTen, N'') + N' gửi kế hoạch chi phí dự án ' + ISNULL(@ma, N'') + N' — ' + ISNULL(@ten, N'') + N' (phiên bản ' + CAST(ISNULL(@pb, 0) AS NVARCHAR(10)) + N', tổng ' + @tien + N'). Bấm để xem và duyệt.',
               @url, 'warn', @khoa
        FROM dbo.fn_DUAN_KHCP_NguoiDuyet(@da) n
        WHERE n.UserName <> ISNULL(@iNguoi, N'');
    ELSE IF @iLoai IN ('DUYET', 'TRALAI')
        INSERT #NhacGui
        SELECT t.Id,
               CASE @iLoai WHEN 'DUYET' THEN N'Kế hoạch chi phí đã được duyệt: ' ELSE N'Kế hoạch chi phí bị trả lại: ' END + ISNULL(@ma, N''),
               ISNULL(@hoTen, N'') + CASE @iLoai WHEN 'DUYET' THEN N' đã duyệt kế hoạch chi phí dự án ' ELSE N' trả lại kế hoạch chi phí dự án ' END
                 + ISNULL(@ma, N'') + N' (tổng ' + @tien + N')' + CASE WHEN @iLoai = 'TRALAI' AND ISNULL(@lyDo, N'') <> N'' THEN N'. Lý do: ' + @lyDo ELSE N'.' END,
               @url, CASE @iLoai WHEN 'DUYET' THEN 'ok' ELSE 'bad' END, @khoa
        FROM dbo.TAIKHOAN t
        WHERE t.UserName = @iNguoiNhan AND t.UserName <> ISNULL(@iNguoi, N'') AND ISNULL(t.IsDeleted, 0) = 0;
    EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'khcp-duyet', @iLoaiNhac = N'NHAC';
END
GO
CREATE OR ALTER PROCEDURE dbo.sp_DUAN_KHCP_NhacLapKeHoach
    @iGioGui INT = 8
AS
BEGIN
    SET NOCOUNT ON;
    IF DATEPART(HOUR, GETDATE()) < ISNULL(@iGioGui, 8) BEGIN SELECT 0 SoChuong; RETURN; END
    DECLARE @ngay CHAR(8) = CONVERT(CHAR(8), GETDATE(), 112);
    CREATE TABLE #cb (DuAnId VARCHAR(36), MaDuAn NVARCHAR(255), TenDuAn NVARCHAR(MAX), NguoiChuTriId UNIQUEIDENTIFIER, TinhTrang VARCHAR(20),
                      KeHoach FLOAT, TongThucTe FLOAT, DuKienChi FLOAT, TyLeDung FLOAT, LoiNhuanUoc FLOAT, MucDo VARCHAR(10), LyDo NVARCHAR(200));
    EXEC dbo.sp_DUAN_KHCP_TheoDoi @iLenh = 'CANHBAO', @iMucXem = 2;
    DELETE #cb WHERE TinhTrang <> 'PS_KHONG_KH'
                  OR EXISTS (SELECT 1 FROM dbo.DUAN_KEHOACH_CHIPHI kh WHERE kh.DuAnId = TRY_CAST(#cb.DuAnId AS UNIQUEIDENTIFIER) AND ISNULL(kh.IsDeleted, 0) = 0);

    CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(3000), Url NVARCHAR(1000), MucDo VARCHAR(10), Khoa NVARCHAR(200));
    ;WITH nguoi AS (
        SELECT c.DuAnId, c.NguoiChuTriId AS UserId FROM #cb c WHERE c.NguoiChuTriId IS NOT NULL
        UNION
        SELECT c.DuAnId, t.Id
        FROM #cb c
        JOIN dbo.CL_CHAMNHANH_QUANLY q ON q.DuAnId = TRY_CAST(c.DuAnId AS UNIQUEIDENTIFIER) AND q.TrangThai = 1 AND q.Quyen & 2 = 2
        JOIN dbo.TAIKHOAN t ON t.NhanSuId = q.NhanSuId AND ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1
        WHERE (q.UyQuyenTuId IS NULL AND q.HieuLucTu IS NULL AND q.HetHan IS NULL) OR dbo.fn_CL_CHAMNHANH_QL_HopLe(q.Id, CAST(GETDATE() AS DATE)) = 1)
    SELECT n.UserId, c.DuAnId, c.MaDuAn, c.TenDuAn, c.TongThucTe, COUNT(*) OVER (PARTITION BY n.UserId) SoDuAn,
           ROW_NUMBER() OVER (PARTITION BY n.UserId ORDER BY c.TongThucTe DESC) Thu
    INTO #gl FROM nguoi n JOIN #cb c ON c.DuAnId = n.DuAnId;
    /* ≤ 3 dự án: mỗi dự án một nhắc, link mở thẳng popup lập kế hoạch; > 3: MỘT nhắc tổng hợp / người / ngày (demo PROD 12/12: 1 người 62 dự án) */
    INSERT #NhacGui
    SELECT g.UserId, N'Lập kế hoạch chi phí: ' + ISNULL(g.MaDuAn, N''),
           N'Dự án ' + ISNULL(g.MaDuAn, N'') + N' — ' + ISNULL(g.TenDuAn, N'') + N' đã phát sinh ' + REPLACE(FORMAT(ISNULL(g.TongThucTe, 0), N'#,0'), N',', N'.')
             + N' đ chi phí nhưng chưa có kế hoạch chi phí. Bấm để lập kế hoạch.',
           N'/KeHoachChiPhi?lap=' + g.DuAnId, 'warn', N'KHCP_LAP|' + g.DuAnId + N'|' + @ngay
    FROM #gl g WHERE g.SoDuAn <= 3;
    INSERT #NhacGui
    SELECT g.UserId, CAST(MAX(g.SoDuAn) AS NVARCHAR(10)) + N' dự án phát sinh chi phí chưa có kế hoạch',
           N'Cần lập kế hoạch chi phí: ' + STRING_AGG(CASE WHEN g.Thu <= 5 THEN g.MaDuAn + N' (' + REPLACE(FORMAT(ISNULL(g.TongThucTe, 0), N'#,0'), N',', N'.') + N' đ)' END, N', ')
             + CASE WHEN MAX(g.SoDuAn) > 5 THEN N' và ' + CAST(MAX(g.SoDuAn) - 5 AS NVARCHAR(10)) + N' dự án khác' ELSE N'' END
             + N'. Bấm để mở Kế hoạch chi phí, chọn «Thêm» để lập.',
           N'/KeHoachChiPhi', 'warn', N'KHCP_LAP_TH|' + CAST(g.UserId AS NVARCHAR(36)) + N'|' + @ngay
    FROM #gl g WHERE g.SoDuAn > 3 GROUP BY g.UserId;
    EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'khcp-lap', @iLoaiNhac = N'NHAC';
END
GO
/* ---- PHỤC HỒI ----
DROP PROCEDURE dbo.sp_DUAN_KHCP_NhacLapKeHoach; DROP PROCEDURE dbo.sp_DUAN_KHCP_Duyet_ThongBao; DROP FUNCTION dbo.fn_DUAN_KHCP_NguoiDuyet;
*/
