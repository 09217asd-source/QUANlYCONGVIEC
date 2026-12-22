/* 06/12/2026 — ĐỔI TÊN HIỂN THỊ «Chấm công chỉnh lý» → «Chấm công lao động» (chủ dự án yêu cầu).
   Chỉ đổi chữ hiển thị: KHÔNG đổi controller/URL (/ChamCongChinhLy), bảng (CL_*, CHINHLY_*), các màn khác
   («Chấm công NS chỉnh lý», «Bảng công/lương chỉnh lý» giữ nguyên).
   1) SYS_MENU.TenGoi «Dữ liệu chấm công chỉnh lý» → «Dữ liệu chấm công lao động» (sao lưu _bk_SYS_MENU_TenGoi_20261206b).
   2) Thông báo lỗi trong sp_CL_CHAMNHANH + nhãn ràng buộc trong sp_DM_PHONGBAN_RangBuoc: đọc định nghĩa ĐANG CHẠY,
      REPLACE chuỗi, ALTER lại (không chép đè bản của phiên khác). Chạy lại vô hại (idempotent).
   LƯU Ý: chạy lại các tệp SQL cũ của sp_CL_CHAMNHANH (chamnhanh_thoivu_04-12.sql, anh_batbuoc_thoivu_06-12.sql…) sẽ đưa tên cũ trở lại
   → chạy lại tệp này sau đó.
   Đã chạy: DEV 06/12/2026 + PROD 06/12/2026 (md5 2 SP khớp DEV; bản gốc PROD: _saoluu_doiten_chamcong_laodong_PROD_truoc_06-12.sql). */
SET NOCOUNT ON;
IF OBJECT_ID('dbo._bk_SYS_MENU_TenGoi_20261206b') IS NULL
    SELECT * INTO dbo._bk_SYS_MENU_TenGoi_20261206b FROM dbo.SYS_MENU WHERE TenGoi LIKE N'%hấm công chỉnh lý%';
UPDATE dbo.SYS_MENU SET TenGoi = REPLACE(REPLACE(TenGoi, N'chấm công chỉnh lý', N'chấm công lao động'), N'Chấm công chỉnh lý', N'Chấm công lao động')
WHERE TenGoi LIKE N'%hấm công chỉnh lý%';
GO
DECLARE @ten SYSNAME, @d NVARCHAR(MAX), @i INT;
DECLARE c CURSOR LOCAL FAST_FORWARD FOR SELECT v FROM (VALUES (N'dbo.sp_CL_CHAMNHANH'), (N'dbo.sp_DM_PHONGBAN_RangBuoc')) x(v);
OPEN c; FETCH NEXT FROM c INTO @ten;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @d = OBJECT_DEFINITION(OBJECT_ID(@ten));
    IF @d IS NOT NULL AND (@d LIKE N'%«Chấm công chỉnh lý»%' OR @d LIKE N'%N''Chấm công chỉnh lý''%')
    BEGIN
        SET @d = REPLACE(@d, N'«Chấm công chỉnh lý»', N'«Chấm công lao động»');
        SET @d = REPLACE(@d, N'N''Chấm công chỉnh lý''', N'N''Chấm công lao động''');
        SET @i = CHARINDEX(N'CREATE', @d);
        IF @i = 0 THROW 51999, N'Không tìm thấy CREATE trong định nghĩa.', 1;
        SET @d = STUFF(@d, @i, 6, N'ALTER');
        EXEC sys.sp_executesql @d;
        PRINT N'Đã đổi: ' + @ten;
    END
    FETCH NEXT FROM c INTO @ten;
END
CLOSE c; DEALLOCATE c;
GO
