/* =====================================================================================================
   -- ĐÃ CHẠY: DEV 09/12/2026 ✓ + PROD 09/12/2026 ✓ (bản 2, md5 1407C4FE KHỚP hai bên — thêm scan-congkhai/qr-ma/qr-doimoi theo chốt chủ dự án: QrToken riêng + trang quét công khai).
   --   (bản 1 F1C17520 đã thay bằng bản 2; CREATE OR ALTER, chỉ thêm lệnh — không đổi lệnh cũ.)
   sp_TS_LUANCHUYEN — cổng JSON điều chuyển / xác nhận bàn giao / kiểm kê từ xa qua QUÉT QR (09/12/2026)
   Signature giống sp_TS_QUANLY: (@iLenh, @iJson, @iNguoi). Dùng chung route ql-doc/{lenh} · ql-toi/{lenh}
   (xem ThongTinTaiSanController.QuanLy.cs). Phụ thuộc: taisan_luanchuyen_qr_09-12.sql (chạy TRƯỚC).
   Lệnh:
     scan-ngucanh  (ql-toi) : {Ma|Token} → ngữ cảnh 1 tài sản + hành động cho phép theo TrangThaiLC & quyền người quét.
     xuat-duan     (ql-toi) : TRONGKHO → DANGCHUYEN (chọn dự án + Site PIC + ngày thu hồi).  [laQL / người quản lý TS]
     nhan-duan     (ql-toi) : DANGCHUYEN → DANGDUNG (xác nhận đã nhận; gán dự án + người giữ).  [PIC / laQL]
     chuyen-thang  (ql-toi) : DANGDUNG → DANGCHUYEN (chuyển thẳng dự án khác).                 [người giữ / laQL]
     tra-kho       (ql-toi) : DANGDUNG → TRONGKHO (trả về kho; tự xác nhận).                   [người giữ / laQL]
     bao-hong      (ql-toi) : DANGDUNG/… → BAOTRI (báo hỏng kèm ảnh; báo quản lý + ceo).       [người giữ / laQL]
     kiemke-dot-ds (ql-doc) : danh sách đợt kiểm kê + tiến độ.
     kiemke-dot-luu(ql-doc) : tạo / đóng đợt kiểm kê.                                           [laQL]
     kiemke-ghi    (ql-toi) : ghi 1 dòng kiểm kê — BẮT quét QR vật lý + ảnh trực tiếp + GPS (chống gian lận).
     canhbao       (ql-doc) : dashboard — quá hạn thu hồi + treo InTransit > N giờ (mặc định 48h).
   Mã lỗi nghiệp vụ dùng dải 519xx (tránh đụng 518xx của sp_TS_QUANLY).
   Chạy: DEV 09/12 trước → md5 → PROD khi được phép. Phục hồi: cuối tệp.
   ===================================================================================================== */
