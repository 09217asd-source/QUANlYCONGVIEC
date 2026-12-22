/* =====================================================================================
   13/12/2026 — P0-D PA1 (chủ dự án chọn «PA1: nhắc đóng việc», KHÔNG đổi KPI)
   Tệp: DOCUMENTS/CongViec/qcv_giotreo_nhactuan_13-12.sql — idempotent (CREATE OR ALTER)
   Đã chạy: DEV 13/12/2026 · PROD 13/12/2026 (chủ dự án «Chạy PROD», md5 DEV = PROD)

   dbo.sp_QCV_GioTreo_NhacTuan — job (gọi từ CORE NhacVanHanh.cs, mỗi vòng nhắc):
     thứ Hai sau 8 giờ, một chuông / người / tuần: «Bạn có N việc đã khai X giờ nhưng chưa hoàn thành»
     — việc của người thực hiện, chưa hoàn thành (≠ 6), chưa trình duyệt (≠ 4, 5), có giờ đã khai,
       không động ≥ SoNgay ngày (mặc định 7: ngày sửa việc / dòng giờ mới nhất).
     Link mở thẳng danh sách «Có giờ chưa vào KPI» (?sbcl=giotreo) — nút «Trình duyệt» ngay trên dòng.
   Chỉ GHI chuông (DUAN_THONGBAO_NHACVIEC qua sp_HT_Nhac_Gui, chống trùng theo tuần). Không đổi việc / giờ / KPI.
   Tắt / đổi: HT_CAUHINH_CHUNG khoá QCV_GIOTREO  {"Bat":0}  ·  {"SoNgay":14}

   P0-E (chủ dự án chọn trần 16 giờ): dbo.sp_QCV_XL_ThemChiTiet — chỉ đổi một dòng 50407: 0–24 → 0–16 giờ / dòng
   (bản trước = định nghĩa PROD 13/12, md5 DEV = PROD DFC04BB2 trước khi sửa; phục hồi: đổi 16 lại 24).
   ===================================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_GioTreo_NhacTuan
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @cfg NVARCHAR(MAX) = (SELECT GiaTri FROM dbo.HT_CAUHINH_CHUNG WHERE Khoa = 'QCV_GIOTREO');
    IF ISJSON(@cfg) <> 1 SET @cfg = N'{}';
    IF ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.Bat') AS INT), 1) = 0 RETURN;
    DECLARE @bg DATETIME = GETDATE(), @hn DATE = CAST(GETDATE() AS DATE);
    IF DATEPART(HOUR, @bg) < 8 OR (DATEPART(WEEKDAY, @hn) + @@DATEFIRST - 2) % 7 <> 0 RETURN;   -- chỉ thứ Hai sau 8 giờ
    DECLARE @soNgay INT = ISNULL(TRY_CAST(JSON_VALUE(@cfg, '$.SoNgay') AS INT), 7);
    IF @soNgay < 1 SET @soNgay = 7;
    DECLARE @moc DATETIME = DATEADD(DAY, -@soNgay, @bg), @tuan VARCHAR(10) = CONVERT(VARCHAR(10), @hn, 23);

    CREATE TABLE #v (Id UNIQUEIDENTIFIER PRIMARY KEY, NguoiId UNIQUEIDENTIFIER, LanCuoi DATETIME, Gio FLOAT);
    INSERT #v (Id, NguoiId, LanCuoi)
    SELECT v.Id, v.NguoiThucHienId, CASE WHEN ISNULL(v.NgaySua, v.NgayTao) > v.NgayTao THEN v.NgaySua ELSE v.NgayTao END
    FROM dbo.DUAN_QUANLYCONGVIEC v
    WHERE ISNULL(v.IsDeleted, 0) = 0 AND ISNULL(v.TrangThaiId, 0) NOT IN (4, 5, 6) AND v.NguoiThucHienId IS NOT NULL;

    ;WITH g AS (SELECT c.CongViecId, SUM(CAST(ISNULL(c.SoGioCong, 0) AS FLOAT)) Gio, MAX(c.NgayTao) Lc
                FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET c JOIN #v ON #v.Id = c.CongViecId
                WHERE ISNULL(c.IsDeleted, 0) = 0 GROUP BY c.CongViecId)
    UPDATE #v SET Gio = g.Gio, LanCuoi = CASE WHEN g.Lc > #v.LanCuoi THEN g.Lc ELSE #v.LanCuoi END FROM g WHERE g.CongViecId = #v.Id;

    CREATE TABLE #NhacGui (UserId UNIQUEIDENTIFIER, TieuDe NVARCHAR(500), Nd NVARCHAR(3000), Url NVARCHAR(1000), MucDo VARCHAR(10), Khoa NVARCHAR(200));
    INSERT #NhacGui
    SELECT v.NguoiId,
           N'Có ' + CAST(COUNT(*) AS NVARCHAR(10)) + N' việc đã khai ' + REPLACE(FORMAT(SUM(v.Gio), '0.##'), '.', ',') + N' giờ nhưng chưa hoàn thành',
           N'Giờ ở các việc này chỉ vào KPI / chuyên cần khi việc hoàn thành. Việc nào đã xong, bấm «Trình duyệt» ngay trên dòng; việc còn làm thì cứ để. (Không động từ '
             + CAST(@soNgay AS NVARCHAR(10)) + N' ngày trở lên.)',
           N'/QuanLyCongViec/Index?module=phanViec&sbcl=giotreo', 'info', N'qcv-giotreo-' + @tuan
    FROM #v v JOIN dbo.TAIKHOAN t ON t.Id = v.NguoiId AND ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1
    WHERE ISNULL(v.Gio, 0) > 0 AND v.LanCuoi < @moc
    GROUP BY v.NguoiId;

    DECLARE @x TABLE (So INT);
    INSERT @x EXEC dbo.sp_HT_Nhac_Gui @iNguon = N'qcv-giotreo';
END
GO

/* ===== P0-E: trần 16 giờ / dòng cho «thêm chi tiết» trên dòng Phân việc ===== */
/* 02/12/2026 — Xử lý công việc NGAY TRÊN DANH SÁCH (Phân việc): 2 thao tác còn thiếu so với PopupDetail.
   NGUYÊN TẮC (người dùng chốt 02/12/2026): CHỈ người đang được chuyển xử lý (AssignTo) mới thao tác.
   sp_QCV_XL_ThemChiTiet  thêm 1 công việc chi tiết (như dòng mới trong bảng «Chi tiết công việc» của popup)
       - việc đã xác nhận, chưa hoàn thành, chưa ở bước chờ duyệt (4/5); tên bắt buộc; tổng giờ không vượt giờ công dự kiến (như popup)
       - việc đang «Đã phân công» (2) → «Đang thực hiện» (3) + ThucTeTuNgay (như qlcvWorkflowDecision), ghi lịch sử
       - @iXong = 1: chi tiết Hoàn thành ngay → tính lại giờ thực tế / tiến độ công việc chính (như UpdateGioCongCongViecChinh)
   sp_QCV_XL_TrinhDuyet   người thực hiện trình duyệt hoàn thành (như bấm Lưu ở popup khi đủ điều kiện)
       - AssignTo = tôi = Người thực hiện; đã xác nhận; đủ điều kiện theo dbo.fn_QCV_TinhTrangDuyet (cùng hàm bước Duyệt hoàn thành dùng)
       - bắt buộc Kết quả công việc (validator PostQuanLyCongViecRequest: trạng thái 4 và AssignTo ≠ NTH)
       - trạng thái → 4, AssignTo → người duyệt (DUYETHT.NguoiDuyetId → fn_QCV_NguoiDuyetMacDinh), Người kiểm tra trống → người duyệt; ghi lịch sử
   CREATE OR ALTER, chạy lại được. Tạo y hệt trên PROD và DEV. */
