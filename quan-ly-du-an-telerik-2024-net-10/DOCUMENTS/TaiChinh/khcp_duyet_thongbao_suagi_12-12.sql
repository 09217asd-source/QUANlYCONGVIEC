/* =====================================================================================================================
   KẾ HOẠCH CHI PHÍ — THÔNG BÁO DUYỆT NÓI RÕ «SỬA GÌ» KHI SỬA KẾ HOẠCH ĐÃ DUYỆT (12/12/2026, bản 2 của sp_DUAN_KHCP_Duyet_ThongBao)
   Chủ dự án: «sửa lại người duyệt nhận thông báo yêu cầu duyệt kế hoạch sửa kế hoạch gì».
   · Khi kế hoạch v>1 gửi duyệt (CHO): so chi tiết bản hiện tại với bản lịch sử gần nhất (DUAN_KEHOACH_CHIPHI_LICHSU, chi tiết
     chép theo KeHoachId = Id lịch sử) → tiêu đề «sửa sau duyệt», nội dung: v cũ → v mới, tổng cũ → mới (±), số dòng thêm / bỏ / đổi
     tiền + tối đa 6 thay đổi lớn nhất (gộp theo nội dung chi). Lần gửi đầu (chưa có lịch sử) giữ nguyên nội dung cũ.
   · Không đổi dữ liệu, không đổi quyền, không đổi BE. Idempotent. Phục hồi: chạy lại khcp_duyet_thongbao_12-12.sql (bản 1).
   ĐÃ CHẠY: DEV 12/12 ✓ (demo UI sontc → hienltt: chuông «Sửa sau duyệt (v1 → v2)…» đúng) · PROD 12/12 ✓ sau «Chạy PROD» (md5 A68D6137 khớp)
   ===================================================================================================================== */