SET NOCOUNT ON;
GO
CREATE OR ALTER PROCEDURE dbo.sp_TS_LUANCHUYEN
    @iLenh  VARCHAR(30),
    @iJson  NVARCHAR(MAX) = NULL,
    @iNguoi NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @j NVARCHAR(MAX) = CASE WHEN ISJSON(@iJson) = 1 THEN @iJson ELSE '{}' END;
    DECLARE @now DATETIME = GETDATE(), @HomNay DATE = CAST(GETDATE() AS DATE);
    DECLARE @laQL BIT = dbo.fn_TS_LaQuanLyTS(@iNguoi);
    DECLARE @meNs UNIQUEIDENTIFIER, @meTen NVARCHAR(300);
    SELECT @meNs = NhanSuId, @meTen = HoTen FROM dbo.fn_TS_NsCuaTk(@iNguoi);
    DECLARE @meTk UNIQUEIDENTIFIER = (SELECT TOP 1 Id FROM dbo.TAIKHOAN WHERE UserName = @iNguoi AND ISNULL(IsDeleted, 0) = 0);
    DECLARE @lenh VARCHAR(30) = LOWER(ISNULL(@iLenh, ''));
    DECLARE @ts UNIQUEIDENTIFIER = TRY_CAST(NULLIF(JSON_VALUE(@j, '$.TaiSanId'), '') AS UNIQUEIDENTIFIER);
    DECLARE @gc NVARCHAR(1000) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.GhiChu'))), '');
    DECLARE @lat DECIMAL(10,6) = TRY_CAST(NULLIF(JSON_VALUE(@j, '$.Lat'), '') AS DECIMAL(10,6));
    DECLARE @lon DECIMAL(10,6) = TRY_CAST(NULLIF(JSON_VALUE(@j, '$.Lon'), '') AS DECIMAL(10,6));
    DECLARE @anh NVARCHAR(500) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.AnhUrl'))), '');

    /* ============ scan-ngucanh: tra tài sản + hành động cho phép ============ */
    IF @lenh = 'scan-ngucanh'
    BEGIN
        DECLARE @ma NVARCHAR(100) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.Ma'))), '');
        DECLARE @tok VARCHAR(32) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.Token'))), '');
        SELECT @ts = Id FROM dbo.fn_TS_TheoMa(@ma, @tok);
        IF @ts IS NULL THROW 51901, N'Không tìm thấy tài sản với mã này.', 1;

        DECLARE @tt VARCHAR(12), @vtl VARCHAR(8), @daId UNIQUEIDENTIFIER, @giuId UNIQUEIDENTIFIER, @qlId UNIQUEIDENTIFIER;
        SELECT @tt = ISNULL(TrangThaiLC, 'TRONGKHO'), @vtl = ViTriHienTaiLoai, @daId = DuAnHienTaiId,
               @giuId = NguoiGiuHienTaiId, @qlId = NguoiQuanLyId
        FROM dbo.THONGTINTAISAN WHERE Id = @ts;
        -- có dòng điều chuyển đang chờ chính người này nhận?
        DECLARE @lcCho UNIQUEIDENTIFIER, @lcPic UNIQUEIDENTIFIER;
        SELECT TOP 1 @lcCho = Id, @lcPic = DenNguoiId FROM dbo.TS_LUANCHUYEN
         WHERE TaiSanId = @ts AND TrangThai = 'CHO_XACNHAN' ORDER BY NgayTao DESC;
        DECLARE @laGiu BIT = CASE WHEN @meNs IS NOT NULL AND (@giuId = @meNs OR @qlId = @meNs) THEN 1 ELSE 0 END;
        DECLARE @laPic BIT = CASE WHEN @meNs IS NOT NULL AND @lcPic = @meNs THEN 1 ELSE 0 END;
        DECLARE @thaoTac BIT = CASE WHEN @laQL = 1 OR @laGiu = 1 OR @laPic = 1 THEN 1 ELSE 0 END;

        SELECT (SELECT
            Ts = JSON_QUERY((SELECT CAST(t.Id AS VARCHAR(36)) Id, t.MaTaiSan, t.TenTaiSan, t.QrToken, t.BarCode,
                                    ISNULL(t.TrangThaiLC, 'TRONGKHO') TrangThaiLC, t.ViTriHienTaiLoai, t.NgayThuHoiDuKien,
                                    l.TenGoi Loai, CAST(t.DuAnHienTaiId AS VARCHAR(36)) DuAnHienTaiId, d.MaDuAn, d.TenDuAn,
                                    ng.HoTen NguoiGiu, ql.HoTen NguoiQuanLy, tt.TenGoi TinhTrangKT
                             FROM dbo.THONGTINTAISAN t
                             LEFT JOIN dbo.DM_LOAITAISAN l ON l.Id = t.LoaiTaiSanId
                             LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = t.DuAnHienTaiId
                             LEFT JOIN dbo.THONGTINNHANSU ng ON ng.Id = t.NguoiGiuHienTaiId
                             LEFT JOIN dbo.THONGTINNHANSU ql ON ql.Id = t.NguoiQuanLyId
                             LEFT JOIN dbo.SYS_TRANGTHAITAISAN tt ON tt.Id = t.TrangThaiId
                             WHERE t.Id = @ts FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)),
            ChoNhan = JSON_QUERY(CASE WHEN @lcCho IS NOT NULL THEN
                        (SELECT CAST(lc.Id AS VARCHAR(36)) Id, dd.MaDuAn, dd.TenDuAn, pic.HoTen Pic, lc.NgayThuHoiDuKien,
                                lc.GhiChuBanGiao, lc.NgayTao, CAST(DATEDIFF(HOUR, lc.NgayTao, @now) AS INT) GioCho
                         FROM dbo.TS_LUANCHUYEN lc LEFT JOIN dbo.DUAN_QUANLYDUAN dd ON dd.Id = lc.DenDuAnId
                         LEFT JOIN dbo.THONGTINNHANSU pic ON pic.Id = lc.DenNguoiId
                         WHERE lc.Id = @lcCho FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) END),
            Quyen = JSON_QUERY((SELECT @laQL QuanLyTS, @laGiu LaNguoiGiu, @laPic LaNguoiNhan, @thaoTac ThaoTacDuoc
                                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)),
            HanhDong = JSON_QUERY((
                SELECT ma FROM (
                    SELECT 'xuat-duan'    ma WHERE @tt = 'TRONGKHO' AND @thaoTac = 1
                    UNION ALL SELECT 'nhan-duan'    WHERE @tt = 'DANGCHUYEN' AND (@laPic = 1 OR @laQL = 1)
                    UNION ALL SELECT 'chuyen-thang' WHERE @tt = 'DANGDUNG' AND @thaoTac = 1
                    UNION ALL SELECT 'tra-kho'      WHERE @tt = 'DANGDUNG' AND @thaoTac = 1
                    UNION ALL SELECT 'bao-hong'     WHERE @tt IN ('DANGDUNG','DANGCHUYEN','TRONGKHO') AND @thaoTac = 1
                    UNION ALL SELECT 'kiemke-ghi'   WHERE @thaoTac = 1
                ) a FOR JSON PATH))
          FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) Kq;
        RETURN;
    END

    /* ============ scan-congkhai: XEM CƠ BẢN khi CHƯA đăng nhập (ẩn danh) — chỉ dữ liệu công khai, KHÔNG hành động ============
       Chủ dự án (09/12): trang quét công khai chưa đăng nhập chỉ xem tên/mã/đang ở dự án nào · ai giữ. Thao tác phải đăng nhập + quyền. */
    IF @lenh = 'scan-congkhai'
    BEGIN
        DECLARE @maCK NVARCHAR(100) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.Ma'))), '');
        DECLARE @tokCK VARCHAR(32) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.Token'))), '');
        SELECT @ts = Id FROM dbo.fn_TS_TheoMa(@maCK, @tokCK);
        IF @ts IS NULL THROW 51901, N'Không tìm thấy tài sản với mã này.', 1;
        SELECT (SELECT
            Ts = JSON_QUERY((SELECT CAST(t.Id AS VARCHAR(36)) Id, t.MaTaiSan, t.TenTaiSan,
                                    ISNULL(t.TrangThaiLC, 'TRONGKHO') TrangThaiLC, l.TenGoi Loai,
                                    d.MaDuAn, d.TenDuAn, ng.HoTen NguoiGiu, t.NgayThuHoiDuKien
                             FROM dbo.THONGTINTAISAN t
                             LEFT JOIN dbo.DM_LOAITAISAN l ON l.Id = t.LoaiTaiSanId
                             LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = t.DuAnHienTaiId
                             LEFT JOIN dbo.THONGTINNHANSU ng ON ng.Id = t.NguoiGiuHienTaiId
                             WHERE t.Id = @ts FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES)),
            CongKhai = CAST(1 AS BIT)
          FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) Kq;
        RETURN;
    END

    /* ============ qr-ma: lấy QrToken để IN TEM (QR trỏ /assets/scan/{QrToken} — token riêng, không dùng MaTaiSan) ============ */
    IF @lenh = 'qr-ma'
    BEGIN
        DECLARE @ids NVARCHAR(MAX) = JSON_VALUE(@j, '$.Ids');
        SELECT (SELECT CAST(t.Id AS VARCHAR(36)) Id, t.QrToken, t.MaTaiSan, t.TenTaiSan, t.NgayMua
                FROM dbo.THONGTINTAISAN t
                WHERE t.IsDeleted = 0 AND CAST(t.Id AS VARCHAR(36)) IN (
                    SELECT LTRIM(RTRIM(value)) FROM STRING_SPLIT(ISNULL(@ids, ''), ','))
                FOR JSON PATH) Kq;
        RETURN;
    END

    /* ============ qr-doimoi: ĐỔI / THU HỒI QrToken khi tem bị lộ — chỉ quản lý tài sản (mã cũ hết hiệu lực ngay) ============ */
    IF @lenh = 'qr-doimoi'
    BEGIN
        IF @laQL = 0 THROW 51907, N'Chỉ người quản lý tài sản được đổi / thu hồi mã QR.', 1;
        IF @ts IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.THONGTINTAISAN WHERE Id = @ts AND IsDeleted = 0)
            THROW 51908, N'Không tìm thấy tài sản.', 1;
        DECLARE @tokMoi VARCHAR(32) = LEFT(LOWER(REPLACE(CONVERT(VARCHAR(36), NEWID()), '-', '')), 16);
        UPDATE dbo.THONGTINTAISAN SET QrToken = @tokMoi WHERE Id = @ts;
        SELECT (SELECT @tokMoi QrToken FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Kq;
        RETURN;
    END

    /* ============ danh sách / lưu đợt kiểm kê ============ */
    IF @lenh = 'kiemke-dot-ds'
    BEGIN
        SELECT (SELECT TOP 100 CAST(k.Id AS VARCHAR(36)) Id, k.Ten, k.PhamVi, CAST(k.PhamViId AS VARCHAR(36)) PhamViId,
                       k.TuNgay, k.DenNgay, k.TrangThai, k.NgayTao, k.NguoiTao,
                       (SELECT COUNT(DISTINCT x.TaiSanId) FROM dbo.TS_TAISAN_XACNHAN x WHERE x.DotKiemKeId = k.Id) DaKiemKe
                FROM dbo.TS_KIEMKE_DOT k ORDER BY k.NgayTao DESC FOR JSON PATH, INCLUDE_NULL_VALUES) Kq;
        RETURN;
    END
    IF @lenh = 'kiemke-dot-luu'
    BEGIN
        IF @laQL = 0 THROW 51902, N'Chỉ người quản lý tài sản được mở / đóng đợt kiểm kê.', 1;
        DECLARE @kId UNIQUEIDENTIFIER = TRY_CAST(NULLIF(JSON_VALUE(@j, '$.Id'), '') AS UNIQUEIDENTIFIER);
        DECLARE @kTen NVARCHAR(300) = NULLIF(LTRIM(RTRIM(JSON_VALUE(@j, '$.Ten'))), '');
        DECLARE @kTt VARCHAR(6) = UPPER(ISNULL(NULLIF(JSON_VALUE(@j, '$.TrangThai'), ''), 'MO'));
        IF @kId IS NULL
        BEGIN
            IF @kTen IS NULL THROW 51903, N'Nhập tên đợt kiểm kê.', 1;
            SET @kId = NEWID();
            INSERT dbo.TS_KIEMKE_DOT (Id, Ten, PhamVi, PhamViId, TuNgay, DenNgay, TrangThai, NguoiTao, NgayTao)
            VALUES (@kId, @kTen, UPPER(ISNULL(NULLIF(JSON_VALUE(@j, '$.PhamVi'), ''), 'TATCA')),
                    TRY_CAST(NULLIF(JSON_VALUE(@j, '$.PhamViId'), '') AS UNIQUEIDENTIFIER),
                    TRY_CAST(NULLIF(JSON_VALUE(@j, '$.TuNgay'), '') AS DATE), TRY_CAST(NULLIF(JSON_VALUE(@j, '$.DenNgay'), '') AS DATE),
                    'MO', @iNguoi, @now);
        END
        ELSE
            UPDATE dbo.TS_KIEMKE_DOT SET Ten = ISNULL(@kTen, Ten), TrangThai = CASE WHEN @kTt = 'DONG' THEN 'DONG' ELSE 'MO' END,
                   NguoiSua = @iNguoi, NgaySua = @now WHERE Id = @kId;
        SELECT (SELECT CAST(@kId AS VARCHAR(36)) Id FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Kq;
        RETURN;
    END

    /* ============ canhbao: dashboard quá hạn thu hồi + treo InTransit ============ */
    IF @lenh = 'canhbao'
    BEGIN
        IF @laQL = 0 THROW 51904, N'Chỉ người quản lý tài sản xem được cảnh báo luân chuyển.', 1;
        DECLARE @gioTreo INT = ISNULL(TRY_CAST(JSON_VALUE(@j, '$.GioTreo') AS INT), 48);
        SELECT (SELECT
            QuaHanThuHoi = JSON_QUERY(ISNULL((SELECT CAST(t.Id AS VARCHAR(36)) Id, t.MaTaiSan, t.TenTaiSan, t.QrToken,
                        d.MaDuAn, d.TenDuAn, ng.HoTen NguoiGiu, t.NgayThuHoiDuKien,
                        CAST(DATEDIFF(DAY, t.NgayThuHoiDuKien, @HomNay) AS INT) SoNgayTre
                    FROM dbo.THONGTINTAISAN t LEFT JOIN dbo.DUAN_QUANLYDUAN d ON d.Id = t.DuAnHienTaiId
                    LEFT JOIN dbo.THONGTINNHANSU ng ON ng.Id = t.NguoiGiuHienTaiId
                    WHERE t.IsDeleted = 0 AND t.TrangThaiLC = 'DANGDUNG'
                      AND t.NgayThuHoiDuKien IS NOT NULL AND t.NgayThuHoiDuKien < @HomNay
                    ORDER BY t.NgayThuHoiDuKien FOR JSON PATH), '[]')),
            TreoDangChuyen = JSON_QUERY(ISNULL((SELECT CAST(t.Id AS VARCHAR(36)) Id, t.MaTaiSan, t.TenTaiSan, t.QrToken,
                        dd.MaDuAn, dd.TenDuAn, pic.HoTen Pic, lc.NgayTao,
                        CAST(DATEDIFF(HOUR, lc.NgayTao, @now) AS INT) GioCho
                    FROM dbo.TS_LUANCHUYEN lc JOIN dbo.THONGTINTAISAN t ON t.Id = lc.TaiSanId AND t.IsDeleted = 0
                    LEFT JOIN dbo.DUAN_QUANLYDUAN dd ON dd.Id = lc.DenDuAnId
                    LEFT JOIN dbo.THONGTINNHANSU pic ON pic.Id = lc.DenNguoiId
                    WHERE lc.TrangThai = 'CHO_XACNHAN' AND DATEDIFF(HOUR, lc.NgayTao, @now) >= @gioTreo
                      AND NOT EXISTS (SELECT 1 FROM dbo.TS_LUANCHUYEN l2 WHERE l2.TaiSanId = lc.TaiSanId AND l2.NgayTao > lc.NgayTao)
                    ORDER BY lc.NgayTao FOR JSON PATH), '[]')),
            Kpi = JSON_QUERY((SELECT
                    (SELECT COUNT(*) FROM dbo.THONGTINTAISAN WHERE IsDeleted = 0 AND TrangThaiLC = 'TRONGKHO') TrongKho,
                    (SELECT COUNT(*) FROM dbo.THONGTINTAISAN WHERE IsDeleted = 0 AND TrangThaiLC = 'DANGCHUYEN') DangChuyen,
                    (SELECT COUNT(*) FROM dbo.THONGTINTAISAN WHERE IsDeleted = 0 AND TrangThaiLC = 'DANGDUNG') DangDung,
                    (SELECT COUNT(*) FROM dbo.THONGTINTAISAN WHERE IsDeleted = 0 AND TrangThaiLC = 'BAOTRI') BaoTri,
                    (SELECT COUNT(*) FROM dbo.THONGTINTAISAN WHERE IsDeleted = 0 AND TrangThaiLC = 'THANHLY') ThanhLy
                    FOR JSON PATH, WITHOUT_ARRAY_WRAPPER))
          FOR JSON PATH, WITHOUT_ARRAY_WRAPPER, INCLUDE_NULL_VALUES) Kq;
        RETURN;
    END

    /* ============ các lệnh GHI trên 1 tài sản ============ */
    IF @ts IS NULL THROW 51905, N'Thiếu mã tài sản.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.THONGTINTAISAN WHERE Id = @ts AND IsDeleted = 0) THROW 51906, N'Không tìm thấy tài sản.', 1;

    DECLARE @ctt VARCHAR(12), @cgiu UNIQUEIDENTIFIER, @cql UNIQUEIDENTIFIER, @cda UNIQUEIDENTIFIER;
    SELECT @ctt = ISNULL(TrangThaiLC, 'TRONGKHO'), @cgiu = NguoiGiuHienTaiId, @cql = NguoiQuanLyId, @cda = DuAnHienTaiId
    FROM dbo.THONGTINTAISAN WHERE Id = @ts;
    DECLARE @quyenGiu BIT = CASE WHEN @laQL = 1 OR (@meNs IS NOT NULL AND (@cgiu = @meNs OR @cql = @meNs)) THEN 1 ELSE 0 END;

    /* ---- xuat-duan: TRONGKHO → DANGCHUYEN ---- */
    IF @lenh = 'xuat-duan'
    BEGIN
        IF @quyenGiu = 0 THROW 51910, N'Bạn không có quyền xuất tài sản này đi dự án.', 1;
        IF @ctt NOT IN ('TRONGKHO') THROW 51911, N'Chỉ xuất đi dự án khi tài sản đang trong kho.', 1;
        DECLARE @da UNIQUEIDENTIFIER = TRY_CAST(NULLIF(JSON_VALUE(@j, '$.DuAnId'), '') AS UNIQUEIDENTIFIER);
        DECLARE @pic UNIQUEIDENTIFIER = TRY_CAST(NULLIF(JSON_VALUE(@j, '$.PicNguoiId'), '') AS UNIQUEIDENTIFIER);
        DECLARE @thu DATE = TRY_CAST(NULLIF(JSON_VALUE(@j, '$.NgayThuHoiDuKien'), '') AS DATE);
        IF @da IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @da AND IsDeleted = 0) THROW 51912, N'Chọn dự án đích.', 1;
        IF @pic IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @pic AND ISNULL(IsDeleted,0)=0 AND ISNULL(IsActived,1)=1)
            THROW 51913, N'Chọn người phụ trách (Site PIC) đang làm việc.', 1;
        BEGIN TRAN;
        INSERT dbo.TS_LUANCHUYEN (Id, TaiSanId, LoaiLC, TuLoai, TuDuAnId, TuNguoiId, DenLoai, DenDuAnId, DenNguoiId,
                 NgayThuHoiDuKien, TrangThai, GhiChuBanGiao, Lat, Lon, AnhUrl, NguoiTaoId, NguoiTao, NgayTao)
        VALUES (NEWID(), @ts, 'XUATKHO', 'KHO', NULL, @cgiu, 'DUAN', @da, @pic, @thu, 'CHO_XACNHAN', @gc, @lat, @lon, @anh, @meNs, @iNguoi, @now);
        UPDATE dbo.THONGTINTAISAN SET TrangThaiLC = 'DANGCHUYEN', NgayThuHoiDuKien = @thu, NgaySua = @now, NguoiSua = LEFT(@iNguoi,100) WHERE Id = @ts;
        COMMIT;
        -- báo PIC xác nhận đã nhận
        DECLARE @tkPic UNIQUEIDENTIFIER = (SELECT TaiKhoanId FROM dbo.fn_TS_TaiKhoanNs(@pic));
        DECLARE @maTs NVARCHAR(100), @tenTs NVARCHAR(400);
        SELECT @maTs = MaTaiSan, @tenTs = CONCAT(ISNULL(MaTaiSan + N' · ', N''), TenTaiSan) FROM dbo.THONGTINTAISAN WHERE Id = @ts;
        DECLARE @kBG NVARCHAR(200) = CONCAT('TSNHAN|', CONVERT(CHAR(19), @now, 126));
        DECLARE @urlBG NVARCHAR(300) = CONCAT(N'/assets/scan/', @maTs);
        IF @tkPic IS NOT NULL
            EXEC dbo.sp_TS_QL_ThongBao @tkPic, N'Tài sản đang chuyển đến bạn — bấm «Xác nhận đã nhận»', @tenTs,
                 @kBG, @urlBG, 'info', 1, @iNguoi;
        SELECT (SELECT 1 Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Kq;
        RETURN;
    END

    /* ---- nhan-duan: DANGCHUYEN → DANGDUNG (xác nhận đã nhận) ---- */
    IF @lenh = 'nhan-duan'
    BEGIN
        IF @ctt <> 'DANGCHUYEN' THROW 51920, N'Tài sản này không ở trạng thái đang chuyển.', 1;
        DECLARE @lc UNIQUEIDENTIFIER, @lcDa UNIQUEIDENTIFIER, @lcPicN UNIQUEIDENTIFIER, @lcThu DATE;
        SELECT TOP 1 @lc = Id, @lcDa = DenDuAnId, @lcPicN = DenNguoiId, @lcThu = NgayThuHoiDuKien
          FROM dbo.TS_LUANCHUYEN WHERE TaiSanId = @ts AND TrangThai = 'CHO_XACNHAN' ORDER BY NgayTao DESC;
        IF @lc IS NULL THROW 51921, N'Không có lệnh điều chuyển đang chờ xác nhận.', 1;
        IF @laQL = 0 AND NOT (@meNs IS NOT NULL AND @lcPicN = @meNs) THROW 51922, N'Chỉ người được giao nhận (hoặc quản lý tài sản) xác nhận được.', 1;
        BEGIN TRAN;
        UPDATE dbo.TS_LUANCHUYEN SET TrangThai = 'HOANTAT', NguoiXacNhanId = @meNs, NguoiXacNhan = @iNguoi, NgayXacNhan = @now,
               GhiChuBanGiao = ISNULL(@gc, GhiChuBanGiao), Lat = ISNULL(@lat, Lat), Lon = ISNULL(@lon, Lon) WHERE Id = @lc;
        UPDATE dbo.THONGTINTAISAN SET TrangThaiLC = 'DANGDUNG', ViTriHienTaiLoai = 'DUAN', DuAnHienTaiId = @lcDa,
               NguoiGiuHienTaiId = ISNULL(@lcPicN, NguoiGiuHienTaiId), NgayThuHoiDuKien = @lcThu, NgaySua = @now, NguoiSua = LEFT(@iNguoi,100)
         WHERE Id = @ts;
        -- phản chiếu màn 360° cũ: lịch sử dự án + người giữ
        IF NOT EXISTS (SELECT 1 FROM dbo.THONGTINTAISAN_LICHSUSUDUNG WHERE TaiSanId = @ts
                       AND DuAnId = @lcDa AND NgayApDung = (SELECT MAX(NgayApDung) FROM dbo.THONGTINTAISAN_LICHSUSUDUNG WHERE TaiSanId = @ts))
            INSERT dbo.THONGTINTAISAN_LICHSUSUDUNG (Id, TaiSanId, DuAnId, NoiLamViecId, NgayApDung) VALUES (NEWID(), @ts, @lcDa, NULL, @now);
        IF @lcPicN IS NOT NULL
        BEGIN
            UPDATE dbo.TS_TAISAN_SUDUNG SET TrangThai = 2, NgayKetThuc = @now, NguoiSua = @iNguoi, NgaySua = @now
             WHERE TaiSanId = @ts AND TrangThai IN (0, 1);
            INSERT dbo.TS_TAISAN_SUDUNG (Id, TaiSanId, NguoiSuDungId, NguoiGiaoNsId, NguoiGiao, NgayGiao, TrangThai, NgayXacNhan, GhiChu, NguoiSua, NgaySua)
            VALUES (NEWID(), @ts, @lcPicN, @meNs, @iNguoi, @now, 1, @now, N'Nhận qua điều chuyển dự án', @iNguoi, @now);
        END
        COMMIT;
        SELECT (SELECT 1 Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Kq;
        RETURN;
    END

    /* ---- chuyen-thang: DANGDUNG → DANGCHUYEN (chuyển thẳng dự án khác) ---- */
    IF @lenh = 'chuyen-thang'
    BEGIN
        IF @quyenGiu = 0 THROW 51930, N'Bạn không có quyền chuyển tài sản này.', 1;
        IF @ctt <> 'DANGDUNG' THROW 51931, N'Chỉ chuyển thẳng khi tài sản đang được dùng.', 1;
        DECLARE @da2 UNIQUEIDENTIFIER = TRY_CAST(NULLIF(JSON_VALUE(@j, '$.DuAnId'), '') AS UNIQUEIDENTIFIER);
        DECLARE @pic2 UNIQUEIDENTIFIER = TRY_CAST(NULLIF(JSON_VALUE(@j, '$.PicNguoiId'), '') AS UNIQUEIDENTIFIER);
        DECLARE @thu2 DATE = TRY_CAST(NULLIF(JSON_VALUE(@j, '$.NgayThuHoiDuKien'), '') AS DATE);
        IF @da2 IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.DUAN_QUANLYDUAN WHERE Id = @da2 AND IsDeleted = 0) THROW 51932, N'Chọn dự án đích.', 1;
        IF @da2 = @cda THROW 51933, N'Dự án đích trùng dự án hiện tại.', 1;
        IF @pic2 IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.THONGTINNHANSU WHERE Id = @pic2 AND ISNULL(IsDeleted,0)=0 AND ISNULL(IsActived,1)=1)
            THROW 51934, N'Chọn người phụ trách đang làm việc.', 1;
        BEGIN TRAN;
        INSERT dbo.TS_LUANCHUYEN (Id, TaiSanId, LoaiLC, TuLoai, TuDuAnId, TuNguoiId, DenLoai, DenDuAnId, DenNguoiId,
                 NgayThuHoiDuKien, TrangThai, GhiChuBanGiao, Lat, Lon, AnhUrl, NguoiTaoId, NguoiTao, NgayTao)
        VALUES (NEWID(), @ts, 'CHUYENDUAN', 'DUAN', @cda, @cgiu, 'DUAN', @da2, @pic2, @thu2, 'CHO_XACNHAN', @gc, @lat, @lon, @anh, @meNs, @iNguoi, @now);
        UPDATE dbo.THONGTINTAISAN SET TrangThaiLC = 'DANGCHUYEN', NgayThuHoiDuKien = @thu2, NgaySua = @now, NguoiSua = LEFT(@iNguoi,100) WHERE Id = @ts;
        COMMIT;
        DECLARE @tkPic2 UNIQUEIDENTIFIER = (SELECT TaiKhoanId FROM dbo.fn_TS_TaiKhoanNs(@pic2));
        DECLARE @maTs2 NVARCHAR(100), @tenTs2 NVARCHAR(400);
        SELECT @maTs2 = MaTaiSan, @tenTs2 = CONCAT(ISNULL(MaTaiSan + N' · ', N''), TenTaiSan) FROM dbo.THONGTINTAISAN WHERE Id = @ts;
        DECLARE @kBG2 NVARCHAR(200) = CONCAT('TSNHAN|', CONVERT(CHAR(19), @now, 126)), @urlBG2 NVARCHAR(300) = CONCAT(N'/assets/scan/', @maTs2);
        IF @tkPic2 IS NOT NULL
            EXEC dbo.sp_TS_QL_ThongBao @tkPic2, N'Tài sản đang chuyển đến bạn — bấm «Xác nhận đã nhận»', @tenTs2, @kBG2, @urlBG2, 'info', 1, @iNguoi;
        SELECT (SELECT 1 Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Kq;
        RETURN;
    END

    /* ---- tra-kho: DANGDUNG/DANGCHUYEN → TRONGKHO (tự xác nhận) ---- */
    IF @lenh = 'tra-kho'
    BEGIN
        IF @quyenGiu = 0 THROW 51940, N'Bạn không có quyền trả tài sản này về kho.', 1;
        IF @ctt NOT IN ('DANGDUNG','DANGCHUYEN') THROW 51941, N'Tài sản không ở trạng thái có thể trả về kho.', 1;
        BEGIN TRAN;
        UPDATE dbo.TS_LUANCHUYEN SET TrangThai = 'HUY', NguoiXacNhanId = @meNs, NguoiXacNhan = @iNguoi, NgayXacNhan = @now
         WHERE TaiSanId = @ts AND TrangThai = 'CHO_XACNHAN';
        INSERT dbo.TS_LUANCHUYEN (Id, TaiSanId, LoaiLC, TuLoai, TuDuAnId, TuNguoiId, DenLoai, TrangThai, GhiChuBanGiao, Lat, Lon, AnhUrl, NguoiTaoId, NguoiTao, NgayTao, NguoiXacNhanId, NguoiXacNhan, NgayXacNhan)
        VALUES (NEWID(), @ts, 'TRAKHO', CASE WHEN @cda IS NOT NULL THEN 'DUAN' ELSE 'KHO' END, @cda, @cgiu, 'KHO', 'HOANTAT', @gc, @lat, @lon, @anh, @meNs, @iNguoi, @now, @meNs, @iNguoi, @now);
        UPDATE dbo.THONGTINTAISAN SET TrangThaiLC = 'TRONGKHO', ViTriHienTaiLoai = 'KHO', DuAnHienTaiId = NULL,
               NgayThuHoiDuKien = NULL, NgaySua = @now, NguoiSua = LEFT(@iNguoi,100) WHERE Id = @ts;
        -- phản chiếu màn cũ: kết thúc đợt dùng + rời dự án
        UPDATE dbo.TS_TAISAN_SUDUNG SET TrangThai = 4, NgayKetThuc = @now, GhiChuNhan = ISNULL(@gc, GhiChuNhan), NguoiSua = @iNguoi, NgaySua = @now
         WHERE TaiSanId = @ts AND TrangThai IN (0, 1);
        IF @cda IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.THONGTINTAISAN_LICHSUSUDUNG WHERE TaiSanId = @ts AND DuAnId IS NULL
                       AND NgayApDung = (SELECT MAX(NgayApDung) FROM dbo.THONGTINTAISAN_LICHSUSUDUNG WHERE TaiSanId = @ts))
            INSERT dbo.THONGTINTAISAN_LICHSUSUDUNG (Id, TaiSanId, DuAnId, NoiLamViecId, NgayApDung) VALUES (NEWID(), @ts, NULL, NULL, @now);
        COMMIT;
        SELECT (SELECT 1 Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Kq;
        RETURN;
    END

    /* ---- bao-hong: → BAOTRI (ảnh + lý do, báo quản lý + ceo) ---- */
    IF @lenh = 'bao-hong'
    BEGIN
        IF @quyenGiu = 0 THROW 51950, N'Bạn không có quyền báo hỏng tài sản này.', 1;
        IF @gc IS NULL THROW 51951, N'Hãy ghi rõ tình trạng hỏng.', 1;
        BEGIN TRAN;
        INSERT dbo.TS_LUANCHUYEN (Id, TaiSanId, LoaiLC, TuLoai, TuDuAnId, TuNguoiId, TrangThai, GhiChuBanGiao, Lat, Lon, AnhUrl, NguoiTaoId, NguoiTao, NgayTao, NguoiXacNhanId, NguoiXacNhan, NgayXacNhan)
        VALUES (NEWID(), @ts, 'BAOHONG', CASE WHEN @cda IS NOT NULL THEN 'DUAN' ELSE 'KHO' END, @cda, @cgiu, 'HOANTAT', @gc, @lat, @lon, @anh, @meNs, @iNguoi, @now, @meNs, @iNguoi, @now);
        INSERT dbo.TS_TAISAN_XACNHAN (TaiSanId, NhanSuId, KetQua, Nguon, GhiChu, DiaChi, Lat, Lon, AnhUrl, QuetThat, NguoiTao, NgayTao)
        VALUES (@ts, @meNs, 'HONG', 'KIEMKE', @gc, NULLIF(LTRIM(RTRIM(JSON_VALUE(@j,'$.DiaChi'))),''), @lat, @lon, @anh, 1, @iNguoi, @now);
        UPDATE dbo.THONGTINTAISAN SET TrangThaiLC = 'BAOTRI', NgaySua = @now, NguoiSua = LEFT(@iNguoi,100) WHERE Id = @ts;
        COMMIT;
        -- báo người quản lý tài sản + ceo
        DECLARE @ndH NVARCHAR(MAX) = (SELECT CONCAT(ISNULL(MaTaiSan + N' · ', N''), TenTaiSan, N': ', @gc) FROM dbo.THONGTINTAISAN WHERE Id = @ts);
        DECLARE @kH NVARCHAR(200) = CONCAT('TSHONG|', CONVERT(CHAR(19), @now, 126));
        DECLARE @u UNIQUEIDENTIFIER;
        DECLARE cH CURSOR LOCAL FAST_FORWARD FOR
            SELECT DISTINCT u.Id FROM (
                SELECT Id FROM dbo.TAIKHOAN WHERE UserName = 'ceo' AND ISNULL(IsDeleted,0)=0
                UNION ALL SELECT TaiKhoanId FROM dbo.fn_TS_TaiKhoanNs(@cql)) u WHERE u.Id IS NOT NULL;
        OPEN cH; FETCH NEXT FROM cH INTO @u;
        WHILE @@FETCH_STATUS = 0 BEGIN
            EXEC dbo.sp_TS_QL_ThongBao @u, N'Báo hỏng tài sản', @ndH, @kH, N'/ThongTinTaiSan#quan-ly', 'bad', 1, @iNguoi;
            FETCH NEXT FROM cH INTO @u; END
        CLOSE cH; DEALLOCATE cH;
        SELECT (SELECT 1 Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Kq;
        RETURN;
    END

    /* ---- kiemke-ghi: ghi 1 dòng kiểm kê (CHỐNG GIAN LẬN: bắt quét QR vật lý + ảnh + GPS) ---- */
    IF @lenh = 'kiemke-ghi'
    BEGIN
        IF @quyenGiu = 0 AND @laQL = 0 THROW 51960, N'Bạn không có quyền kiểm kê tài sản này.', 1;
        DECLARE @quet BIT = ISNULL(TRY_CAST(JSON_VALUE(@j, '$.QuetThat') AS BIT), 0);
        DECLARE @kq VARCHAR(10) = UPPER(ISNULL(NULLIF(JSON_VALUE(@j, '$.KetQua'), ''), 'TOT'));
        IF @kq NOT IN ('TOT','HONG','MAT') SET @kq = 'TOT';
        IF @quet <> 1 THROW 51961, N'Kiểm kê phải QUÉT mã QR trên tài sản (không chọn tay).', 1;
        IF @anh IS NULL THROW 51962, N'Kiểm kê phải chụp ảnh trực tiếp tài sản.', 1;
        IF @lat IS NULL OR @lon IS NULL THROW 51963, N'Kiểm kê phải bật định vị (GPS).', 1;
        IF @kq <> 'TOT' AND @gc IS NULL THROW 51964, N'Tài sản hỏng / mất: hãy ghi rõ lý do.', 1;
        DECLARE @dot UNIQUEIDENTIFIER = TRY_CAST(NULLIF(JSON_VALUE(@j, '$.DotKiemKeId'), '') AS UNIQUEIDENTIFIER);
        IF @dot IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.TS_KIEMKE_DOT WHERE Id = @dot AND TrangThai = 'MO')
            THROW 51965, N'Đợt kiểm kê không tồn tại hoặc đã đóng.', 1;
        BEGIN TRAN;
        INSERT dbo.TS_TAISAN_XACNHAN (TaiSanId, NhanSuId, KetQua, Nguon, GhiChu, DiaChi, Lat, Lon, AnhUrl, QuetThat, DotKiemKeId, NguoiTao, NgayTao)
        VALUES (@ts, @meNs, @kq, 'KIEMKE', @gc, NULLIF(LTRIM(RTRIM(JSON_VALUE(@j,'$.DiaChi'))),''), @lat, @lon, @anh, 1, @dot, @iNguoi, @now);
        -- ghi vị trí riêng (TOADOTS) để màn Bản đồ cũ thấy
        INSERT dbo.DUAN_THONGBAO_NHACVIEC (Id, CongViecId, UserId, LoaiNhac, TieuDe, NoiDung, MucDo, DaDoc, DaAn, NgayNhac, NgayDoc, NguoiTao, NgayTao)
        SELECT NEWID(), @ts, ISNULL(@meTk, '00000000-0000-0000-0000-000000000000'), 'TOADOTS',
               LEFT((SELECT CONCAT(MaTaiSan, N' · ', TenTaiSan) FROM dbo.THONGTINTAISAN WHERE Id = @ts), 300),
               (SELECT @lat Lat, @lon Lon, JSON_VALUE(@j,'$.DiaChi') DiaChi, N'Khai khi kiểm kê QR' GhiChu FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               'info', 1, 1, @now, @now, @iNguoi, @now;
        IF @kq <> 'TOT' UPDATE dbo.THONGTINTAISAN SET TrangThaiLC = 'BAOTRI', NgaySua = @now, NguoiSua = LEFT(@iNguoi,100) WHERE Id = @ts AND @kq = 'HONG';
        COMMIT;
        SELECT (SELECT 1 Ok FOR JSON PATH, WITHOUT_ARRAY_WRAPPER) Kq;
        RETURN;
    END

    ;THROW 51900, N'Lệnh không hợp lệ.', 1;
END
GO

/* ------------------------------- PHỤC HỒI -------------------------------
DROP PROCEDURE IF EXISTS dbo.sp_TS_LUANCHUYEN;
--------------------------------------------------------------------------- */