CREATE OR ALTER PROCEDURE dbo.sp_QCV_XL_ThemChiTiet
    @iUserName varchar(256), @iCongViecId uniqueidentifier, @iTen nvarchar(500),
    @iSoGio float = NULL, @iNgay date = NULL, @iXong bit = 0,
    -- 02/12 lượt 2: đủ các ô như bảng chi tiết của PopupDetail (Độ khó, Ưu tiên, Dừng, OT + lý do, Vị trí)
    @iWeight float = NULL, @iPriority int = NULL, @iDung bit = 0, @iIsOT bit = 0, @iLyDoOT nvarchar(500) = NULL, @iLat decimal(12, 8) = NULL, @iLon decimal(12, 8) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @me uniqueidentifier = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @tt int, @at uniqueidentifier, @xn bit, @nth uniqueidentifier, @kt uniqueidentifier, @du float, @co bit;
    SELECT @tt = TrangThaiId, @at = AssignTo, @xn = ISNULL(IsXacNhan, 0), @nth = NguoiThucHienId, @kt = NguoiKiemTraId, @du = GioCongDuKien, @co = 1
    FROM dbo.DUAN_QUANLYCONGVIEC WHERE Id = @iCongViecId AND ISNULL(IsDeleted, 0) = 0;
    IF @co IS NULL THROW 50401, N'Không tìm thấy công việc.', 1;
    IF @me IS NULL OR ISNULL(@at, '00000000-0000-0000-0000-000000000000') <> @me THROW 50402, N'Chỉ người đang được chuyển xử lý (AssignTo) mới thêm chi tiết cho việc này.', 1;
    IF @tt = 6 THROW 50403, N'Công việc đã hoàn thành.', 1;
    IF @tt IN (4, 5) THROW 50404, N'Công việc đang chờ duyệt — không thêm chi tiết.', 1;
    IF @xn = 0 THROW 50405, N'Công việc chưa được xác nhận — cần duyệt việc trước khi thêm chi tiết.', 1;
    SET @iTen = LEFT(LTRIM(RTRIM(ISNULL(@iTen, N''))), 500);
    IF @iTen = N'' THROW 50406, N'Nhập tên công việc chi tiết.', 1;
    SET @iSoGio = ISNULL(@iSoGio, 0);
    IF @iSoGio < 0 OR @iSoGio > 16 THROW 50407, N'Số giờ phải từ 0 đến 16 (một dòng tối đa 16 giờ — việc nhiều ngày hãy ghi mỗi ngày một dòng).', 1;   -- 13/12/2026 P0-E: trần chung 16 giờ (trước 24)
    SET @iWeight = ISNULL(@iWeight, 1); SET @iPriority = ISNULL(@iPriority, 2);
    IF @iWeight NOT IN (0.5, 1, 2, 3, 5) THROW 50409, N'Độ khó phải là 0,5 / 1 / 2 / 3 / 5.', 1;
    IF @iPriority NOT BETWEEN 1 AND 5 THROW 50410, N'Ưu tiên phải từ 1 đến 5.', 1;
    SET @iLyDoOT = NULLIF(LTRIM(RTRIM(@iLyDoOT)), N'');
    IF ISNULL(@iIsOT, 0) = 1 AND @iLyDoOT IS NULL THROW 50420, N'Nhập lý do OT.', 1;
    IF (@iLat IS NULL AND @iLon IS NOT NULL) OR (@iLat IS NOT NULL AND @iLon IS NULL) OR @iLat NOT BETWEEN -90 AND 90 OR @iLon NOT BETWEEN -180 AND 180 THROW 50431, N'Vị trí không hợp lệ.', 1;
    DECLARE @da float = (SELECT ISNULL(SUM(ISNULL(SoGioCong, 0)), 0) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET WHERE CongViecId = @iCongViecId AND ISNULL(IsDeleted, 0) = 0);
    IF ISNULL(@du, 0) > 0 AND @iSoGio > 0 AND @da + @iSoGio > @du + 0.0001
    BEGIN
        DECLARE @tb nvarchar(300) = CONCAT(N'Vượt giờ công dự kiến (', FORMAT(@du, '0.##'), N' giờ) — chỉ còn ', FORMAT(CASE WHEN @du - @da < 0 THEN 0 ELSE @du - @da END, '0.##'), N' giờ.');
        THROW 50408, @tb, 1;
    END
    DECLARE @id uniqueidentifier = NEWID(), @moi int = CASE WHEN @tt = 2 THEN 3 ELSE @tt END;
    BEGIN TRAN;
    INSERT dbo.DUAN_QUANLYCONGVIEC_CHITIET (Id, TenCongViecCon, SoGioCong, NgayHoanThanh, CongViecId, TrangThaiId, IsOT, LyDoOT, NgayTao, NguoiTao, NgaySua, NguoiSua,
                                            IsActived, IsDeleted, Weight, ReturnCount, Priority, BlockedFlag, LAT, LON)
    VALUES (@id, @iTen, @iSoGio, ISNULL(@iNgay, CAST(GETDATE() AS date)), @iCongViecId, CASE WHEN @iXong = 1 THEN 6 ELSE 3 END, ISNULL(@iIsOT, 0), CASE WHEN @iIsOT = 1 THEN @iLyDoOT END, GETDATE(), @iUserName, GETDATE(), @iUserName,
            1, 0, @iWeight, 0, @iPriority, ISNULL(@iDung, 0), @iLat, @iLon);
    IF @moi <> @tt
    BEGIN
        UPDATE dbo.DUAN_QUANLYCONGVIEC SET TrangThaiId = @moi, ThucTeTuNgay = ISNULL(ThucTeTuNgay, GETDATE()), NgaySua = GETDATE(), NguoiSua = @iUserName WHERE Id = @iCongViecId;
        INSERT INTO dbo.DUAN_QUANLYCONGVIEC_LICHSU (Id, CongViecId, TrangThaiCu, TrangThaiMoi, NguoiThucHienId, NguoiKiemTraId, NoiDung, CreatedBy, CreatedDate)
        VALUES (NEWID(), @iCongViecId, @tt, @moi, @nth, @kt, CONCAT(N'[TRANGTHAI] Chuyển trạng thái ', @tt, N' → ', @moi, N' (thêm chi tiết trên danh sách) bởi ', @iUserName, N'.'), @me, GETDATE());
    END
    IF @iXong = 1
    BEGIN   -- như UpdateGioCongCongViecChinh: giờ thực tế = tổng giờ chi tiết Hoàn thành; tổng thời gian = + giờ test + giờ fix của các chi tiết đó
        DECLARE @gio float = (SELECT ISNULL(SUM(ISNULL(SoGioCong, 0)), 0) FROM dbo.DUAN_QUANLYCONGVIEC_CHITIET WHERE CongViecId = @iCongViecId AND TrangThaiId = 6);
        DECLARE @gl float = (SELECT ISNULL(SUM(ISNULL(l.SoGioFix, 0) + ISNULL(l.SoGioTest, 0)), 0) FROM dbo.DUAN_QUANLYCONGVIEC_LOI l
                             JOIN dbo.DUAN_QUANLYCONGVIEC_CHITIET c ON c.Id = l.ChiTietCongViecId AND c.CongViecId = @iCongViecId AND c.TrangThaiId = 6 WHERE ISNULL(l.IsDeleted, 0) = 0);
        UPDATE dbo.DUAN_QUANLYCONGVIEC SET SoGioThucTe = @gio, TongThoiGianThucHien = @gio + @gl,
               TienDo = CASE WHEN ISNULL(GioCongDuKien, 0) > 0 THEN (@gio + @gl) * 100 / GioCongDuKien ELSE 0 END, NgaySua = GETDATE(), NguoiSua = @iUserName
        WHERE Id = @iCongViecId;
    END
    COMMIT;
    SELECT CAST(1 AS bit) Ok, @id Id, @moi TrangThaiId;
