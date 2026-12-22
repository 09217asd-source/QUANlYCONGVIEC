/* =====================================================================================================
   Phase 24b (04/12/2026) — @nhắc tên trong bình luận: bấm thông báo MỞ ĐÚNG VIỆC
   DEV: đã chạy 04/12.  PROD: ĐÃ CHẠY 04/12 08:31 (người dùng duyệt; md5 = DEV) (chỉ đổi SP, cùng tham số → BE/FE không đổi).
   Trước (phase24): ghi HETHONG_THONGBAO Type=1 → chuông «Cần xem › Để biết», bấm chỉ mở danh sách việc.
   Nay: ghi lời nhắc DUAN_THONGBAO_NHACVIEC như «Việc chuyển đến bạn» (03/12, QUANLYCONGVIECService.NhacGiaoViec):
     - Url = /QuanLyCongViec/Index?module=phanViec&moViec=<Id> → Index mở thẳng popup việc đó.
     - Người được @nhắc: LoaiNhac NHAC, MucDo warn → «Cần xem › Trong hôm nay» («X nhắc»; để ≥2 ngày lên «Làm ngay»).
     - Người theo dõi (DUAN_CONGVIEC_THEODOI) chưa được nhắc: MucDo info → «Để biết».
     - Mỗi (việc, người nhận, người gửi, mức) chỉ giữ 1 lời nhắc chưa xử lý: bình luận tiếp thì cập nhật (đọc lại, lên đầu), không nhân bản.
     - Không gửi cho chính người viết, tài khoản đã xoá/khoá. Lời nhắc theo quyền xem việc (THONGBAOService.DuocXem).
   ===================================================================================================== */
SET NOCOUNT ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_QCV_BinhLuan_ThongBao
    @iCongViecId uniqueidentifier,
    @iUserName   varchar(256),
    @iDsNhac     nvarchar(max) = NULL,    -- Id tài khoản được nhắc, cách nhau dấu phẩy
    @iNoiDung    nvarchar(max) = NULL     -- nội dung bình luận (đã bỏ thẻ HTML ở FE)
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @me uniqueidentifier, @tenMe nvarchar(300), @tenViec nvarchar(500), @maDa nvarchar(300);
    SELECT @me = Id, @tenMe = LTRIM(RTRIM(CONCAT(HoLot, N' ', Ten))) FROM dbo.TAIKHOAN WHERE UserName = @iUserName AND ISNULL(IsDeleted, 0) = 0;
    SELECT @tenViec = cv.TenCongViec, @maDa = NULLIF(LTRIM(RTRIM(CONCAT(da.MaDuAn, CASE WHEN da.MaDuAn > N'' AND da.TenDuAn > N'' THEN N' — ' END, da.TenDuAn))), N'')
    FROM dbo.DUAN_QUANLYCONGVIEC cv LEFT JOIN dbo.DUAN_QUANLYDUAN da ON da.Id = cv.DuAnId
    WHERE cv.Id = @iCongViecId AND ISNULL(cv.IsDeleted, 0) = 0;
    IF @me IS NULL OR @tenViec IS NULL BEGIN SELECT 0 SoNhac, 0 SoTheoDoi; RETURN; END

    DECLARE @chu nvarchar(400) = LTRIM(RTRIM(ISNULL(@iNoiDung, N'')));
    IF LEN(@chu) > 300 SET @chu = LEFT(@chu, 300) + N'…';
    DECLARE @nd nvarchar(max) = (SELECT CONCAT(N'«', @chu, N'»', CASE WHEN @maDa IS NOT NULL THEN N' · Dự án: ' + @maDa END) AS Nd, 'MOTLAN' AS Kieu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER);
    DECLARE @url nvarchar(400) = CONCAT(N'/QuanLyCongViec/Index?module=phanViec&moViec=', LOWER(CONVERT(nvarchar(36), @iCongViecId)));
    DECLARE @tdNhac nvarchar(1000) = LEFT(CONCAT(@tenMe, N' nhắc bạn trong bình luận: ', @tenViec), 1000);
    DECLARE @tdTheoDoi nvarchar(1000) = LEFT(CONCAT(N'Bình luận mới của ', @tenMe, N' trong việc bạn theo dõi: ', @tenViec), 1000);

    DECLARE @nhac TABLE (Id uniqueidentifier PRIMARY KEY);
    INSERT INTO @nhac (Id)
    SELECT DISTINCT t.Id FROM STRING_SPLIT(ISNULL(@iDsNhac, N''), ',') s
    JOIN dbo.TAIKHOAN t ON t.Id = TRY_CONVERT(uniqueidentifier, LTRIM(RTRIM(s.value)))
    WHERE ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1 AND t.Id <> @me;

    DECLARE @theoDoi TABLE (Id uniqueidentifier PRIMARY KEY);
    IF OBJECT_ID('dbo.DUAN_CONGVIEC_THEODOI', 'U') IS NOT NULL
        -- SQL động để SP vẫn tạo được khi bảng theo dõi (phase28) chưa có
        INSERT INTO @theoDoi (Id)
        EXEC sp_executesql N'SELECT DISTINCT td.TaiKhoanId FROM dbo.DUAN_CONGVIEC_THEODOI td JOIN dbo.TAIKHOAN t ON t.Id = td.TaiKhoanId
                WHERE td.CongViecId = @cv AND ISNULL(t.IsDeleted, 0) = 0 AND ISNULL(t.IsActived, 1) = 1',
            N'@cv uniqueidentifier', @cv = @iCongViecId;
    DELETE FROM @theoDoi WHERE Id = @me OR Id IN (SELECT Id FROM @nhac);

    DECLARE @gui TABLE (UserId uniqueidentifier PRIMARY KEY, MucDo nvarchar(40), TieuDe nvarchar(1000));
    INSERT INTO @gui SELECT Id, N'warn', @tdNhac FROM @nhac;
    INSERT INTO @gui SELECT Id, N'info', @tdTheoDoi FROM @theoDoi;

    DECLARE @luc datetime = GETDATE();
    BEGIN TRAN;
    -- đã có lời nhắc chưa xử lý cùng (việc, người nhận, người gửi, mức) → cập nhật
    UPDATE n SET TieuDe = g.TieuDe, NoiDung = @nd, Url = @url, DaDoc = 0, NgayDoc = NULL, NgayNhac = @luc, NgayTao = @luc
    FROM dbo.DUAN_THONGBAO_NHACVIEC n WITH (UPDLOCK, HOLDLOCK)
    JOIN @gui g ON g.UserId = n.UserId AND g.MucDo = n.MucDo
    WHERE n.CongViecId = @iCongViecId AND n.LoaiNhac = N'NHAC' AND n.NguoiTao = @iUserName AND n.DaAn = 0;

    INSERT INTO dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, Url, MucDo, DaDoc, DaAn, NgayNhac, NguoiTao, NgayTao)
    SELECT NEWID(), @iCongViecId, g.UserId, N'NHAC', g.TieuDe, @nd, @url, g.MucDo, 0, 0, @luc, @iUserName, @luc
    FROM @gui g
    WHERE NOT EXISTS (SELECT 1 FROM dbo.DUAN_THONGBAO_NHACVIEC n WHERE n.CongViecId = @iCongViecId AND n.UserId = g.UserId AND n.MucDo = g.MucDo
                        AND n.LoaiNhac = N'NHAC' AND n.NguoiTao = @iUserName AND n.DaAn = 0);
    COMMIT;
    SELECT (SELECT COUNT(*) FROM @nhac) SoNhac, (SELECT COUNT(*) FROM @theoDoi) SoTheoDoi;
END
GO