SET NOCOUNT ON;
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
    /* 12/12/2026 (bản 2): kế hoạch SỬA SAU KHI DUYỆT → chuông nói rõ sửa gì: so bản hiện tại với bản đã lưu lịch sử gần nhất
       (DUAN_KEHOACH_CHIPHI_LICHSU + chi tiết chép theo KeHoachId = Id lịch sử, BE ChuanBiLuu → DeNghiDieuChinh) — tổng cũ → mới,
       số dòng thêm / bỏ / đổi tiền, tối đa 6 thay đổi lớn nhất (gộp theo nội dung chi) */
    DECLARE @suaGi NVARCHAR(2000) = NULL, @lsId UNIQUEIDENTIFIER, @lsPb INT, @lsTong FLOAT, @lsTt INT;
    IF @iLoai = 'CHO' AND ISNULL(@pb, 0) > 1
    BEGIN
        SELECT TOP 1 @lsId = ls.Id, @lsPb = ls.PhienBan, @lsTong = ls.TongChiPhiKeHoach, @lsTt = ls.TrangThai
        FROM dbo.DUAN_KEHOACH_CHIPHI_LICHSU ls
        WHERE ls.DuAnId = @da AND ISNULL(ls.IsDeleted, 0) = 0 AND ls.PhienBan < @pb
        ORDER BY ls.PhienBan DESC, ls.NgaySua DESC;
        IF @lsId IS NOT NULL
        BEGIN
            ;WITH moi AS (SELECT LTRIM(RTRIM(ISNULL(NoiDungChi, N''))) Nd, SUM(ISNULL(ThanhTien, 0)) Tien FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET
                          WHERE KeHoachId = @iKeHoachId AND ISNULL(IsDeleted, 0) = 0 GROUP BY LTRIM(RTRIM(ISNULL(NoiDungChi, N'')))),
                  cu AS (SELECT LTRIM(RTRIM(ISNULL(NoiDungChi, N''))) Nd, SUM(ISNULL(ThanhTien, 0)) Tien FROM dbo.DUAN_KEHOACH_CHIPHI_CHITIET
                          WHERE KeHoachId = @lsId AND ISNULL(IsDeleted, 0) = 0 GROUP BY LTRIM(RTRIM(ISNULL(NoiDungChi, N'')))),
                  ss AS (SELECT COALESCE(m.Nd, c.Nd) Nd, c.Tien TienCu, m.Tien TienMoi,
                                CASE WHEN c.Nd IS NULL THEN 'THEM' WHEN m.Nd IS NULL THEN 'BO' ELSE 'DOI' END Loai
                         FROM moi m FULL JOIN cu c ON c.Nd = m.Nd
                         WHERE c.Nd IS NULL OR m.Nd IS NULL OR ROUND(ISNULL(c.Tien, 0) - ISNULL(m.Tien, 0), 0) <> 0),
                  xh AS (SELECT *, ROW_NUMBER() OVER (ORDER BY ABS(ISNULL(TienMoi, 0) - ISNULL(TienCu, 0)) DESC, Nd) Thu FROM ss)
            SELECT @suaGi =
                   N'Sửa sau duyệt (v' + CAST(@lsPb AS NVARCHAR(10)) + N' → v' + CAST(@pb AS NVARCHAR(10)) + N'): tổng '
                   + REPLACE(FORMAT(ISNULL(@lsTong, 0), N'#,0'), N',', N'.') + N' → ' + @tien
                   + N' (' + CASE WHEN ISNULL(@tong, 0) >= ISNULL(@lsTong, 0) THEN N'+' ELSE N'−' END
                   + REPLACE(FORMAT(ABS(ISNULL(@tong, 0) - ISNULL(@lsTong, 0)), N'#,0'), N',', N'.') + N' đ)'
                   + CASE WHEN COUNT(*) = 0 THEN N'; không đổi dòng chi phí'
                          ELSE N'; ' + CAST(SUM(CASE WHEN Loai = 'THEM' THEN 1 ELSE 0 END) AS NVARCHAR(10)) + N' thêm · '
                               + CAST(SUM(CASE WHEN Loai = 'BO' THEN 1 ELSE 0 END) AS NVARCHAR(10)) + N' bỏ · '
                               + CAST(SUM(CASE WHEN Loai = 'DOI' THEN 1 ELSE 0 END) AS NVARCHAR(10)) + N' đổi tiền: '
                               + STRING_AGG(CASE WHEN Thu <= 6 THEN
                                     CASE Loai WHEN 'THEM' THEN N'＋ ' + LEFT(Nd, 60) + N' ' + REPLACE(FORMAT(ISNULL(TienMoi, 0), N'#,0'), N',', N'.')
                                               WHEN 'BO'   THEN N'− ' + LEFT(Nd, 60) + N' (' + REPLACE(FORMAT(ISNULL(TienCu, 0), N'#,0'), N',', N'.') + N')'
                                               ELSE LEFT(Nd, 60) + N' ' + REPLACE(FORMAT(ISNULL(TienCu, 0), N'#,0'), N',', N'.') + N' → ' + REPLACE(FORMAT(ISNULL(TienMoi, 0), N'#,0'), N',', N'.') END
                                 END, N'; ') WITHIN GROUP (ORDER BY Thu)
                               + CASE WHEN COUNT(*) > 6 THEN N'; … và ' + CAST(COUNT(*) - 6 AS NVARCHAR(10)) + N' thay đổi khác' ELSE N'' END
                     END + N'.'
            FROM xh;
        END
    END
    DECLARE @khoa NVARCHAR(200) = N'KHCP_' + @iLoai + N'|' + CAST(@iKeHoachId AS NVARCHAR(36)) + N'|' + CONVERT(VARCHAR(19), GETDATE(), 126);

    CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(3000), Url NVARCHAR(1000), MucDo VARCHAR(10), Khoa NVARCHAR(200));
    IF @iLoai = 'CHO'
        INSERT #NhacGui
        SELECT n.UserId, CASE WHEN @suaGi IS NULL THEN N'Kế hoạch chi phí chờ bạn duyệt: ' ELSE N'Kế hoạch chi phí sửa sau duyệt, chờ bạn duyệt: ' END + ISNULL(@ma, N''),
               CASE WHEN @suaGi IS NULL
                    THEN ISNULL(@hoTen, N'') + N' gửi kế hoạch chi phí dự án ' + ISNULL(@ma, N'') + N' — ' + ISNULL(@ten, N'') + N' (phiên bản ' + CAST(ISNULL(@pb, 0) AS NVARCHAR(10)) + N', tổng ' + @tien + N'). Bấm để xem và duyệt.'
                    ELSE LEFT(ISNULL(@hoTen, N'') + N' sửa kế hoạch chi phí đã duyệt của dự án ' + ISNULL(@ma, N'') + N' — ' + ISNULL(@ten, N'') + N'. ' + @suaGi
                              + N' Bấm để xem («Lịch sử phiên bản» để so bản cũ) và duyệt.', 3000) END,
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