END
GO

/* ---------- KIỂM (chỉ đọc): ai sẽ nhận chuông nếu hôm nay là thứ Hai ----------
SELECT t.UserName, COUNT(*) SoViec, SUM(x.Gio) Gio
FROM (SELECT v.Id, v.NguoiThucHienId NguoiId,
             (SELECT SUM(CAST(ISNULL(c.SoGioCong,0) AS FLOAT)) FROM DUAN_QUANLYCONGVIEC_CHITIET c WHERE c.CongViecId = v.Id AND ISNULL(c.IsDeleted,0)=0) Gio,
             (SELECT MAX(c.NgayTao) FROM DUAN_QUANLYCONGVIEC_CHITIET c WHERE c.CongViecId = v.Id AND ISNULL(c.IsDeleted,0)=0) Lc,
             CASE WHEN ISNULL(v.NgaySua, v.NgayTao) > v.NgayTao THEN v.NgaySua ELSE v.NgayTao END Ls
      FROM DUAN_QUANLYCONGVIEC v WHERE ISNULL(v.IsDeleted,0)=0 AND ISNULL(v.TrangThaiId,0) NOT IN (4,5,6)) x
JOIN TAIKHOAN t ON t.Id = x.NguoiId
WHERE x.Gio > 0 AND (CASE WHEN x.Lc > x.Ls THEN x.Lc ELSE x.Ls END) < DATEADD(DAY,-7,GETDATE())
GROUP BY t.UserName ORDER BY Gio DESC;

   ---------- PHỤC HỒI: xoá chuông đã gửi + gỡ thủ tục ----------
DELETE FROM DUAN_THONGBAO_NHACVIEC WHERE NguoiTao = N'he-thong:nhacbs-qcv-giotreo';
DROP PROCEDURE IF EXISTS dbo.sp_QCV_GioTreo_NhacTuan;   -- nhớ bỏ dòng trong CORE NhacVanHanh.cs
*/
